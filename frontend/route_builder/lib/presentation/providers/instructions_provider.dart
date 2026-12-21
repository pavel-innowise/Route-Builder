import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_strings.dart';
import '../../core/utils/clock.dart';
import '../../domain/entities/route_submission.dart';
import '../../domain/entities/selected_stop.dart';
import '../../domain/usecases/submit_route.dart';
import '../navigation/app_navigator.dart';
import 'instructions_draft_provider.dart';
import 'selection_provider.dart';

/// What the banner above Finish says (research R12).
enum InstructionsBanner {
  none,
  createFailed,
  createUnknown,
  notNotified,
  routeLost,
}

/// Coordinates the Instructions screen (data-model.md › InstructionsProvider).
///
/// Cards come from the shared selection, in selection order (research R3).
/// Finish runs [SubmitRoute] (research R9).
class InstructionsProvider extends ChangeNotifier {
  InstructionsProvider({
    required this._selection,
    required this._draft,
    required this._navigator,
    this._submitRoute,
    this._clock = const SystemClock(),
  }) {
    _selection.addListener(_onSessionChanged);
    _draft.addListener(_onSessionChanged);
  }

  final SelectionProvider _selection;
  final InstructionsDraftProvider _draft;
  final AppNavigator _navigator;
  final SubmitRoute? _submitRoute;
  final Clock _clock;

  int _activeIndex = 0;
  bool _disposed = false;
  bool _leaving = false;
  bool _running = false;
  RouteSubmission _submission = RouteSubmission.idle();
  Timer? _retryTimer;
  bool _finishAttempted = false;
  final StreamController<int> _scrollRequests =
      StreamController<int>.broadcast();

  /// Stops in the route, in selection order.
  List<SelectedStop> get stops => _selection.selection.items;

  /// Card in the centre of the feed.
  int get activeIndex => _activeIndex;

  AppNavigator get navigator => _navigator;

  /// True once this provider has started leaving the screen itself.
  bool get isLeaving => _leaving;

  RouteSubmission get submission => _submission;

  /// A create or notify request is in flight.
  bool get busy => _running || _submission.inFlight;

  /// Fields, Clear all and the swipe are disabled (FR-040, research R9).
  bool get readOnly => busy || _submission.frozen;

  /// Back is blocked while busy and while a created route still has stops
  /// the driver was not notified about (FR-041).
  bool get canPop =>
      !busy &&
      !(_submission.frozen && _submission.phase != SubmissionPhase.completed);

  /// Seconds left before Finish is allowed again after a `429`.
  int? get retryInSeconds {
    final until = _submission.retryAfter;
    if (until == null) return null;
    final left = until.difference(_clock.now());
    if (left <= Duration.zero) return null;
    return (left.inMilliseconds / 1000).ceil();
  }

  /// Stops shown as "Not sent to the driver".
  Set<String> get notSentIds =>
      _submission.phase == SubmissionPhase.partiallyNotified
      ? _submission.notSentIds.toSet()
      : const <String>{};

  InstructionsBanner get banner => switch (_submission.phase) {
    SubmissionPhase.createFailed =>
      _submission.createOutcomeUnknown
          ? InstructionsBanner.createUnknown
          : InstructionsBanner.createFailed,
    SubmissionPhase.partiallyNotified => InstructionsBanner.notNotified,
    SubmissionPhase.routeLost => InstructionsBanner.routeLost,
    _ => InstructionsBanner.none,
  };

  /// Banner text, or `null` when there is none.
  String? get bannerMessage => switch (banner) {
    InstructionsBanner.none => null,
    InstructionsBanner.createFailed => AppStrings.createRouteFailed,
    InstructionsBanner.createUnknown => AppStrings.createRouteUnknown,
    InstructionsBanner.routeLost => AppStrings.routeLost,
    InstructionsBanner.notNotified => AppStrings.notNotified([
      for (final id in _submission.notSentIds) _nameOf(id),
    ]),
  };

  /// True once Finish was tapped; warnings are shown from then on (FR-036).
  bool get finishAttempted => _finishAttempted;

  /// Stops without instructions, shown with a warning after a Finish attempt
  /// (FR-034, data-model.md › InstructionsProvider.missingIds).
  Set<String> get missingIds => _finishAttempted
      ? _draft.draft.missing([for (final s in stops) s.stop.id]).toSet()
      : const <String>{};

  /// One event per failed validation: the index of the first card without
  /// instructions (FR-035).
  Stream<int> get scrollRequests => _scrollRequests.stream;

  String textOf(String id) => _draft.textOf(id);

  void setActive(int index) {
    final clamped = stops.isEmpty ? 0 : index.clamp(0, stops.length - 1);
    if (clamped == _activeIndex) return;
    _activeIndex = clamped;
    notifyListeners();
  }

  /// Keeps typed text automatically (FR-022). Ignored while read-only.
  void setText(String id, String text) {
    if (readOnly) return;
    _draft.setText(id, text);
  }

  /// Removes a stop from the route (FR-025–FR-029): from the shared
  /// selection and, through it, the draft. The next card (or the previous
  /// one, for the last card) becomes active. Removing the last stop returns
  /// to Stops. Ignored while busy or once the route exists.
  void removeStop(String id) {
    if (readOnly) return;
    final index = stops.indexWhere((s) => s.stop.id == id);
    if (index < 0) return;
    if (index < _activeIndex) _activeIndex--;
    if (stops.length == 1) {
      _leaving = true;
      _navigator.backToStops();
    }
    _selection.removeStop(id);
  }

  /// Clear all (FR-019, FR-020). Ignored while read-only or when empty.
  void clearText(String id) {
    if (readOnly || _draft.textOf(id).isEmpty) return;
    _draft.clear(id);
  }

  /// Finish instructions (FR-032–FR-040c). Ignored while busy or while a
  /// `429` wait is running.
  Future<void> finish() async {
    if (busy || retryInSeconds != null || stops.isEmpty) return;
    if (!_validate()) return;
    final submit = _submitRoute;
    if (submit == null) return;
    final content = _content();
    if (content == null) return;
    _running = true;
    notifyListeners();
    final RouteSubmission result;
    try {
      result = await submit(_submission, content, _update);
    } finally {
      _running = false;
    }
    if (_disposed) return;
    _submission = result;
    if (result.phase == SubmissionPhase.completed) {
      _leaving = true;
      _navigator.backToStops();
      _selection.clear();
      _draft.reset();
      _navigator.showMessage(AppStrings.routeSent);
      return;
    }
    _scheduleRetryTick();
    notifyListeners();
  }

  /// Marks the attempt and, when stops lack instructions, asks the feed to
  /// scroll to the first of them. Calls no repository (SC-002).
  bool _validate() {
    final ids = [for (final s in stops) s.stop.id];
    final missing = _draft.draft.missing(ids);
    _finishAttempted = true;
    if (missing.isEmpty) return true;
    _scrollRequests.add(ids.indexOf(missing.first));
    notifyListeners();
    return false;
  }

  /// The submission content, or `null` when a stop has no instructions.
  List<RouteSubmissionStop>? _content() {
    final out = <RouteSubmissionStop>[];
    for (final s in stops) {
      final stop = RouteSubmissionStop(
        stopId: s.stop.id,
        packages: s.packages,
        instructions: _draft.textOf(s.stop.id),
      );
      if (!stop.isValid) return null;
      out.add(stop);
    }
    return out.isEmpty ? null : out;
  }

  void _update(RouteSubmission next) {
    if (_disposed) return;
    _submission = next;
    notifyListeners();
  }

  void _scheduleRetryTick() {
    _retryTimer?.cancel();
    if (retryInSeconds == null) return;
    _retryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_disposed) return timer.cancel();
      if (retryInSeconds == null) timer.cancel();
      notifyListeners();
    });
  }

  String _nameOf(String id) {
    for (final s in stops) {
      if (s.stop.id == id) return s.stop.name;
    }
    return id;
  }

  void _onSessionChanged() {
    if (_disposed) return;
    if (stops.isNotEmpty && _activeIndex > stops.length - 1) {
      _activeIndex = stops.length - 1;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _retryTimer?.cancel();
    _scrollRequests.close();
    _selection.removeListener(_onSessionChanged);
    _draft.removeListener(_onSessionChanged);
    super.dispose();
  }
}

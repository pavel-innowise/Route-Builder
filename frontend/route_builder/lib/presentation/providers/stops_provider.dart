import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/stop.dart';
import '../../domain/entities/stops_failure.dart';
import '../../domain/entities/stops_page.dart';
import '../../domain/repositories/stops_repository.dart';
import '../../domain/services/stop_sorting.dart';
import '../../domain/usecases/get_stops_page.dart';

/// Status of the first page for the active query (spec FR-043).
enum StopsStatus { loading, ready, empty, error }

/// Header figures for the Default state (research R4, clarifications Q1/Q2).
@immutable
final class BrowseTotals {
  const BrowseTotals({required this.packages, required this.stops});
  final int packages;
  final int stops;

  @override
  bool operator ==(Object other) =>
      other is BrowseTotals &&
      other.packages == packages &&
      other.stops == stops;

  @override
  int get hashCode => Object.hash(packages, stops);
}

/// List state for the Stops screen: page-by-page loading, de-duplication,
/// client-side sorting, debounced stale-safe search and letter groups
/// (data-model.md › StopsListState, research R2–R4, R8).
class StopsProvider extends ChangeNotifier {
  StopsProvider(
    this._getStopsPage, {
    this._clock = const SystemClock(),
    this._debounce = AppConstants.searchDebounce,
  });

  final GetStopsPage _getStopsPage;
  final Clock _clock;
  final Duration _debounce;

  String _rawQuery = '';
  String _activeQuery = '';
  StopsStatus _status = StopsStatus.loading;
  List<Stop> _stops = const <Stop>[];
  final Map<String, Stop> _byId = <String, Stop>{};
  bool _isLoadingFirstPage = false;
  bool _isLoadingMore = false;
  StopsFailure? _loadMoreFailure;
  bool _reachedEnd = false;
  StopsFailure? _failure;
  DateTime? _retryAvailableAt;
  int? _reportedTotal;
  BrowseTotals? _browseTotals;
  int _generation = 0;
  int _nextPage = 1;
  CancelSignal? _inFlight;
  Timer? _debounceTimer;
  Timer? _retryTimer;
  bool _disposed = false;

  Set<String> _activeLetters = const <String>{};
  Map<String, int> _firstIndexOfLetter = const <String, int>{};

  String get rawQuery => _rawQuery;
  String get activeQuery => _activeQuery;
  StopsStatus get status => _status;

  /// Unique by id, sorted by name (research R3).
  List<Stop> get stops => _stops;
  bool get isLoadingMore => _isLoadingMore;

  /// A first-page request is in flight (old results may still be shown).
  bool get isLoadingFirstPage => _isLoadingFirstPage;
  StopsFailure? get loadMoreFailure => _loadMoreFailure;
  bool get reachedEnd => _reachedEnd;
  StopsFailure? get failure => _failure;
  DateTime? get retryAvailableAt => _retryAvailableAt;
  int? get reportedTotal => _reportedTotal;

  /// Default header figures, kept from browse mode so a search does not
  /// change them. `null` until the first browse page has loaded.
  BrowseTotals? get browseTotals => _browseTotals;
  int get generation => _generation;

  /// Debounce pending, or the active search's first page still loading.
  bool get isSearchActive =>
      _rawQuery.trim() != _activeQuery ||
      (_isLoadingFirstPage && _activeQuery.isNotEmpty);

  bool get isSearching => _activeQuery.isNotEmpty;
  bool get isSearchEmpty =>
      _activeQuery.isNotEmpty && _status == StopsStatus.empty;

  /// Letters A–Z that have at least one loaded/displayed stop.
  Set<String> get activeLetters => _activeLetters;

  /// Index into [stops] of the first stop of each active letter.
  Map<String, int> get firstIndexOfLetter => _firstIndexOfLetter;

  /// Whole seconds left before Retry is allowed again, or `null`.
  int? get retryInSeconds {
    final at = _retryAvailableAt;
    if (at == null) return null;
    final left = at.difference(_clock.now());
    if (left <= Duration.zero) return null;
    return (left.inMilliseconds / 1000).ceil();
  }

  bool get canRetryNow {
    final at = _retryAvailableAt;
    return at == null || !_clock.now().isBefore(at);
  }

  /// Loads the first page for the active query (screen open, retry).
  Future<void> loadFirstPage() => _startQuery(_activeQuery);

  /// Called on every keystroke (spec FR-017–FR-019, research R8).
  void onQueryChanged(String raw) {
    _rawQuery = raw;
    _debounceTimer?.cancel();
    final trimmed = raw.trim();
    if (trimmed == _activeQuery) {
      _notify();
      return;
    }
    if (trimmed.isEmpty) {
      // Clearing skips the debounce and goes back to browsing (FR-022).
      _activeQuery = '';
      unawaited(_startQuery(''));
      return;
    }
    _notify();
    _debounceTimer = Timer(_debounce, () {
      _activeQuery = trimmed;
      unawaited(_startQuery(trimmed));
    });
  }

  void clearQuery() => onQueryChanged('');

  /// Retries whatever failed last: the first page, or the next page.
  Future<void> retry() async {
    if (!canRetryNow) return;
    if (_status == StopsStatus.error) {
      await _startQuery(_activeQuery);
    } else if (_loadMoreFailure != null) {
      _loadMoreFailure = null;
      await loadMore();
    }
  }

  /// Loads the next page if there is one (spec FR-023a).
  Future<void> loadMore() async {
    if (_status != StopsStatus.ready ||
        _reachedEnd ||
        _isLoadingMore ||
        _isLoadingFirstPage ||
        _loadMoreFailure != null) {
      return;
    }
    final gen = _generation;
    final query = _activeQuery;
    final page = _nextPage;
    final signal = CancelSignal();
    _inFlight = signal;
    _isLoadingMore = true;
    _notify();

    final result = await _getStopsPage(
      page: page,
      query: query,
      cancel: signal,
    );
    if (_disposed || gen != _generation) return;
    _isLoadingMore = false;
    _inFlight = null;
    switch (result) {
      case Ok<StopsPage, StopsFailure>(value: final value):
        final added = _merge(value.items);
        _nextPage = page + 1;
        // A page that adds nothing new is treated as the end, so a server
        // that keeps repeating items can never cause an endless loop.
        _reachedEnd = value.isLastPage || added == 0;
      case Err<StopsPage, StopsFailure>(error: final error):
        _loadMoreFailure = error;
        _applyRetryWindow(error);
    }
    _recompute();
    _notify();
  }

  Future<void> _startQuery(String query) async {
    _generation++;
    final gen = _generation;
    _inFlight?.cancel();
    final signal = CancelSignal();
    _inFlight = signal;
    _isLoadingMore = false;
    _loadMoreFailure = null;
    _isLoadingFirstPage = true;
    _failure = null;
    if (_stops.isEmpty || _status == StopsStatus.error) {
      _status = StopsStatus.loading;
    }
    _notify();

    final result = await _getStopsPage(page: 1, query: query, cancel: signal);
    if (_disposed || gen != _generation) return; // stale response (FR-019)
    _isLoadingFirstPage = false;
    _inFlight = null;
    switch (result) {
      case Ok<StopsPage, StopsFailure>(value: final value):
        _byId.clear();
        _stops = const <Stop>[];
        _merge(value.items);
        _nextPage = 2;
        _reachedEnd = value.isLastPage;
        if (query.isEmpty) _reportedTotal = value.reportedTotal;
        _status = _stops.isEmpty ? StopsStatus.empty : StopsStatus.ready;
        _retryAvailableAt = null;
      case Err<StopsPage, StopsFailure>(error: final error):
        _status = StopsStatus.error;
        _failure = error;
        _applyRetryWindow(error);
    }
    _recompute();
    _notify();
  }

  /// Adds unseen stops (first occurrence wins, D5) and re-sorts.
  int _merge(List<Stop> items) {
    var added = 0;
    for (final stop in items) {
      if (_byId.containsKey(stop.id)) continue;
      _byId[stop.id] = stop;
      added++;
    }
    if (added > 0 || _stops.isEmpty) {
      _stops = List<Stop>.unmodifiable(
        _byId.values.toList()..sort(compareByName),
      );
    }
    return added;
  }

  void _recompute() {
    final letters = <String>{};
    final first = <String, int>{};
    for (var i = 0; i < _stops.length; i++) {
      final key = groupKey(_stops[i]);
      if (key == otherGroupKey) continue;
      if (letters.add(key)) first[key] = i;
    }
    _activeLetters = Set<String>.unmodifiable(letters);
    _firstIndexOfLetter = Map<String, int>.unmodifiable(first);

    if (_activeQuery.isEmpty &&
        (_status == StopsStatus.ready || _status == StopsStatus.empty)) {
      final packages = _stops.fold<int>(
        0,
        (sum, s) => sum + (s.packagesMax ?? 0),
      );
      final loaded = _stops.length;
      final reported = _reportedTotal;
      // Exact count once the end is reached; the backend's (too high) total
      // is only a provisional figure before that (research R4, ADR 0001).
      final stopsCount = _reachedEnd || reported == null
          ? loaded
          : (reported > loaded ? reported : loaded);
      _browseTotals = BrowseTotals(packages: packages, stops: stopsCount);
    }
  }

  void _applyRetryWindow(StopsFailure failure) {
    _retryTimer?.cancel();
    if (failure is RateLimitedFailure && failure.retryAfter != null) {
      _retryAvailableAt = _clock.now().add(failure.retryAfter!);
      _retryTimer = Timer(failure.retryAfter!, _notify);
    } else {
      _retryAvailableAt = null;
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounceTimer?.cancel();
    _retryTimer?.cancel();
    _inFlight?.cancel();
    super.dispose();
  }
}

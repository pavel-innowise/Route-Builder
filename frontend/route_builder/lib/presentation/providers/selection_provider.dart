import 'package:flutter/foundation.dart';

import '../../domain/entities/instructions_args.dart';
import '../../domain/entities/selection.dart';
import '../../domain/entities/selection_mode.dart';
import '../../domain/entities/stop.dart';
import '../navigation/app_navigator.dart';

/// Presentation wrapper around the domain [Selection] (research R9, R10).
class SelectionProvider extends ChangeNotifier {
  SelectionProvider(this._navigator);

  final AppNavigator _navigator;
  Selection _selection = const Selection();

  Selection get selection => _selection;

  void toggle(Stop stop) => _set(_selection.toggle(stop));

  void remove(String id) => _set(_selection.remove(id));

  /// Removes a stop from the route (Instructions screen, FR-028).
  void removeStop(String id) => remove(id);

  /// Empties the selection and keeps the mode (after a successful Finish,
  /// FR-040a).
  void clear() => _set(_selection.isEmpty ? _selection : _selection.clear());

  /// Ignored while stops are selected (FR-010, FR-011).
  void setMode(SelectionMode mode) {
    try {
      _set(_selection.setMode(mode));
    } on ModeLocked {
      return;
    }
  }

  /// Commits a saved package count. Returns false when the value is invalid.
  bool savePackages(String id, int packages) {
    try {
      _set(_selection.updatePackages(id, packages));
      return true;
    } on InvalidPackageCount {
      return false;
    }
  }

  /// The single action behind Continue and the Instructions tab
  /// (FR-008, FR-037). Returns false when nothing is selected.
  bool continueToInstructions() {
    if (_selection.isEmpty) return false;
    final args = InstructionsArgs([
      for (final s in _selection.items)
        RouteStopDraft(
          stopId: s.stop.id,
          packages: s.packages,
          name: s.stop.name,
        ),
    ]);
    _navigator.goToInstructions(args);
    return true;
  }

  void _set(Selection next) {
    if (identical(next, _selection)) return;
    _selection = next;
    notifyListeners();
  }
}

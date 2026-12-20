import 'package:flutter/foundation.dart';

import '../../domain/entities/selection.dart';

/// Draft package count for one popover (data-model.md › PackageEditorController).
/// Nothing is committed until Save (FR-031, FR-033).
class PackageEditorController extends ChangeNotifier {
  PackageEditorController({required int initial, this.max})
    : assert(max == null || max >= Selection.initialPackages),
      _draft = _clamp(initial, max);

  static const int min = Selection.initialPackages;

  /// Upper bound; `null` when the stop's maximum is unknown.
  final int? max;
  int _draft;

  int get draft => _draft;
  bool get canDecrement => _draft > min;
  bool get canIncrement => max == null || _draft < max!;

  void increment() {
    if (!canIncrement) return;
    _draft++;
    notifyListeners();
  }

  void decrement() {
    if (!canDecrement) return;
    _draft--;
    notifyListeners();
  }

  static int _clamp(int value, int? max) {
    if (value < min) return min;
    if (max != null && value > max) return max;
    return value;
  }
}

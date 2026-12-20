import 'selected_stop.dart';
import 'selection_mode.dart';
import 'stop.dart';

/// Thrown when the mode is changed while stops are selected (FR-011).
final class ModeLocked implements Exception {
  const ModeLocked();
}

/// Thrown for a package count outside 1..max or for an unselected stop.
final class InvalidPackageCount implements Exception {
  const InvalidPackageCount(this.message);
  final String message;
  @override
  String toString() => 'InvalidPackageCount: $message';
}

/// Immutable selection (data-model.md › Selection, research R9).
final class Selection {
  const Selection({
    this.mode = SelectionMode.oneStop,
    this.items = const <SelectedStop>[],
  });

  final SelectionMode mode;

  /// In selection order, unique by stop id.
  final List<SelectedStop> items;

  static const int initialPackages = 1;

  bool get isEmpty => items.isEmpty;
  int get count => items.length;
  int get totalPackages => items.fold(0, (sum, s) => sum + s.packages);

  bool contains(String id) => items.any((s) => s.stop.id == id);

  int? packagesOf(String id) {
    for (final s in items) {
      if (s.stop.id == id) return s.packages;
    }
    return null;
  }

  SelectedStop? find(String id) {
    for (final s in items) {
      if (s.stop.id == id) return s;
    }
    return null;
  }

  /// Selects or deselects [stop]. A new stop always starts at 1 (FR-027).
  Selection toggle(Stop stop) {
    if (contains(stop.id)) return remove(stop.id);
    final added = SelectedStop(stop, initialPackages);
    return switch (mode) {
      SelectionMode.oneStop => Selection(
        mode: mode,
        items: <SelectedStop>[added],
      ),
      SelectionMode.multiStop => Selection(
        mode: mode,
        items: <SelectedStop>[...items, added],
      ),
    };
  }

  Selection remove(String id) {
    if (!contains(id)) return this;
    return Selection(
      mode: mode,
      items: items.where((s) => s.stop.id != id).toList(growable: false),
    );
  }

  /// Sets the saved package count of a selected stop.
  Selection updatePackages(String id, int packages) {
    final current = find(id);
    if (current == null) throw InvalidPackageCount('stop $id is not selected');
    if (packages < initialPackages) throw InvalidPackageCount('below 1');
    final max = current.stop.packagesMax;
    if (max != null && packages > max) {
      throw InvalidPackageCount('above max $max');
    }
    return Selection(
      mode: mode,
      items: [
        for (final s in items) s.stop.id == id ? s.withPackages(packages) : s,
      ],
    );
  }

  Selection setMode(SelectionMode value) {
    if (value == mode) return this;
    if (!isEmpty) throw const ModeLocked();
    return Selection(mode: value);
  }

  Selection clear() => Selection(mode: mode);
}

import 'stop.dart';

/// A stop in the selection with its saved package count
/// (data-model.md › SelectedStop).
final class SelectedStop {
  const SelectedStop(this.stop, this.packages) : assert(packages >= 1);

  /// Snapshot taken when selected, so it still works when not loaded.
  final Stop stop;

  /// 1 ≤ packages ≤ stop.packagesMax (upper bound only when known).
  final int packages;

  SelectedStop withPackages(int value) => SelectedStop(stop, value);

  @override
  bool operator ==(Object other) =>
      other is SelectedStop && other.stop == stop && other.packages == packages;

  @override
  int get hashCode => Object.hash(stop, packages);
}

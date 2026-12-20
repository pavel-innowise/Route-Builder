/// One stop handed to the Instructions step (data-model.md › RouteStopDraft).
final class RouteStopDraft {
  const RouteStopDraft({
    required this.stopId,
    required this.packages,
    required this.name,
  }) : assert(packages >= 1);

  final String stopId;
  final int packages;

  /// Display only.
  final String name;

  @override
  bool operator ==(Object other) =>
      other is RouteStopDraft &&
      other.stopId == stopId &&
      other.packages == packages &&
      other.name == name;

  @override
  int get hashCode => Object.hash(stopId, packages, name);
}

/// What Continue hands to Instructions (FR-037). Never empty.
final class InstructionsArgs {
  InstructionsArgs(List<RouteStopDraft> stops)
    : assert(stops.isNotEmpty),
      stops = List.unmodifiable(stops);

  final List<RouteStopDraft> stops;
}

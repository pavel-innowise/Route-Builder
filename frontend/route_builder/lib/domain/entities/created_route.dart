import 'route_submission.dart';

/// A route created by `POST /v1/routes` (data-model.md › CreatedRoute).
final class CreatedRoute {
  CreatedRoute({
    required this.id,
    this.status,
    List<RouteSubmissionStop> echoedStops = const <RouteSubmissionStop>[],
  }) : assert(id != ''),
       echoedStops = List.unmodifiable(echoedStops);

  /// Non-empty route id.
  final String id;

  /// Raw status ("draft" today).
  final String? status;

  /// What the service says it stored. Used only for the echo check.
  final List<RouteSubmissionStop> echoedStops;
}

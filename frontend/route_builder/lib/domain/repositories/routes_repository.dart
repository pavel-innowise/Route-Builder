import '../../core/utils/result.dart';
import '../entities/created_route.dart';
import '../entities/notify_outcome.dart';
import '../entities/route_submission.dart';
import '../entities/stops_failure.dart';

/// Route creation and driver notification (data-model.md › Repository
/// contracts).
abstract interface class RoutesRepository {
  /// Never retried automatically: the service is not idempotent (D18).
  Future<Result<CreatedRoute, StopsFailure>> createRoute(
    List<RouteSubmissionStop> stops,
  );

  Future<Result<NotifyOutcome, StopsFailure>> notifyDriver({
    required String routeId,
    required String stopId,
    required String idempotencyKey,
  });
}

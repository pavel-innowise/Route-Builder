import '../../core/utils/result.dart';
import '../entities/created_route.dart';
import '../entities/route_submission.dart';
import '../entities/stops_failure.dart';
import '../repositories/routes_repository.dart';

final class CreateRoute {
  const CreateRoute(this._repository);

  final RoutesRepository _repository;

  Future<Result<CreatedRoute, StopsFailure>> call(
    List<RouteSubmissionStop> stops,
  ) => _repository.createRoute(stops);
}

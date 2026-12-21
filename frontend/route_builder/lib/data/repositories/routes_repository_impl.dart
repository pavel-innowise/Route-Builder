import 'package:dio/dio.dart';

import '../../core/error/failure_mapper.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/created_route.dart';
import '../../domain/entities/notify_outcome.dart';
import '../../domain/entities/route_submission.dart';
import '../../domain/entities/stops_failure.dart';
import '../../domain/repositories/routes_repository.dart';
import '../datasources/routes_remote_data_source.dart';
import '../mappers/route_mapper.dart';

/// Implements route creation and notification over the real service
/// (research R9, contracts/instructions-api.md).
class RoutesRepositoryImpl implements RoutesRepository {
  RoutesRepositoryImpl(this._remote);

  final RoutesRemoteDataSource _remote;

  @override
  Future<Result<CreatedRoute, StopsFailure>> createRoute(
    List<RouteSubmissionStop> stops,
  ) async {
    try {
      final dto = await _remote.createRoute(RouteMapper.toRequest(stops));
      final route = RouteMapper.toCreatedRoute(dto);
      if (dto.stops == null) {
        AppLogger.warn('POST /v1/routes: no stops echoed; echo check skipped');
      } else {
        _checkEcho(stops, route.echoedStops);
      }
      return Ok(route);
    } on DioException catch (e) {
      return Err(FailureMapper.fromDioWithBody(e));
    } on FormatException catch (e) {
      return Err(FailureMapper.fromFormat(e));
    }
  }

  @override
  Future<Result<NotifyOutcome, StopsFailure>> notifyDriver({
    required String routeId,
    required String stopId,
    required String idempotencyKey,
  }) async {
    try {
      final dto = await _remote.notify(
        routeId: routeId,
        stopId: stopId,
        idempotencyKey: idempotencyKey,
      );
      return Ok(RouteMapper.toOutcome(dto, stopId));
    } on DioException catch (e) {
      return Err(FailureMapper.fromDioWithBody(e));
    } on FormatException catch (e) {
      return Err(FailureMapper.fromFormat(e));
    }
  }

  /// Logs a contract violation when the service stored something different
  /// (D16). Only the stop id and lengths are logged: instructions can contain
  /// personal data.
  static void _checkEcho(
    List<RouteSubmissionStop> sent,
    List<RouteSubmissionStop> echoed,
  ) {
    for (final s in sent) {
      final match = echoed.where((e) => e.stopId == s.stopId).firstOrNull;
      if (match == null) {
        AppLogger.warn('POST /v1/routes: stop ${s.stopId} missing in echo');
      } else if (match.instructions != s.instructions) {
        AppLogger.warn(
          'POST /v1/routes contract violation: stop ${s.stopId} instructions '
          'sent ${s.instructions.length}, stored ${match.instructions.length}',
        );
      }
    }
  }
}

import '../../core/utils/result.dart';
import '../entities/notify_outcome.dart';
import '../entities/route_submission.dart';
import '../entities/stops_failure.dart';
import '../repositories/routes_repository.dart';

final class NotifyDriver {
  const NotifyDriver(this._repository);

  final RoutesRepository _repository;

  Future<Result<NotifyOutcome, StopsFailure>> call({
    required String routeId,
    required String stopId,
    required String idempotencyKey,
  }) => _repository.notifyDriver(
    routeId: routeId,
    stopId: stopId,
    idempotencyKey: idempotencyKey,
  );

  /// Maps one call's result to what the state machine needs (research R9).
  static NotifyAttemptResult classify(
    Result<NotifyOutcome, StopsFailure> result,
  ) => switch (result) {
    Ok(value: NotifySent()) => const AttemptSent(),
    Ok(value: NotifyRejected(:final reason)) => AttemptRejected(reason),
    Ok(value: final NotifyUnknown unknown) => AttemptUnknown(unknown),
    Err(error: RateLimitedFailure(:final retryAfter)) => AttemptRateLimited(
      retryAfter,
    ),
    Err(error: NotFoundFailure()) => const AttemptRouteLost(),
    Err(error: final ValidationFailure f) => AttemptRefused(f),
    Err(error: final UnauthorizedFailure f) => AttemptRefused(f),
    Err(error: final ForbiddenFailure f) => AttemptRefused(f),
    Err(error: final failure) => AttemptUnknown(failure),
  };
}

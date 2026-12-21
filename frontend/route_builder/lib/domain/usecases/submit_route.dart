import '../../core/utils/clock.dart';
import '../../core/utils/idempotency_keys.dart';
import '../../core/utils/result.dart';
import '../entities/route_submission.dart';
import '../entities/stops_failure.dart';
import 'create_route.dart';
import 'notify_driver.dart';

typedef Delay = Future<void> Function(Duration duration);

/// Runs Finish: creates the route once, then notifies each stop one at a time
/// with the retry and key rules of research R9. Reports every state change
/// through [onUpdate] and returns the final state.
final class SubmitRoute {
  SubmitRoute({
    required CreateRoute createRoute,
    required NotifyDriver notifyDriver,
    required this._keys,
    required this._clock,
    Delay? delay,
  }) : _create = createRoute,
       _notify = notifyDriver,
       _delay = delay ?? Future<void>.delayed;

  final CreateRoute _create;
  final NotifyDriver _notify;
  final IdempotencyKeys _keys;
  final Clock _clock;
  final Delay _delay;

  /// Wait before the automatic retry of a `failed` notify.
  static const Duration rejectedRetryDelay = Duration(milliseconds: 500);

  /// Starts or continues from [current] with [content] (used only when a new
  /// route has to be created).
  Future<RouteSubmission> call(
    RouteSubmission current,
    List<RouteSubmissionStop> content,
    void Function(RouteSubmission) onUpdate,
  ) async {
    var state = current;
    if (!state.frozen) {
      state = state.startCreate(content);
      onUpdate(state);
      final created = await _create(content);
      switch (created) {
        case Ok(:final value):
          state = state.created(value.id);
        case Err(:final error):
          state = state.createFailed(
            error,
            retryAfter: error is RateLimitedFailure
                ? _clock.now().add(
                    error.retryAfter ?? const Duration(seconds: 1),
                  )
                : null,
          );
          onUpdate(state);
          return state;
      }
    } else {
      state = state.startRetry();
    }
    onUpdate(state);

    run:
    for (var next = state.nextPending; next != null; next = state.nextPending) {
      for (var attempt = 1; attempt <= 2; attempt++) {
        final (withKey, key) = state.beginAttempt(next.stopId, _keys.next());
        state = withKey;
        final result = await _notify(
          routeId: state.routeId!,
          stopId: next.stopId,
          idempotencyKey: key,
        );
        final (applied, then) = state.applyAttempt(
          next.stopId,
          NotifyDriver.classify(result),
          attempt: attempt,
          now: _clock.now(),
        );
        state = applied;
        onUpdate(state);
        if (then == AttemptNext.stopRun) break run;
        if (then == AttemptNext.done) break;
        if (then == AttemptNext.retryAfterDelay) {
          await _delay(rejectedRetryDelay);
        }
      }
    }
    state = state.finishRun();
    onUpdate(state);
    return state;
  }
}

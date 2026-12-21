import '../services/instructions_policy.dart';
import 'stops_failure.dart';

/// One stop sent to `POST /v1/routes` (data-model.md › RouteSubmissionStop).
final class RouteSubmissionStop {
  const RouteSubmissionStop({
    required this.stopId,
    required this.packages,
    required this.instructions,
  }) : assert(packages >= 1);

  final String stopId;

  /// Saved package count, ≥ 1.
  final int packages;

  /// Text as typed; has instructions and length ≤ maxLength when built for a
  /// submission (FR-021, research R2).
  final String instructions;

  bool get isValid =>
      packages >= 1 &&
      InstructionsPolicy.hasInstructions(instructions) &&
      InstructionsPolicy.length(instructions) <= InstructionsPolicy.maxLength;

  @override
  bool operator ==(Object other) =>
      other is RouteSubmissionStop &&
      other.stopId == stopId &&
      other.packages == packages &&
      other.instructions == instructions;

  @override
  int get hashCode => Object.hash(stopId, packages, instructions);
}

enum NotifyStatus { pending, sent, notSent }

/// How one notify attempt ended, as the state machine needs it (research R9).
sealed class NotifyAttemptResult {
  const NotifyAttemptResult();
}

/// `status: "sent"`.
final class AttemptSent extends NotifyAttemptResult {
  const AttemptSent();
}

/// `status: "failed"`: definitely not sent; the next attempt needs a new key.
final class AttemptRejected extends NotifyAttemptResult {
  const AttemptRejected(this.reason);
  final String? reason;
}

/// Timeout, connection error, 5xx or an unexpected payload: the next attempt
/// reuses the key so the server can replay a lost success.
final class AttemptUnknown extends NotifyAttemptResult {
  const AttemptUnknown(this.failure);
  final Object failure;
}

/// `429`: not processed. The run stops.
final class AttemptRateLimited extends NotifyAttemptResult {
  const AttemptRateLimited(this.retryAfter);
  final Duration? retryAfter;
}

/// `404 route_not_found`: the service no longer knows the route.
final class AttemptRouteLost extends NotifyAttemptResult {
  const AttemptRouteLost();
}

/// `400`/`401`/`403`/`422`: the request was refused; not retried.
final class AttemptRefused extends NotifyAttemptResult {
  const AttemptRefused(this.failure);
  final StopsFailure failure;
}

/// Notify state of one stop (data-model.md › StopNotifyState).
final class StopNotifyState {
  const StopNotifyState({
    required this.stop,
    this.status = NotifyStatus.pending,
    this.idempotencyKey,
    this.outcomeUnknown = false,
    this.lastFailure,
  });

  final RouteSubmissionStop stop;
  final NotifyStatus status;

  /// Key of the current attempt chain; `null` before the first attempt.
  final String? idempotencyKey;

  /// The last attempt's result is unknown, so the next attempt reuses the key.
  final bool outcomeUnknown;

  /// Last [NotifyAttemptResult] that was not a success, for messages.
  final NotifyAttemptResult? lastFailure;

  String get stopId => stop.stopId;

  StopNotifyState copyWith({
    NotifyStatus? status,
    String? idempotencyKey,
    bool? outcomeUnknown,
    NotifyAttemptResult? lastFailure,
  }) => StopNotifyState(
    stop: stop,
    status: status ?? this.status,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    outcomeUnknown: outcomeUnknown ?? this.outcomeUnknown,
    lastFailure: lastFailure ?? this.lastFailure,
  );
}

enum SubmissionPhase {
  idle,
  creating,
  createFailed,
  notifying,
  partiallyNotified,
  routeLost,
  completed,
}

/// What the runner does after an attempt.
enum AttemptNext { done, retryAfterDelay, retryNow, stopRun }

/// Immutable state machine for Finish (data-model.md › RouteSubmission,
/// research R9). Create once, then notify each stop; a sent stop is never
/// notified again.
final class RouteSubmission {
  RouteSubmission._({
    required this.phase,
    this.routeId,
    List<StopNotifyState> stops = const <StopNotifyState>[],
    this.retryAfter,
    this.failure,
  }) : stops = List.unmodifiable(stops);

  factory RouteSubmission.idle() =>
      RouteSubmission._(phase: SubmissionPhase.idle);

  final SubmissionPhase phase;

  /// Set after a successful create; cleared when the route is lost.
  final String? routeId;

  /// In feed order.
  final List<StopNotifyState> stops;

  /// From a `429`: Finish stays disabled until then.
  final DateTime? retryAfter;

  /// Last create or run-level failure, for the banner.
  final Object? failure;

  /// Content is locked once the route exists (research R9).
  bool get frozen => routeId != null;

  /// The create request may have reached the service even though it failed
  /// here (timeout, 5xx, unexpected body): a route may already exist, and
  /// `POST /v1/routes` has no idempotency (D18). A connection that never
  /// opened, a 4xx or a 429 is a definite "not created" (T084, FR-040b).
  bool get createOutcomeUnknown =>
      phase == SubmissionPhase.createFailed &&
      switch (failure) {
        TimeoutFailure() ||
        ServerFailure() ||
        UnexpectedResponseFailure() => true,
        _ => false,
      };

  bool get inFlight =>
      phase == SubmissionPhase.creating || phase == SubmissionPhase.notifying;

  List<String> get notSentIds => <String>[
    for (final s in stops)
      if (s.status == NotifyStatus.notSent) s.stopId,
  ];

  RouteSubmission _copy({
    SubmissionPhase? phase,
    String? routeId,
    bool clearRouteId = false,
    List<StopNotifyState>? stops,
    DateTime? retryAfter,
    bool clearRetryAfter = false,
    Object? failure,
    bool clearFailure = false,
  }) => RouteSubmission._(
    phase: phase ?? this.phase,
    routeId: clearRouteId ? null : (routeId ?? this.routeId),
    stops: stops ?? this.stops,
    retryAfter: clearRetryAfter ? null : (retryAfter ?? this.retryAfter),
    failure: clearFailure ? null : (failure ?? this.failure),
  );

  /// Starts a new route with [content] (from idle, createFailed or
  /// routeLost).
  RouteSubmission startCreate(List<RouteSubmissionStop> content) {
    assert(!frozen, 'a created route is never created again');
    return RouteSubmission._(
      phase: SubmissionPhase.creating,
      stops: [for (final s in content) StopNotifyState(stop: s)],
    );
  }

  RouteSubmission created(String id) =>
      _copy(phase: SubmissionPhase.notifying, routeId: id, clearFailure: true);

  RouteSubmission createFailed(StopsFailure failure, {DateTime? retryAfter}) =>
      RouteSubmission._(
        phase: SubmissionPhase.createFailed,
        stops: stops,
        failure: failure,
        retryAfter: retryAfter,
      );

  /// Retries only the stops that were not sent, against the same route.
  RouteSubmission startRetry() {
    assert(frozen && phase == SubmissionPhase.partiallyNotified);
    return _copy(
      phase: SubmissionPhase.notifying,
      stops: [
        for (final s in stops)
          s.status == NotifyStatus.notSent
              ? s.copyWith(status: NotifyStatus.pending)
              : s,
      ],
      clearRetryAfter: true,
      clearFailure: true,
    );
  }

  /// The next stop to notify, in feed order.
  StopNotifyState? get nextPending {
    for (final s in stops) {
      if (s.status == NotifyStatus.pending) return s;
    }
    return null;
  }

  /// Picks the key for the next attempt on [stopId]: the same key after an
  /// unknown outcome, otherwise [freshKey] (D21).
  (RouteSubmission, String) beginAttempt(String stopId, String freshKey) {
    final current = _find(stopId);
    final key = current.outcomeUnknown && current.idempotencyKey != null
        ? current.idempotencyKey!
        : freshKey;
    return (_replace(current.copyWith(idempotencyKey: key)), key);
  }

  /// Applies the result of attempt number [attempt] (1 or 2) on [stopId].
  (RouteSubmission, AttemptNext) applyAttempt(
    String stopId,
    NotifyAttemptResult result, {
    required int attempt,
    required DateTime now,
  }) {
    final current = _find(stopId);
    final last = attempt >= 2;
    switch (result) {
      case AttemptSent():
        return (
          _replace(
            current.copyWith(status: NotifyStatus.sent, outcomeUnknown: false),
          ),
          AttemptNext.done,
        );
      case AttemptRejected():
        return (
          _replace(
            current.copyWith(
              status: last ? NotifyStatus.notSent : NotifyStatus.pending,
              outcomeUnknown: false,
              lastFailure: result,
            ),
          ),
          last ? AttemptNext.done : AttemptNext.retryAfterDelay,
        );
      case AttemptUnknown():
        return (
          _replace(
            current.copyWith(
              status: last ? NotifyStatus.notSent : NotifyStatus.pending,
              outcomeUnknown: true,
              lastFailure: result,
            ),
          ),
          last ? AttemptNext.done : AttemptNext.retryNow,
        );
      case AttemptRefused():
        return (
          _replace(
            current.copyWith(
              status: NotifyStatus.notSent,
              outcomeUnknown: false,
              lastFailure: result,
            ),
          ),
          AttemptNext.done,
        );
      case AttemptRateLimited(:final retryAfter):
        // Not processed: this and every remaining stop wait for a retry.
        final stopped = [
          for (final s in stops)
            s.status == NotifyStatus.pending
                ? s.copyWith(
                    status: NotifyStatus.notSent,
                    lastFailure: s.stopId == stopId ? result : null,
                  )
                : s,
        ];
        return (
          _copy(
            stops: stopped,
            retryAfter: now.add(retryAfter ?? const Duration(seconds: 1)),
            failure: result,
          ),
          AttemptNext.stopRun,
        );
      case AttemptRouteLost():
        // The next Finish creates the route again with fresh key chains.
        return (
          RouteSubmission._(
            phase: SubmissionPhase.routeLost,
            stops: [for (final s in stops) StopNotifyState(stop: s.stop)],
            failure: result,
          ),
          AttemptNext.stopRun,
        );
    }
  }

  /// Ends a notify run: completed when every stop was sent.
  RouteSubmission finishRun() {
    if (phase == SubmissionPhase.routeLost) return this;
    final allSent = stops.every((s) => s.status == NotifyStatus.sent);
    return _copy(
      phase: allSent
          ? SubmissionPhase.completed
          : SubmissionPhase.partiallyNotified,
    );
  }

  StopNotifyState _find(String stopId) =>
      stops.firstWhere((s) => s.stopId == stopId);

  RouteSubmission _replace(StopNotifyState next) =>
      _copy(stops: [for (final s in stops) s.stopId == next.stopId ? next : s]);
}

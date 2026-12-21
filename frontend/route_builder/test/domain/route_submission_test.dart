import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/core/utils/result.dart';
import 'package:route_builder/domain/entities/notify_outcome.dart';
import 'package:route_builder/domain/entities/route_submission.dart';
import 'package:route_builder/domain/entities/stops_failure.dart';
import 'package:route_builder/domain/usecases/create_route.dart';
import 'package:route_builder/domain/usecases/notify_driver.dart';
import 'package:route_builder/domain/usecases/submit_route.dart';

import '../support/fakes.dart';

void main() {
  late ScriptedRoutesRepository repo;
  late SequentialKeys keys;
  late FakeClock clock;
  late List<Duration> delays;
  late SubmitRoute submit;
  late List<RouteSubmission> updates;

  const a = RouteSubmissionStop(stopId: 'a', packages: 2, instructions: 'A');
  const b = RouteSubmissionStop(stopId: 'b', packages: 1, instructions: 'B');
  const c = RouteSubmissionStop(stopId: 'c', packages: 3, instructions: 'C');
  const content = [a, b, c];

  setUp(() {
    repo = ScriptedRoutesRepository();
    keys = SequentialKeys();
    clock = FakeClock(DateTime(2026, 12, 21, 12));
    delays = <Duration>[];
    updates = <RouteSubmission>[];
    submit = SubmitRoute(
      createRoute: CreateRoute(repo),
      notifyDriver: NotifyDriver(repo),
      keys: keys,
      clock: clock,
      delay: (d) async => delays.add(d),
    );
  });

  Future<RouteSubmission> run([RouteSubmission? from]) =>
      submit(from ?? RouteSubmission.idle(), content, updates.add);

  List<(String, String)> calls() => [
    for (final n in repo.notifies) (n.stopId, n.key),
  ];

  test('creates once, notifies each stop in order, completes', () async {
    final result = await run();
    expect(repo.creates.single, content);
    expect(calls(), [('a', 'k1'), ('b', 'k2'), ('c', 'k3')]);
    expect(repo.notifies.map((n) => n.routeId).toSet(), {'rt_2000'});
    expect(result.phase, SubmissionPhase.completed);
    expect(result.frozen, isTrue);
    expect(updates.first.phase, SubmissionPhase.creating);
    expect(updates.any((u) => u.phase == SubmissionPhase.notifying), isTrue);
  });

  test(
    '"failed" is retried once after 500 ms with a NEW key (D20, D21)',
    () async {
      repo.notifyScript['b'] = [const Ok(NotifyRejected('carrier_rejected'))];
      final result = await run();
      expect(calls(), [('a', 'k1'), ('b', 'k2'), ('b', 'k3'), ('c', 'k4')]);
      expect(delays, [SubmitRoute.rejectedRetryDelay]);
      expect(result.phase, SubmissionPhase.completed);
    },
  );

  test('"failed" twice leaves the stop not sent', () async {
    repo.notifyScript['b'] = [
      const Ok(NotifyRejected('x')),
      const Ok(NotifyRejected('x')),
    ];
    final result = await run();
    expect(result.phase, SubmissionPhase.partiallyNotified);
    expect(result.notSentIds, ['b']);
    expect(calls().last, ('c', 'k4'), reason: 'the run continues');
  });

  test('an unknown result is retried once with the SAME key', () async {
    repo.notifyScript['a'] = [const Err(TimeoutFailure())];
    await run();
    expect(calls().take(2), [('a', 'k1'), ('a', 'k1')]);
    expect(delays, isEmpty);
  });

  test('an unexpected payload counts as unknown', () async {
    repo.notifyScript['a'] = [
      const Ok(NotifyUnknown('status queued')),
      const Ok(NotifyUnknown('status queued')),
    ];
    final result = await run();
    expect(calls().take(2), [('a', 'k1'), ('a', 'k1')]);
    expect(result.notSentIds, ['a']);
    final state = result.stops.first;
    expect(state.outcomeUnknown, isTrue);
    expect(state.idempotencyKey, 'k1');
  });

  test(
    'a later Finish retries only stops not sent, reusing an unknown key',
    () async {
      repo.notifyScript['a'] = [
        const Err(ServerFailure(500)),
        const Err(ServerFailure(500)),
      ];
      repo.notifyScript['c'] = [
        const Ok(NotifyRejected('x')),
        const Ok(NotifyRejected('x')),
      ];
      final first = await run();
      expect(first.notSentIds, ['a', 'c']);
      final usedKeys = calls().map((c) => c.$2).toSet();
      repo.notifies.clear();

      final second = await run(first);
      expect(repo.creates, hasLength(1), reason: 'never a second route');
      // a: unknown → same key k1; c: definite failure → fresh key.
      expect(calls().map((c) => c.$1), ['a', 'c']);
      expect(calls().first.$2, 'k1');
      expect(usedKeys, isNot(contains(calls().last.$2)));
      expect(calls().any((c) => c.$1 == 'b'), isFalse, reason: 'b was sent');
      expect(second.phase, SubmissionPhase.completed);
    },
  );

  test('429 stops the run; remaining stops wait for Retry-After', () async {
    repo.notifyScript['b'] = [
      const Err(RateLimitedFailure(Duration(seconds: 49))),
    ];
    final result = await run();
    expect(calls(), [('a', 'k1'), ('b', 'k2')]);
    expect(result.phase, SubmissionPhase.partiallyNotified);
    expect(result.notSentIds, ['b', 'c']);
    expect(result.retryAfter, clock.now().add(const Duration(seconds: 49)));
  });

  test(
    '404 route_not_found drops the route; the next Finish creates again',
    () async {
      repo.notifyScript['b'] = [const Err(NotFoundFailure())];
      final lost = await run();
      expect(lost.phase, SubmissionPhase.routeLost);
      expect(lost.routeId, isNull);
      expect(lost.frozen, isFalse);
      expect(calls(), [('a', 'k1'), ('b', 'k2')]);

      final again = await run(lost);
      expect(repo.creates, hasLength(2));
      expect(again.routeId, 'rt_2001');
      expect(again.phase, SubmissionPhase.completed);
    },
  );

  test('422 is not retried', () async {
    repo.notifyScript['a'] = [const Err(ValidationFailure())];
    final result = await run();
    expect(calls().where((c) => c.$1 == 'a'), hasLength(1));
    expect(result.notSentIds, ['a']);
  });

  test(
    'a create failure keeps the content editable and notifies nobody',
    () async {
      repo.createResults.add(const Err(ServerFailure(500)));
      final result = await run();
      expect(result.phase, SubmissionPhase.createFailed);
      expect(result.frozen, isFalse);
      expect(result.retryAfter, isNull);
      expect(repo.notifies, isEmpty);
    },
  );

  group('create outcome (T084, FR-040b)', () {
    for (final (name, failure) in <(String, StopsFailure)>[
      ('timeout', const TimeoutFailure()),
      ('5xx', const ServerFailure(503)),
      ('unexpected body', const UnexpectedResponseFailure('no id')),
    ]) {
      test('$name on create is an unknown outcome', () async {
        repo.createResults.add(Err(failure));
        final result = await run();
        expect(result.phase, SubmissionPhase.createFailed);
        expect(result.createOutcomeUnknown, isTrue);
        expect(result.frozen, isFalse);
      });
    }

    for (final (name, failure) in <(String, StopsFailure)>[
      ('no connection', const NetworkFailure()),
      ('422', const ValidationFailure()),
      ('429', const RateLimitedFailure(Duration(seconds: 5))),
    ]) {
      test('$name on create is a definite failure', () async {
        repo.createResults.add(Err(failure));
        final result = await run();
        expect(result.createOutcomeUnknown, isFalse);
      });
    }
  });

  test('429 on create sets the retry time', () async {
    repo.createResults.add(
      const Err(RateLimitedFailure(Duration(seconds: 10))),
    );
    final result = await run();
    expect(result.retryAfter, clock.now().add(const Duration(seconds: 10)));
  });

  group('state machine', () {
    test('beginAttempt: new key first and after a definite failure', () {
      var s = RouteSubmission.idle().startCreate(content).created('rt');
      final (s1, k1) = s.beginAttempt('a', 'fresh1');
      expect(k1, 'fresh1');
      final (s2, _) = s1.applyAttempt(
        'a',
        const AttemptRejected('x'),
        attempt: 1,
        now: DateTime(2026),
      );
      final (_, k2) = s2.beginAttempt('a', 'fresh2');
      expect(k2, 'fresh2');
      s = s2;
    });

    test('beginAttempt: same key after an unknown outcome', () {
      final s = RouteSubmission.idle().startCreate(content).created('rt');
      final (s1, k1) = s.beginAttempt('a', 'fresh1');
      final (s2, next) = s1.applyAttempt(
        'a',
        const AttemptUnknown('timeout'),
        attempt: 1,
        now: DateTime(2026),
      );
      expect(next, AttemptNext.retryNow);
      final (_, k2) = s2.beginAttempt('a', 'fresh2');
      expect(k2, k1);
    });

    test('content is frozen only once the route exists', () {
      final creating = RouteSubmission.idle().startCreate(content);
      expect(creating.frozen, isFalse);
      expect(creating.inFlight, isTrue);
      expect(creating.created('rt').frozen, isTrue);
    });
  });
}

import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/core/constants/app_strings.dart';
import 'package:route_builder/core/utils/result.dart';
import 'package:route_builder/domain/entities/notify_outcome.dart';
import 'package:route_builder/domain/entities/route_submission.dart';
import 'package:route_builder/domain/entities/stops_failure.dart';
import 'package:route_builder/presentation/providers/instructions_provider.dart';

import '../../support/fakes.dart';
import '../../support/instructions_harness.dart';

void main() {
  final a = stagingStops[0];
  final b = stagingStops[1];
  final c = stagingStops[2];

  late ScriptedRoutesRepository repo;
  late FakeClock clock;
  late InstructionsSession session;
  late InstructionsProvider provider;

  setUp(() {
    repo = ScriptedRoutesRepository();
    clock = FakeClock(DateTime(2026, 12, 21, 12));
    session = InstructionsSession([a, b, c], packages: {a.id: 2});
    provider = withSubmit(repo, clock: clock)(session);
  });

  tearDown(() => provider.dispose());

  void fillAll() {
    for (final s in [a, b, c]) {
      provider.setText(s.id, 'Leave at ${s.name}');
    }
  }

  test('cards follow selection order; setActive clamps', () {
    expect(provider.stops.map((s) => s.stop.id), [a.id, b.id, c.id]);
    provider.setActive(10);
    expect(provider.activeIndex, 2);
    provider.setActive(-1);
    expect(provider.activeIndex, 0);
  });

  test('setText keeps text in the shared draft', () {
    provider.setText(a.id, 'Ring twice');
    expect(session.draft.textOf(a.id), 'Ring twice');
    expect(provider.textOf(a.id), 'Ring twice');
  });

  test('Finish does nothing while any stop has no instructions', () async {
    provider.setText(a.id, 'x');
    await provider.finish();
    expect(repo.creates, isEmpty);
  });

  test(
    'Finish sends stops in order with packages and text, then leaves',
    () async {
      fillAll();
      await provider.finish();
      final sent = repo.creates.single;
      expect(sent.map((s) => s.stopId), [a.id, b.id, c.id]);
      expect(sent.first.packages, 2);
      expect(sent.first.instructions, 'Leave at ${a.name}');
      expect(repo.notifies.map((n) => n.stopId), [a.id, b.id, c.id]);

      expect(provider.isLeaving, isTrue);
      expect(session.navigator.backToStopsCalls, 1);
      expect(session.navigator.messages, [AppStrings.routeSent]);
      expect(session.selection.selection.items, isEmpty);
      expect(session.draft.textOf(a.id), isEmpty);
    },
  );

  test(
    'busy and read-only while running; a second Finish is ignored',
    () async {
      fillAll();
      repo.holdCreate = Completer<void>();
      final run = provider.finish();
      expect(provider.busy, isTrue);
      expect(provider.readOnly, isTrue);
      expect(provider.canPop, isFalse);
      await provider.finish();
      provider.setText(a.id, 'changed');
      expect(session.draft.textOf(a.id), 'Leave at ${a.name}');
      repo.holdCreate!.complete();
      await run;
      expect(repo.creates, hasLength(1));
    },
  );

  test('create failure: banner, editable, Back allowed', () async {
    fillAll();
    repo.createResults.add(const Err(ValidationFailure()));
    await provider.finish();
    expect(provider.banner, InstructionsBanner.createFailed);
    expect(provider.bannerMessage, AppStrings.createRouteFailed);
    expect(provider.readOnly, isFalse);
    expect(provider.canPop, isTrue);
    expect(provider.isLeaving, isFalse);
  });

  test(
    'create timeout: unknown-outcome banner, still editable (T084)',
    () async {
      fillAll();
      repo.createResults.add(const Err(TimeoutFailure()));
      await provider.finish();
      expect(provider.banner, InstructionsBanner.createUnknown);
      expect(provider.bannerMessage, AppStrings.createRouteUnknown);
      expect(provider.readOnly, isFalse);
      expect(provider.canPop, isTrue);
    },
  );

  test('no connection on create keeps the definite banner (T084)', () async {
    fillAll();
    repo.createResults.add(const Err(NetworkFailure()));
    await provider.finish();
    expect(provider.banner, InstructionsBanner.createFailed);
  });

  test('partial notify: names in the banner, frozen, Back blocked', () async {
    fillAll();
    repo.notifyScript[b.id] = [
      const Ok(NotifyRejected('x')),
      const Ok(NotifyRejected('x')),
    ];
    await provider.finish();
    expect(provider.banner, InstructionsBanner.notNotified);
    expect(provider.bannerMessage, contains(b.name));
    expect(provider.notSentIds, {b.id});
    expect(provider.readOnly, isTrue);
    expect(provider.canPop, isFalse);

    // Retry notifies only b and completes.
    repo.notifies.clear();
    await provider.finish();
    expect(repo.notifies.map((n) => n.stopId), [b.id]);
    expect(repo.creates, hasLength(1));
    expect(provider.isLeaving, isTrue);
  });

  test('route lost: unfrozen, banner, next Finish creates again', () async {
    fillAll();
    repo.notifyScript[a.id] = [const Err(NotFoundFailure())];
    await provider.finish();
    expect(provider.banner, InstructionsBanner.routeLost);
    expect(provider.readOnly, isFalse);
    expect(provider.canPop, isTrue);
    await provider.finish();
    expect(repo.creates, hasLength(2));
  });

  test('429 counts down and blocks Finish until the wait ends', () {
    fakeAsync((async) {
      fillAll();
      repo.createResults.add(
        const Err(RateLimitedFailure(Duration(seconds: 3))),
      );
      provider.finish();
      async.flushMicrotasks();
      expect(provider.retryInSeconds, 3);

      provider.finish();
      async.flushMicrotasks();
      expect(repo.creates, hasLength(1), reason: 'blocked during the wait');

      var ticks = 0;
      provider.addListener(() => ticks++);
      clock.current = clock.current.add(const Duration(seconds: 1));
      async.elapse(const Duration(seconds: 1));
      expect(provider.retryInSeconds, 2);
      expect(ticks, greaterThan(0));

      clock.current = clock.current.add(const Duration(seconds: 2));
      async.elapse(const Duration(seconds: 2));
      expect(provider.retryInSeconds, isNull);
      provider.finish();
      async.flushMicrotasks();
      expect(repo.creates, hasLength(2));
    });
  });

  test('removing stops from the selection keeps activeIndex in range', () {
    provider.setActive(2);
    session.selection.removeStop(c.id);
    expect(provider.activeIndex, 1);
  });

  test('a Finish completing after dispose does nothing', () async {
    fillAll();
    repo.holdCreate = Completer<void>();
    final run = provider.finish();
    final p = provider;
    provider = withSubmit(repo, clock: clock)(session);
    p.dispose();
    repo.holdCreate!.complete();
    await run;
    expect(session.navigator.backToStopsCalls, 0);
  });

  test('phase is completed only after every stop is sent', () async {
    fillAll();
    await provider.finish();
    expect(provider.submission.phase, SubmissionPhase.completed);
  });
}

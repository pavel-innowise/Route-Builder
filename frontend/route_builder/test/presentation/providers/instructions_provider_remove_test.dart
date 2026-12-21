import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/core/utils/result.dart';
import 'package:route_builder/domain/entities/notify_outcome.dart';
import 'package:route_builder/presentation/providers/instructions_provider.dart';

import '../../support/fakes.dart';
import '../../support/instructions_harness.dart';

void main() {
  final a = stagingStops[0];
  final b = stagingStops[1];
  final c = stagingStops[2];

  late ScriptedRoutesRepository repo;
  late InstructionsSession session;
  late InstructionsProvider provider;

  setUp(() {
    repo = ScriptedRoutesRepository();
    session = InstructionsSession([a, b, c]);
    provider = withSubmit(repo)(session);
    for (final s in [a, b, c]) {
      provider.setText(s.id, 'Text ${s.id}');
    }
  });

  tearDown(() => provider.dispose());

  List<String> ids() => provider.stops.map((s) => s.stop.id).toList();

  test('removes from the selection and the draft', () {
    provider.removeStop(b.id);
    expect(ids(), [a.id, c.id]);
    expect(session.selection.selection.items.map((s) => s.stop.id), ids());
    expect(session.draft.textOf(b.id), isEmpty);
    expect(session.draft.textOf(a.id), 'Text ${a.id}');
  });

  test('the next card becomes active; the previous one for the last card', () {
    provider.setActive(1);
    provider.removeStop(b.id);
    expect(provider.activeIndex, 1);
    expect(provider.stops[provider.activeIndex].stop.id, c.id);

    provider.removeStop(c.id);
    expect(provider.activeIndex, 0);
    expect(provider.stops.single.stop.id, a.id);
  });

  test('removing a card above the active one keeps the same card active', () {
    provider.setActive(2);
    provider.removeStop(a.id);
    expect(provider.stops[provider.activeIndex].stop.id, c.id);
  });

  test('removing the last stop returns to Stops (FR-029)', () {
    provider
      ..removeStop(a.id)
      ..removeStop(b.id);
    expect(session.navigator.backToStopsCalls, 0);
    provider.removeStop(c.id);
    expect(provider.isLeaving, isTrue);
    expect(session.navigator.backToStopsCalls, 1);
    expect(provider.stops, isEmpty);
  });

  test('ignored while busy', () async {
    repo.holdCreate = Completer<void>();
    final run = provider.finish();
    provider.removeStop(a.id);
    expect(ids(), hasLength(3));
    repo.holdCreate!.complete();
    await run;
  });

  test('ignored once the route exists (frozen)', () async {
    repo.notifyScript[a.id] = [
      const Ok(NotifyRejected('x')),
      const Ok(NotifyRejected('x')),
    ];
    await provider.finish();
    expect(provider.submission.frozen, isTrue);
    provider.removeStop(b.id);
    expect(ids(), hasLength(3));
  });

  test('an unknown id is ignored', () {
    provider.removeStop('nope');
    expect(ids(), hasLength(3));
  });
}

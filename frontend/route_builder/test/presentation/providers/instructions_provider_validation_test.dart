import 'package:flutter_test/flutter_test.dart';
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
  late List<int> scrolls;

  setUp(() {
    repo = ScriptedRoutesRepository();
    session = InstructionsSession([a, b, c]);
    provider = withSubmit(repo)(session);
    scrolls = <int>[];
    provider.scrollRequests.listen(scrolls.add);
  });

  tearDown(() => provider.dispose());

  test('no warnings before the first Finish attempt (FR-036)', () {
    expect(provider.finishAttempted, isFalse);
    expect(provider.missingIds, isEmpty);
  });

  test(
    'Finish with missing stops: warnings, one scroll, no requests (SC-002)',
    () async {
      provider.setText(a.id, 'Front door');
      await provider.finish();
      await Future<void>.delayed(Duration.zero);
      expect(provider.finishAttempted, isTrue);
      expect(provider.missingIds, {b.id, c.id});
      expect(scrolls, [1]);
      expect(repo.creates, isEmpty);
      expect(repo.notifies, isEmpty);
    },
  );

  test('whitespace-only counts as missing', () async {
    provider
      ..setText(a.id, '   \n ')
      ..setText(b.id, 'x')
      ..setText(c.id, 'y');
    await provider.finish();
    await Future<void>.delayed(Duration.zero);
    expect(provider.missingIds, {a.id});
    expect(scrolls, [0]);
  });

  test('typing removes the warning; the flag stays on', () async {
    await provider.finish();
    provider.setText(b.id, 'Gate');
    expect(provider.missingIds, {a.id, c.id});
    provider
      ..setText(a.id, 'x')
      ..setText(c.id, 'y');
    expect(provider.missingIds, isEmpty);
    expect(provider.finishAttempted, isTrue);
    provider.setText(c.id, '');
    expect(provider.missingIds, {c.id}, reason: 'cleared after an attempt');
  });

  test('once valid, Finish runs the submission', () async {
    await provider.finish();
    for (final s in [a, b, c]) {
      provider.setText(s.id, 'ok');
    }
    await provider.finish();
    expect(repo.creates, hasLength(1));
  });
}

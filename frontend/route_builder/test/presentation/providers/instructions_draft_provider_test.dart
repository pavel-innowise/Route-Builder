import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/instructions_harness.dart';

void main() {
  final a = stop('a', 'Alpha');
  final b = stop('b', 'Beta');

  test('setText, clear and reset', () {
    final s = InstructionsSession([a, b]);
    var notified = 0;
    s.draft.addListener(() => notified++);
    s.draft.setText('a', 'Ring twice');
    expect(s.draft.textOf('a'), 'Ring twice');
    s.draft.clear('a');
    expect(s.draft.textOf('a'), '');
    s.draft.setText('b', 'x');
    s.draft.reset();
    expect(s.draft.draft.byStop, isEmpty);
    expect(notified, 4);
  });

  test(
    'deselecting a stop drops its text; selecting it again starts empty',
    () {
      final s = InstructionsSession([a, b]);
      s.draft.setText('a', 'Leave at the door');
      s.draft.setText('b', 'Gate code');
      s.selection.toggle(a); // deselect
      expect(s.draft.textOf('a'), '');
      expect(s.draft.textOf('b'), 'Gate code');
      s.selection.toggle(a); // select again
      expect(s.draft.textOf('a'), '');
    },
  );

  test('text survives while the stop stays selected', () {
    final s = InstructionsSession([a, b]);
    s.draft.setText('a', 'Back door');
    s.selection.savePackages('a', 3);
    expect(s.draft.textOf('a'), 'Back door');
  });

  test('stops listening when disposed', () {
    final s = InstructionsSession([a]);
    s.draft.setText('a', 'x');
    s.draft.dispose();
    s.selection.toggle(a);
    expect(s.selection.selection.isEmpty, isTrue);
  });
}

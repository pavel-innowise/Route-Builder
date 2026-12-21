import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/domain/entities/instructions_draft.dart';
import 'package:route_builder/domain/services/instructions_policy.dart';

void main() {
  test('byStop is unmodifiable', () {
    final d = InstructionsDraft().set('a', 'x');
    expect(() => d.byStop['b'] = 'y', throwsUnsupportedError);
  });

  test('textOf is empty for an unknown stop', () {
    expect(InstructionsDraft().textOf('a'), '');
  });

  test('set stores fitted text and keeps the invariant', () {
    final d = InstructionsDraft().set('a', 'z' * 260);
    expect(d.textOf('a').length, InstructionsPolicy.maxLength);
    for (final v in d.byStop.values) {
      expect(v.length, inInclusiveRange(1, InstructionsPolicy.maxLength));
    }
  });

  test('set with an empty text removes the key', () {
    final d = InstructionsDraft().set('a', 'x').set('a', '');
    expect(d.byStop.containsKey('a'), isFalse);
  });

  test('set keeps whitespace-only text as typed', () {
    final d = InstructionsDraft().set('a', '  ');
    expect(d.textOf('a'), '  ');
  });

  test('clear removes the text', () {
    final d = InstructionsDraft().set('a', 'x').set('b', 'y').clear('a');
    expect(d.byStop, {'b': 'y'});
    expect(identical(d.clear('zzz'), d), isTrue);
  });

  test('retainOnly drops stops that are no longer selected', () {
    final d = InstructionsDraft()
        .set('a', '1')
        .set('b', '2')
        .set('c', '3')
        .retainOnly(['a', 'c']);
    expect(d.byStop, {'a': '1', 'c': '3'});
    expect(identical(d.retainOnly(['a', 'c', 'd']), d), isTrue);
  });

  test('missing lists ids without instructions in feed order', () {
    final d = InstructionsDraft().set('b', 'ok').set('c', '   ');
    expect(d.missing(['c', 'a', 'b', 'd']), ['c', 'a', 'd']);
  });
}

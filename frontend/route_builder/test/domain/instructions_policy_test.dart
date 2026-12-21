import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/domain/services/instructions_policy.dart';

void main() {
  const max = InstructionsPolicy.maxLength;

  test('the limit is 200 (ADR 0002)', () {
    expect(max, 200);
  });

  group('fit', () {
    test('keeps texts up to the limit unchanged', () {
      expect(InstructionsPolicy.fit('a' * 199), 'a' * 199);
      expect(InstructionsPolicy.fit('a' * 200), 'a' * 200);
    });

    test('cuts longer texts to the limit', () {
      expect(InstructionsPolicy.fit('a' * 201), 'a' * 200);
      expect(InstructionsPolicy.fit('b' * 250).length, 200);
    });

    test('an emoji counts as 2 and is never split', () {
      expect(InstructionsPolicy.length('👍'), 2);
      final text = '${'a' * 199}👍';
      expect(InstructionsPolicy.fit(text), 'a' * 199);
      expect(InstructionsPolicy.fit('${'a' * 198}👍x'), '${'a' * 198}👍');
    });

    test('keeps combining sequences whole', () {
      const flag = '🇬🇧'; // 4 code units, one grapheme
      final text = '${'a' * 197}$flag';
      expect(InstructionsPolicy.fit(text), 'a' * 197);
      const accent = 'e\u0301'; // e + combining acute
      expect(InstructionsPolicy.fit('${'a' * 199}$accent'), 'a' * 199);
    });
  });

  group('hasInstructions', () {
    test('empty, spaces and line breaks do not count', () {
      expect(InstructionsPolicy.hasInstructions(null), isFalse);
      expect(InstructionsPolicy.hasInstructions(''), isFalse);
      expect(InstructionsPolicy.hasInstructions('   '), isFalse);
      expect(InstructionsPolicy.hasInstructions('\n\n'), isFalse);
      expect(InstructionsPolicy.hasInstructions(' \n\t '), isFalse);
    });

    test('any other character counts', () {
      expect(InstructionsPolicy.hasInstructions(' a '), isTrue);
      expect(InstructionsPolicy.hasInstructions('.'), isTrue);
    });
  });
}

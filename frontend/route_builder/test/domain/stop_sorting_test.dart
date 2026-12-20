import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/domain/entities/stop.dart';
import 'package:route_builder/domain/services/stop_sorting.dart';

Stop s(String name, [String? id]) => Stop(id: id ?? name, name: name);

void main() {
  group('groupKey', () {
    test('uppercase first ASCII letter', () {
      expect(groupKey(s('flower Lakes')), 'F');
      expect(groupKey(s('Zen Nails ✨')), 'Z');
    });
    test('non A–Z first character goes to # group', () {
      expect(groupKey(s('24/7 Pharmacy')), otherGroupKey);
      expect(groupKey(s('Émile Bakery')), otherGroupKey);
    });
  });

  group('compareByName', () {
    test('sorts A..Z ignoring case, # group after Z', () {
      final list = [
        s('Zita Deli'),
        s('24/7 Pharmacy'),
        s('almond Patisserie'),
        s('Amber Wine Bar'),
        s('Zen Nails ✨'),
        s("Isaac's Hardware"),
      ]..sort(compareByName);
      expect(list.map((e) => e.name), [
        'almond Patisserie',
        'Amber Wine Bar',
        "Isaac's Hardware",
        'Zen Nails ✨',
        'Zita Deli',
        '24/7 Pharmacy',
      ]);
    });
    test('ties broken by original text then id', () {
      final list = [s('abc', '2'), s('ABC', '3'), s('abc', '1')]
        ..sort(compareByName);
      expect(list.map((e) => e.id), ['3', '1', '2']);
    });
  });

  group('initials', () {
    test('matches the design examples', () {
      expect(initials(s('Flower Lakes')), 'FL');
      expect(initials(s('The Little Zoo')), 'LZ');
      expect(initials(s('Pilates 9 Studio')), 'P9');
      expect(initials(s('Bay Street Supermarket')), 'BS');
      // The design shows SG here; first-two-words rule documented in docs/decisions.md.
      expect(initials(s('Sova Studio Gallery')), 'SS');
      expect(initials(s('Tal Optic')), 'TO');
    });
    test('handles symbols, single words and punctuation', () {
      expect(initials(s('24/7 Pharmacy')), '2P');
      expect(initials(s('Taylor & Sons Distribution')), 'TS');
      expect(initials(s('Quicksilver')), 'QU');
    });
  });

  test('avatarIndex is stable and in range', () {
    final a = avatarIndex(s('X', 'stp_1001'), 5);
    expect(a, avatarIndex(s('Y', 'stp_1001'), 5));
    expect(a, inInclusiveRange(0, 4));
  });
}

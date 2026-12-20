import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/domain/services/match_ranges.dart';

void main() {
  group('matchRanges', () {
    test('highlights a name prefix (spec example "Sov")', () {
      expect(matchRanges('Sova Studio Gallery', 'Sov'), [
        const MatchRange(0, 3),
      ]);
    });

    test('ignores case and finds every occurrence', () {
      expect(matchRanges('Elm St, Elmwood', 'elm'), [
        const MatchRange(0, 3),
        const MatchRange(8, 11),
      ]);
    });

    test('trims the query but keeps inner spaces', () {
      expect(matchRanges('42 King St', '  King St '), [
        const MatchRange(3, 10),
      ]);
      expect(matchRanges('42 King St', 'KingSt'), isEmpty);
    });

    test('empty query or text gives no ranges', () {
      expect(matchRanges('Tal Optic', ''), isEmpty);
      expect(matchRanges('Tal Optic', '   '), isEmpty);
      expect(matchRanges('', 'a'), isEmpty);
    });

    test('no match gives no ranges', () {
      expect(matchRanges('Tal Optic', 'xyz'), isEmpty);
    });

    test('phone matches directly when the formatting matches', () {
      expect(matchRanges('07700 900075', '900', phone: true), [
        const MatchRange(6, 9),
      ]);
    });

    test('phone falls back to digits only and spans the formatting', () {
      // "0900" crosses the space between "07700" and "900075".
      expect(matchRanges('07700 900075', '0 9', phone: false), [
        const MatchRange(4, 7),
      ]);
      expect(matchRanges('07700 900075', '00900', phone: true), [
        const MatchRange(3, 9),
      ]);
    });

    test('digit fallback needs at least 3 digits (backend D12)', () {
      expect(matchRanges('07700 900075', '0-9', phone: true), isEmpty);
      expect(matchRanges('07700 900075', '00-9', phone: true), [
        const MatchRange(3, 7),
      ]);
    });

    test('digit fallback is not used for non-phone fields', () {
      expect(matchRanges('Unit 12 34 Elm St', '1234'), isEmpty);
    });
  });
}

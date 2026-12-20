import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/data/mappers/stop_mapper.dart';
import 'package:route_builder/data/models/stop_dto.dart';
import 'package:route_builder/data/models/stops_page_dto.dart';

import '../support/fake_http_adapter.dart';

void main() {
  group('StopDto.packages_max parsing (D7, R5)', () {
    final cases = <Object?, int?>{
      7: 7,
      '7': 7,
      ' 12 ': 12,
      null: null,
      'abc': null,
      0: null,
      -3: null,
      2.5: null,
      4.0: 4,
      true: null,
      '0': null,
      '-2': null,
    };
    cases.forEach((raw, expected) {
      test('$raw (${raw.runtimeType}) → $expected', () {
        expect(StopDto.parsePackagesMax(raw), expected);
      });
    });
    test('missing key → null', () {
      final dto = StopDto.fromJson(<String, Object?>{'id': 'a', 'name': 'A'});
      expect(dto.packagesMax, isNull);
    });
  });

  group('StopDto fields', () {
    test('wrong types become null', () {
      final dto = StopDto.fromJson(<String, Object?>{
        'id': 5,
        'name': ['x'],
        'address': 3,
        'phone': true,
        'zone': 'mars',
      });
      expect(dto.id, isNull);
      expect(dto.name, isNull);
      expect(dto.address, isNull);
      expect(dto.phone, isNull);
      expect(dto.zone, 'mars');
    });
    test('non-map item is an empty DTO', () {
      expect(StopDto.fromJson('oops').id, isNull);
    });
  });

  group('StopsPageDto', () {
    test('items null → empty (D6)', () {
      expect(StopsPageDto.fromJson(pageJson(null)).items, isEmpty);
    });
    test('items [] → empty', () {
      expect(StopsPageDto.fromJson(pageJson(<Object?>[])).items, isEmpty);
    });
    test('items {} → FormatException', () {
      expect(
        () => StopsPageDto.fromJson(<String, Object?>{
          'items': <String, Object?>{},
        }),
        throwsFormatException,
      );
    });
    test('body not an object → FormatException', () {
      expect(() => StopsPageDto.fromJson(<Object?>[]), throwsFormatException);
    });
    test('total read when int, ignored otherwise', () {
      expect(StopsPageDto.fromJson(pageJson(<Object?>[], total: 25)).total, 25);
      expect(
        StopsPageDto.fromJson(<String, Object?>{'items': null, 'total': '25'})
            .total,
        isNull,
      );
    });
  });

  group('StopMapper', () {
    test('drops records without id or name and counts them', () {
      final dto = StopsPageDto.fromJson(
        pageJson(<Object?>[
          stopJson('a', 'Alpha'),
          <String, Object?>{'name': 'No id'},
          <String, Object?>{'id': 'c', 'name': '   '},
          stopJson('d', 'Delta', packagesMax: '6', phone: '', address: null),
          42,
        ]),
      );
      final page = StopMapper.pageToDomain(dto, page: 1, pageSize: 50);
      expect(page.items.map((s) => s.id), ['a', 'd']);
      expect(page.droppedInvalid, 3);
      expect(page.items[1].packagesMax, 6);
      expect(page.items[1].phone, isNull);
      expect(page.items[1].address, isNull);
    });
    test('isLastPage uses the raw item count, not has_more (D3, D4)', () {
      final short = StopsPageDto.fromJson(
        pageJson([stopJson('a', 'A')], hasMore: true),
      );
      expect(
        StopMapper.pageToDomain(short, page: 1, pageSize: 50).isLastPage,
        isTrue,
      );
      final full = StopsPageDto.fromJson(
        pageJson(
          [stopJson('a', 'A'), stopJson('b', 'B')],
          pageSize: 2,
          hasMore: false,
        ),
      );
      expect(
        StopMapper.pageToDomain(full, page: 1, pageSize: 2).isLastPage,
        isFalse,
      );
    });
  });
}

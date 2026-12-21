import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/core/utils/app_logger.dart';
import 'package:route_builder/data/mappers/photo_mapper.dart';
import 'package:route_builder/data/models/photos_dto.dart';
import 'package:route_builder/domain/entities/photo_tag.dart';

void main() {
  List<Object?> photos(Object? json) =>
      PhotoMapper.toDomain('stp_1', PhotosResponseDto.fromJson(json));

  test('1: three items with tags', () {
    final list = PhotoMapper.toDomain(
      'stp_1',
      PhotosResponseDto.fromJson({
        'items': [
          {'id': 'p1', 'url': 'https://img/1.jpg', 'tag': 'entrance'},
          {'id': 'p2', 'url': 'https://img/2.jpg', 'tag': 'parking'},
          {'id': 'p3', 'url': 'http://img/3.jpg', 'tag': 'back_door'},
        ],
      }),
    );
    expect(list.map((p) => p.tag), [
      PhotoTag.entrance,
      PhotoTag.parking,
      PhotoTag.backDoor,
    ]);
    expect(list.first.imageUrl, Uri.parse('https://img/1.jpg'));
  });

  test('2: url null, empty, relative or not http(s) → imageUrl null', () {
    final list = PhotoMapper.toDomain(
      'stp_1',
      PhotosResponseDto.fromJson({
        'items': [
          {'id': 'a', 'url': null},
          {'id': 'b', 'url': ''},
          {'id': 'c', 'url': '/relative.jpg'},
          {'id': 'd', 'url': 'ftp://img/x.jpg'},
          {'id': 'e', 'url': 42},
          {'id': 'f', 'url': 'https://img/ok.jpg'},
        ],
      }),
    );
    expect(list, hasLength(6), reason: 'never dropped silently');
    expect(list.take(5).map((p) => p.imageUrl), everyElement(isNull));
    expect(list.last.imageUrl, isNotNull);
  });

  test('3: items [] and null → empty', () {
    expect(photos({'items': []}), isEmpty);
    expect(photos({'items': null}), isEmpty);
    expect(photos(<String, Object?>{}), isEmpty);
  });

  test('4: items {} and a non-object body → FormatException', () {
    expect(
      () => PhotosResponseDto.fromJson({'items': <String, Object?>{}}),
      throwsFormatException,
    );
    expect(() => PhotosResponseDto.fromJson('oops'), throwsFormatException);
    expect(() => PhotosResponseDto.fromJson([1]), throwsFormatException);
  });

  test('5: unknown tag → null; numeric-string width parsed', () {
    final p = PhotoMapper.toDomain(
      'stp_1',
      PhotosResponseDto.fromJson({
        'items': [
          {
            'id': 'p',
            'url': 'https://x/y.jpg',
            'tag': 'roof',
            'width': '640',
            'height': 480.0,
          },
          {'id': 'q', 'width': -1, 'height': 'x'},
        ],
      }),
    );
    expect(p.first.tag, isNull);
    expect(p.first.width, 640);
    expect(p.first.height, 480);
    expect(p.last.width, isNull);
    expect(p.last.height, isNull);
  });

  test('6: an item without id is skipped and logged', () {
    final logs = <String>[];
    AppLogger.sink = logs.add;
    addTearDown(() => AppLogger.sink = null);
    final list = PhotoMapper.toDomain(
      'stp_1',
      PhotosResponseDto.fromJson({
        'items': [
          {'url': 'https://x/1.jpg'},
          {'id': '', 'url': 'https://x/2.jpg'},
          'junk',
          {'id': 'ok'},
        ],
      }),
    );
    expect(list.map((p) => p.id), ['ok']);
    expect(logs.single, contains('skipped 3'));
  });
}

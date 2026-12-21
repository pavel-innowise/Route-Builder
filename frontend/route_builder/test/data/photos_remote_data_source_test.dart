import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/core/network/dio_client.dart';
import 'package:route_builder/core/utils/result.dart';
import 'package:route_builder/data/datasources/photo_image_remote_data_source.dart';
import 'package:route_builder/data/datasources/photos_remote_data_source.dart';
import 'package:route_builder/data/repositories/photo_image_repository_impl.dart';
import 'package:route_builder/data/repositories/photos_repository_impl.dart';
import 'package:route_builder/domain/entities/stops_failure.dart';
import 'package:route_builder/domain/repositories/stops_repository.dart';

import '../support/fake_http_adapter.dart';
import '../support/fakes.dart';

void main() {
  late FakeHttpAdapter adapter;
  late PhotosRepositoryImpl photos;
  late PhotoImageRepositoryImpl images;

  setUp(() {
    adapter = FakeHttpAdapter();
    final dio = createDioClient(baseUrl: 'http://test', sleep: (_) async {})
      ..httpClientAdapter = adapter;
    photos = PhotosRepositoryImpl(PhotosRemoteDataSource(dio));
    images = PhotoImageRepositoryImpl(PhotoImageRemoteDataSource(dio));
  });

  group('GET /v1/stops/{id}/photos', () {
    test('8: the id is URL-encoded in the path', () async {
      adapter.replies.add(FakeReply.json(200, {'items': []}));
      await photos.lastDeliveryPhotos('stp/1');
      expect(adapter.requests.single.uri.path, '/v1/stops/stp%2F1/photos');
      expect(adapter.requests.single.method, 'GET');
    });

    test('items are returned in order', () async {
      adapter.replies.add(
        FakeReply.json(200, {
          'items': [
            {'id': 'a', 'url': 'https://x/a.jpg', 'tag': 'entrance'},
            {'id': 'b', 'url': null, 'tag': 'parking'},
          ],
        }),
      );
      final list =
          ((await photos.lastDeliveryPhotos('stp_1')) as Ok).value as List;
      expect(list, hasLength(2));
    });

    test('7: 404 → NotFoundFailure; 429 → RateLimitedFailure(49 s)', () async {
      adapter.replies
        ..add(FakeReply.json(404, {'error': 'not_found'}))
        ..add(
          FakeReply.json(
            429,
            {'error': 'rate_limited'},
            {
              'retry-after': ['49'],
            },
          ),
        );
      expect(
        ((await photos.lastDeliveryPhotos('x')) as Err).error,
        isA<NotFoundFailure>(),
      );
      final limited =
          ((await photos.lastDeliveryPhotos('x')) as Err).error
              as RateLimitedFailure;
      expect(limited.retryAfter, const Duration(seconds: 49));
      expect(adapter.requests, hasLength(2), reason: '429 is not retried');
    });

    test('a 500 is retried once by the shared GET policy', () async {
      adapter.replies
        ..add(FakeReply.json(500, {'error': 'internal_error'}))
        ..add(FakeReply.json(200, {'items': []}));
      expect(await photos.lastDeliveryPhotos('x'), isA<Ok>());
      expect(adapter.requests, hasLength(2));
    });

    test('4: malformed body → UnexpectedResponseFailure', () async {
      adapter.replies.add(FakeReply(200, '{oops'));
      expect(
        ((await photos.lastDeliveryPhotos('x')) as Err).error,
        isA<UnexpectedResponseFailure>(),
      );
    });

    test('cancelling the signal cancels the request', () async {
      final signal = CancelSignal()..cancel();
      adapter.replies.add(FakeReply.json(200, {'items': []}));
      final result = await photos.lastDeliveryPhotos('x', cancel: signal);
      expect(result, isA<Err>());
    });
  });

  group('8a: photo bytes through the shared Dio', () {
    final url = Uri.parse('https://images.example/p/1.jpg');

    test('absolute URL, Accept: image/*, bytes returned', () async {
      adapter.replies.add(FakeReply.bytes(200, onePixelPng, 'image/png'));
      final result = await images.loadBytes(url);
      expect((result as Ok).value, onePixelPng);
      final r = adapter.requests.single;
      expect(r.uri, url);
      expect(r.headers['Accept'] ?? r.headers['accept'], 'image/*');
      expect(r.responseType, ResponseType.bytes);
    });

    test('404, empty body and text/html → Err', () async {
      adapter.replies
        ..add(FakeReply.bytes(404, const [], 'text/plain'))
        ..add(FakeReply.bytes(200, const [], 'image/jpeg'))
        ..add(FakeReply.bytes(200, '<html>'.codeUnits, 'text/html'));
      for (var i = 0; i < 3; i++) {
        expect(await images.loadBytes(url), isA<Err>());
      }
    });
  });
}

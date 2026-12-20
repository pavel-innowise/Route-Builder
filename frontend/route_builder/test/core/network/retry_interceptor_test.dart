import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/core/network/dio_client.dart';
import 'package:route_builder/core/network/retry_interceptor.dart';

import '../../support/fake_http_adapter.dart';

void main() {
  late FakeHttpAdapter adapter;
  late Dio dio;
  late List<Duration> sleeps;

  setUp(() {
    adapter = FakeHttpAdapter();
    sleeps = <Duration>[];
    dio = createDioClient(
      baseUrl: 'http://test',
      sleep: (d) async => sleeps.add(d),
    )..httpClientAdapter = adapter;
  });

  Future<Response<Object?>> get() => dio.get<Object?>('/v1/stops');

  test('500 then 200 succeeds after one retry', () async {
    adapter.replies.addAll([
      FakeReply.json(500, <String, Object?>{'error': 'internal_error'}),
      FakeReply.json(200, pageJson(<Object?>[])),
    ]);
    final r = await get();
    expect(r.statusCode, 200);
    expect(adapter.requests, hasLength(2));
    expect(sleeps, [const Duration(milliseconds: 500)]);
  });

  test('500 twice fails after exactly one retry', () async {
    adapter.replies.addAll([FakeReply(500, '{}'), FakeReply(500, '{}')]);
    await expectLater(get(), throwsA(isA<DioException>()));
    expect(adapter.requests, hasLength(2));
  });

  test('503 waits Retry-After capped at 3 s then retries once', () async {
    adapter.replies.addAll([
      FakeReply(503, '{}', <String, List<String>>{
        'retry-after': <String>['2'],
      }),
      FakeReply.json(200, pageJson(<Object?>[])),
    ]);
    await get();
    expect(sleeps, [const Duration(seconds: 2)]);

    sleeps.clear();
    adapter.requests.clear();
    adapter.replies.addAll([
      FakeReply(503, '{}', <String, List<String>>{
        'retry-after': <String>['30'],
      }),
      FakeReply.json(200, pageJson(<Object?>[])),
    ]);
    await get();
    expect(sleeps, [const Duration(seconds: 3)]);
  });

  test('503 without Retry-After waits the 1 s default', () async {
    adapter.replies.addAll([
      FakeReply(503, '{}'),
      FakeReply.json(200, pageJson(<Object?>[])),
    ]);
    await get();
    expect(sleeps, [const Duration(seconds: 1)]);
  });

  test('429 is never retried', () async {
    adapter.replies.add(
      FakeReply(429, '{}', <String, List<String>>{
        'retry-after': <String>['5'],
      }),
    );
    await expectLater(get(), throwsA(isA<DioException>()));
    expect(adapter.requests, hasLength(1));
    expect(sleeps, isEmpty);
  });

  test('POST is never retried', () async {
    adapter.replies.add(FakeReply(500, '{}'));
    await expectLater(
      dio.post<Object?>('/v1/routes', data: '{}'),
      throwsA(isA<DioException>()),
    );
    expect(adapter.requests, hasLength(1));
  });

  test('timeouts and connection errors are retried once', () async {
    adapter.replies.addAll([
      FakeReply.error(DioExceptionType.receiveTimeout),
      FakeReply.json(200, pageJson(<Object?>[])),
    ]);
    expect((await get()).statusCode, 200);

    adapter.replies.addAll([
      FakeReply.error(DioExceptionType.connectionError),
      FakeReply.error(DioExceptionType.connectionError),
    ]);
    await expectLater(get(), throwsA(isA<DioException>()));
  });

  test('parseRetryAfter', () {
    expect(parseRetryAfter('51'), const Duration(seconds: 51));
    expect(parseRetryAfter(null), isNull);
    expect(parseRetryAfter('soon'), isNull);
    expect(parseRetryAfter('-1'), isNull);
  });
}

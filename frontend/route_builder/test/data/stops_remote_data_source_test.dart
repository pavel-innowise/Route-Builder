import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/core/network/dio_client.dart';
import 'package:route_builder/data/datasources/stops_remote_data_source.dart';

import '../support/fake_http_adapter.dart';

void main() {
  late FakeHttpAdapter adapter;
  late StopsRemoteDataSource source;

  setUp(() {
    adapter = FakeHttpAdapter();
    final dio = createDioClient(baseUrl: 'http://test', sleep: (_) async {})
      ..httpClientAdapter = adapter;
    source = StopsRemoteDataSource(dio);
  });

  test('GET /v1/stops with page and page_size, no q when browsing', () async {
    adapter.replies.add(FakeReply.json(200, pageJson(<Object?>[])));
    await source.fetch(page: 2, pageSize: 50);
    final r = adapter.requests.single;
    expect(r.method, 'GET');
    expect(r.path, '/v1/stops');
    expect(r.queryParameters, <String, Object?>{'page': 2, 'page_size': 50});
  });

  for (final q in <String>['King St', 'sov', '+44 20']) {
    test('q sent unchanged: "$q"', () async {
      adapter.replies.add(FakeReply.json(200, pageJson(<Object?>[])));
      await source.fetch(page: 1, pageSize: 50, query: q);
      expect(adapter.requests.single.queryParameters['q'], q);
      expect(adapter.requests.single.uri.queryParameters['q'], q);
    });
  }

  test('empty q is left out', () async {
    adapter.replies.add(FakeReply.json(200, pageJson(<Object?>[])));
    await source.fetch(page: 1, pageSize: 50, query: '');
    expect(adapter.requests.single.queryParameters.containsKey('q'), isFalse);
  });

  test('malformed JSON → FormatException', () async {
    adapter.replies.add(FakeReply(200, '{"items": ['));
    expect(() => source.fetch(page: 1, pageSize: 50), throwsFormatException);
  });

  test('HTTP error surfaces as DioException', () async {
    adapter.replies.add(
      FakeReply.json(404, <String, Object?>{'error': 'not_found'}),
    );
    expect(
      () => source.fetch(page: 1, pageSize: 50),
      throwsA(isA<DioException>()),
    );
  });
}

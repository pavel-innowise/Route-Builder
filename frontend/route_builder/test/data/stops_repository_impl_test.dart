import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/core/network/dio_client.dart';
import 'package:route_builder/core/utils/result.dart';
import 'package:route_builder/data/datasources/stops_remote_data_source.dart';
import 'package:route_builder/data/repositories/stops_repository_impl.dart';
import 'package:route_builder/domain/entities/stops_failure.dart';
import 'package:route_builder/domain/entities/stops_page.dart';

import '../support/fake_http_adapter.dart';

void main() {
  late FakeHttpAdapter adapter;
  late StopsRepositoryImpl repo;

  setUp(() {
    adapter = FakeHttpAdapter();
    final dio = createDioClient(baseUrl: 'http://test', sleep: (_) async {})
      ..httpClientAdapter = adapter;
    repo = StopsRepositoryImpl(StopsRemoteDataSource(dio));
  });

  Future<Result<StopsPage, StopsFailure>> fetch() =>
      repo.fetchStops(page: 1, pageSize: 50);

  StopsFailure failureOf(Result<StopsPage, StopsFailure> r) =>
      (r as Err<StopsPage, StopsFailure>).error;

  test(
    'success maps page; short page is last even when has_more is true',
    () async {
      adapter.replies.add(
        FakeReply.json(
          200,
          pageJson([stopJson('a', 'Alpha')], total: 25, hasMore: true),
        ),
      );
      final r = await fetch();
      final page = (r as Ok<StopsPage, StopsFailure>).value;
      expect(page.items.single.id, 'a');
      expect(page.isLastPage, isTrue);
      expect(page.reportedTotal, 25);
    },
  );

  test('500 twice → ServerFailure with request_id', () async {
    adapter.replies.addAll([
      FakeReply.json(500, <String, Object?>{
        'error': 'internal_error',
        'request_id': 'req_9',
      }),
      FakeReply.json(500, <String, Object?>{
        'error': 'internal_error',
        'request_id': 'req_10',
      }),
    ]);
    final f = failureOf(await fetch());
    expect(f, isA<ServerFailure>());
    expect((f as ServerFailure).statusCode, 500);
    expect(f.requestId, 'req_10');
  });

  test('429 → RateLimitedFailure with Retry-After duration', () async {
    adapter.replies.add(
      FakeReply.json(
        429,
        <String, Object?>{'error': 'rate_limited'},
        <String, List<String>>{
          'retry-after': <String>['51'],
        },
      ),
    );
    final f = failureOf(await fetch());
    expect(f, isA<RateLimitedFailure>());
    expect((f as RateLimitedFailure).retryAfter, const Duration(seconds: 51));
  });

  final statusCases = <int, Type>{
    401: UnauthorizedFailure,
    403: ForbiddenFailure,
    404: NotFoundFailure,
    418: ServerFailure,
  };
  statusCases.forEach((status, type) {
    test('$status → $type', () async {
      adapter.replies.add(
        FakeReply.json(status, <String, Object?>{'error': 'x'}),
      );
      expect(failureOf(await fetch()).runtimeType, type);
    });
  });

  test('422 with fields → ValidationFailure(fields)', () async {
    adapter.replies.add(
      FakeReply.json(422, <String, Object?>{
        'error': 'validation_failed',
        'fields': <String, Object?>{'q': 'too_long', 'page': 3},
      }),
    );
    final f = failureOf(await fetch()) as ValidationFailure;
    expect(f.fields, <String, String>{'q': 'too_long', 'page': '3'});
  });

  test('400/422 without or with malformed fields → empty fields', () async {
    adapter.replies.addAll([
      FakeReply.json(400, <String, Object?>{'error': 'malformed_json'}),
      FakeReply.json(422, <String, Object?>{'fields': 'nope'}),
      FakeReply(422, 'not json'),
    ]);
    for (var i = 0; i < 3; i++) {
      final f = failureOf(await fetch());
      expect(f, isA<ValidationFailure>());
      expect((f as ValidationFailure).fields, isEmpty);
    }
  });

  test(
    'timeouts → TimeoutFailure, connection errors → NetworkFailure',
    () async {
      adapter.replies.addAll([
        FakeReply.error(DioExceptionType.connectionTimeout),
        FakeReply.error(DioExceptionType.connectionTimeout),
      ]);
      expect(failureOf(await fetch()), isA<TimeoutFailure>());
      adapter.replies.addAll([
        FakeReply.error(DioExceptionType.connectionError),
        FakeReply.error(DioExceptionType.connectionError),
      ]);
      expect(failureOf(await fetch()), isA<NetworkFailure>());
    },
  );

  test(
    'malformed JSON and wrong items type → UnexpectedResponseFailure',
    () async {
      adapter.replies.add(FakeReply(200, '{"items": ['));
      expect(failureOf(await fetch()), isA<UnexpectedResponseFailure>());
      adapter.replies.add(
        FakeReply.json(200, <String, Object?>{'items': <String, Object?>{}}),
      );
      expect(failureOf(await fetch()), isA<UnexpectedResponseFailure>());
      adapter.replies.add(FakeReply(200, ''));
      expect(failureOf(await fetch()), isA<UnexpectedResponseFailure>());
    },
  );
}

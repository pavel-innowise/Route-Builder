import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/core/network/dio_client.dart';
import 'package:route_builder/core/utils/app_logger.dart';
import 'package:route_builder/core/utils/result.dart';
import 'package:route_builder/data/datasources/routes_remote_data_source.dart';
import 'package:route_builder/data/repositories/routes_repository_impl.dart';
import 'package:route_builder/domain/entities/route_submission.dart';
import 'package:route_builder/domain/entities/stops_failure.dart';

import '../support/fake_http_adapter.dart';

void main() {
  late FakeHttpAdapter adapter;
  late RoutesRepositoryImpl repo;
  late List<String> logs;

  setUp(() {
    adapter = FakeHttpAdapter();
    final dio = createDioClient(baseUrl: 'http://test', sleep: (_) async {})
      ..httpClientAdapter = adapter;
    repo = RoutesRepositoryImpl(RoutesRemoteDataSource(dio));
    logs = <String>[];
    AppLogger.sink = logs.add;
  });

  tearDown(() => AppLogger.sink = null);

  final secret = 'Gate code 4417, flat 2B, ask for Mrs Smith ${'x' * 180}';
  final stops = [
    RouteSubmissionStop(stopId: 'stp_1002', packages: 2, instructions: secret),
  ];

  test(
    '12: a truncated echo is Ok and logs ids and lengths, never the text',
    () async {
      adapter.replies.add(
        FakeReply.json(201, {
          'id': 'rt_2000',
          'status': 'draft',
          'stops': [
            {
              'stop_id': 'stp_1002',
              'packages': 2,
              'instructions': secret.substring(0, 200),
            },
          ],
        }),
      );
      final result = await repo.createRoute(stops);
      expect(result, isA<Ok>());
      expect(logs, hasLength(1));
      expect(logs.single, contains('stp_1002'));
      expect(logs.single, contains('${secret.length}'));
      expect(logs.single, contains('200'));
      expect(logs.single, isNot(contains('Gate code')));
    },
  );

  test('a matching echo logs nothing; a missing echo is logged', () async {
    adapter.replies
      ..add(
        FakeReply.json(201, {
          'id': 'rt_1',
          'stops': [
            {'stop_id': 'stp_1002', 'packages': 2, 'instructions': secret},
          ],
        }),
      )
      ..add(FakeReply.json(201, {'id': 'rt_2'}));
    await repo.createRoute(stops);
    expect(logs, isEmpty);
    await repo.createRoute(stops);
    expect(logs.single, contains('echo check skipped'));
  });

  final cases = <(String, FakeReply, Matcher)>[
    (
      'connection error',
      FakeReply.error(DioExceptionType.connectionError),
      isA<NetworkFailure>(),
    ),
    (
      'timeout',
      FakeReply.error(DioExceptionType.connectionTimeout),
      isA<TimeoutFailure>(),
    ),
    ('401', FakeReply.json(401, {}), isA<UnauthorizedFailure>()),
    ('403', FakeReply.json(403, {}), isA<ForbiddenFailure>()),
    (
      '503',
      FakeReply.json(503, {'error': 'upstream_unavailable'}),
      isA<ServerFailure>(),
    ),
    (
      'malformed 201',
      FakeReply(201, '{oops'),
      isA<UnexpectedResponseFailure>(),
    ),
    (
      '201 not an object',
      FakeReply.json(201, [1]),
      isA<UnexpectedResponseFailure>(),
    ),
  ];
  for (final (name, reply, matcher) in cases) {
    test('create: $name → failure', () async {
      adapter.replies.add(reply);
      final result = await repo.createRoute(stops);
      expect((result as Err).error, matcher);
    });
  }

  test('notify: a connection error → NetworkFailure', () async {
    adapter.replies.add(FakeReply.error(DioExceptionType.connectionError));
    final result = await repo.notifyDriver(
      routeId: 'rt',
      stopId: 's',
      idempotencyKey: 'k',
    );
    expect((result as Err).error, isA<NetworkFailure>());
  });
}

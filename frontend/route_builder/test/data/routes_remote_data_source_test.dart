import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/core/network/dio_client.dart';
import 'package:route_builder/core/utils/result.dart';
import 'package:route_builder/data/datasources/routes_remote_data_source.dart';
import 'package:route_builder/data/repositories/routes_repository_impl.dart';
import 'package:route_builder/domain/entities/created_route.dart';
import 'package:route_builder/domain/entities/notify_outcome.dart';
import 'package:route_builder/domain/entities/route_submission.dart';
import 'package:route_builder/domain/entities/stops_failure.dart';

import '../support/fake_http_adapter.dart';

void main() {
  late FakeHttpAdapter adapter;
  late RoutesRepositoryImpl repo;

  setUp(() {
    adapter = FakeHttpAdapter();
    final dio = createDioClient(baseUrl: 'http://test', sleep: (_) async {})
      ..httpClientAdapter = adapter;
    repo = RoutesRepositoryImpl(RoutesRemoteDataSource(dio));
  });

  const stops = [
    RouteSubmissionStop(stopId: 'stp_1002', packages: 2, instructions: 'Ring'),
    RouteSubmissionStop(stopId: 'stp_1008', packages: 1, instructions: 'Gate'),
  ];

  Map<String, Object?> routeJson({Object? id = 'rt_2000', Object? echo}) =>
      <String, Object?>{
        'id': id,
        'stops':
            echo ??
            [
              for (final s in stops)
                {
                  'stop_id': s.stopId,
                  'packages': s.packages,
                  'instructions': s.instructions,
                },
            ],
        'status': 'draft',
      };

  group('POST /v1/routes', () {
    test(
      '9: body has stops in order with stop_id, int packages, text',
      () async {
        adapter.replies.add(FakeReply.json(201, routeJson()));
        await repo.createRoute(stops);
        final r = adapter.requests.single;
        expect(r.method, 'POST');
        expect(r.path, '/v1/routes');
        expect(r.contentType, startsWith('application/json'));
        expect(jsonDecode(r.data as String), {
          'stops': [
            {'stop_id': 'stp_1002', 'packages': 2, 'instructions': 'Ring'},
            {'stop_id': 'stp_1008', 'packages': 1, 'instructions': 'Gate'},
          ],
        });
      },
    );

    test('10: 201 → CreatedRoute', () async {
      adapter.replies.add(FakeReply.json(201, routeJson()));
      final result = await repo.createRoute(stops);
      final route = (result as Ok<CreatedRoute, StopsFailure>).value;
      expect(route.id, 'rt_2000');
      expect(route.status, 'draft');
      expect(route.echoedStops, stops);
    });

    test('11: 201 without id → UnexpectedResponseFailure', () async {
      adapter.replies.add(FakeReply.json(201, routeJson(id: null)));
      final result = await repo.createRoute(stops);
      expect((result as Err).error, isA<UnexpectedResponseFailure>());
      adapter.replies.add(FakeReply.json(201, routeJson(id: 7)));
      expect(
        ((await repo.createRoute(stops)) as Err).error,
        isA<UnexpectedResponseFailure>(),
      );
    });

    test('13: 400 and 422 → ValidationFailure with fields', () async {
      adapter.replies
        ..add(FakeReply.json(400, {'error': 'malformed_json'}))
        ..add(
          FakeReply.json(422, {
            'error': 'validation_failed',
            'fields': {'stops': 'required'},
          }),
        );
      expect(
        ((await repo.createRoute(stops)) as Err).error,
        isA<ValidationFailure>(),
      );
      final f =
          ((await repo.createRoute(stops)) as Err).error as ValidationFailure;
      expect(f.fields, {'stops': 'required'});
    });

    test('14: a 500 is not retried (POST)', () async {
      adapter.replies.add(
        FakeReply.json(500, {'error': 'internal_error', 'request_id': 'r9'}),
      );
      final result = await repo.createRoute(stops);
      expect(adapter.requests, hasLength(1));
      final f = (result as Err).error as ServerFailure;
      expect(f.requestId, 'r9');
    });

    test('a timeout is not retried (POST)', () async {
      adapter.replies.add(FakeReply.error(DioExceptionType.receiveTimeout));
      final result = await repo.createRoute(stops);
      expect(adapter.requests, hasLength(1));
      expect((result as Err).error, isA<TimeoutFailure>());
    });
  });

  group('POST /v1/routes/{id}/notify', () {
    Future<Result<NotifyOutcome, StopsFailure>> notify() => repo.notifyDriver(
      routeId: 'rt_2000',
      stopId: 'stp_1002',
      idempotencyKey: 'abc123',
    );

    test('15: Idempotency-Key header and stop_id body', () async {
      adapter.replies.add(
        FakeReply.json(200, {'stop_id': 'stp_1002', 'status': 'sent'}),
      );
      await notify();
      final r = adapter.requests.single;
      expect(r.method, 'POST');
      expect(r.path, '/v1/routes/rt_2000/notify');
      expect(r.headers['Idempotency-Key'], 'abc123');
      expect(jsonDecode(r.data as String), {'stop_id': 'stp_1002'});
    });

    test('16: sent → NotifySent with sent_at', () async {
      adapter.replies.add(
        FakeReply.json(200, {
          'stop_id': 'stp_1002',
          'status': 'sent',
          'sent_at': '2026-09-08T14:01:12.000Z',
          'attempts': 1,
          'deliveries': 1,
        }),
      );
      final outcome = ((await notify()) as Ok).value as NotifySent;
      expect(outcome.sentAt, DateTime.utc(2026, 9, 8, 14, 1, 12));
    });

    test('17: failed → NotifyRejected(reason)', () async {
      adapter.replies.add(
        FakeReply.json(200, {
          'stop_id': 'stp_1002',
          'status': 'failed',
          'reason': 'carrier_rejected',
          'attempts': 1,
        }),
      );
      final outcome = ((await notify()) as Ok).value as NotifyRejected;
      expect(outcome.reason, 'carrier_rejected');
    });

    test(
      '18: other status, wrong stop_id, non-object → NotifyUnknown',
      () async {
        adapter.replies
          ..add(
            FakeReply.json(200, {'stop_id': 'stp_1002', 'status': 'queued'}),
          )
          ..add(FakeReply.json(200, {'stop_id': 'stp_9999', 'status': 'sent'}))
          ..add(FakeReply.json(200, ['sent']))
          ..add(FakeReply(200, 'not json'));
        for (var i = 0; i < 4; i++) {
          expect(((await notify()) as Ok).value, isA<NotifyUnknown>());
        }
      },
    );

    test('19: 404, 422, 429 map to domain failures', () async {
      adapter.replies
        ..add(FakeReply.json(404, {'error': 'route_not_found'}))
        ..add(
          FakeReply.json(422, {
            'error': 'validation_failed',
            'fields': {'stop_id': 'required'},
          }),
        )
        ..add(
          FakeReply.json(
            429,
            {'error': 'rate_limited'},
            {
              'retry-after': ['49'],
            },
          ),
        );
      expect(((await notify()) as Err).error, isA<NotFoundFailure>());
      expect(((await notify()) as Err).error, isA<ValidationFailure>());
      final limited = ((await notify()) as Err).error as RateLimitedFailure;
      expect(limited.retryAfter, const Duration(seconds: 49));
    });

    test('20: a 500 on notify is not retried by the interceptor', () async {
      adapter.replies.add(FakeReply.json(500, {'error': 'internal_error'}));
      expect(((await notify()) as Err).error, isA<ServerFailure>());
      expect(adapter.requests, hasLength(1));
    });
  });
}

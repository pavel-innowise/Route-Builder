import 'package:dio/dio.dart';

import '../../domain/entities/stops_failure.dart';
import '../network/json_body.dart';
import '../network/retry_interceptor.dart';

/// Central mapping of infrastructure errors to domain errors
/// (contracts/stops-api.md error table, Constitution VI).
abstract final class FailureMapper {
  static StopsFailure fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const TimeoutFailure();
      case DioExceptionType.connectionError:
        return const NetworkFailure();
      case DioExceptionType.badCertificate:
        return const NetworkFailure();
      case DioExceptionType.cancel:
        return const UnexpectedResponseFailure('request cancelled');
      case DioExceptionType.badResponse:
        return fromStatus(
          e.response?.statusCode,
          e.response?.data,
          retryAfter: e.response?.headers.value('retry-after'),
        );
      case DioExceptionType.unknown:
        return e.error is FormatException
            ? UnexpectedResponseFailure((e.error as FormatException).message)
            : const NetworkFailure();
    }
  }

  /// Like [fromDio], but decodes a text error body first so `request_id`
  /// and `fields` are read (error bodies arrive as text).
  static StopsFailure fromDioWithBody(DioException e) {
    final body = e.response?.data;
    if (e.type == DioExceptionType.badResponse && body is String) {
      Object? decoded;
      try {
        decoded = decodeJsonBody(body);
      } on FormatException {
        decoded = null;
      }
      return fromStatus(
        e.response?.statusCode,
        decoded,
        retryAfter: e.response?.headers.value('retry-after'),
      );
    }
    return fromDio(e);
  }

  static StopsFailure fromStatus(
    int? status,
    Object? body, {
    String? retryAfter,
  }) {
    final map = _bodyAsMap(body);
    switch (status) {
      case 401:
        return const UnauthorizedFailure();
      case 403:
        return const ForbiddenFailure();
      case 404:
        return const NotFoundFailure();
      case 400:
      case 422:
        return ValidationFailure(_fields(map));
      case 429:
        return RateLimitedFailure(parseRetryAfter(retryAfter));
      case null:
        return const UnexpectedResponseFailure('missing status code');
      default:
        final requestId = map?['request_id'];
        return ServerFailure(status, requestId is String ? requestId : null);
    }
  }

  static StopsFailure fromFormat(FormatException e) =>
      UnexpectedResponseFailure(e.message);

  static Map<Object?, Object?>? _bodyAsMap(Object? body) =>
      body is Map ? body : null;

  static Map<String, String> _fields(Map<Object?, Object?>? body) {
    final raw = body?['fields'];
    if (raw is! Map) return const <String, String>{};
    final out = <String, String>{};
    raw.forEach((k, v) {
      if (k is String) out[k] = v is String ? v : '$v';
    });
    return out;
  }
}

import 'package:dio/dio.dart';

import '../constants/app_constants.dart';

typedef Sleep = Future<void> Function(Duration duration);

/// One automatic retry for safe GET requests on 500, 503, timeouts and
/// connection errors (research R6). Never retries 429 or non-GET requests.
class RetryInterceptor extends Interceptor {
  RetryInterceptor({required this.dio, Sleep? sleep})
    : _sleep = sleep ?? Future<void>.delayed;

  final Dio dio;
  final Sleep _sleep;

  static const String _attemptKey = 'retry_attempt';

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final attempt = (options.extra[_attemptKey] as int?) ?? 0;
    final delay = _retryDelay(err);
    if (options.method.toUpperCase() != 'GET' ||
        attempt >= AppConstants.maxAutomaticRetries ||
        delay == null ||
        (options.cancelToken?.isCancelled ?? false)) {
      handler.next(err);
      return;
    }
    await _sleep(delay);
    if (options.cancelToken?.isCancelled ?? false) {
      handler.next(err);
      return;
    }
    options.extra[_attemptKey] = attempt + 1;
    try {
      final response = await dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  Duration? _retryDelay(DioException err) {
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.connectionError:
        return AppConstants.retryDelay;
      case DioExceptionType.badResponse:
        final status = err.response?.statusCode;
        if (status == 500) return AppConstants.retryDelay;
        if (status == 503) {
          final after = parseRetryAfter(
            err.response?.headers.value('retry-after'),
          );
          final wait = after ?? AppConstants.retryAfterDefault;
          return wait > AppConstants.retryAfterCap
              ? AppConstants.retryAfterCap
              : wait;
        }
        return null;
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return null;
    }
  }
}

/// Parses a `Retry-After` header given in seconds. Returns `null` if absent
/// or not a non-negative integer.
Duration? parseRetryAfter(String? value) {
  if (value == null) return null;
  final seconds = int.tryParse(value.trim());
  if (seconds == null || seconds < 0) return null;
  return Duration(seconds: seconds);
}

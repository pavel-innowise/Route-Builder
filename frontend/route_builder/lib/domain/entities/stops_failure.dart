/// Domain errors for loading stops (data-model.md › StopsFailure,
/// Constitution VI error categories).
sealed class StopsFailure {
  const StopsFailure();
}

final class NetworkFailure extends StopsFailure {
  const NetworkFailure();
}

final class TimeoutFailure extends StopsFailure {
  const TimeoutFailure();
}

final class RateLimitedFailure extends StopsFailure {
  const RateLimitedFailure(this.retryAfter);
  final Duration? retryAfter;
}

final class UnauthorizedFailure extends StopsFailure {
  const UnauthorizedFailure();
}

final class ForbiddenFailure extends StopsFailure {
  const ForbiddenFailure();
}

final class NotFoundFailure extends StopsFailure {
  const NotFoundFailure();
}

final class ValidationFailure extends StopsFailure {
  const ValidationFailure([this.fields = const <String, String>{}]);
  final Map<String, String> fields;
}

final class ServerFailure extends StopsFailure {
  const ServerFailure(this.statusCode, [this.requestId]);
  final int statusCode;
  final String? requestId;
}

final class UnexpectedResponseFailure extends StopsFailure {
  const UnexpectedResponseFailure(this.detail);
  final String detail;
}

/// Base URL, set with `--dart-define=API_BASE_URL=...` (quickstart.md).
abstract final class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:4000',
  );

  static const String stopsPath = '/v1/stops';
}

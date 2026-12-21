/// Base URL, set with `--dart-define=API_BASE_URL=...` (quickstart.md).
abstract final class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:4000',
  );

  static const String stopsPath = '/v1/stops';

  /// `GET /v1/stops/{id}/photos` (contracts/instructions-api.md).
  static String stopPhotosPath(String stopId) =>
      '$stopsPath/${Uri.encodeComponent(stopId)}/photos';

  /// `POST /v1/routes`.
  static const String routesPath = '/v1/routes';

  /// `POST /v1/routes/{id}/notify`.
  static String notifyPath(String routeId) =>
      '$routesPath/${Uri.encodeComponent(routeId)}/notify';
}

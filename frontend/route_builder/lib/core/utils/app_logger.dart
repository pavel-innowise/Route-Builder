import 'dart:developer' as developer;

/// Central logging. Never pass personal data (names, phones, addresses) or
/// secrets (Constitution VI).
abstract final class AppLogger {
  static void warn(String message) =>
      developer.log(message, name: 'route_builder', level: 900);
  static void info(String message) =>
      developer.log(message, name: 'route_builder', level: 800);
}

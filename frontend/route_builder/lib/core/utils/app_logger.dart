import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Central logging. Never pass personal data (names, phones, addresses,
/// instructions text) or secrets (Constitution VI).
abstract final class AppLogger {
  /// Receives every message as well, so tests can check what is logged.
  @visibleForTesting
  static void Function(String message)? sink;

  static void warn(String message) {
    sink?.call(message);
    developer.log(message, name: 'route_builder', level: 900);
  }

  static void info(String message) {
    sink?.call(message);
    developer.log(message, name: 'route_builder', level: 800);
  }
}

/// App-wide constants. Values with a business meaning are documented where
/// they were decided (spec clarifications, research.md).
abstract final class AppConstants {
  /// Fixed route name (spec clarification Q3, 2026-12-20). Single source so a
  /// real data source can replace it later.
  static const String routeName = 'Morning route — Central area';

  /// Largest text scale applied to the fixed screen chrome (header, tabs,
  /// mode switch, search, bottom bar). Above it, the chrome would leave no
  /// room for the list on small phones; list rows keep scaling fully.
  /// See docs/decisions.md.
  static const double chromeMaxTextScale = 1.5;

  /// Server maximum (research R2).
  static const int pageSize = 50;

  /// Search debounce (research R8, spec FR-018).
  static const Duration searchDebounce = Duration(milliseconds: 350);

  /// Load the next page when the user is within this distance of the end.
  static const double loadMoreThreshold = 600;

  /// Network timeouts (research R6).
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 15);

  /// Automatic retry policy for safe GETs (research R6).
  static const int maxAutomaticRetries = 1;
  static const Duration retryDelay = Duration(milliseconds: 500);
  static const Duration retryAfterDefault = Duration(seconds: 1);
  static const Duration retryAfterCap = Duration(seconds: 3);
}

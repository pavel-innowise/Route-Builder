import '../../core/utils/result.dart';
import '../entities/stops_failure.dart';
import '../entities/stops_page.dart';

/// Cancellation handle that keeps the domain free of HTTP types.
final class CancelSignal {
  final List<void Function()> _listeners = <void Function()>[];
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void onCancel(void Function() listener) {
    if (_cancelled) {
      listener();
    } else {
      _listeners.add(listener);
    }
  }

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final l in List.of(_listeners)) {
      l();
    }
    _listeners.clear();
  }
}

/// Address book access (data-model.md › Repository contract).
abstract interface class StopsRepository {
  /// [query] is passed through exactly as given; the caller has trimmed it.
  Future<Result<StopsPage, StopsFailure>> fetchStops({
    required int page,
    required int pageSize,
    String? query,
    CancelSignal? cancel,
  });
}

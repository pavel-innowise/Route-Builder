import 'package:flutter/foundation.dart';

import '../../core/utils/clock.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/delivery_photo.dart';
import '../../domain/entities/stops_failure.dart';
import '../../domain/repositories/stops_repository.dart';
import '../../domain/usecases/get_last_delivery_photos.dart';

/// State of one stop's photo block (data-model.md › LastDeliveryPhotosProvider).
sealed class PhotosState {
  const PhotosState();
}

final class PhotosLoading extends PhotosState {
  const PhotosLoading();
}

final class PhotosLoaded extends PhotosState {
  const PhotosLoaded(this.photos);
  final List<DeliveryPhoto> photos;
}

final class PhotosEmpty extends PhotosState {
  const PhotosEmpty();
}

final class PhotosFailed extends PhotosState {
  const PhotosFailed(this.failure, {this.retryAt});
  final StopsFailure failure;

  /// After a `429`: Retry does nothing before this time.
  final DateTime? retryAt;
}

/// Loads photos lazily for the active and next cards, one request per stop,
/// cached for the life of the screen (research R8). Requests still running
/// are cancelled on dispose.
class LastDeliveryPhotosProvider extends ChangeNotifier {
  LastDeliveryPhotosProvider(
    this._getPhotos, {
    this._clock = const SystemClock(),
  });

  final GetLastDeliveryPhotos _getPhotos;
  final Clock _clock;
  final Map<String, PhotosState> _states = <String, PhotosState>{};
  final CancelSignal _cancel = CancelSignal();
  bool _disposed = false;

  /// `null` until [ensureLoaded] was called for [stopId].
  PhotosState? stateOf(String stopId) => _states[stopId];

  /// Starts loading unless the stop is loading, loaded or failed already.
  void ensureLoaded(String stopId) {
    if (_states.containsKey(stopId)) return;
    _load(stopId);
  }

  /// Retry link of the error state. Waits out a `429`.
  void retry(String stopId) {
    final state = _states[stopId];
    if (state is! PhotosFailed) return;
    final at = state.retryAt;
    if (at != null && _clock.now().isBefore(at)) return;
    _load(stopId);
  }

  Future<void> _load(String stopId) async {
    _states[stopId] = const PhotosLoading();
    notifyListeners();
    final result = await _getPhotos(stopId, cancel: _cancel);
    if (_disposed) return;
    _states[stopId] = switch (result) {
      Ok(value: final photos) when photos.isEmpty => const PhotosEmpty(),
      Ok(value: final photos) => PhotosLoaded(List.unmodifiable(photos)),
      Err(error: final RateLimitedFailure f) => PhotosFailed(
        f,
        retryAt: switch (f.retryAfter) {
          final wait? => _clock.now().add(wait),
          null => null,
        },
      ),
      Err(error: final f) => PhotosFailed(f),
    };
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancel.cancel();
    super.dispose();
  }
}

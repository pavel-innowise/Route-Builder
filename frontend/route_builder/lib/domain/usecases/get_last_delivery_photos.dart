import '../../core/utils/result.dart';
import '../entities/delivery_photo.dart';
import '../entities/stops_failure.dart';
import '../repositories/photos_repository.dart';
import '../repositories/stops_repository.dart';

class GetLastDeliveryPhotos {
  const GetLastDeliveryPhotos(this._repository);

  final PhotosRepository _repository;

  Future<Result<List<DeliveryPhoto>, StopsFailure>> call(
    String stopId, {
    CancelSignal? cancel,
  }) => _repository.lastDeliveryPhotos(stopId, cancel: cancel);
}

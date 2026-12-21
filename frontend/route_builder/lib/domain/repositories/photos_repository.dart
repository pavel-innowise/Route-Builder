import '../../core/utils/result.dart';
import '../entities/delivery_photo.dart';
import '../entities/stops_failure.dart';
import 'stops_repository.dart';

/// Photos from the last delivery (contracts/instructions-api.md).
abstract interface class PhotosRepository {
  Future<Result<List<DeliveryPhoto>, StopsFailure>> lastDeliveryPhotos(
    String stopId, {
    CancelSignal? cancel,
  });
}

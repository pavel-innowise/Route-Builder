import '../../core/utils/app_logger.dart';
import '../../domain/entities/delivery_photo.dart';
import '../../domain/entities/photo_tag.dart';
import '../models/photos_dto.dart';

/// DTO → [DeliveryPhoto] (contracts/instructions-api.md, photos table).
abstract final class PhotoMapper {
  static List<DeliveryPhoto> toDomain(String stopId, PhotosResponseDto dto) {
    final out = <DeliveryPhoto>[];
    var skipped = 0;
    for (final item in dto.items) {
      final id = item.id;
      if (id == null) {
        skipped++;
        continue;
      }
      out.add(
        DeliveryPhoto(
          id: id,
          imageUrl: imageUrl(item.url),
          tag: PhotoTag.fromRaw(item.tag),
          width: item.width,
          height: item.height,
        ),
      );
    }
    if (skipped > 0) {
      AppLogger.warn('photos for $stopId: skipped $skipped item(s) without id');
    }
    return out;
  }

  /// An absolute `http(s)` URL, or `null` (D15).
  static Uri? imageUrl(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || !uri.hasAuthority) return null;
    return uri.scheme == 'http' || uri.scheme == 'https' ? uri : null;
  }
}

import '../../core/utils/app_logger.dart';
import '../../domain/entities/stop.dart';
import '../../domain/entities/stops_page.dart';
import '../models/stop_dto.dart';
import '../models/stops_page_dto.dart';

/// Explicit DTO → domain mapping (data-model.md › Mapping).
abstract final class StopMapper {
  /// Returns `null` when a required field (`id`, `name`) is missing or empty.
  static Stop? toDomain(StopDto dto) {
    final id = dto.id;
    final name = dto.name?.trim();
    if (id == null || id.isEmpty || name == null || name.isEmpty) return null;
    String? optional(String? v) => (v == null || v.trim().isEmpty) ? null : v;
    return Stop(
      id: id,
      name: name,
      address: optional(dto.address),
      phone: optional(dto.phone),
      zone: optional(dto.zone),
      packagesMax: dto.packagesMax,
    );
  }

  static StopsPage pageToDomain(
    StopsPageDto dto, {
    required int page,
    required int pageSize,
  }) {
    final stops = <Stop>[];
    var dropped = 0;
    for (final item in dto.items) {
      final stop = toDomain(item);
      if (stop == null) {
        dropped++;
      } else {
        stops.add(stop);
      }
    }
    if (dropped > 0) {
      // Counts only: never log personal data.
      AppLogger.warn(
        'stops page $page: $dropped record(s) left out (missing id or name)',
      );
    }
    return StopsPage(
      items: List.unmodifiable(stops),
      page: page,
      pageSize: pageSize,
      reportedTotal: dto.total,
      // Raw item count, before validation or de-duplication (D3, D4).
      isLastPage: dto.items.length < pageSize,
      droppedInvalid: dropped,
    );
  }
}

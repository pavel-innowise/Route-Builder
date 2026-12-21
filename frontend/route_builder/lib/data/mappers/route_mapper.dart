import '../../domain/entities/created_route.dart';
import '../../domain/entities/notify_outcome.dart';
import '../../domain/entities/route_submission.dart';
import '../models/notify_dto.dart';
import '../models/route_dto.dart';

/// Explicit DTO → domain mapping for routes (contracts/instructions-api.md).
abstract final class RouteMapper {
  static CreateRouteRequestDto toRequest(List<RouteSubmissionStop> stops) =>
      CreateRouteRequestDto([
        for (final s in stops)
          (
            stopId: s.stopId,
            packages: s.packages,
            instructions: s.instructions,
          ),
      ]);

  /// Throws [FormatException] when `id` is missing or empty.
  static CreatedRoute toCreatedRoute(CreatedRouteDto dto) {
    final id = dto.id;
    if (id == null || id.isEmpty) {
      throw const FormatException('route response has no id');
    }
    return CreatedRoute(
      id: id,
      status: dto.status,
      echoedStops: [
        for (final s in dto.stops ?? const <RouteStopEchoDto>[])
          if (s.stopId != null && s.stopId!.isNotEmpty)
            RouteSubmissionStop(
              stopId: s.stopId!,
              packages: (s.packages ?? 1) < 1 ? 1 : (s.packages ?? 1),
              instructions: s.instructions ?? '',
            ),
      ],
    );
  }

  /// `sent` only for the requested stop; anything unexpected is unknown.
  static NotifyOutcome toOutcome(NotifyResponseDto dto, String requestedId) {
    if (!dto.isObject) return const NotifyUnknown('body is not an object');
    if (dto.stopId != requestedId) {
      return const NotifyUnknown('stop_id does not match the request');
    }
    return switch (dto.status) {
      'sent' => NotifySent(
        dto.sentAt == null ? null : DateTime.tryParse(dto.sentAt!),
      ),
      'failed' => NotifyRejected(dto.reason),
      _ => const NotifyUnknown('unexpected status'),
    };
  }
}

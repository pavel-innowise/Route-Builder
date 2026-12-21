/// `200` body of `POST /v1/routes/{id}/notify`, parsed leniently
/// (data-model.md › NotifyResponseDto).
final class NotifyResponseDto {
  const NotifyResponseDto({
    this.isObject = true,
    this.stopId,
    this.status,
    this.reason,
    this.sentAt,
    this.attempts,
    this.deliveries,
  });

  factory NotifyResponseDto.fromJson(Object? json) {
    if (json is! Map) return const NotifyResponseDto(isObject: false);
    String? str(Object? v) => v is String ? v : null;
    int? num(Object? v) => v is int ? v : null;
    return NotifyResponseDto(
      stopId: str(json['stop_id']),
      status: str(json['status']),
      reason: str(json['reason']),
      sentAt: str(json['sent_at']),
      attempts: num(json['attempts']),
      deliveries: num(json['deliveries']),
    );
  }

  final bool isObject;
  final String? stopId;
  final String? status;
  final String? reason;
  final String? sentAt;
  final int? attempts;
  final int? deliveries;
}

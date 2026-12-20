/// Tolerant DTO for one `GET /v1/stops` item (data-model.md › StopDto).
///
/// Every field is read with a type check; no unsafe casts. Validity of
/// required fields is decided by the mapper.
final class StopDto {
  const StopDto({
    this.id,
    this.name,
    this.address,
    this.phone,
    this.zone,
    this.packagesMax,
    this.lastDeliveryAt,
    this.notes,
  });

  /// Parses one raw item. A non-map item yields an empty (invalid) DTO.
  factory StopDto.fromJson(Object? json) {
    if (json is! Map) return const StopDto();
    String? str(Object? v) => v is String ? v : null;
    return StopDto(
      id: str(json['id']),
      name: str(json['name']),
      address: str(json['address']),
      phone: str(json['phone']),
      zone: str(json['zone']),
      packagesMax: parsePackagesMax(json['packages_max']),
      lastDeliveryAt: json['last_delivery_at'],
      notes: json['notes'],
    );
  }

  final String? id;
  final String? name;
  final String? address;
  final String? phone;
  final String? zone;

  /// Positive whole number, or `null` when missing or invalid (D7, R5).
  final int? packagesMax;

  /// Raw; three formats seen (D8). Not mapped on this screen.
  final Object? lastDeliveryAt;

  /// Raw; may be `null` (D9). Not mapped on this screen.
  final Object? notes;

  static int? parsePackagesMax(Object? raw) {
    if (raw is bool) return null;
    if (raw is int) return raw > 0 ? raw : null;
    if (raw is double) {
      if (raw.isFinite && raw == raw.truncateToDouble() && raw > 0) {
        return raw.toInt();
      }
      return null;
    }
    if (raw is String) {
      final v = int.tryParse(raw.trim());
      return v != null && v > 0 ? v : null;
    }
    return null;
  }
}

/// `POST /v1/routes` request (contracts/instructions-api.md).
final class CreateRouteRequestDto {
  const CreateRouteRequestDto(this.stops);

  final List<({String stopId, int packages, String instructions})> stops;

  Map<String, Object?> toJson() => <String, Object?>{
    'stops': [
      for (final s in stops)
        <String, Object?>{
          'stop_id': s.stopId,
          'packages': s.packages,
          'instructions': s.instructions,
        },
    ],
  };
}

/// One echoed stop in the `201` body. Every field is optional.
final class RouteStopEchoDto {
  const RouteStopEchoDto({this.stopId, this.packages, this.instructions});

  factory RouteStopEchoDto.fromJson(Object? json) {
    if (json is! Map) return const RouteStopEchoDto();
    final p = json['packages'];
    return RouteStopEchoDto(
      stopId: json['stop_id'] is String ? json['stop_id'] as String : null,
      packages: p is int ? p : (p is String ? int.tryParse(p) : null),
      instructions: json['instructions'] is String
          ? json['instructions'] as String
          : null,
    );
  }

  final String? stopId;
  final int? packages;
  final String? instructions;
}

/// `201` body of `POST /v1/routes`, parsed leniently
/// (data-model.md › CreatedRouteDto).
final class CreatedRouteDto {
  const CreatedRouteDto({this.id, this.status, this.stops});

  /// Throws [FormatException] when the body is not a JSON object.
  factory CreatedRouteDto.fromJson(Object? json) {
    if (json is! Map) {
      throw const FormatException('route response is not an object');
    }
    final rawStops = json['stops'];
    return CreatedRouteDto(
      id: json['id'] is String ? json['id'] as String : null,
      status: json['status'] is String ? json['status'] as String : null,
      stops: rawStops is List
          ? [for (final s in rawStops) RouteStopEchoDto.fromJson(s)]
          : null,
    );
  }

  final String? id;
  final String? status;

  /// `null` when missing or not a list: the echo check is skipped.
  final List<RouteStopEchoDto>? stops;
}

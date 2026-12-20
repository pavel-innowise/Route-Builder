import 'stop_dto.dart';

/// Tolerant DTO for the `GET /v1/stops` envelope (data-model.md › StopsPageDto).
final class StopsPageDto {
  const StopsPageDto({
    required this.items,
    this.total,
    this.page,
    this.pageSize,
    this.hasMore,
    this.totalPages,
  });

  /// Throws [FormatException] when the body is not an object or `items` has
  /// the wrong type. `items: null` (search without results, D6) is empty.
  factory StopsPageDto.fromJson(Object? body) {
    if (body is! Map) {
      throw const FormatException('stops response is not a JSON object');
    }
    final rawItems = body['items'];
    final List<Object?> list;
    if (rawItems == null) {
      list = const <Object?>[];
    } else if (rawItems is List) {
      list = rawItems;
    } else {
      throw const FormatException('stops response "items" is not a list');
    }
    int? asInt(Object? v) => v is int ? v : null;
    return StopsPageDto(
      items: list.map(StopDto.fromJson).toList(growable: false),
      total: asInt(body['total']),
      page: asInt(body['page']),
      pageSize: asInt(body['page_size']),
      hasMore: body['has_more'] is bool ? body['has_more'] as bool : null,
      totalPages: asInt(body['total_pages']),
    );
  }

  final List<StopDto> items;

  /// Provisional only; one too high (D2).
  final int? total;

  /// Logged only; never drive behavior (D3, D4).
  final int? page;
  final int? pageSize;
  final bool? hasMore;
  final int? totalPages;
}

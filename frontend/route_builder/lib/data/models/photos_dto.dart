/// One item of `GET /v1/stops/{id}/photos` (data-model.md ›
/// DeliveryPhotoDto). Parsing is lenient: wrong types become `null`.
class DeliveryPhotoDto {
  const DeliveryPhotoDto({
    this.id,
    this.url,
    this.tag,
    this.width,
    this.height,
  });

  factory DeliveryPhotoDto.fromJson(Object? json) {
    if (json is! Map) return const DeliveryPhotoDto();
    final id = json['id'];
    final url = json['url'];
    final tag = json['tag'];
    return DeliveryPhotoDto(
      id: id is String && id.isNotEmpty ? id : null,
      url: url is String ? url : null,
      tag: tag is String ? tag : null,
      width: _int(json['width']),
      height: _int(json['height']),
    );
  }

  final String? id;
  final String? url;
  final String? tag;
  final int? width;
  final int? height;

  static int? _int(Object? v) {
    final n = switch (v) {
      final int i => i,
      final double d when d == d.roundToDouble() => d.toInt(),
      final String s => int.tryParse(s.trim()),
      _ => null,
    };
    return n != null && n > 0 ? n : null;
  }
}

/// The photos response (data-model.md › PhotosResponseDto).
class PhotosResponseDto {
  const PhotosResponseDto(this.items);

  /// Throws [FormatException] when the body is not an object or `items` is
  /// neither a list nor `null`.
  factory PhotosResponseDto.fromJson(Object? json) {
    if (json is! Map) {
      throw const FormatException('photos: body is not an object');
    }
    final items = json['items'];
    if (items == null) return const PhotosResponseDto([]);
    if (items is! List) {
      throw const FormatException('photos: items is not a list');
    }
    return PhotosResponseDto([
      for (final i in items) DeliveryPhotoDto.fromJson(i),
    ]);
  }

  final List<DeliveryPhotoDto> items;
}

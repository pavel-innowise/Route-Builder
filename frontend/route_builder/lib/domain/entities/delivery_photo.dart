import 'photo_tag.dart';

/// A photo from the last delivery to a stop (data-model.md › DeliveryPhoto).
class DeliveryPhoto {
  const DeliveryPhoto({
    required this.id,
    this.imageUrl,
    this.tag,
    this.width,
    this.height,
  });

  final String id;

  /// `null` when the server sent no usable `http(s)` URL (D15): the tile
  /// shows the "no image" state.
  final Uri? imageUrl;
  final PhotoTag? tag;
  final int? width;
  final int? height;

  @override
  bool operator ==(Object other) =>
      other is DeliveryPhoto &&
      other.id == id &&
      other.imageUrl == imageUrl &&
      other.tag == tag &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(id, imageUrl, tag, width, height);

  @override
  String toString() => 'DeliveryPhoto($id, $imageUrl, $tag)';
}

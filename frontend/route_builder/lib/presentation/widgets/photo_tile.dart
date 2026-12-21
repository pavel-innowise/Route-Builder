import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/delivery_photo.dart';
import '../../domain/entities/photo_tag.dart';
import '../../domain/usecases/load_photo_image.dart';
import '../components/striped_placeholder.dart';

/// An [ImageProvider] keyed by URL whose bytes come from [LoadPhotoImage], so
/// photos go through the shared HTTP client and still use [ImageCache]
/// (research R8; never `Image.network`).
@immutable
class RepositoryImageProvider extends ImageProvider<RepositoryImageProvider> {
  const RepositoryImageProvider(this.url, this._load);

  final Uri url;
  final LoadPhotoImage _load;

  @override
  Future<RepositoryImageProvider> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<RepositoryImageProvider>(this);

  @override
  ImageStreamCompleter loadImage(
    RepositoryImageProvider key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(
    codec: _codec(decode),
    scale: 1,
    debugLabel: url.toString(),
  );

  Future<ui.Codec> _codec(ImageDecoderCallback decode) async {
    final result = await _load(url);
    switch (result) {
      case Ok(value: final bytes):
        final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
        return decode(buffer);
      case Err(error: final failure):
        // Evict so a later build can try again.
        scheduleMicrotask(
          () => PaintingBinding.instance.imageCache.evict(this),
        );
        throw StateError('photo not loaded: ${failure.runtimeType}');
    }
  }

  @override
  bool operator ==(Object other) =>
      other is RepositoryImageProvider && other.url == url;

  @override
  int get hashCode => url.hashCode;
}

/// Builds the [ImageProvider] for a photo URL. Tests provide an in-memory
/// one.
class PhotoImageFactory {
  const PhotoImageFactory(this.create);

  /// The app's factory: bytes through [LoadPhotoImage].
  factory PhotoImageFactory.repository(LoadPhotoImage load) =>
      PhotoImageFactory((url) => RepositoryImageProvider(url, load));

  final ImageProvider Function(Uri url) create;
}

/// One 60 px photo tile (research R8): the image covers the tile, the
/// striped pattern shows while it loads, the design's "no image" tile shows
/// when there is no URL or the image fails, and a label strip names the tag.
class PhotoTile extends StatelessWidget {
  const PhotoTile({super.key, required this.photo, required this.width});

  final DeliveryPhoto photo;
  final double width;

  static String? labelOf(PhotoTag? tag) => switch (tag) {
    PhotoTag.entrance => AppStrings.photoEntrance,
    PhotoTag.parking => AppStrings.photoParking,
    PhotoTag.backDoor => AppStrings.photoBackDoor,
    null => null,
  };

  @override
  Widget build(BuildContext context) {
    final label = labelOf(photo.tag);
    final url = photo.imageUrl;
    final Widget content;
    if (url == null) {
      content = const NoImageTile();
    } else {
      content = Image(
        image: context.read<PhotoImageFactory>().create(url),
        fit: BoxFit.cover,
        width: width,
        height: AppSpacing.photoTileHeight,
        gaplessPlayback: true,
        frameBuilder: (context, child, frame, sync) =>
            frame == null && !sync ? const StripedPlaceholder() : child,
        errorBuilder: (context, error, stack) => const NoImageTile(),
      );
    }
    return Semantics(
      image: true,
      label: label ?? AppStrings.photo,
      child: ExcludeSemantics(
        child: SizedBox(
          width: width,
          height: AppSpacing.photoTileHeight,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.r8),
            child: Stack(
              fit: StackFit.expand,
              children: [
                content,
                if (label != null)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      color: AppColors.photoLabelScrim,
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppTypography.photoLabel,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The design's "no image" tile: white, `border` outline, faded camera.
class NoImageTile extends StatelessWidget {
  const NoImageTile({super.key});

  static const Key tileKey = Key('instructions.photo.noImage');

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: tileKey,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.r8),
        border: Border.all(color: AppColors.border),
      ),
      child: const Center(
        child: Opacity(
          opacity: 0.4,
          child: Icon(
            Icons.photo_camera_outlined,
            size: 22,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

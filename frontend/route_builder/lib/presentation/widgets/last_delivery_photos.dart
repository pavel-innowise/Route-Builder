import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../components/striped_placeholder.dart';
import '../providers/last_delivery_photos_provider.dart';
import 'photo_tile.dart';

/// "Photos from the last delivery" (FR-011–FR-014, research R8): loading,
/// loaded, empty and error states. Tiles are `(rowWidth − 12) / 3` wide;
/// more than three scroll horizontally.
class LastDeliveryPhotos extends StatelessWidget {
  const LastDeliveryPhotos({super.key, required this.stopId});

  final String stopId;

  static Key blockKey(String id) => Key('instructions.card.$id.photos');
  static Key tileKey(String id, int i) =>
      Key('instructions.card.$id.photos.$i');
  static Key retryKey(String id) => Key('instructions.card.$id.photos.retry');
  static Key loadingKey(String id) =>
      Key('instructions.card.$id.photos.loading');

  @override
  Widget build(BuildContext context) {
    final state = context.select<LastDeliveryPhotosProvider, PhotosState?>(
      (p) => p.stateOf(stopId),
    );
    return Column(
      key: blockKey(stopId),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          AppStrings.photosFromLastDelivery,
          style: AppTypography.cardSectionLabel,
        ),
        const SizedBox(height: AppSpacing.gap6),
        LayoutBuilder(
          builder: (context, constraints) {
            final tile = (constraints.maxWidth - 2 * AppSpacing.gap6) / 3;
            return switch (state) {
              null || PhotosLoading() => _Loading(stopId: stopId, tile: tile),
              PhotosLoaded(:final photos) => _Row(
                stopId: stopId,
                tile: tile,
                children: [
                  for (final p in photos) PhotoTile(photo: p, width: tile),
                ],
              ),
              PhotosEmpty() => const _Message(text: AppStrings.noPhotos),
              PhotosFailed() => _Failed(stopId: stopId),
            };
          },
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.stopId,
    required this.tile,
    required this.children,
  });

  final String stopId;
  final double tile;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSpacing.photoTileHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: children.length > 3
            ? const ClampingScrollPhysics()
            : const NeverScrollableScrollPhysics(),
        itemCount: children.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.gap6),
        itemBuilder: (context, i) => KeyedSubtree(
          key: LastDeliveryPhotos.tileKey(stopId, i),
          child: children[i],
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.stopId, required this.tile});

  final String stopId;
  final double tile;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppStrings.photosFromLastDelivery,
      child: ExcludeSemantics(
        child: Row(
          key: LastDeliveryPhotos.loadingKey(stopId),
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.gap6),
              SizedBox(
                width: tile,
                height: AppSpacing.photoTileHeight,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.r8),
                  child: const StripedPlaceholder(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: AppSpacing.photoTileHeight,
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(text, style: AppTypography.photosMessage),
    ),
  );
}

class _Failed extends StatelessWidget {
  const _Failed({required this.stopId});

  final String stopId;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSpacing.photoTileHeight,
      child: Row(
        children: [
          Flexible(
            child: Text(
              AppStrings.photosFailed,
              style: AppTypography.photosMessage,
            ),
          ),
          const SizedBox(width: AppSpacing.gap6),
          Semantics(
            button: true,
            child: GestureDetector(
              key: LastDeliveryPhotos.retryKey(stopId),
              behavior: HitTestBehavior.opaque,
              onTap: () =>
                  context.read<LastDeliveryPhotosProvider>().retry(stopId),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    AppStrings.retry,
                    style: AppTypography.photosRetry,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

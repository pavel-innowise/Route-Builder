import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/entities/selected_stop.dart';
import '../components/quantity_pill.dart';

/// Horizontal strip of selected stops above Continue (FR-034, FR-035).
/// Entries use the selection's snapshot, so stops that are not currently
/// loaded still show.
class SelectedStopsPanel extends StatelessWidget {
  const SelectedStopsPanel({
    super.key,
    required this.items,
    required this.onRemove,
  });

  final List<SelectedStop> items;
  final ValueChanged<String> onRemove;

  static const Key panelKey = Key('stops.selected.panel');
  static Key removeKey(String id) => Key('stops.selected.$id.remove');

  @override
  Widget build(BuildContext context) {
    return Column(
      key: panelKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            0,
            AppSpacing.screenHorizontal,
            AppSpacing.gap8,
          ),
          child: Row(
            children: [
              Flexible(
                child: Text(
                  AppStrings.selectedStops,
                  style: AppTypography.selectedTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.gap6),
              Text(
                '${items.length}',
                style: AppTypography.selectedTitle.copyWith(
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            0,
            AppSpacing.screenHorizontal,
            AppSpacing.gap10,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.gap8),
                _SelectedCard(
                  item: items[i],
                  onRemove: () => onRemove(items[i].stop.id),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SelectedCard extends StatelessWidget {
  const _SelectedCard({required this.item, required this.onRemove});

  final SelectedStop item;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return IntrinsicWidth(
      child: Container(
        constraints: const BoxConstraints(
          minWidth: AppSpacing.selectedCardMinWidth,
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.gap10,
          AppSpacing.gap8,
          0,
          AppSpacing.gap8,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(AppRadii.r12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.gap10),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSpacing.selectedCardNameMaxWidth,
                ),
                child: Text(
                  item.stop.name,
                  style: AppTypography.selectedCardName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.gap6),
            Row(
              children: [
                QuantityPill(packages: item.packages, outlined: false),
                const Spacer(),
                const SizedBox(width: AppSpacing.gap8),
                Semantics(
                  button: true,
                  label: '${AppStrings.removeStop} ${item.stop.name}',
                  excludeSemantics: true,
                  onTap: onRemove,
                  child: GestureDetector(
                    key: SelectedStopsPanel.removeKey(item.stop.id),
                    behavior: HitTestBehavior.opaque,
                    onTap: onRemove,
                    child: SizedBox(
                      width: 32,
                      height: 24,
                      // An icon, not the "✕" character: the app fonts have
                      // no such glyph, so it would depend on system fallback.
                      child: Center(
                        child: Icon(
                          Icons.close_rounded,
                          size: AppTypography.selectedCardRemove.fontSize,
                          color: AppTypography.selectedCardRemove.color,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

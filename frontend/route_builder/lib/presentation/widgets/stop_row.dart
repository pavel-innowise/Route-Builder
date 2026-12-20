import 'package:flutter/rendering.dart' show RenderDecoratedBox;
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/entities/stop.dart';
import '../components/quantity_pill.dart';
import '../components/selection_checkbox.dart';
import '../components/stop_avatar.dart';
import 'highlighted_text.dart';

/// One stop row, following the design: checkbox, initials avatar, name and
/// address, and on the right the phone (unselected) or the "N×" package pill
/// (selected). Tapping the pill opens the package popover.
class StopRow extends StatelessWidget {
  const StopRow({
    super.key,
    required this.stop,
    required this.packages,
    required this.onTap,
    this.onEditPackages,
    this.query = '',
    this.card = false,
  });

  final Stop stop;

  /// Saved package count, or `null` when the stop is not selected.
  final int? packages;
  final VoidCallback? onTap;

  /// Called with the row's on-screen rectangle.
  final ValueChanged<Rect>? onEditPackages;
  final String query;

  /// Lifted card variant shown above the popover scrim.
  final bool card;

  static Key rowKey(String id) => Key('stops.row.$id');
  static Key badgeKey(String id) => Key('stops.row.$id.badge');

  bool get selected => packages != null;

  /// Caps the phone or pill at 40 % of the row so large text or narrow
  /// screens shrink or ellipsize it instead of overflowing.
  Widget _trailing(BoxConstraints constraints, Widget child) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.4),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final address = stop.address;
    final phone = stop.phone;
    final content = LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          SelectionCheckbox(checked: selected),
          const SizedBox(width: AppSpacing.gap12),
          // Text children are excluded: the row's own label already reads
          // them, so a screen reader would otherwise say everything twice.
          ExcludeSemantics(child: StopAvatar(stop: stop)),
          const SizedBox(width: AppSpacing.gap12),
          Expanded(
            child: ExcludeSemantics(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HighlightedText(
                    stop.name,
                    query: query,
                    style: AppTypography.rowName,
                  ),
                  if (address != null)
                    HighlightedText(
                      address,
                      query: query,
                      style: AppTypography.rowAddress,
                    ),
                ],
              ),
            ),
          ),
          if (selected) ...[
            const SizedBox(width: AppSpacing.gap12),
            _trailing(
              constraints,
              FittedBox(
                fit: BoxFit.scaleDown,
                child: _PillButton(
                  stopId: stop.id,
                  packages: packages!,
                  onTap: onEditPackages,
                ),
              ),
            ),
          ] else if (phone != null) ...[
            const SizedBox(width: AppSpacing.gap12),
            _trailing(
              constraints,
              ExcludeSemantics(
                child: HighlightedText(
                  phone,
                  query: query,
                  phone: true,
                  style: AppTypography.rowPhone,
                  textDirection: TextDirection.ltr,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    final semanticsLabel = [
      stop.name,
      ?address,
      if (selected) AppStrings.packages(packages!) else ?phone,
    ].join(', ');

    return Semantics(
      key: card ? null : rowKey(stop.id),
      button: true,
      selected: selected,
      label: semanticsLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.rowLeadingInset,
            AppSpacing.rowVertical,
            AppSpacing.screenHorizontal,
            AppSpacing.rowVertical,
          ),
          decoration: card
              ? BoxDecoration(
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(AppRadii.r12),
                )
              : BoxDecoration(
                  color: selected ? AppColors.primaryTint : AppColors.surface,
                  border: const Border(
                    bottom: BorderSide(color: AppColors.border),
                  ),
                ),
          child: content,
        ),
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.stopId,
    required this.packages,
    required this.onTap,
  });

  final String stopId;
  final int packages;
  final ValueChanged<Rect>? onTap;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? open = onTap == null
        ? null
        : () {
            // Anchor on the whole row so the popover can lift it.
            final row = context
                .findAncestorRenderObjectOfType<RenderDecoratedBox>();
            final box = row ?? context.findRenderObject()! as RenderBox;
            final origin = box.localToGlobal(Offset.zero);
            onTap!(origin & box.size);
          };
    return Semantics(
      button: true,
      label: '${AppStrings.numberOfPackages}: $packages',
      excludeSemantics: true,
      onTap: open,
      child: GestureDetector(
        key: StopRow.badgeKey(stopId),
        behavior: HitTestBehavior.opaque,
        onTap: open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.avatar,
            minWidth: AppSpacing.minTapTarget,
          ),
          child: Center(child: QuantityPill(packages: packages)),
        ),
      ),
    );
  }
}

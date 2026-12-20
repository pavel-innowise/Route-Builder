import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/entities/selection_mode.dart';

/// One stop / Multi-stop route segmented control (FR-009, FR-010).
class ModeSwitch extends StatelessWidget {
  const ModeSwitch({super.key, required this.mode, required this.onChanged});

  final SelectionMode mode;
  final ValueChanged<SelectionMode> onChanged;

  static const Key oneStopKey = Key('stops.mode.oneStop');
  static const Key multiStopKey = Key('stops.mode.multiStop');

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.gap4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadii.r12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _Segment(
              key: oneStopKey,
              title: AppStrings.modeOneStop,
              subtitle: AppStrings.modeOneStopSubtitle,
              active: mode == SelectionMode.oneStop,
              onTap: () => onChanged(SelectionMode.oneStop),
            ),
          ),
          Expanded(
            child: _Segment(
              key: multiStopKey,
              title: AppStrings.modeMultiStop,
              subtitle: AppStrings.modeMultiStopSubtitle,
              active: mode == SelectionMode.multiStop,
              showNewBadge: true,
              onTap: () => onChanged(SelectionMode.multiStop),
            ),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    super.key,
    required this.title,
    required this.subtitle,
    required this.active,
    required this.onTap,
    this.showNewBadge = false,
  });

  final String title;
  final String subtitle;
  final bool active;
  final bool showNewBadge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = active ? AppColors.surface : null;
    return Semantics(
      button: true,
      selected: active,
      label: '$title, $subtitle',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.gap8,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: active ? AppColors.primary : null,
                borderRadius: BorderRadius.circular(AppRadii.r9),
              ),
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      title,
                      style: AppTypography.modeTitle.copyWith(color: fg),
                      maxLines: 1,
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      subtitle,
                      style: AppTypography.modeSubtitle.copyWith(color: fg),
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ),
            if (showNewBadge)
              Positioned(
                top: -2,
                left: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.gap6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.highlight,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    AppStrings.badgeNew,
                    style: AppTypography.badgeNew,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// The Route Builder app icon/logo mark. The design draws it with shapes
/// (a ring with a dot on a teal tile), so it is drawn natively instead of
/// shipped as an image asset (tasks T005, docs/decisions.md).
class RouteBuilderMark extends StatelessWidget {
  const RouteBuilderMark({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact
        ? AppSpacing.headerIconCompact
        : AppSpacing.headerIconLarge;
    final ring = compact ? 11.0 : 18.0;
    final ringWidth = compact ? 1.6 : 2.0;
    return Semantics(
      label: 'Route Builder',
      image: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(
            compact ? AppRadii.r8 : AppRadii.r11,
          ),
        ),
        alignment: Alignment.center,
        child: Container(
          width: ring,
          height: ring,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.surface, width: ringWidth),
          ),
          alignment: Alignment.center,
          child: compact
              ? null
              : Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                ),
        ),
      ),
    );
  }
}

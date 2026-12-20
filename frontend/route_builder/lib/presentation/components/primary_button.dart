import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Filled teal button. Disabled style from the design's "Continue (0 stops)".
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = AppSpacing.continueHeight,
    this.large = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final radius = large ? AppRadii.r12 : AppRadii.r11;
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Container(
          constraints: BoxConstraints(minHeight: height),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gap12),
          decoration: BoxDecoration(
            color: enabled ? AppColors.primary : AppColors.buttonDisabled,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: large
                ? (enabled
                      ? AppTypography.buttonLarge
                      : AppTypography.buttonLargeDisabled)
                : AppTypography.buttonSmall,
          ),
        ),
      ),
    );
  }
}

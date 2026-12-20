import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// "12×" package pill. [outlined] is the row variant (white with a teal
/// border); otherwise the tinted variant used in the selected-stops panel.
class QuantityPill extends StatelessWidget {
  const QuantityPill({super.key, required this.packages, this.outlined = true});

  final int packages;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: outlined
          ? const EdgeInsets.symmetric(horizontal: 10, vertical: 3)
          : const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: outlined ? AppColors.surface : AppColors.primaryTint,
        border: outlined ? Border.all(color: AppColors.primary) : null,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        AppStrings.quantity(packages),
        style: outlined
            ? AppTypography.quantityPill
            : AppTypography.quantityPillSmall,
        textDirection: TextDirection.ltr,
      ),
    );
  }
}

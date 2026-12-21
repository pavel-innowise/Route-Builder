import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// The dark area revealed under a card swiped right (design state 7,
/// research R6): radius 16, `removeArea`, "Remove from route" in the left
/// 150 px.
class RemoveFromRouteBackground extends StatelessWidget {
  const RemoveFromRouteBackground({super.key});

  static const Key areaKey = Key('instructions.removeArea');

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: areaKey,
      decoration: BoxDecoration(
        color: AppColors.removeArea,
        borderRadius: BorderRadius.circular(AppRadii.r16),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          width: AppSpacing.removeLabelWidth,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            AppStrings.removeFromRoute,
            style: AppTypography.removeLabel,
          ),
        ),
      ),
    );
  }
}

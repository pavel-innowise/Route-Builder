import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Pinned "Finish instructions" button (FR-006). [busy] shows a spinner and
/// disables it (FR-037, FR-040). [label] overrides the text (e.g. a retry
/// countdown).
class FinishButtonBar extends StatelessWidget {
  const FinishButtonBar({
    super.key,
    required this.onPressed,
    this.busy = false,
    this.label,
  });

  final VoidCallback? onPressed;
  final bool busy;
  final String? label;

  static const Key buttonKey = Key('instructions.finish');

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.bottomBarTop,
        AppSpacing.screenHorizontal,
        // Design: 12 px, or the home-indicator area (34 px) when larger.
        bottom > AppSpacing.bottomBarBottom
            ? bottom
            : AppSpacing.bottomBarBottom,
      ),
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label ?? AppStrings.finishInstructions,
        onTap: enabled ? onPressed : null,
        excludeSemantics: true,
        child: GestureDetector(
          key: buttonKey,
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? onPressed : null,
          child: Container(
            height: AppSpacing.continueHeight,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: busy || enabled
                  ? AppColors.primary
                  : AppColors.buttonDisabled,
              borderRadius: BorderRadius.circular(AppRadii.r12),
            ),
            child: busy
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.surface,
                    ),
                  )
                : Text(
                    label ?? AppStrings.finishInstructions,
                    style: enabled
                        ? AppTypography.buttonLarge
                        : AppTypography.buttonLargeDisabled,
                  ),
          ),
        ),
      ),
    );
  }
}

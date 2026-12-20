import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Stops / Instructions tabs. Instructions works like Continue (FR-006–FR-008).
class StopsTabs extends StatelessWidget {
  const StopsTabs({super.key, required this.onInstructions});

  /// `null` when no stop is selected (tab unavailable).
  final VoidCallback? onInstructions;

  static const Key stopsKey = Key('stops.tab.stops');
  static const Key instructionsKey = Key('stops.tab.instructions');

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              key: stopsKey,
              selected: true,
              button: true,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.tabHeight,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(AppStrings.tabStops, style: AppTypography.tabActive),
                    const Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: ColoredBox(
                        color: AppColors.primary,
                        child: SizedBox(height: AppSpacing.tabIndicator),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              button: true,
              enabled: onInstructions != null,
              child: GestureDetector(
                key: instructionsKey,
                behavior: HitTestBehavior.opaque,
                onTap: onInstructions,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSpacing.tabHeight,
                  ),
                  child: Center(
                    child: Text(
                      AppStrings.tabInstructions,
                      style: AppTypography.tabInactive,
                    ),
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

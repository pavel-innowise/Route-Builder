import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/entities/instructions_args.dart';
import '../components/quantity_pill.dart';

/// Placeholder for Screen 2 (out of scope). It only proves the hand-off.
class InstructionsPlaceholderScreen extends StatelessWidget {
  const InstructionsPlaceholderScreen({super.key, required this.args});

  final InstructionsArgs args;

  static const Key screenKey = Key('instructions.placeholder');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: screenKey,
      backgroundColor: AppColors.screenBackground,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        title: Text(
          AppStrings.tabInstructions,
          style: AppTypography.headerTitleCompact,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        children: [
          Text(
            AppStrings.stops(args.stops.length),
            style: AppTypography.headerStats,
          ),
          const SizedBox(height: AppSpacing.gap8),
          for (final s in args.stops)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.gap6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.name,
                      style: AppTypography.rowName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  QuantityPill(packages: s.packages),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

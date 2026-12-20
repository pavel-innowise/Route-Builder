import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Letter header between groups (grey band in the design).
class StopsGroupHeader extends StatelessWidget {
  const StopsGroupHeader({super.key, required this.letter});

  final String letter;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
          vertical: AppSpacing.gap6,
        ),
        child: Text(letter, style: AppTypography.groupHeader, maxLines: 1),
      ),
    );
  }
}

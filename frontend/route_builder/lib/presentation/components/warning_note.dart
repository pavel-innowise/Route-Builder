import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// "!" circle plus a message, as in design state 6.
class WarningNote extends StatelessWidget {
  const WarningNote({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: AppSpacing.warningIcon,
          height: AppSpacing.warningIcon,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.warning,
            shape: BoxShape.circle,
          ),
          child: ExcludeSemantics(
            child: Text('!', style: AppTypography.warningIcon),
          ),
        ),
        const SizedBox(width: AppSpacing.gap8),
        Expanded(child: Text(message, style: AppTypography.warning)),
      ],
    );
  }
}

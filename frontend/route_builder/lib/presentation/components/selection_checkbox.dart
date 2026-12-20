import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// The 23 px square checkbox at the start of each row.
class SelectionCheckbox extends StatelessWidget {
  const SelectionCheckbox({super.key, required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSpacing.checkbox,
      height: AppSpacing.checkbox,
      decoration: BoxDecoration(
        color: checked ? AppColors.primary : AppColors.surface,
        border: checked
            ? null
            : Border.all(color: AppColors.checkboxBorder, width: 1.5),
        borderRadius: BorderRadius.circular(AppRadii.r6),
      ),
      child: checked
          ? const Icon(Icons.check_rounded, size: 16, color: AppColors.surface)
          : null,
    );
  }
}

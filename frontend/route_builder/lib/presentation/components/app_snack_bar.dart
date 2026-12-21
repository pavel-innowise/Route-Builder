import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// The app's short message (research R12). Not designed; built from tokens
/// (docs/decisions.md).
SnackBar appSnackBar(String message) => SnackBar(
  content: Text(message, style: AppTypography.snackBar),
  backgroundColor: AppColors.textPrimary,
  behavior: SnackBarBehavior.floating,
  margin: const EdgeInsets.fromLTRB(
    AppSpacing.screenHorizontal,
    0,
    AppSpacing.screenHorizontal,
    AppSpacing.continueHeight + AppSpacing.bottomBarTop * 2,
  ),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadii.r12),
  ),
  duration: const Duration(seconds: 3),
);

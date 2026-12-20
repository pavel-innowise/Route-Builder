import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/entities/stop.dart';
import '../../domain/services/stop_sorting.dart';

/// Initials tile — the stop's identifier badge in the design.
class StopAvatar extends StatelessWidget {
  const StopAvatar({super.key, required this.stop});

  final Stop stop;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.avatarPalette;
    return ExcludeSemantics(
      child: Container(
        width: AppSpacing.avatar,
        height: AppSpacing.avatar,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: palette[avatarIndex(stop, palette.length)],
          borderRadius: BorderRadius.circular(AppRadii.r11),
        ),
        child: Text(
          initials(stop),
          style: AppTypography.avatarInitials,
          maxLines: 1,
        ),
      ),
    );
  }
}

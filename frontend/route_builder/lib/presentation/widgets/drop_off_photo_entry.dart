import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../components/dashed_border.dart';

/// "Photo of the drop-off point" (FR-021, spec clarification Q1): a 50 px
/// white row with a dashed 1.5 px border, camera icon, label and chevron. The flow
/// behind it is not designed yet, so [onTap] shows a coming-soon message.
class DropOffPhotoEntry extends StatelessWidget {
  const DropOffPhotoEntry({
    super.key,
    required this.stopId,
    required this.onTap,
  });

  final String stopId;
  final VoidCallback onTap;

  static Key entryKey(String id) => Key('instructions.card.$id.dropOff');

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppStrings.dropOffPhoto,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        key: entryKey(stopId),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DashedBorder(
          color: AppColors.border,
          strokeWidth: 1.5,
          radius: AppRadii.r10,
          child: Container(
            height: AppSpacing.dropOffHeight,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadii.r10),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.photo_camera_outlined,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    AppStrings.dropOffPhoto,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.dropOffLabel,
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(
                  Icons.chevron_right,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

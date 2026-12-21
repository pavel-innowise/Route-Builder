import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Stop name and "{n}×" on one line, then the address (FR-008–FR-010).
class CardHeader extends StatelessWidget {
  const CardHeader({
    super.key,
    required this.stopId,
    required this.name,
    required this.packages,
    required this.address,
    required this.active,
  });

  final String stopId;
  final String name;
  final int packages;
  final String? address;
  final bool active;

  static Key nameKey(String id) => Key('instructions.card.$id.name');
  static Key packagesKey(String id) => Key('instructions.card.$id.packages');
  static Key addressKey(String id) => Key('instructions.card.$id.address');

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.cardHeaderHeight,
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gap12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.r10),
            border: Border.all(
              color: active ? AppColors.primary : AppColors.border,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  key: nameKey(stopId),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.cardName,
                ),
              ),
              const SizedBox(width: AppSpacing.gap10),
              Text(
                AppStrings.quantity(packages),
                key: packagesKey(stopId),
                textDirection: TextDirection.ltr,
                style: AppTypography.cardPackages,
              ),
            ],
          ),
        ),
        if (address != null) ...[
          const SizedBox(height: AppSpacing.cardGapInner),
          Text(
            address!,
            key: addressKey(stopId),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.cardAddress,
          ),
        ],
      ],
    );
  }
}

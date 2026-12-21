import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/entities/selected_stop.dart';
import 'card_header.dart';

/// One stop card (design state 5). The blocks inside are passed in so each
/// can be built and tested on its own. Content scrolls inside the card when
/// large text makes it taller than the card (research R4).
class InstructionCard extends StatelessWidget {
  const InstructionCard({
    super.key,
    required this.stop,
    required this.active,
    this.height = AppSpacing.cardHeight,
    this.photos,
    this.field,
    this.dropOff,
  });

  final SelectedStop stop;
  final bool active;
  final double height;
  final Widget? photos;
  final Widget? field;
  final Widget? dropOff;

  static Key captionKey(String id) => Key('instructions.card.$id.caption');

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpacing.cardGapInner);
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(AppRadii.r16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            offset: Offset(0, 8),
            blurRadius: 24,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.cardPaddingHorizontal,
          AppSpacing.cardPaddingTop,
          AppSpacing.cardPaddingHorizontal,
          AppSpacing.cardPaddingBottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CardHeader(
              stopId: stop.stop.id,
              name: stop.stop.name,
              packages: stop.packages,
              address: stop.stop.address,
              active: active,
            ),
            if (photos != null) ...[gap, photos!],
            if (field != null) ...[gap, field!],
            if (dropOff != null) ...[gap, dropOff!],
            gap,
            Text(
              AppStrings.instructionsCaption,
              key: captionKey(stop.stop.id),
              textAlign: TextAlign.center,
              style: AppTypography.cardCaption,
            ),
          ],
        ),
      ),
    );
  }
}

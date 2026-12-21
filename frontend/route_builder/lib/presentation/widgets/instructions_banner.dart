import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../components/warning_note.dart';

/// Create-error, partial-notification and route-lost messages above Finish.
/// Not designed; reuses the missing-instructions warning style (research
/// R12, docs/decisions.md).
class InstructionsBannerView extends StatelessWidget {
  const InstructionsBannerView({super.key, required this.message});

  final String message;

  static const Key bannerKey = Key('instructions.banner');

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        key: bannerKey,
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.gap8,
          AppSpacing.screenHorizontal,
          0,
        ),
        padding: const EdgeInsets.all(AppSpacing.fieldPadding),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.r10),
          border: Border.all(color: AppColors.warning, width: 1.5),
        ),
        child: WarningNote(message: message),
      ),
    );
  }
}

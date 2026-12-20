import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_typography.dart';

/// "No stop found" (FR-021).
class StopsEmptyState extends StatelessWidget {
  const StopsEmptyState({super.key});

  static const Key emptyKey = Key('stops.empty');

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: emptyKey,
      padding: const EdgeInsets.fromLTRB(24, 46, 24, 40),
      child: Column(
        children: [
          Text(
            AppStrings.emptyTitle,
            style: AppTypography.emptyTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.emptyBody,
            style: AppTypography.emptyBody,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

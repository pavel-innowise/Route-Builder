import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Search box from the design (46 px, rounded, icon on the right).
class StopsSearchField extends StatelessWidget {
  const StopsSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onClear,
    this.searching = false,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  /// Search active: a small loading indicator replaces the icon (FR-043).
  final bool searching;

  static const Key fieldKey = Key('stops.search.field');
  static const Key clearKey = Key('stops.search.clear');
  static const Key progressKey = Key('stops.search.progress');

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: AppSpacing.searchHeight),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadii.r12),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: fieldKey,
              controller: controller,
              onChanged: onChanged,
              style: AppTypography.searchInput,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => FocusScope.of(context).unfocus(),
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: AppStrings.searchPlaceholder,
                hintStyle: AppTypography.searchPlaceholder,
                hintMaxLines: 1,
                contentPadding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  13,
                  0,
                  13,
                ),
              ),
            ),
          ),
          SizedBox(
            width: AppSpacing.minTapTarget,
            height: AppSpacing.minTapTarget,
            child: _trailing(),
          ),
        ],
      ),
    );
  }

  Widget _trailing() {
    if (searching) {
      return const Center(
        child: SizedBox(
          key: progressKey,
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.primary,
          ),
        ),
      );
    }
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        if (value.text.isEmpty) {
          return const Icon(
            Icons.search_rounded,
            size: 19,
            color: AppColors.textSecondary,
          );
        }
        return Semantics(
          button: true,
          label: AppStrings.clearSearch,
          child: GestureDetector(
            key: clearKey,
            behavior: HitTestBehavior.opaque,
            onTap: onClear,
            child: const Icon(
              Icons.close_rounded,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ),
        );
      },
    );
  }
}

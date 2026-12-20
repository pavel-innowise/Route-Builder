import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../components/route_builder_mark.dart';

/// Header with the app mark, route name and figures. [compact] is the
/// scrolled variant from the design's "Four stops selected" screen.
class RouteHeader extends StatelessWidget {
  const RouteHeader({super.key, required this.stats, this.compact = false});

  /// "38 packages | 14 stops", "12 packages", or `null` while loading.
  final String? stats;
  final bool compact;

  static const Key titleKey = Key('stops.header.title');
  static const Key statsKey = Key('stops.header.stats');

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final title = Text(
      AppConstants.routeName,
      key: titleKey,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: compact
          ? AppTypography.headerTitleCompact
          : AppTypography.headerTitle,
    );
    final statsText = stats == null
        ? null
        : Text(
            stats!,
            key: statsKey,
            style: AppTypography.headerStats,
            maxLines: 1,
          );

    return Container(
      color: AppColors.surface,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        top > 0 ? top : AppSpacing.gap12,
        AppSpacing.screenHorizontal,
        compact ? 0 : AppSpacing.gap12,
      ),
      child: compact
          ? ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.compactHeaderRow,
              ),
              child: Row(
                children: [
                  const RouteBuilderMark(compact: true),
                  const SizedBox(width: AppSpacing.gap10),
                  Expanded(child: title),
                  if (statsText != null) ...[
                    const SizedBox(width: AppSpacing.gap8),
                    statsText,
                  ],
                ],
              ),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const RouteBuilderMark(),
                const SizedBox(width: AppSpacing.gap12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [title, ?statsText],
                  ),
                ),
              ],
            ),
    );
  }
}

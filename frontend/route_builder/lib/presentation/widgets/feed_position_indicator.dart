import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Vertical position marks on the left of the feed (research R4, FR-004).
///
/// When all marks don't fit, the gap shrinks to 2 and then the dots to 3 px;
/// the active mark stays 16 px tall.
class FeedPositionIndicator extends StatelessWidget {
  const FeedPositionIndicator({
    super.key,
    required this.count,
    required this.activeIndex,
  });

  final int count;
  final int activeIndex;

  static const Key indicatorKey = Key('instructions.indicator');
  static Key markKey(int i) => Key('instructions.indicator.$i');

  static ({double dot, double gap}) metricsFor(int count, double maxHeight) {
    double need(double dot, double gap) =>
        (count - 1) * dot + AppSpacing.indicatorActive + (count - 1) * gap;
    if (!maxHeight.isFinite ||
        need(AppSpacing.indicatorDot, AppSpacing.indicatorGap) <= maxHeight) {
      return (dot: AppSpacing.indicatorDot, gap: AppSpacing.indicatorGap);
    }
    if (need(AppSpacing.indicatorDot, 2) <= maxHeight) {
      return (dot: AppSpacing.indicatorDot, gap: 2);
    }
    return (dot: 3, gap: count > 1 ? 1 : 0);
  }

  @override
  Widget build(BuildContext context) {
    if (count == 0) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final m = metricsFor(count, constraints.maxHeight);
        return Semantics(
          key: indicatorKey,
          container: true,
          label: AppStrings.stopPosition(activeIndex + 1, count),
          liveRegion: true,
          child: ExcludeSemantics(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < count; i++) ...[
                  if (i > 0) SizedBox(height: m.gap),
                  AnimatedContainer(
                    key: markKey(i),
                    duration: const Duration(milliseconds: 150),
                    width: m.dot,
                    height: i == activeIndex
                        ? AppSpacing.indicatorActive
                        : m.dot,
                    decoration: BoxDecoration(
                      color: i == activeIndex
                          ? AppColors.primary
                          : AppColors.indicatorDot,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

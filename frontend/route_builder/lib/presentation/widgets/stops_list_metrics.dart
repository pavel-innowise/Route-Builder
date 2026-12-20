import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';

/// Exact row and header heights for the current text scale, so the list can
/// use fixed extents and jump to any letter instantly (SC-009).
class StopsListMetrics {
  const StopsListMetrics(this._scaler);

  factory StopsListMetrics.of(BuildContext context) =>
      StopsListMetrics(MediaQuery.textScalerOf(context));

  final TextScaler _scaler;

  double _line(double fontSize, double lineHeight) =>
      _scaler.scale(fontSize) * (lineHeight / fontSize);

  /// Row: 10 px padding top and bottom, 1 px bottom border, content at least
  /// the 40 px avatar.
  double get rowExtent {
    // +1 absorbs sub-pixel rounding of scaled line heights.
    final text = _line(14, 20) + _line(12, 16) + 1;
    final pill = _line(12, 16) + 8;
    final content = [
      AppSpacing.avatar,
      text,
      _line(13, 18),
      pill,
    ].reduce((a, b) => a > b ? a : b);
    return AppSpacing.rowVertical * 2 + content + 1;
  }

  /// Group header: 6 px padding top and bottom plus a 16 px line.
  double get headerExtent => 12 + _line(12, 16);
}

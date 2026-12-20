import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/services/stop_sorting.dart';

/// Vertical A–Z bar (FR-038–FR-042). Letters without stops look inactive and
/// do nothing; the letter at the top of the list is highlighted.
class AlphabetBar extends StatelessWidget {
  const AlphabetBar({
    super.key,
    required this.activeLetters,
    required this.currentLetter,
    required this.onLetter,
  });

  final Set<String> activeLetters;
  final String? currentLetter;
  final ValueChanged<String> onLetter;

  static Key letterKey(String letter) => Key('stops.alphabet.$letter');
  static const double letterWidth = 24;

  /// Width of the visible letter column (fits "W" at 9.5 px).
  static const double glyphColumn = 10;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: (d) => _scrub(context, d.localPosition.dy),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Natural slot: an 11 px line plus 1 px gap, scaled with the text.
          final natural = MediaQuery.textScalerOf(context).scale(11) + 1;
          final fit = constraints.maxHeight.isFinite
              ? constraints.maxHeight / alphabet.length
              : natural;
          final slot = natural < fit ? natural : fit;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [for (final letter in alphabet) _letter(letter, slot)],
          );
        },
      ),
    );
  }

  Widget _letter(String letter, double slot) {
    final active = activeLetters.contains(letter);
    final current = active && letter == currentLetter;
    final style = AppTypography.alphabetLetter.copyWith(
      color: current
          ? AppColors.primary
          : active
          ? AppColors.textSecondary
          : AppColors.letterInactive,
      fontWeight: current ? FontWeight.w700 : FontWeight.w400,
    );
    return Semantics(
      button: active,
      enabled: active,
      selected: current,
      label: letter,
      excludeSemantics: true,
      onTap: active ? () => onLetter(letter) : null,
      child: GestureDetector(
        key: letterKey(letter),
        behavior: HitTestBehavior.opaque,
        onTap: active ? () => onLetter(letter) : null,
        child: SizedBox(
          width: letterWidth,
          height: slot,
          // Short lists squeeze the bar: letters shrink instead of overflowing.
          // The tap area is 24 px wide, but the glyph sits where the design
          // draws it: centred in a narrow column 3 px from the edge, clear
          // of the group header letters at 14 px.
          child: Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpacing.alphabetLeft),
              child: SizedBox(
                width: glyphColumn,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    letter,
                    style: style,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _scrub(BuildContext context, double dy) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size.height <= 0) return;
    final index = (dy / box.size.height * alphabet.length).floor().clamp(
      0,
      alphabet.length - 1,
    );
    final letter = alphabet[index];
    if (activeLetters.contains(letter)) onLetter(letter);
  }
}

/// Left offset of the bar's tap area inside the list area. The glyphs are
/// inset by [AppSpacing.alphabetLeft] inside it.
const double alphabetBarLeft = 0;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/services/match_ranges.dart';

/// Single-line text with the search match highlighted (FR-020). The design
/// marks matches with a yellow background and leaves the text unchanged.
class HighlightedText extends StatelessWidget {
  const HighlightedText(
    this.text, {
    super.key,
    required this.style,
    this.query = '',
    this.phone = false,
    this.textDirection,
  });

  final String text;
  final String query;
  final TextStyle style;
  final bool phone;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) {
    final ranges = matchRanges(text, query, phone: phone);
    if (ranges.isEmpty) {
      return Text(
        text,
        style: style,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textDirection: textDirection,
      );
    }
    final spans = <TextSpan>[];
    var cursor = 0;
    for (final r in ranges) {
      if (r.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, r.start)));
      }
      spans.add(
        TextSpan(
          text: text.substring(r.start, r.end),
          style: const TextStyle(backgroundColor: AppColors.highlight),
        ),
      );
      cursor = r.end;
    }
    if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));
    return Text.rich(
      TextSpan(style: style, children: spans),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textDirection: textDirection,
    );
  }
}

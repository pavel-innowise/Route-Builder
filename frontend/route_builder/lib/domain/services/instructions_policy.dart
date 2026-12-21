import 'package:characters/characters.dart';

/// Rules for driver instructions (data-model.md › InstructionsPolicy,
/// research R2, ADR 0002).
abstract final class InstructionsPolicy {
  /// The service keeps only the first 200 UTF-16 code units (D16). Single
  /// source for the formatter, the counter and validation.
  static const int maxLength = 200;

  /// Length as the service measures it: UTF-16 code units.
  static int length(String text) => text.length;

  /// Longest prefix of [text], cut on a grapheme boundary, whose [length] is
  /// at most [maxLength]. An emoji is never split.
  static String fit(String text) {
    if (length(text) <= maxLength) return text;
    final buffer = StringBuffer();
    var used = 0;
    for (final grapheme in text.characters) {
      if (used + grapheme.length > maxLength) break;
      buffer.write(grapheme);
      used += grapheme.length;
    }
    return buffer.toString();
  }

  /// A stop has instructions only when the text has at least one character
  /// that is not whitespace (spaces, line breaks). FR-021.
  static bool hasInstructions(String? text) =>
      text != null && text.trim().isNotEmpty;
}

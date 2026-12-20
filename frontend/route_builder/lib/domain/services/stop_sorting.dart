import '../entities/stop.dart';

/// Group key for names that do not start with A–Z (shown after Z).
const String otherGroupKey = '#';

const List<String> alphabet = <String>[
  'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M', //
  'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z',
];

bool _isAsciiLetter(int c) => (c >= 65 && c <= 90);

/// 'A'..'Z', or [otherGroupKey] (research R3).
String groupKey(Stop stop) {
  final name = stop.name.trimLeft();
  if (name.isEmpty) return otherGroupKey;
  final first = name.substring(0, 1).toUpperCase();
  return first.length == 1 && _isAsciiLetter(first.codeUnitAt(0))
      ? first
      : otherGroupKey;
}

int _bucket(Stop stop) {
  final key = groupKey(stop);
  return key == otherGroupKey ? alphabet.length : key.codeUnitAt(0) - 65;
}

/// Letter group first (A..Z, then #), then name ignoring case, then the
/// original text, then id for a stable total order.
int compareByName(Stop a, Stop b) {
  final byBucket = _bucket(a).compareTo(_bucket(b));
  if (byBucket != 0) return byBucket;
  final byLower = a.name.toLowerCase().compareTo(b.name.toLowerCase());
  if (byLower != 0) return byLower;
  final byName = a.name.compareTo(b.name);
  if (byName != 0) return byName;
  return a.id.compareTo(b.id);
}

const Set<String> _skippedLeadingWords = <String>{'the', 'a', 'an'};

/// Two-letter initials shown in the avatar: first letters of the first two
/// words, skipping a leading article ("Flower Lakes" → "FL", "The Little Zoo"
/// → "LZ", "Pilates 9 Studio" → "P9", "Bay Street Supermarket" → "BS").
/// The design's "SG" for "Sova Studio Gallery" is its one exception to this
/// rule; the rule that fits the other six examples is used (docs/decisions.md).
String initials(Stop stop) {
  final words = stop.name
      .split(RegExp(r'\s+'))
      .map((w) => w.replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), ''))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.length > 1 &&
      _skippedLeadingWords.contains(words.first.toLowerCase())) {
    words.removeAt(0);
  }
  if (words.isEmpty) return otherGroupKey;
  String firstChar(String w) => String.fromCharCode(w.runes.first);
  if (words.length == 1) {
    final runes = words.first.runes.take(2).map(String.fromCharCode).join();
    return runes.toUpperCase();
  }
  return (firstChar(words[0]) + firstChar(words[1])).toUpperCase();
}

/// Stable avatar color index for a stop.
int avatarIndex(Stop stop, int paletteLength) {
  var hash = 0;
  for (final c in stop.id.codeUnits) {
    hash = (hash * 31 + c) & 0x7fffffff;
  }
  return hash % paletteLength;
}

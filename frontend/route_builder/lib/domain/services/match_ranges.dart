/// A highlighted range in a displayed string, `[start, end)`.
final class MatchRange {
  const MatchRange(this.start, this.end) : assert(start < end);
  final int start;
  final int end;

  @override
  bool operator ==(Object other) =>
      other is MatchRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'MatchRange($start, $end)';
}

const int _minPhoneDigits = 3;

bool _isDigit(int c) => c >= 48 && c <= 57;

/// Where [query] appears in [text] (research R7).
///
/// Ignores case. For phones, when nothing matched directly and the query has
/// at least 3 digits, matches on digits only and maps the match back onto the
/// formatted text, so the range spans formatting characters.
List<MatchRange> matchRanges(String text, String query, {bool phone = false}) {
  final q = query.trim();
  if (q.isEmpty || text.isEmpty) return const <MatchRange>[];

  final ranges = <MatchRange>[];
  final lowerText = text.toLowerCase();
  final lowerQuery = q.toLowerCase();
  var from = 0;
  while (true) {
    final i = lowerText.indexOf(lowerQuery, from);
    if (i < 0) break;
    ranges.add(MatchRange(i, i + lowerQuery.length));
    from = i + lowerQuery.length;
  }
  if (ranges.isNotEmpty || !phone) return ranges;

  final queryDigits = String.fromCharCodes(q.codeUnits.where(_isDigit));
  if (queryDigits.length < _minPhoneDigits) return const <MatchRange>[];

  final digitPositions = <int>[];
  final digits = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    if (_isDigit(text.codeUnitAt(i))) {
      digitPositions.add(i);
      digits.writeCharCode(text.codeUnitAt(i));
    }
  }
  final digitText = digits.toString();
  var dFrom = 0;
  while (true) {
    final i = digitText.indexOf(queryDigits, dFrom);
    if (i < 0) break;
    final start = digitPositions[i];
    final end = digitPositions[i + queryDigits.length - 1] + 1;
    ranges.add(MatchRange(start, end));
    dFrom = i + queryDigits.length;
  }
  return ranges;
}

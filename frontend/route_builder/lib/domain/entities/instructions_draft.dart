import '../services/instructions_policy.dart';

/// Instructions text per stop for the session (data-model.md ›
/// InstructionsDraft). Immutable.
final class InstructionsDraft {
  InstructionsDraft([Map<String, String> byStop = const <String, String>{}])
    : byStop = Map.unmodifiable(<String, String>{
        for (final e in byStop.entries)
          if (InstructionsPolicy.fit(e.value).isNotEmpty)
            e.key: InstructionsPolicy.fit(e.value),
      });

  /// Keyed by stop id. Every value has 1 ≤ length ≤ maxLength.
  final Map<String, String> byStop;

  String textOf(String id) => byStop[id] ?? '';

  /// Stores [text] cut to the limit; an empty result removes the key.
  InstructionsDraft set(String id, String text) {
    final fitted = InstructionsPolicy.fit(text);
    if (fitted == textOf(id)) return this;
    final next = Map<String, String>.of(byStop);
    if (fitted.isEmpty) {
      next.remove(id);
    } else {
      next[id] = fitted;
    }
    return InstructionsDraft(next);
  }

  InstructionsDraft clear(String id) =>
      byStop.containsKey(id) ? set(id, '') : this;

  /// Drops text for stops that are not in [ids].
  InstructionsDraft retainOnly(Iterable<String> ids) {
    final keep = ids.toSet();
    if (byStop.keys.every(keep.contains)) return this;
    return InstructionsDraft(<String, String>{
      for (final e in byStop.entries)
        if (keep.contains(e.key)) e.key: e.value,
    });
  }

  /// Ids without instructions, in the given (feed) order.
  List<String> missing(List<String> orderedIds) => <String>[
    for (final id in orderedIds)
      if (!InstructionsPolicy.hasInstructions(byStop[id])) id,
  ];
}

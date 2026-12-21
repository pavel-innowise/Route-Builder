import 'package:flutter/foundation.dart';

import '../../domain/entities/instructions_draft.dart';
import 'selection_provider.dart';

/// Instructions typed for the session, shared by Stops and Instructions
/// (data-model.md › InstructionsDraftProvider, research R3).
///
/// Drops the text of stops that leave the selection, so a stop selected again
/// starts empty.
class InstructionsDraftProvider extends ChangeNotifier {
  InstructionsDraftProvider(this._selection) {
    _selection.addListener(_onSelectionChanged);
  }

  final SelectionProvider _selection;
  InstructionsDraft _draft = InstructionsDraft();

  InstructionsDraft get draft => _draft;

  String textOf(String id) => _draft.textOf(id);

  void setText(String id, String text) => _set(_draft.set(id, text));

  void clear(String id) => _set(_draft.clear(id));

  void retainOnly(Iterable<String> ids) => _set(_draft.retainOnly(ids));

  void reset() {
    if (_draft.byStop.isEmpty) return;
    _set(InstructionsDraft());
  }

  void _onSelectionChanged() =>
      retainOnly(_selection.selection.items.map((s) => s.stop.id));

  void _set(InstructionsDraft next) {
    if (identical(next, _draft)) return;
    _draft = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _selection.removeListener(_onSelectionChanged);
    super.dispose();
  }
}

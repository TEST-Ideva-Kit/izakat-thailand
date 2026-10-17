/// Editors with work in progress (for example quick entry). Before the
/// dataset closes for the background, the app saves their pending drafts;
/// after it reopens, the app reopens the editor on its saved draft, so
/// closing the screens for privacy never loses an entry.
library;

/// Where to reopen an editor: a route name and its draft ID.
final class EditorTarget {
  const EditorTarget(this.route, this.draftId);

  final String route;
  final String draftId;
}

final class _Editor {
  _Editor(this.route, this.flush, this.draftId);

  final String route;
  final Future<void> Function() flush;
  final String? Function() draftId;
}

class OpenEditors {
  final List<_Editor> _editors = [];

  /// Registers an editor; call the returned function when it closes.
  /// [flush] saves pending edits now; [draftId] is the draft to reopen, or
  /// null when nothing was saved (or it was posted or discarded).
  void Function() register({
    required String route,
    required Future<void> Function() flush,
    required String? Function() draftId,
  }) {
    final editor = _Editor(route, flush, draftId);
    _editors.add(editor);
    return () => _editors.remove(editor);
  }

  /// Saves every pending edit while the dataset is still open.
  Future<void> flushAll() async {
    for (final editor in List.of(_editors)) {
      try {
        await editor.flush();
      } on Object {
        // The draft keeps its last saved state; not logged.
      }
    }
  }

  /// The editors to reopen after the dataset reopens, oldest first.
  List<EditorTarget> get targets => [
    for (final e in _editors)
      if (e.draftId() case final id?) EditorTarget(e.route, id),
  ];
}

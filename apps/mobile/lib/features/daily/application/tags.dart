/// 009 tags (FR-011): `#word` tokens kept in the record's note, so they are
/// part of the ledger history (corrections, backup, restore) without a new
/// ledger field. A tag is letters, marks, digits, `_` or `-`, any script.
library;

final RegExp _tag = RegExp(r'(?<!\S)#([\p{L}\p{M}\p{N}_-]+)', unicode: true);

/// The tags of [note], lower-cased, in order, without repeats.
List<String> tagsOf(String? note) => [
  ...{for (final m in _tag.allMatches(note ?? '')) m.group(1)!.toLowerCase()},
];

/// [note] without its tags, spaces collapsed; null when nothing is left.
String? noteText(String? note) {
  final text = (note ?? '')
      .replaceAll(_tag, ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');
  return text.isEmpty ? null : text;
}

/// A tag typed by the user: `#`, spaces and commas removed, lower-cased;
/// null when nothing valid is left.
String? normalTag(String input) {
  final m = RegExp(
    r'^[\p{L}\p{M}\p{N}_-]+$',
    unicode: true,
  ).firstMatch(input.replaceAll(RegExp(r'[#,\s]'), '').toLowerCase());
  return m?.group(0);
}

/// The note to store: [text] then each tag as `#tag`; null when empty.
String? composeNote(String text, Iterable<String> tags) {
  final parts = [
    ?noteText(text),
    for (final t in {...tags}) '#$t',
  ];
  return parts.isEmpty ? null : parts.join(' ');
}

/// Tags used before, most recent first, from notes in newest-first order.
List<String> recentTags(Iterable<String?> notesNewestFirst, {int limit = 8}) =>
    {for (final n in notesNewestFirst) ...tagsOf(n)}.take(limit).toList();

/// How a tag is shown: with its `#`.
String tagLabel(String tag) => '#$tag';

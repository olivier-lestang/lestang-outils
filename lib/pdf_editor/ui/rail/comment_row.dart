/* Lot 320: the comments of the document as plain rows: one row
   per mark, the translated name of its tool, its author and its
   words; the search folds the accents away so the people of every
   language find their notes. The row stays pure Dart, the view
   and the state snapshot read it without Flutter.
   SPDX-License-Identifier: MIT. */

/// One mark of the document seen as a comment of the rail.
class PdfCommentRow {
  const PdfCommentRow({
    required this.page,
    required this.mark,
    required this.tool,
    required this.author,
    required this.text,
    required this.color,
  });

  /// The 1-based page of the mark, the stage walks to it.
  final int page;

  /// The index of the mark inside the store of its tab.
  final int mark;

  /// The translated label of the tool the mark wears.
  final String tool;

  /// The author stamped on the mark, empty when the tab has none.
  final String author;

  /// The words of the mark, empty for the pure shapes.
  final String text;

  /// The colour of the mark, 0xRRGGBB.
  final int color;
}

/* The base letters of the accented Latin-1 block, indexed by the
   code point minus 0xC0: '-' keeps its letter ( the ae, the eth,
   the thorn, the sharp s and the two signs stay whole ). */
const String _latinFold =
    'AAAAAA-CEEEEIIII-NOOOOO-OUUUUY--aaaaaa-ceeeeiiii-nooooo-ouuuuy-y';

/// Folds [s] for the search: the combining marks walk off ( the
/// decomposed accents ), the Latin-1 accents fold to their base
/// letter, then everything lowercases. The other scripts ( the
/// CJK, the Arabic, the Cyrillic ) match as they stand.
String _fold(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    if (r >= 0x300 && r <= 0x36f) continue;
    if (r >= 0xc0 && r <= 0xff) {
      final f = _latinFold[r - 0xc0];
      if (f != '-') {
        b.write(f);
        continue;
      }
    }
    b.writeCharCode(r);
  }
  return b.toString().toLowerCase();
}

/// True when the query matches a comment: the words, the author
/// and the tool of the row answer the folded query, the accents
/// and the case never block the way; a blank query matches all.
bool commentRowMatches(PdfCommentRow row, String query) {
  final q = _fold(query.trim());
  if (q.isEmpty) return true;
  return _fold('${row.text} ${row.author} ${row.tool}').contains(q);
}

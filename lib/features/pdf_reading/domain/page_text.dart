/* The text of the pages for the selection layer ( lot 235 ): the
   worker extracts the full text of a page with pdfium inside the
   sandbox, one rect per character in PDF page coordinates ( y up ),
   the words and their geometry live here, pure and tested. The
   caller converts the rects to its display frame with
   pdfRectToDisplay ( text_search.dart ), like the hits of the
   search.
   SPDX-License-Identifier: MIT. */

/// The raw answer of the worker for one page: the full text and the
/// rect of every character ( [ left, top, right, bottom ], y up ).
class PageTextRaw {
  final String text;
  final List<List<double>> rects;
  const PageTextRaw(this.text, this.rects);

  /// Parses the 'text' and 'rects' keys of an ok worker answer.
  static PageTextRaw? fromMap(Map<String, dynamic> r) {
    final text = r['text'];
    if (text is! String) return null;
    final rects = <List<double>>[];
    final raw = r['rects'];
    if (raw is List) {
      for (final e in raw) {
        if (e is List && e.length == 4) {
          rects.add([for (final x in e) (x as num).toDouble()]);
        }
      }
    }
    return PageTextRaw(text, rects);
  }
}

/// One word of the page: the code units [start, start + length) of
/// the text, its union rect in PDF page coordinates ( y up ) and
/// the index of its line ( the words of one line share it ).
class TextWord {
  final String text;
  final int start;
  final int length;
  final List<double> rect;
  final int line;
  const TextWord(this.text, this.start, this.length, this.rect,
      this.line);
}

/// Splits the page text into words: every run of whitespace closes
/// the word, the rect of a word is the union of its characters, the
/// lines cluster by their top ( the characters of one line share a
/// baseline, their tops stay within two points ). A word with one
/// character without a rect is dropped whole: the selection never
/// walks on a rect it does not have.
List<TextWord> buildTextWords(String text, List<List<double>> rects) {
  final words = <TextWord>[];
  final buf = StringBuffer();
  var start = 0;
  var rl = 0.0, rt = 0.0, rr = 0.0, rb = 0.0;
  var hasRect = false, complete = true;
  var lineTop = 0.0;
  var line = -1;
  void closeWord() {
    if (buf.isEmpty) return;
    if (complete && hasRect) {
      if (line < 0 || (rt - lineTop).abs() > 2.0) {
        line++;
        lineTop = rt;
      }
      words.add(TextWord(buf.toString(), start, buf.length,
          [rl, rt, rr, rb], line));
    }
    buf.clear();
    hasRect = false;
    complete = true;
  }
  for (var i = 0; i < text.length; i++) {
    final cu = text.codeUnitAt(i);
    final isSpace = cu == 0x20 || cu == 0x09 || cu == 0x0A ||
        cu == 0x0D || cu == 0xA0;
    if (isSpace) {
      closeWord();
      continue;
    }
    if (buf.isEmpty) start = i;
    if (i >= rects.length) {
      complete = false;
    } else {
      final r = rects[i];
      if (!hasRect) {
        rl = r[0]; rt = r[1]; rr = r[2]; rb = r[3];
        hasRect = true;
      } else {
        if (r[0] < rl) rl = r[0];
        if (r[1] > rt) rt = r[1];
        if (r[2] > rr) rr = r[2];
        if (r[3] < rb) rb = r[3];
      }
    }
    buf.writeCharCode(cu);
  }
  closeWord();
  return words;
}

/// The words whose rect walks over [rect] ( PDF page coordinates,
/// y up, [ left, top, right, bottom ] ): the hit test of the
/// selection.
List<TextWord> wordsOverlapping(List<TextWord> words,
    List<double> rect) {
  final l = rect[0], t = rect[1], r = rect[2], b = rect[3];
  return [
    for (final w in words)
      if (w.rect[2] >= l && w.rect[0] <= r &&
          w.rect[1] >= b && w.rect[3] <= t)
        w,
  ];
}

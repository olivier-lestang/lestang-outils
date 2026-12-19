/* Lot 361: the text pipeline of the OCR words. The confidence
   filter drops the words the recognition doubts ( a doubtful
   word pollutes the search and the copy more than it helps ),
   the NFC composition folds the diacritics the dictionaries
   may emit apart, the line bands sort the words in the reading
   order ( the flow is the source of truth of the copy in the
   simple readers, it weighs more than the paragraph
   regrouping ), and the hyphen at the end of a line stays what
   the page printed: the reconstitution on copy is risky, the
   raw text never invents the joint.
   Pure code, the test suite walks it.
   SPDX-License-Identifier: MIT. */

import 'ocr_worker_protocol.dart' show OcrWorkerWord;

/// The mean softmax score under which a word never enters the
/// text. The recognition models answer 0.9+ on a clean print,
/// the junk of a photo or of a border sits under 0.4: the 0.5
/// cut keeps the doubtful letters out and the honest ones in.
const double kOcrMinScore = 0.5;

/// The words that carry enough confidence ( pure, the tests
/// walk it ).
List<OcrWorkerWord> ocrKeepConfident(List<OcrWorkerWord> words,
        [double minScore = kOcrMinScore]) =>
    [for (final w in words) if (w.score >= minScore) w];

/* The NFC pairs: a base letter + one combining mark fold into
   the precomposed letter. The table covers the Latin, Greek and
   Cyrillic sequences the dictionaries of the base pack can
   emit apart, everything else stays as it came */
const Map<String, String> _nfcPairs = <String, String>{
  // Latin, lowercase, the marks of the French and European
  // prints: grave, acute, circumflex, tilde, diaeresis, ring
  'a\u0300': 'à', 'a\u0301': 'á', 'a\u0302': 'â',
  'a\u0303': 'ã', 'a\u0308': 'ä', 'a\u030A': 'å',
  'e\u0300': 'è', 'e\u0301': 'é', 'e\u0302': 'ê', 'e\u0308': 'ë',
  'i\u0300': 'ì', 'i\u0301': 'í', 'i\u0302': 'î', 'i\u0308': 'ï',
  'o\u0300': 'ò', 'o\u0301': 'ó', 'o\u0302': 'ô',
  'o\u0303': 'õ', 'o\u0308': 'ö',
  'u\u0300': 'ù', 'u\u0301': 'ú', 'u\u0302': 'û', 'u\u0308': 'ü',
  'y\u0301': 'ý', 'y\u0308': 'ÿ',
  'c\u0327': 'ç', 'n\u0303': 'ñ',
  // Latin, uppercase
  'A\u0300': 'À', 'A\u0301': 'Á', 'A\u0302': 'Â',
  'A\u0303': 'Ã', 'A\u0308': 'Ä', 'A\u030A': 'Å',
  'E\u0300': 'È', 'E\u0301': 'É', 'E\u0302': 'Ê', 'E\u0308': 'Ë',
  'I\u0300': 'Ì', 'I\u0301': 'Í', 'I\u0302': 'Î', 'I\u0308': 'Ï',
  'O\u0300': 'Ò', 'O\u0301': 'Ó', 'O\u0302': 'Ô',
  'O\u0303': 'Õ', 'O\u0308': 'Ö',
  'U\u0300': 'Ù', 'U\u0301': 'Ú', 'U\u0302': 'Û', 'U\u0308': 'Ü',
  'Y\u0301': 'Ý', 'C\u0327': 'Ç', 'N\u0303': 'Ñ',
  // Greek, the tonos and the dialytika of the modern prints
  '\u03B1\u0301': '\u03AC', '\u03B5\u0301': '\u03AD',
  '\u03B7\u0301': '\u03AE', '\u03B9\u0301': '\u03AF',
  '\u03B9\u0308': '\u03CA', '\u03BF\u0301': '\u03CC',
  '\u03C5\u0301': '\u03CD', '\u03C5\u0308': '\u03CB',
  '\u03C9\u0301': '\u03CE',
  '\u0391\u0301': '\u0386', '\u0395\u0301': '\u0388',
  '\u0397\u0301': '\u0389', '\u0399\u0301': '\u038A',
  '\u0399\u0308': '\u03AA', '\u039F\u0301': '\u038C',
  '\u03A5\u0301': '\u038E', '\u03A5\u0308': '\u03AB',
  '\u03A9\u0301': '\u038F',
  // Cyrillic, the breve of the short signs and the two yos
  '\u0438\u0306': '\u0439', '\u0418\u0306': '\u0419',
  '\u0435\u0308': '\u0451', '\u0415\u0308': '\u0401',
};

/* The NFC triples: the Greek iota and upsilon with dialytika
   AND tonos, the only two precomposed letters that carry two
   marks */
const Map<String, String> _nfcTriples = <String, String>{
  '\u03B9\u0308\u0301': '\u0390', // ι + diaeresis + tonos -> ΐ
  '\u03C5\u0308\u0301': '\u03B0', // υ + diaeresis + tonos -> ΰ
};

/// The NFC composition of one string: the sequences the table
/// covers fold, an unknown mark stays beside its letter ( the
/// walk never throws, never invents a letter ). Pure, the
/// tests walk it.
String nfcCompose(String s) {
  if (s.length < 2) return s;
  final out = StringBuffer();
  var i = 0;
  while (i < s.length) {
    if (i + 3 <= s.length) {
      final triple = _nfcTriples[s.substring(i, i + 3)];
      if (triple != null) {
        out.write(triple);
        i += 3;
        continue;
      }
    }
    if (i + 2 <= s.length) {
      final pair = _nfcPairs[s.substring(i, i + 2)];
      if (pair != null) {
        out.write(pair);
        i += 2;
        continue;
      }
    }
    out.write(s[i]);
    i++;
  }
  return out.toString();
}

/// The line bands of the words of one page: the vertical
/// centers band the words ( a center further than half of the
/// taller word of the pair opens a new band ), the words of a
/// band read left to right. The bands answer the lines of the
/// print, the flow they carry is the source of truth of the
/// copy. Pure, the tests walk it.
List<List<OcrWorkerWord>> ocrLineBands(List<OcrWorkerWord> words) {
  final sorted = [...words]..sort((a, b) {
      final ca = a.y + a.h / 2.0;
      final cb = b.y + b.h / 2.0;
      if (ca != cb) return ca.compareTo(cb);
      return a.x.compareTo(b.x);
    });
  final bands = <List<OcrWorkerWord>>[];
  for (final w in sorted) {
    final c = w.y + w.h / 2.0;
    if (bands.isNotEmpty) {
      final head = bands.last.first;
      final ref = head.y + head.h / 2.0;
      final tol = (w.h > head.h ? w.h : head.h) / 2.0;
      if ((c - ref).abs() <= tol) {
        bands.last.add(w);
        continue;
      }
    }
    bands.add([w]);
  }
  for (final band in bands) {
    band.sort((a, b) => a.x.compareTo(b.x));
  }
  return bands;
}

/// Assigns stable line ids and reading indices in the CURRENT coordinate
/// space. For realign this runs on the deskewed cache before any inverse
/// transform. The returned list is already in reading order.
List<OcrWorkerWord> ocrAssignLineIds(List<OcrWorkerWord> words) {
  final out = <OcrWorkerWord>[];
  final bands = ocrLineBands(words);
  for (var lineId = 0; lineId < bands.length; lineId++) {
    final band = bands[lineId];
    for (var lineIndex = 0; lineIndex < band.length; lineIndex++) {
      final w = band[lineIndex];
      out.add(OcrWorkerWord(
        w.text,
        w.score,
        w.x,
        w.y,
        w.w,
        w.h,
        quad: w.quad,
        lineId: lineId,
        lineIndex: lineIndex,
      ));
    }
  }
  return out;
}

/// Reads identified words by lineId then lineIndex. Without a complete set of
/// identifiers, the historical geometric bands remain the compatibility path.
List<OcrWorkerWord> ocrReadingOrder(List<OcrWorkerWord> words) {
  if (words.isNotEmpty &&
      words.every((w) => w.lineId >= 0 && w.lineIndex >= 0)) {
    return [...words]
      ..sort((a, b) {
        final line = a.lineId.compareTo(b.lineId);
        if (line != 0) return line;
        final index = a.lineIndex.compareTo(b.lineIndex);
        if (index != 0) return index;
        final x = a.x.compareTo(b.x);
        return x != 0 ? x : a.y.compareTo(b.y);
      });
  }
  return [for (final band in ocrLineBands(words)) ...band];
}

/// The text of one page in the reading order: the words the
/// recognition doubts drop out, the remaining ones read band by
/// band, one band answers one line. Identified realign words keep their
/// OCR-space lines even after their boxes return to an inclined original.
/// The hyphen at the end of a line stays: the page printed it, the
/// dehyphenation belongs to the reader that wants it.
String ocrPageText(List<OcrWorkerWord> words,
    {double minScore = kOcrMinScore}) {
  final confident = ocrKeepConfident(words, minScore);
  if (confident.isNotEmpty &&
      confident.every((w) => w.lineId >= 0 && w.lineIndex >= 0)) {
    final ordered = ocrReadingOrder(confident);
    final lines = <List<String>>[];
    var currentLine = -1;
    for (final w in ordered) {
      if (lines.isEmpty || currentLine != w.lineId) {
        lines.add(<String>[]);
        currentLine = w.lineId;
      }
      lines.last.add(nfcCompose(w.text));
    }
    return [for (final line in lines) line.join(' ')].join('\n');
  }
  final bands = ocrLineBands(confident);
  return [
    for (final band in bands)
      [for (final w in band) nfcCompose(w.text)].join(' ')
  ].join('\n');
}

/// The end of one walk of the OCR over the pages the user asked
/// for: the screen answers one dialog per end, the debug log
/// names it ( lot 392 ).
enum OcrWalkEnd {
  /// At least one page answered its text, the dialog shows it.
  text,

  /// No page of the walk could be rendered: the models were
  /// never asked, no recognition was attempted.
  neverAsked,

  /// Every page walked, the models read no word at all.
  nothing,

  /// The models read words, the confidence cut kept none of
  /// them: the recognition answered, what it read is doubtful.
  doubtful,
}

/// The end of one walk, read on its counts: [rendered] pages of
/// [pages] answered their image, the models read [wordsFound]
/// words, the confidence cut kept [wordsKept], [pagesWithText]
/// pages carry a text. Pure, the tests walk it.
OcrWalkEnd ocrWalkEnd({
  required int pages,
  required int rendered,
  required int wordsFound,
  required int wordsKept,
  required int pagesWithText,
}) {
  if (pagesWithText > 0) return OcrWalkEnd.text;
  if (pages <= 0 || rendered <= 0) return OcrWalkEnd.neverAsked;
  if (wordsFound <= 0) return OcrWalkEnd.nothing;
  return OcrWalkEnd.doubtful;
}

/// The translation key of the dialog one end answers, null when
/// the walk answers the text itself. The two keys of the
/// glossary: the walk that did not complete never wears the
/// words of a document without text ( lot 392 ). Pure, the
/// tests walk it.
String? ocrEndKey(OcrWalkEnd end) {
  switch (end) {
    case OcrWalkEnd.text:
      return null;
    /* the models were never asked, or the words they read all
       fell under the confidence floor: the recognition did not
       deliver, the document never said it carries no text */
    case OcrWalkEnd.neverAsked:
    case OcrWalkEnd.doubtful:
      return 'pdf-ocr-failed';
    case OcrWalkEnd.nothing:
      return 'pdf-ocr-none';
  }
}

/// The pages one walk of the OCR reads: every selected tile, the
/// current page alone when no tile is selected.
///
/// Lot 393: the screen built that list in one collection-if whose
/// `else` bound to the INNER if ( the dangling else of the
/// language ). A walk without a tile selection, the ordinary case,
/// carried no page at all: nothing rendered, the models never
/// asked, "Aucun texte n'a pas abouti" answered on the spot. The
/// pure function kills the trap, the test walks it.
List<int> ocrPagesToWalk(List<bool> sel, int currentPage) {
  final out = <int>[];
  for (var i = 0; i < sel.length; i++) {
    if (sel[i]) out.add(i + 1);
  }
  if (out.isNotEmpty) return out;
  return <int>[currentPage < 1 ? 1 : currentPage];
}

/// One OCR word placed on its page: the text the recognition
/// read, its box in the points of the page ( lot 400 ).
class PageOcrWord {
  const PageOcrWord(this.text, this.x, this.y, this.w, this.h);

  /// The NFC composed text of the word.
  final String text;

  /// The left edge of the box, in points of the page.
  final double x;

  /// The top edge of the box, in points of the page.
  final double y;

  /// The width of the box, in points of the page.
  final double w;

  /// The height of the box, in points of the page.
  final double h;
}

/// Maps one word read on a render of [pxPerPt] pixels per point
/// back to the points of its page, its text folded by the NFC
/// composition ( pure, the tests walk it ).
PageOcrWord ocrWordToPage(OcrWorkerWord w, double pxPerPt) =>
    PageOcrWord(nfcCompose(w.text), w.x / pxPerPt, w.y / pxPerPt,
        w.w / pxPerPt, w.h / pxPerPt);

/// One word of the selectable layer of a page: the page word and
/// the box it rides in the pixels of the view ( lot 400 ).
class OcrLayerWord {
  const OcrLayerWord(this.word, this.left, this.top, this.width,
      this.height, this.fontSize);

  final PageOcrWord word;

  /// The box of the word, in pixels of the page view.
  final double left;
  final double top;
  final double width;
  final double height;

  /// The size of the invisible glyphs, the height of the
  /// printed line they answer.
  final double fontSize;
}

/// The text each word of the layer carries, separator included (
/// lot 423 ). Every word rides its own transparent `Text`, and the
/// sweep of the reader concatenates the paragraphs it swept
/// WITHOUT any separator: the copy of a page read
/// "L'ensemblesera" and glued the lines into one, the space of
/// the print lived in no character at all. The separator is a
/// character of the span now: a space after every word, a newline
/// after the last word of each printed line ( read on the placed
/// boxes, the rule of [ocrLineBands] ). The text is trimmed first,
/// a space the recognition already emitted never doubles. Pure,
/// the tests walk it.
List<String> ocrLayerStrings(List<OcrLayerWord> placed) {
  final out = <String>[];
  for (var i = 0; i < placed.length; i++) {
    final a = placed[i];
    final text = a.word.text.trim();
    if (text.isEmpty) {
      out.add('');
      continue;
    }
    var closesLine = true;
    for (var j = 0; j < placed.length; j++) {
      if (j == i) continue;
      final b = placed[j];
      final ca = a.top + a.height / 2.0;
      final cb = b.top + b.height / 2.0;
      final tol = (a.height > b.height ? a.height : b.height) / 2.0;
      if ((ca - cb).abs() > tol) continue;
      if (b.left > a.left) {
        closesLine = false;
        break;
      }
    }
    out.add(closesLine ? '$text\n' : '$text ');
  }
  return out;
}

/// Places the words of a page in the box of its view: the boxes
/// of the points scale to the pixels of the view, an empty page
/// or an empty box answers nothing ( pure, the tests walk it ).
List<OcrLayerWord> ocrLayerPositions(List<PageOcrWord> words,
    double boxW, double boxH, double pdfW, double pdfH) {
  if (words.isEmpty || pdfW <= 0 || pdfH <= 0 || boxW <= 0 ||
      boxH <= 0) {
    return const [];
  }
  final sx = boxW / pdfW;
  final sy = boxH / pdfH;
  return [
    for (final w in words)
      OcrLayerWord(w, w.x * sx, w.y * sy, w.w * sx, w.h * sy,
          w.h * sy * 0.72)
  ];
}
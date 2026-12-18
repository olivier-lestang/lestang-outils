/* Lot 476: the diagnostic of one page of OCR, the measure the lots
   467 to 475 guessed at. The walk of the screen counts its words and
   its scores, then the dialog shows a text: neither says WHERE the
   words of the page went. This module reads the same page twice, the
   words the models answered and the words the PDF carries in its own
   text layer, and it names the family of every word of the layer:
   read, missed ( no box covers it, the DETECTION never saw it ),
   empty ( a box covers it and the head answered nothing, or under the
   confidence floor ), merged ( one box read two or more words in one
   string, the gaps between the glyphs never reached the splitter ) or
   misread ( the box is there, the text answers another word ). The
   words the models read where the layer has nothing are SPURIOUS:
   the junk of a border, the noise of a scan, the ink of a stamp.
   Pure code, no I/O, no inference: the probe of ocr_probe.dart hands
   it the two lists and writes the JSONL, the tests of
   test/pdf_ocr_lot476_test.dart walk it with fixtures.
   SPDX-License-Identifier: MIT. */

import 'package:lestang_outils/features/pdf_reading/domain/page_text.dart';

import 'ocr_text.dart' show kOcrMinScore;
import 'ocr_worker_protocol.dart' show OcrWorkerWord;

/// One word of the text layer of a page, in the pixels of a render.
/// The PDF frame is y up, the frame of a render y down: the builder
/// turns the rect around the height of the page.
class OcrDiagLayerWord {
  const OcrDiagLayerWord(
      this.text, this.x, this.y, this.w, this.h, this.line);

  final String text;
  final double x;
  final double y;
  final double w;
  final double h;

  /// The line the characters of the word share, the builder of the
  /// selection layer numbers them from the top of the page.
  final int line;

  double get x2 => x + w;
  double get y2 => y + h;
}

/// The family of one word of the layer, the verdict the diagnostic
/// answers, and the lever it names.
enum OcrDiagFamily {
  /// The box of the word carries its text: nothing to fix.
  read,

  /// No box covers the word: the SCALE of the detection, the tiles of
  /// the lot 424, or a cap the model never saw.
  missed,

  /// A box covers the word and the head answered nothing, or a score
  /// under the confidence floor: the RECOGNITION of the crop.
  empty,

  /// One box read two words or more in one string: the SPLIT of the
  /// band, the gaps between the glyphs.
  merged,

  /// The box is there, the head answered another word: the head
  /// itself, or a crop that carries its neighbour.
  misread,

  /// The models read a word the layer does not carry: the junk of a
  /// border, the noise of a scan. Never a reason to change anything.
  spurious,
}

/// One word of the layer with its verdict, the box of the word that
/// decided it ( null for a missed word ).
class OcrDiagHit {
  const OcrDiagHit(this.text, this.family, this.x, this.y, this.w,
      this.h, this.answer, this.score);

  final String text;
  final OcrDiagFamily family;

  /// The box of the layer word, in pixels of the render.
  final double x;
  final double y;
  final double w;
  final double h;

  /// The text the models answered over this box, empty for a missed
  /// word.
  final String answer;
  final double score;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'text': text,
        'family': family.name,
        'x': x,
        'y': y,
        'w': w,
        'h': h,
        'answer': answer,
        'score': score,
      };
}

/// The layer words of one page, in the pixels of a render of
/// [pxPerPt] pixels per point, [pageHeight] in points of the PDF
/// frame ( y up ). A word without a rect never enters: the builder of
/// the selection layer drops it whole.
List<OcrDiagLayerWord> ocrDiagLayerWords(
    PageTextRaw raw, double pxPerPt, double pageHeight) {
  final out = <OcrDiagLayerWord>[];
  for (final w in buildTextWords(raw.text, raw.rects)) {
    final r = w.rect;
    final left = r[0] * pxPerPt;
    final right = r[2] * pxPerPt;
    final top = (pageHeight - r[1]) * pxPerPt;
    final bottom = (pageHeight - r[3]) * pxPerPt;
    final h = bottom - top;
    out.add(OcrDiagLayerWord(
        w.text, left, top, right - left, h < 0 ? -h : h, w.line));
  }
  return out;
}

/// The characters of the comparison: the accents fold, the case folds,
/// the punctuation and the spaces leave. A word the head read with a
/// comma the print never carried stays the same word.
String ocrDiagFlat(String s) {
  final out = StringBuffer();
  for (final cu in s.toLowerCase().runes) {
    if (cu >= 0x30 && cu <= 0x39) {
      out.writeCharCode(cu);
    } else if (cu >= 0x61 && cu <= 0x7A) {
      out.writeCharCode(cu);
    } else if (cu >= 0xC0) {
      final f = _fold[cu];
      if (f != null) out.write(f);
    }
  }
  return out.toString();
}

/* The Latin letters the dictionaries of the packs emit, folded to the
   ascii ones. A letter the table never names leaves the comparison:
   the Greek and the Cyrillic never fold to a Latin word, and their
   family is read on the raw text alone ( the equal of two strings ). */
const Map<int, String> _fold = <int, String>{
  0xC0: 'a', 0xC1: 'a', 0xC2: 'a', 0xC3: 'a', 0xC4: 'a', 0xC5: 'a',
  0xC6: 'ae', 0xC7: 'c', 0xC8: 'e', 0xC9: 'e', 0xCA: 'e', 0xCB: 'e',
  0xCC: 'i', 0xCD: 'i', 0xCE: 'i', 0xCF: 'i', 0xD0: 'd', 0xD1: 'n',
  0xD2: 'o', 0xD3: 'o', 0xD4: 'o', 0xD5: 'o', 0xD6: 'o', 0xD8: 'o',
  0xD9: 'u', 0xDA: 'u', 0xDB: 'u', 0xDC: 'u', 0xDD: 'y', 0xDE: 'th',
  0xDF: 'ss', 0xE0: 'a', 0xE1: 'a', 0xE2: 'a', 0xE3: 'a', 0xE4: 'a',
  0xE5: 'a', 0xE6: 'ae', 0xE7: 'c', 0xE8: 'e', 0xE9: 'e', 0xEA: 'e',
  0xEB: 'e', 0xEC: 'i', 0xED: 'i', 0xEE: 'i', 0xEF: 'i', 0xF0: 'd',
  0xF1: 'n', 0xF2: 'o', 0xF3: 'o', 0xF4: 'o', 0xF5: 'o', 0xF6: 'o',
  0xF8: 'o', 0xF9: 'u', 0xFA: 'u', 0xFB: 'u', 0xFC: 'u', 0xFD: 'y',
  0xFE: 'th', 0xFF: 'y',
};

/// The marks of a word, the punctuation the flattening drops: a lone
/// `€`, a dash, a bracket or a quote carries no letter, so the flat
/// form of it is empty and the comparison had nothing to decide on.
/// The dashes fold to `-` and the quotes to `"`, the spaces leave, the
/// rest keeps its code point: the two spellings of a dash answer the
/// same mark. Never a letter: the accents stay the business of
/// [ocrDiagFlat].
String ocrDiagMarks(String s) {
  final out = StringBuffer();
  for (final cu in s.toLowerCase().runes) {
    if (cu == 0x20 || cu == 0xA0 || cu == 0x09) continue;
    if (cu == 0x2018 ||
        cu == 0x2019 ||
        cu == 0x201A ||
        cu == 0x201B ||
        cu == 0x201C ||
        cu == 0x201D ||
        cu == 0x201E ||
        cu == 0x00AB ||
        cu == 0x00BB ||
        cu == 0x2039 ||
        cu == 0x203A ||
        cu == 0x27) {
      out.write('"');
    } else if (cu == 0x2010 ||
        cu == 0x2011 ||
        cu == 0x2012 ||
        cu == 0x2013 ||
        cu == 0x2014 ||
        cu == 0x2015 ||
        cu == 0x2212) {
      out.write('-');
    } else {
      out.writeCharCode(cu);
    }
  }
  return out.toString();
}

/* The ink two rects share, in pixels. */
double _overlap(double ax, double ay, double aw, double ah, double bx,
    double by, double bw, double bh) {
  final x = (ax + aw < bx + bw ? ax + aw : bx + bw) - (ax > bx ? ax : bx);
  final y = (ay + ah < by + bh ? ay + ah : by + bh) - (ay > by ? ay : by);
  if (x <= 0 || y <= 0) return 0;
  return x * y;
}

double _area(double w, double h) => w <= 0 || h <= 0 ? 0 : w * h;

/// The share of [lw] the box of [w] covers, 0 for a box that never
/// touches it.
double ocrDiagCover(OcrWorkerWord w, OcrDiagLayerWord lw) {
  final a = _area(lw.w, lw.h);
  if (a <= 0) return 0;
  return _overlap(lw.x, lw.y, lw.w, lw.h, w.x.toDouble(),
          w.y.toDouble(), w.w.toDouble(), w.h.toDouble()) /
      a;
}

/* The two words carry the same letters, or the answer of the head
   covers the word of the layer and the rest of the answer folds with
   it ( a head that reads "12, rue" over the box of "rue" ). */
bool _sameWord(String answer, String wanted) {
  final a = ocrDiagFlat(answer);
  final b = ocrDiagFlat(wanted);
  if (a.isEmpty || b.isEmpty) {
    /* lot 476, the first measure: a layer word that carries no letter
       ( a lone euro sign, a dash, a quote ) flattened to nothing and
       answered `misread` against a head that read it perfectly. The
       marks decide instead: the answer carries the mark of the word,
       or the word had no mark at all. */
    final mark = ocrDiagMarks(wanted);
    if (mark.isEmpty) return true;
    return ocrDiagMarks(answer).contains(mark);
  }
  return a == b || a.contains(b);
}

/// The verdict of every word of the layer, in the order of the layer.
/// [minScore] is the confidence floor of the walk: a box under it
/// answers a word the screen drops, its family is EMPTY whatever the
/// letters it read.
List<OcrDiagHit> ocrDiagHits(List<OcrWorkerWord> words,
    List<OcrDiagLayerWord> layer,
    {double minScore = kOcrMinScore}) {
  final merged = <int>{};
  /* pass one: the boxes that read TWO words or more in one string.
     The criterion is the letters, never the geometry alone: a box of
     a table cell covers two words of the layer when the print packs
     them, and its answer lists them without the space the print
     carried, so the flattened answer IS the flattened words. */
  for (final w in words) {
    if (w.text.trim().isEmpty) continue;
    final covered = <int>[];
    for (var i = 0; i < layer.length; i++) {
      if (ocrDiagCover(w, layer[i]) >= 0.6) covered.add(i);
    }
    if (covered.length < 2) continue;
    /* the answer carries the letters of the words AND the one string
       they never had: a box that read "Rue Armand" with its space is
       a box the splitter answered right, its two words are read */
    if (ocrDiagTokens(w.text) != 1) continue;
    final joined = covered.map((i) => ocrDiagFlat(layer[i].text)).join();
    if (joined.isEmpty) continue;
    if (ocrDiagFlat(w.text) == joined) merged.addAll(covered);
  }
  final hits = <OcrDiagHit>[];
  for (var i = 0; i < layer.length; i++) {
    final lw = layer[i];
    if (merged.contains(i)) {
      final box = _best(words, lw);
      hits.add(OcrDiagHit(lw.text, OcrDiagFamily.merged, lw.x, lw.y,
          lw.w, lw.h, box?.text ?? '', box?.score ?? 0));
      continue;
    }
    final box = _best(words, lw, floor: 0.4);
    if (box == null) {
      hits.add(OcrDiagHit(
          lw.text, OcrDiagFamily.missed, lw.x, lw.y, lw.w, lw.h, '', 0));
      continue;
    }
    final OcrDiagFamily family;
    if (box.text.trim().isEmpty || box.score < minScore) {
      family = OcrDiagFamily.empty;
    } else if (_sameWord(box.text, lw.text)) {
      family = OcrDiagFamily.read;
    } else {
      family = OcrDiagFamily.misread;
    }
    hits.add(OcrDiagHit(
        lw.text, family, lw.x, lw.y, lw.w, lw.h, box.text, box.score));
  }
  return hits;
}

/* The box that covers the most of [lw], null under [floor]. A box of
   the head is one line, a word of the layer one word: the boxes of a
   line all overlap the ends of its words, the largest share wins. */
OcrWorkerWord? _best(List<OcrWorkerWord> words, OcrDiagLayerWord lw,
    {double floor = 0.05}) {
  OcrWorkerWord? best;
  var top = floor;
  for (final w in words) {
    final c = ocrDiagCover(w, lw);
    if (c > top) {
      top = c;
      best = w;
    }
  }
  return best;
}

/// The words the models read where the layer carried nothing: the
/// junk of a border, the noise of a scan, the ink of a stamp.
List<OcrWorkerWord> ocrDiagSpurious(
    List<OcrWorkerWord> words, List<OcrDiagLayerWord> layer) {
  final out = <OcrWorkerWord>[];
  for (final w in words) {
    var covered = false;
    for (final lw in layer) {
      if (ocrDiagCover(w, lw) >= 0.05) {
        covered = true;
        break;
      }
    }
    if (!covered) out.add(w);
  }
  return out;
}

/// The count of the families of [hits], every family present at 0 so a
/// reader never guesses a missing key.
Map<String, int> ocrDiagCounts(List<OcrDiagHit> hits) {
  final counts = <String, int>{
    for (final f in OcrDiagFamily.values) f.name: 0,
  };
  for (final h in hits) {
    counts[h.family.name] = (counts[h.family.name] ?? 0) + 1;
  }
  return counts;
}

/// The tokens of a text, the count the walk of the screen reports: a
/// run of whitespace closes a word.
int ocrDiagTokens(String text) {
  final t = text.trim();
  if (t.isEmpty) return 0;
  return t.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).length;
}

/// One line of the JSONL of the probe: the raw answer of the models,
/// the words of the layer and the verdict, so a reader replays the
/// classification without the app. The keys never change without a
/// lot: tools/ocr_diag/run.ps1 and the reports of the lots read them.
Map<String, dynamic> ocrDiagRecord({
  required String doc,
  required int page,
  required int cap,
  required double pxPerPt,
  required List<double> size,
  required int millis,
  required List<OcrWorkerWord> words,
  required List<OcrDiagLayerWord> layer,
  String? note,
}) {
  final hits = ocrDiagHits(words, layer);
  final spurious = ocrDiagSpurious(words, layer);
  final scores = [for (final w in words) w.score];
  var low = 0.0, high = 0.0, sum = 0.0;
  if (scores.isNotEmpty) {
    low = scores.first;
    high = scores.first;
    for (final s in scores) {
      sum += s;
      if (s < low) low = s;
      if (s > high) high = s;
    }
  }
  return <String, dynamic>{
    'doc': doc,
    'page': page,
    'cap': cap,
    'note': note,
    'pxPerPt': pxPerPt,
    'size': size,
    'millis': millis,
    'boxes': words.length,
    'tokens': ocrDiagTokens(words.map((w) => w.text).join(' ')),
    'layerTokens': ocrDiagTokens(layer.map((w) => w.text).join(' ')),
    'score': <String, dynamic>{
      'min': low,
      'mean': scores.isEmpty ? 0.0 : sum / scores.length,
      'max': high,
    },
    'counts': ocrDiagCounts(hits),
    'spurious': spurious.length,
    /* lot 476: the floor of the walk and the boxes it drops. Paddle
       hands every crop to the dictionary ( text_rec_score_thresh
       0.0 ), we drop the doubting heads at 0.5: these two keys say
       how many words that rule cost on this page, so the floor
       argues on a number and never on a hunch. */
    'floor': kOcrMinScore,
    'below': words.where((w) => w.score < kOcrMinScore).length,
    'words': <List<dynamic>>[
      for (final w in words)
        <dynamic>[w.text, w.score, w.x, w.y, w.w, w.h],
    ],
    'layer': <List<dynamic>>[
      for (final lw in layer)
        <dynamic>[lw.text, lw.line, lw.x, lw.y, lw.w, lw.h],
    ],
    'hits': <Map<String, dynamic>>[for (final h in hits) h.toMap()],
  };
}

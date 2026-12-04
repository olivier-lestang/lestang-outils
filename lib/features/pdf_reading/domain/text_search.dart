/* The text search of the reader ( lot 186 ): the worker extracts the
   text of every page with pdfium inside the sandbox, the matching
   itself lives here, pure and tested. The search folds the case and
   the accents of the Latin scripts, so "heritage" finds "héritage",
   and collapses every run of whitespace to one space. The fold keeps
   an index map, so a hit found in the folded text walks back to the
   exact code units of the original page, where the character rects
   of the worker wait.
   SPDX-License-Identifier: MIT. */

/// One folded string: [text] is the folded text, [map] walks every
/// folded code unit back to its original code unit index.
class FoldedText {
  FoldedText(this.text, this.map);

  final String text;
  final List<int> map;
}

/* The fold map of the precomposed Latin letters: every accented
   letter of the Latin-1 supplement and of the Latin extended-A
   block walks to its base letter, one code unit for one code unit,
   the index map stays exact. */
const Map<int, int> _foldAccents = {
  0xC0: 0x61, 0xC1: 0x61, 0xC2: 0x61, 0xC3: 0x61, 0xC4: 0x61, 0xC5: 0x61,
  0xE0: 0x61, 0xE1: 0x61, 0xE2: 0x61, 0xE3: 0x61, 0xE4: 0x61, 0xE5: 0x61,
  0xC7: 0x63, 0xE7: 0x63,
  0xC8: 0x65, 0xC9: 0x65, 0xCA: 0x65, 0xCB: 0x65,
  0xE8: 0x65, 0xE9: 0x65, 0xEA: 0x65, 0xEB: 0x65,
  0xCC: 0x69, 0xCD: 0x69, 0xCE: 0x69, 0xCF: 0x69,
  0xEC: 0x69, 0xED: 0x69, 0xEE: 0x69, 0xEF: 0x69,
  0xD1: 0x6E, 0xF1: 0x6E,
  0xD2: 0x6F, 0xD3: 0x6F, 0xD4: 0x6F, 0xD5: 0x6F, 0xD6: 0x6F, 0xD8: 0x6F,
  0xF2: 0x6F, 0xF3: 0x6F, 0xF4: 0x6F, 0xF5: 0x6F, 0xF6: 0x6F, 0xF8: 0x6F,
  0xD9: 0x75, 0xDA: 0x75, 0xDB: 0x75, 0xDC: 0x75,
  0xF9: 0x75, 0xFA: 0x75, 0xFB: 0x75, 0xFC: 0x75,
  0xDD: 0x79, 0xFD: 0x79, 0xFF: 0x79,
  0xC6: 0x61, 0xE6: 0x61, 0xDE: 0x74, 0xFE: 0x74,
  0xDF: 0x73, 0x131: 0x69, 0x141: 0x6C, 0x142: 0x6C,
  0x15A: 0x73, 0x15B: 0x73, 0x17A: 0x7A, 0x17B: 0x7A, 0x179: 0x7A,
  0x105: 0x61, 0x107: 0x63, 0x119: 0x65, 0x11B: 0x65, 0x14D: 0x6F,
  0x151: 0x6F, 0x165: 0x74, 0x173: 0x75, 0x10D: 0x63, 0x111: 0x64,
  0x144: 0x6E, 0x148: 0x6E, 0x159: 0x72, 0x15F: 0x73, 0x163: 0x74,
  0x17C: 0x7A, 0x175: 0x77, 0xF8: 0x6F,
};

/// Folds one string for the search: lower case, base letters for the
/// accents, one space for every run of whitespace. The map keeps the
/// original code unit index of every folded code unit.
FoldedText foldForSearch(String s) {
  final buf = StringBuffer();
  final map = <int>[];
  for (var i = 0; i < s.length; i++) {
    final cu = s.codeUnitAt(i);
    if (cu >= 0xD800 && cu <= 0xDBFF && i + 1 < s.length) {
      /* a surrogate pair leaves the fold untouched, the map keeps
         its two code units */
      buf.writeCharCode(cu);
      buf.writeCharCode(s.codeUnitAt(i + 1));
      map..add(i)..add(i + 1);
      i++;
      continue;
    }
    var f = cu;
    if (cu >= 0x41 && cu <= 0x5A) {
      f = cu + 32;
    } else {
      final m = _foldAccents[cu];
      if (m != null) f = m;
    }
    if (f == 0x20 || f == 0x09 || f == 0x0A || f == 0x0D || f == 0xA0) {
      if (buf.isNotEmpty &&
          buf.toString().codeUnitAt(buf.length - 1) == 0x20) {
        continue;
      }
      f = 0x20;
    }
    buf.writeCharCode(f);
    map.add(i);
  }
  return FoldedText(buf.toString(), map);
}

/// One hit in the original text: [start] and [length] are code unit
/// indices of the original page text.
class SearchHitRaw {
  const SearchHitRaw(this.start, this.length);

  final int start;
  final int length;
}

/// Every hit of [query] in [pageText]: the query folds the same way
/// as the page, the folded match walks back through the map.
List<SearchHitRaw> findHits(String pageText, String query) {
  final fq = foldForSearch(query).text.trim();
  if (fq.isEmpty) return const [];
  final ft = foldForSearch(pageText);
  final out = <SearchHitRaw>[];
  var i = 0;
  while (true) {
    final j = ft.text.indexOf(fq, i);
    if (j < 0) break;
    final last = j + fq.length - 1;
    out.add(SearchHitRaw(ft.map[j], ft.map[last] - ft.map[j] + 1));
    i = j + fq.length;
  }
  return out;
}

/// One hit as the worker answers it: the page number ( 1 based ),
/// the code unit range in the page text and the merged character
/// rects in DISPLAY coordinates ( x and y from the top left corner,
/// y down, the tile rotation already applied ).
class SearchHit {
  const SearchHit(this.page, this.start, this.length, this.rects);

  final int page;
  final int start;
  final int length;

  /// The merged rects as [ left, top, right, bottom ].
  final List<List<double>> rects;

  Map<String, dynamic> toMap() => {
        'page': page,
        'start': start,
        'len': length,
        'rects': rects,
      };

  static SearchHit? fromMap(Map<String, dynamic> m) {
    final page = m['page'];
    final start = m['start'];
    final len = m['len'];
    if (page is! int || start is! int || len is! int) return null;
    final rects = <List<double>>[];
    final raw = m['rects'];
    if (raw is List) {
      for (final r in raw) {
        if (r is List && r.length == 4) {
          rects.add([
            for (final v in r) (v as num).toDouble(),
          ]);
        }
      }
    }
    return SearchHit(page, start, len, rects);
  }
}

/// Merges the character rects of one hit into display rects: the
/// characters of one line share their band, the rects of the band
/// that overlap or touch merge into one. [rects] are
/// [ left, top, right, bottom ] in display coordinates.
List<List<double>> mergeRects(List<List<double>> rects, {double gap = 2.0}) {
  if (rects.isEmpty) return const [];
  final sorted = [...rects]
    ..sort((a, b) => a[1] != b[1] ? a[1].compareTo(b[1]) : a[0].compareTo(b[0]));
  final out = <List<double>>[];
  for (final r in sorted) {
    final last = out.isEmpty ? null : out.last;
    if (last != null &&
        r[1] <= last[1] + (last[3] - last[1]) * 0.6 &&
        r[0] <= last[2] + gap) {
      last[2] = r[2] > last[2] ? r[2] : last[2];
      last[3] = r[3] > last[3] ? r[3] : last[3];
      if (r[1] < last[1]) last[1] = r[1];
    } else {
      out.add([r[0], r[1], r[2], r[3]]);
    }
  }
  return out;
}

/// One rect of the PDF page ( x from the left, y from the BOTTOM,
/// y up ) to the DISPLAY frame ( x from the left, y from the top,
/// y down, the page turned by [quarterTurns] clockwise ). [baseW]
/// and [baseH] are the sizes of the base frame, [dispW] and [dispH]
/// the sizes of the displayed page.
List<double> pdfRectToDisplay(
    double l, double t, double r, double b, int quarterTurns,
    double baseW, double baseH, double dispW, double dispH) {
  /* the PDF frame counts from the bottom: the base frame of the
     model counts from the top */
  final bx1 = l, by1 = baseH - t;
  final bx2 = r, by2 = baseH - b;
  final p1 = baseToDisplay(bx1, by1, quarterTurns, dispW, dispH);
  final p2 = baseToDisplay(bx2, by2, quarterTurns, dispW, dispH);
  final x1 = p1[0] < p2[0] ? p1[0] : p2[0];
  final x2 = p1[0] > p2[0] ? p1[0] : p2[0];
  final y1 = p1[1] < p2[1] ? p1[1] : p2[1];
  final y2 = p1[1] > p2[1] ? p1[1] : p2[1];
  return [x1, y1, x2, y2];
}

/// One point of the base frame ( y down from the top ) to the
/// display frame: the inverse of the un-rotation of the marks.
List<double> baseToDisplay(
    double x, double y, int quarterTurns, double dispW, double dispH) {
  switch (quarterTurns % 4) {
    case 1:
      return [dispW - y, x];
    case 2:
      return [dispW - x, dispH - y];
    case 3:
      return [y, dispH - x];
    default:
      return [x, y];
  }
}

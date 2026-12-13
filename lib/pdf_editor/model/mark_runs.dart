/* Lot 312: the styled words of the typewriter. A text mark keeps
   its words as a run of fragments ( lot 312: the words wear their
   own styles ): one PdfMarkRun per fragment carries its text, its
   bold, italic, underline, strike and superscript flags and its
   own point size and colour ( null reads the size and the colour
   of the mark ). The plain words stay the single truth of /Contents,
   the /RC rich contents of the readers ( Foxit, PDF-XChange ) and
   the appearance stream walk out of the same runs, so the words
   never answer twice. The parser of /RC reads the XHTML of every
   reader tolerantly: unknown tags, single quoted styles, numeric
   entities outside the Windows ANSI ( &#20320; = 你 ), the line
   breaks of &#13; and <br>, a broken body answers null and the
   caller falls back to the plain words. Pure Dart, no io, the
   isolate of the import walks it.
   SPDX-License-Identifier: MIT. */

/// One styled fragment of the words of a text mark.
class PdfMarkRun {
  const PdfMarkRun({
    required this.text,
    this.bold = false,
    this.italic = false,
    this.underline = false,
    this.strike = false,
    this.sup = false,
    this.fontSize,
    this.color,
  });

  final String text;
  final bool bold;
  final bool italic;
  final bool underline;
  final bool strike;

  /// The superscript of the typewriter ( the <sup> of the readers ).
  final bool sup;

  /// The point size of the fragment, null reads the size of the
  /// mark.
  final double? fontSize;

  /// The 0xffRRGGBB colour of the fragment, null reads the colour
  /// of the mark.
  final int? color;

  /// The JSON map of the run ( the isolate of the import, the
  /// annotation bridge, the session of the editor ).
  Map<String, dynamic> toMap() => {
        'tx': text,
        'b': bold ? 1 : 0,
        'i': italic ? 1 : 0,
        'u': underline ? 1 : 0,
        's': strike ? 1 : 0,
        'p': sup ? 1 : 0,
        'fs': fontSize,
        'c': color,
      };

  /// The run back from its map, null when the words are missing.
  static PdfMarkRun? fromMap(Map<String, dynamic> m) {
    final tx = m['tx'];
    if (tx is! String) return null;
    return PdfMarkRun(
      text: tx,
      bold: m['b'] == 1,
      italic: m['i'] == 1,
      underline: m['u'] == 1,
      strike: m['s'] == 1,
      sup: m['p'] == 1,
      fontSize: m['fs'] is num ? (m['fs'] as num).toDouble() : null,
      color: m['c'] is int ? m['c'] as int : null,
    );
  }
}

/// The plain words of the runs ( the /Contents of the file, the
/// tooltip of the readers ).
String plainTextOfRuns(List<PdfMarkRun> runs) =>
    [for (final r in runs) r.text].join();

/// The maps of the runs ( the annotation of the pdf_format layer
/// carries plain maps, the mark model never crosses down ), null
/// when the runs are empty.
List<Map<String, dynamic>>? runsToMaps(List<PdfMarkRun> runs) =>
    runs.isEmpty ? null : [for (final r in runs) r.toMap()];

/// The runs back from their maps, null when the list is empty or
/// broken ( the caller falls back to the plain words ).
List<PdfMarkRun>? runsFromMaps(List<Map<String, dynamic>>? maps) {
  if (maps == null || maps.isEmpty) return null;
  final out = <PdfMarkRun>[];
  for (final m in maps) {
    final r = PdfMarkRun.fromMap(m);
    if (r == null) return null;
    out.add(r);
  }
  return out;
}

/// The XML escape of the rich contents ( lot 300, the readers of
/// Foxit and PDF-XChange parse the same XHTML ).
String xmlEscape(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');

/* The point size of the styles writes like Foxit: no trailing
   .0 on a whole number ( 12pt, never 12.0pt ). */
String _pt(double v) => v == v.roundToDouble() ? '${v.round()}' : '$v';

String _hex6(int color) =>
    (color & 0xffffff).toRadixString(16).padLeft(6, '0');

/* One line of the export: the runs of the line, the line breaks
   already split out. */
class _RichLine {
  final List<PdfMarkRun> runs = [];
}

/* The lines of the runs: a run may hold a line break inside its
   words, the split walks every fragment into its own line. */
List<_RichLine> _richLinesOf(List<PdfMarkRun> runs) {
  final lines = <_RichLine>[_RichLine()];
  for (final r in runs) {
    final parts = r.text.split('\n');
    for (var i = 0; i < parts.length; i++) {
      if (i > 0) lines.add(_RichLine());
      if (parts[i].isNotEmpty) {
        lines.last.runs.add(PdfMarkRun(
          text: parts[i],
          bold: r.bold,
          italic: r.italic,
          underline: r.underline,
          strike: r.strike,
          sup: r.sup,
          fontSize: r.fontSize,
          color: r.color,
        ));
      }
    }
  }
  return lines;
}

String _decorationOf(bool underline, bool strike) {
  if (!underline && !strike) return '';
  final parts = [
    if (underline) 'underline',
    if (strike) 'line-through',
  ];
  return parts.join(' ');
}

/* The style attribute of one span: the first span of the first
   line carries the defaults ( the text-align, the size and the
   colour of the mark ) like the lot 300 single span, the readers
   that read the first span only still size the words right. A
   run that wears its own size or colour writes them, whatever
   its seat: the parse of every reader reads them back. */
String _spanStyle(PdfMarkRun r, double fontSize, int color,
    {required bool withDefaults}) {
  final parts = <String>[];
  if (withDefaults || r.fontSize != null) {
    parts.add('font-size:${_pt(r.fontSize ?? fontSize)}pt');
  }
  if (withDefaults || r.color != null) {
    parts.add('color:#${_hex6(r.color ?? color)}');
  }
  if (withDefaults) parts.insert(0, 'text-align:left');
  if (r.bold) parts.add('font-weight:bold');
  if (r.italic) parts.add('font-style:italic');
  final deco = _decorationOf(r.underline, r.strike);
  if (deco.isNotEmpty) parts.add('text-decoration:$deco');
  if (parts.isEmpty) return '';
  return ' style="${parts.join(';')}"';
}

String _spanOf(PdfMarkRun r, double fontSize, int color,
    {required bool withDefaults}) {
  final style = _spanStyle(r, fontSize, color, withDefaults: withDefaults);
  final words = xmlEscape(r.text);
  return r.sup
      ? '<span$style><sup>$words</sup></span>'
      : '<span$style>$words</span>';
}

/// Lot 312: the /RC rich contents of a text mark that wears runs,
/// one paragraph per line, one span per run ( the XHTML the
/// readers of Foxit and PDF-XChange parse back ). [fontSize] and
/// [color] answer the defaults of the mark.
String richContentsOfRuns(List<PdfMarkRun> runs, double fontSize,
    int color) {
  final lines = _richLinesOf(runs);
  final ps = <String>[];
  for (var li = 0; li < lines.length; li++) {
    final spans = <String>[];
    final line = lines[li].runs;
    for (var ri = 0; ri < line.length; ri++) {
      spans.add(_spanOf(line[ri], fontSize, color,
          withDefaults: li == 0 && ri == 0));
    }
    ps.add('<p dir="ltr">${spans.join()}</p>');
  }
  return '<?xml version="1.0"?><body '
      'xmlns="http://www.w3.org/1999/xhtml" '
      'xmlns:xfa="http://www.xfa.org/schema/xfa-data/1.0/" '
      'xfa:spec="2.0.2">${ps.join()}</body>';
}

/* The entity decode of the rich contents: the readers write
   &#13; for their line breaks and numeric entities for the words
   outside the Windows ANSI ( &#20320; = 你 ), the decode walks
   them back into the Dart string. &amp; answers last so the
   escaped entities of the file never decode twice. */
String _xmlDecode(String s) => s
    .replaceAll('&#13;', '\n')
    .replaceAll('&#10;', '\n')
    .replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'),
        (m) => String.fromCharCode(int.tryParse(m[1]!, radix: 16) ?? 0x3f))
    .replaceAllMapped(RegExp(r'&#([0-9]+);'),
        (m) => String.fromCharCode(int.tryParse(m[1]!) ?? 0x3f))
    .replaceAll('&quot;', '"')
    .replaceAll('&apos;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&');

/* The declarations of one style attribute, lowercased keys, the
   single and double quotes of the wild files both answer. */
Map<String, String> _styleDeclarations(String tag) {
  /* Lot 312: the style regex reads a raw triple-quoted string:
     a single quote inside a one-quote raw string closes it. */
  final m = RegExp(
          r'''style\s*=\s*(?:"([^"]*)"|'([^']*)')''')
      .firstMatch(tag);
  final raw = m?[1] ?? m?[2];
  if (raw == null) return {};
  final out = <String, String>{};
  for (final decl in raw.split(';')) {
    final i = decl.indexOf(':');
    if (i <= 0) continue;
    out[decl.substring(0, i).trim().toLowerCase()] =
        decl.substring(i + 1).trim().toLowerCase();
  }
  return out;
}

double? _fsOf(Map<String, String> style) {
  final raw = style['font-size'];
  if (raw == null) return null;
  final m = RegExp(r'(-?[0-9]+(?:\.[0-9]+)?)').firstMatch(raw);
  final v = m == null ? null : double.tryParse(m[1]!);
  return v == null || v <= 0 ? null : v;
}

int? _colorOf(Map<String, String> style) {
  final raw = style['color'];
  if (raw == null) return null;
  final m = RegExp(r'#([0-9a-fA-F]{6}|[0-9a-fA-F]{3})').firstMatch(raw);
  if (m == null) return null;
  var hex = m[1]!;
  if (hex.length == 3) {
    hex = [for (final ch in hex.split('')) '$ch$ch'].join();
  }
  return 0xff000000 | int.parse(hex, radix: 16);
}

bool _weightBold(Map<String, String> style) {
  final w = style['font-weight'];
  return w == 'bold' || w == 'bolder' ||
      (w != null && RegExp(r'^[1-9]00$').hasMatch(w));
}

/* The underline and the strike of one text-decoration
   declaration, the double decoration answers both. */
bool _hasDecoration(Map<String, String> style, String kind) {
  final d = style['text-decoration'];
  return d != null &&
      d.split(RegExp(r'[ ,]')).contains(kind) &&
      !d.split(RegExp(r'[ ,]')).contains('none');
}

/// Lot 312: the runs back from the /RC rich contents of a reader,
/// null when the body is broken or empty ( the caller falls back
/// to the plain words of /Contents ). Tolerant: unknown tags
/// walk their words out, the entities decode, the line breaks of
/// <p>, <br> and &#13; split the lines, the adjacent runs of the
/// same style fold into one.
List<PdfMarkRun>? runsFromRichContents(String? rich) {
  if (rich == null || !rich.contains('<')) return null;
  final runs = <PdfMarkRun>[];
  var style = <String, String>{};
  var supDepth = 0;
  void emit(String raw, {bool newline = false}) {
    final words = newline ? '\n' : _xmlDecode(raw);
    if (words.isEmpty) return;
    final last = runs.isNotEmpty ? runs.last : null;
    final sameStyle = last != null &&
        last.bold == _weightBold(style) &&
        last.italic == (style['font-style'] == 'italic' ||
            style['font-style'] == 'oblique') &&
        last.underline == _hasDecoration(style, 'underline') &&
        last.strike == _hasDecoration(style, 'line-through') &&
        last.sup == (supDepth > 0) &&
        last.fontSize == _fsOf(style) &&
        last.color == _colorOf(style);
    if (sameStyle) {
      runs[runs.length - 1] = PdfMarkRun(
        text: '${last.text}$words',
        bold: last.bold,
        italic: last.italic,
        underline: last.underline,
        strike: last.strike,
        sup: last.sup,
        fontSize: last.fontSize,
        color: last.color,
      );
      return;
    }
    runs.add(PdfMarkRun(
      text: words,
      bold: _weightBold(style),
      italic: style['font-style'] == 'italic' ||
          style['font-style'] == 'oblique',
      underline: _hasDecoration(style, 'underline'),
      strike: _hasDecoration(style, 'line-through'),
      sup: supDepth > 0,
      fontSize: _fsOf(style),
      color: _colorOf(style),
    ));
  }

  final tagRe = RegExp(r'<[^>]*>');
  var at = 0;
  for (final m in tagRe.allMatches(rich)) {
    if (m.start > at) emit(rich.substring(at, m.start));
    final tag = m[0]!.toLowerCase();
    if (tag.startsWith('<span')) {
      style = _styleDeclarations(m[0]!);
    } else if (tag.startsWith('</span')) {
      style = {};
    } else if (tag.startsWith('<sup')) {
      supDepth++;
    } else if (tag.startsWith('</sup')) {
      if (supDepth > 0) supDepth--;
    } else if (tag.startsWith('<br')) {
      emit('', newline: true);
    } else if (tag.startsWith('<p>') || tag.startsWith('<p ')) {
      /* the paragraphs of the readers split the lines, the body
         of the first paragraph answers no break, a break that
         already landed never doubles */
      if (runs.isNotEmpty && !runs.last.text.endsWith('\n')) {
        emit('', newline: true);
      }
    }
    at = m.end;
  }
  if (at < rich.length) emit(rich.substring(at));
  /* an empty body answers null, the caller falls back to the
     plain words of /Contents */
  return runs.isEmpty ? null : runs;
}

/* Lot 316: the rich words of the inline editor. The format bar of
   the typewriter asks three pure walks: the runs aligned to the
   new words of the editor ( the styles around the edit survive,
   the typed words inherit the style of the char before the caret,
   a whole replace answers plain words ), the style delta of a
   range ( the covered fragments split at the boundaries ) and the
   uniform style of a range ( the tri-state of the bar: true the
   whole range wears it, false none does, null the range mixes ).
   Pure Dart, no io, the tests of the simulation walk them.
   SPDX-License-Identifier: MIT. */

/// Lot 316: one style ask of the format bar over a range of the
/// words. A null flag leaves its style alone, the value walks the
/// covered fragments.
class PdfRunStyleDelta {
  const PdfRunStyleDelta({
    this.bold,
    this.italic,
    this.underline,
    this.strike,
    this.fontSize,
    this.color,
  });

  final bool? bold;
  final bool? italic;
  final bool? underline;
  final bool? strike;

  /// The point size the range wears after the ask.
  final double? fontSize;

  /// The 0xffRRGGBB colour the range wears after the ask.
  final int? color;

  /// True when the ask carries nothing, the caller sleeps.
  bool get isEmpty =>
      bold == null &&
      italic == null &&
      underline == null &&
      strike == null &&
      fontSize == null &&
      color == null;
}

/* One piece of the run list at its absolute offset of the plain
   words, the walk the splits share. */
class _RunPiece {
  const _RunPiece(this.at, this.run);
  final int at;
  final PdfMarkRun run;
}

List<_RunPiece> _piecesOf(List<PdfMarkRun> runs) {
  final out = <_RunPiece>[];
  var at = 0;
  for (final r in runs) {
    out.add(_RunPiece(at, r));
    at += r.text.length;
  }
  return out;
}

PdfMarkRun _withText(PdfMarkRun r, String text) => PdfMarkRun(
      text: text,
      bold: r.bold,
      italic: r.italic,
      underline: r.underline,
      strike: r.strike,
      sup: r.sup,
      fontSize: r.fontSize,
      color: r.color,
    );

/* The style of the plain words at [offset], the plain run past the
   end ( the caret of a whole replace reads plain ). */
PdfMarkRun _styleAt(List<PdfMarkRun> runs, int offset) {
  for (final p in _piecesOf(runs)) {
    if (p.at <= offset && offset < p.at + p.run.text.length) {
      return p.run;
    }
  }
  return const PdfMarkRun(text: '');
}

/* The runs cut at every offset of [cuts]: the pieces keep their
   style, the cuts on the seats of the split change nothing, the
   empty pieces never answer. */
List<PdfMarkRun> _splitRuns(List<PdfMarkRun> runs, List<int> cuts) {
  final ins = List<int>.from(cuts)..sort();
  final out = <PdfMarkRun>[];
  var at = 0;
  for (final r in runs) {
    final end = at + r.text.length;
    var from = at;
    for (final cut in ins) {
      if (cut <= from) continue;
      if (cut >= end) break;
      out.add(_withText(r, r.text.substring(from - at, cut - at)));
      from = cut;
    }
    if (from < end) out.add(_withText(r, r.text.substring(from - at)));
    at = end;
  }
  return out;
}

/// Lot 316: the fold of a run list: the adjacent fragments of the
/// same style join into one, the empty pieces drop, plain words
/// alone answer no runs ( the legacy shape of a plain mark ).
List<PdfMarkRun> normalizeRuns(List<PdfMarkRun> runs) {
  final out = <PdfMarkRun>[];
  for (final r in runs) {
    if (r.text.isEmpty) continue;
    final last = out.isEmpty ? null : out.last;
    if (last != null &&
        last.bold == r.bold &&
        last.italic == r.italic &&
        last.underline == r.underline &&
        last.strike == r.strike &&
        last.sup == r.sup &&
        last.fontSize == r.fontSize &&
        last.color == r.color) {
      out[out.length - 1] = _withText(last, '${last.text}${r.text}');
    } else {
      out.add(r);
    }
  }
  if (out.length == 1 &&
      !out.first.bold &&
      !out.first.italic &&
      !out.first.underline &&
      !out.first.strike &&
      !out.first.sup &&
      out.first.fontSize == null &&
      out.first.color == null) {
    return const [];
  }
  return out;
}

/* Lot 316: the runs of the head [0, until) and of the tail
   [from, end), cut at their boundary, the walk the merge shares. */
List<PdfMarkRun> _runsBefore(List<PdfMarkRun> runs, int until) {
  if (until <= 0) return const [];
  final out = <PdfMarkRun>[];
  var at = 0;
  for (final piece in _splitRuns(runs, [until])) {
    final end = at + piece.text.length;
    if (at + piece.text.length <= until) {
      out.add(piece);
    } else if (at < until) {
      out.add(_withText(piece, piece.text.substring(0, until - at)));
    }
    at = end;
  }
  return out;
}

List<PdfMarkRun> _runsFrom(List<PdfMarkRun> runs, int from) {
  if (from <= 0) return List.of(runs);
  final out = <PdfMarkRun>[];
  var at = 0;
  for (final piece in _splitRuns(runs, [from])) {
    if (at >= from) {
      out.add(piece);
    } else if (at + piece.text.length > from) {
      out.add(_withText(piece, piece.text.substring(from - at)));
    }
    at += piece.text.length;
  }
  return out;
}

/// Lot 316: the runs aligned to the new words of the inline editor.
/// The edit reads as the common prefix and suffix around it: the
/// styles before and after survive, the inserted words inherit the
/// style of the char before the caret ( the plain words when the
/// replace owns everything, the legacy shape of a plain mark ),
/// so a typed word inside a bold fragment stays bold.
List<PdfMarkRun> runsMergedIntoText(
    List<PdfMarkRun> runs, String newText) {
  final old = plainTextOfRuns(runs);
  if (newText == old) return runs;
  var p = 0;
  final shortest =
      old.length < newText.length ? old.length : newText.length;
  while (p < shortest && old[p] == newText[p]) {
    p++;
  }
  var s = 0;
  while (s < shortest - p &&
      old.codeUnitAt(old.length - 1 - s) ==
          newText.codeUnitAt(newText.length - 1 - s)) {
    s++;
  }
  final head = _runsBefore(runs, p);
  final tail = _runsFrom(runs, old.length - s);
  final inserted = newText.substring(p, newText.length - s);
  if (inserted.isEmpty) return normalizeRuns([...head, ...tail]);
  /* the typed words inherit the style of the char before the
     caret, the plain words at the head of the whole replace */
  final style = p > 0 ? _styleAt(runs, p - 1) : const PdfMarkRun(text: '');
  return normalizeRuns(
      [...head, _withText(style, inserted), ...tail]);
}

/// Lot 316: the style delta of [start, end) of the plain words:
/// the covered fragments split at the boundaries, the null flags
/// of [delta] leave their style alone, the adjacent fragments of
/// the same style fold back.
List<PdfMarkRun> runsStyledInRange(List<PdfMarkRun> runs, int start,
    int end, PdfRunStyleDelta delta) {
  final text = plainTextOfRuns(runs);
  final lo = start < 0 ? 0 : (start > text.length ? text.length : start);
  final hi = end < 0 ? 0 : (end > text.length ? text.length : end);
  if (lo >= hi || delta.isEmpty) return runs;
  final out = <PdfMarkRun>[];
  var at = 0;
  for (final piece in _splitRuns(runs, [lo, hi])) {
    final covered = at >= lo && at + piece.text.length <= hi;
    out.add(covered
        ? PdfMarkRun(
            text: piece.text,
            bold: delta.bold ?? piece.bold,
            italic: delta.italic ?? piece.italic,
            underline: delta.underline ?? piece.underline,
            strike: delta.strike ?? piece.strike,
            sup: piece.sup,
            fontSize: delta.fontSize ?? piece.fontSize,
            color: delta.color ?? piece.color,
          )
        : piece);
    at += piece.text.length;
  }
  return normalizeRuns(out);
}

/// Lot 316: the uniform style of [start, end) of the plain words,
/// the tri-state the format bar reads: a flag true means the whole
/// range wears it, false none does, null the range mixes. The
/// size and the colour answer the value every covered fragment
/// wears, null when the range mixes or reads the mark. An empty
/// range answers the empty delta ( the bar sleeps ).
PdfRunStyleDelta runsStyleInRange(
    List<PdfMarkRun> runs, int start, int end) {
  final text = plainTextOfRuns(runs);
  final lo = start < 0 ? 0 : (start > text.length ? text.length : start);
  final hi = end < 0 ? 0 : (end > text.length ? text.length : end);
  if (lo >= hi) return const PdfRunStyleDelta();
  final bolds = <bool>[];
  final italics = <bool>[];
  final underlines = <bool>[];
  final strikes = <bool>[];
  var sizes = <double>{};
  var colors = <int>{};
  for (final p in _piecesOf(runs)) {
    if (p.at >= hi || p.at + p.run.text.length <= lo) continue;
    bolds.add(p.run.bold);
    italics.add(p.run.italic);
    underlines.add(p.run.underline);
    strikes.add(p.run.strike);
    sizes.add(p.run.fontSize ?? -1.0);
    colors.add(p.run.color ?? -1);
  }
  bool? tri(List<bool> vs) =>
      vs.every((v) => v) ? true : vs.any((v) => v) ? null : false;
  final size = sizes.length == 1 ? sizes.first : -1.0;
  final color = colors.length == 1 ? colors.first : -1;
  return PdfRunStyleDelta(
    bold: tri(bolds),
    italic: tri(italics),
    underline: tri(underlines),
    strike: tri(strikes),
    fontSize: size > 0 ? size : null,
    color: color >= 0 ? color : null,
  );
}

/* The conjugation of one verb as a PDF document: the same moods and
   tenses as the screen, two cards to the row on A4 paper, the ending
   of each form kept in bold burgundy. The document goes to the save
   dialog of the platform ( the native dialog on the desktop, the
   share sheet on Android ) and the user names the file.
   The paper has no page under the cards: the tints of the screen
   solidify to their blend on white. The system font carries the
   whole Latin of the nine languages ( the caron of the Czech, the
   stroke of the Polish l, the comma below of the Romanian s ),
   which the built-in fonts of the PDF format cannot; without a
   system font the Western languages survive alone.
   SPDX-License-Identifier: MIT. */
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/features/conjugation/core.dart';
import 'package:lestang_outils/features/conjugation/engines.dart';

/* the fonts of the paper, per platform, regular and bold: Segoe UI
   on Windows, Roboto on Android, DejaVu on the Linux desk */
Future<pw.Font?> _tryFont(List<String> paths) async {
  for (final p in paths) {
    try {
      final f = File(p);
      if (await f.exists()) {
        return pw.Font.ttf(ByteData.sublistView(await f.readAsBytes()));
      }
    } catch (_) {
      // try the next candidate
    }
  }
  return null;
}

Future<(pw.Font?, pw.Font?)> _systemFonts() async => (
      await _tryFont(const [
        'C:\\Windows\\Fonts\\segoeui.ttf',
        '/System/Library/Fonts/Supplemental/Arial.ttf',
        '/system/fonts/Roboto-Regular.ttf',
        '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
      ]),
      await _tryFont(const [
        'C:\\Windows\\Fonts\\segoeuib.ttf',
        '/System/Library/Fonts/Supplemental/Arial Bold.ttf',
        '/system/fonts/Roboto-Bold.ttf',
        '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
      ]),
    );

/* the ink of the text, the grey of the persons, the burgundy of the
   endings ( the light colour of the screen, paper is always light ) */
const _ink = PdfColor(0.13, 0.13, 0.15);
const _grey = PdfColor(0.42, 0.45, 0.50);
const _burgundy = PdfColor(0.49, 0.12, 0.18);
final _headTint = PdfColor.fromHex('#f5e8ea');

/* a translucent tint of the screen, solidified on white paper */
PdfColor _solid(Color c) => PdfColor(
    (c.r * c.a + 255 * (1 - c.a)) / 255,
    (c.g * c.a + 255 * (1 - c.a)) / 255,
    (c.b * c.a + 255 * (1 - c.a)) / 255);

final _tints = [for (final c in conjTintColors) _solid(c)];

/* the styles of the document, built once per verb: the theme of the
   document carries the fonts, the styles carry the colours */
const _ink10 = pw.TextStyle(fontSize: 10, color: _ink);
const _grey9 = pw.TextStyle(fontSize: 9, color: _grey);
const _title10 = pw.TextStyle(
    fontSize: 10.5, fontWeight: pw.FontWeight.bold, color: _ink);
const _head11 = pw.TextStyle(
    fontSize: 11, fontWeight: pw.FontWeight.bold, color: _burgundy);
const _boldBurgundy = pw.TextStyle(
    fontSize: 10, color: _burgundy, fontWeight: pw.FontWeight.bold);

/* The first letter in uppercase, the rest unchanged */
String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/* the segments between parentheses switch to grey, as on the screen */
List<pw.TextSpan> _greySpans(String text) {
  final out = <pw.TextSpan>[];
  var rest = text;
  final re = RegExp(r'\([^)]*\)');
  while (rest.isNotEmpty) {
    final m = re.firstMatch(rest);
    if (m == null) {
      out.add(pw.TextSpan(text: rest));
      break;
    }
    if (m.start > 0) out.add(pw.TextSpan(text: rest.substring(0, m.start)));
    out.add(pw.TextSpan(text: m[0], style: const pw.TextStyle(color: _grey)));
    rest = rest.substring(m.end);
  }
  return out;
}

/* The whole document of one verb: title, auxiliary and group, the
   table mood by mood ( the English conjugates on the grid, which
   prints as a three-column table ). */
Future<Uint8List> verbPdf(ConjugTables j, Translator t, String v,
    {bool clitic = false}) async {
  final (regular, boldFont) = await _systemFonts();
  final cap = j.header(v, clitic: clitic);
  final moods = j.render(v, clitic: clitic);
  final content = <pw.Widget>[
    pw.Text(cap['titre'] ?? v,
        style: const pw.TextStyle(
            fontSize: 20, fontWeight: pw.FontWeight.bold, color: _ink)),
  ];
  if (cap.containsKey('auxiliaire')) {
    final line = '${t('verb-auxiliary')} : ${cap['auxiliaire']}'
        '${cap.containsKey('groupe') ? ' • ${t('verb-group')} ${cap['groupe']}' : ''}';
    content.add(pw.Padding(
        padding: const pw.EdgeInsets.only(top: 3),
        child: pw.Text(line, style: const pw.TextStyle(fontSize: 11, color: _grey))));
  } else {
    content.add(pw.SizedBox(height: 8));
  }
  if (moods.isEmpty && j.language == 'en') {
    content.addAll(_englishGrid(j, v));
  } else {
    for (final m in moods) {
      content.add(pw.Container(
        margin: const pw.EdgeInsets.only(top: 12, bottom: 5),
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: pw.BoxDecoration(
            color: _headTint, borderRadius: pw.BorderRadius.circular(4)),
        child: pw.Text(_cap(m.name), style: _head11),
      ));
      content.add(_moodTable(m));
    }
  }
  /* the system font when the platform carries one, otherwise the
     built-in fonts of the format */
  final doc = pw.Document(
      theme: regular == null
          ? null
          : pw.ThemeData.withFont(base: regular, bold: boldFont ?? regular));
  doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(46),
      build: (_) => content));
  return doc.save();
}

/* the tenses of one mood, two cards to the row on the width of A4 */
pw.Widget _moodTable(Mood m) {
  final rows = <pw.TableRow>[];
  for (var i = 0; i < m.tenses.length; i += 2) {
    rows.add(pw.TableRow(children: [
      _tenseCell(m.tenses[i]),
      i + 1 < m.tenses.length ? _tenseCell(m.tenses[i + 1]) : pw.SizedBox(),
    ]));
  }
  return pw.Table(
      border: null,
      columnWidths: const {0: pw.FlexColumnWidth(), 1: pw.FlexColumnWidth()},
      children: rows);
}

/* one tense: the solid tint of its class, its title, one person and
   one form per line */
pw.Widget _tenseCell(Tense tp) {
  final tint = _tints[conjTenseTint(tp.name)];
  final lines = <pw.Widget>[];
  for (var i = 0; i < tp.val.length; i++) {
    if (tp.val[i].isNotEmpty || tp.pers[i].isNotEmpty) {
      lines.add(pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 0.4),
          child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(width: 72, child: pw.Text(tp.pers[i], style: _grey9)),
                pw.Expanded(child: _formText(tp, i)),
              ])));
    }
  }
  return pw.Container(
    margin: const pw.EdgeInsets.only(right: 8, bottom: 8),
    padding: const pw.EdgeInsets.fromLTRB(8, 5, 8, 7),
    decoration: pw.BoxDecoration(
        color: tint, borderRadius: pw.BorderRadius.circular(6)),
    child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.Text(_cap(tp.name), style: _title10),
          pw.SizedBox(height: 2),
          ...lines,
        ]),
  );
}

/* one form: plain text, the ending of the generator in bold
   burgundy, an absent form leaves a dash */
pw.Widget _formText(Tense tp, int i) {
  if (tp.val[i].isEmpty) {
    /* the simple hyphen: the em dash of the screen is not a glyph
       of the built-in fonts of the format */
    return pw.Text('-', style: _grey9);
  }
  final ending = tp.end == null ? '' : (i < tp.end!.length ? tp.end![i] : '');
  final pieces = conjFormPieces(tp.val[i], ending);
  return pw.RichText(
      text: pw.TextSpan(style: _ink10, children: [
    for (final p in pieces) ...[
      ..._greySpans(p.plain),
      if (p.end != null) pw.TextSpan(text: p.end, style: _boldBurgundy),
    ],
  ]));
}

/* the English verb: its grid of seven neighbours, three columns */
List<pw.Widget> _englishGrid(ConjugTables j, String v) {
  final g = j.englishGrid(v);
  return [
    pw.Container(
      margin: const pw.EdgeInsets.only(top: 12, bottom: 5),
      child: pw.Table(
          border: pw.TableBorder.all(color: const PdfColor(0.8, 0.8, 0.82), width: 0.5),
          columnWidths: const {
            0: pw.FlexColumnWidth(1.4),
            1: pw.FlexColumnWidth(),
            2: pw.FlexColumnWidth(),
          },
          children: [
            pw.TableRow(children: [
              _gridHead('infinitive'),
              _gridHead('preterite'),
              _gridHead('past participle'),
            ]),
            for (final r in g)
              pw.TableRow(children: [
                pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(r['verbe']!,
                        style: const pw.TextStyle(
                            fontSize: 10,
                            color: _ink,
                            fontWeight: pw.FontWeight.bold))),
                pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(r['preterit']!, style: _ink10)),
                pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(r['pp']!, style: _ink10)),
              ]),
          ]),
    ),
  ];
}

pw.Widget _gridHead(String s) => pw.Padding(
    padding: const pw.EdgeInsets.all(4),
    child: pw.Text(s,
        style: const pw.TextStyle(
            fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: _burgundy)));

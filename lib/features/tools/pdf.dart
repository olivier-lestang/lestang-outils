/* PDF compression: the file is rasterised page by page via pdfium
   ( package printing ), encoded to JPEG ( package image ), then rebuilt
   as a PDF ( package pdf ). The performance libraries preferred to the
   lightweight libraries of the web, all under an MIT or related Apache
   license. The JPEG encode of the pages runs on every core of the
   machine, a pool of workers takes the pages one by one, the bar
   shows the rate of progress of the run. SPDX-License-Identifier: MIT. */
import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:lestang_outils/core/backup.dart';
import 'package:lestang_outils/shared/glass_card.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/pdf_names.dart' show pdfFileBaseName;
import 'package:lestang_outils/core/style.dart';

/* The JPEG encode of one page: a top level function, the message of
   the compute call carries only sendable values ( the PNG bytes and
   the quality ). A closure written inside the state drags the whole
   element tree of the screen into the isolate message and the
   isolate refuses it ( object is unsendable, the lot 72 Isolate.run
   turned into that error on Windows ). */
Uint8List? _encodeJpeg((Uint8List, int) args) {
  final (png, quality) = args;
  final image = img.decodePng(png);
  return image == null ? null : img.encodeJpg(image, quality: quality);
}

/* The number of pages of the file, read from the page objects of the
   document tree: the "/Type /Page" entries, "/Pages" excluded by the
   delimiter that follows. A zero means the count stays unknown ( the
   page objects then live inside a compressed object stream ), the
   bar falls back to the indeterminate rail and the pages still
   count. */
int _pageCount(List<int> bytes) {
  final s = String.fromCharCodes(
      bytes.where((b) => b < 128).map((b) => b)); // ascii only
  return RegExp(r'/Type\s*/Page[\s/>\]]').allMatches(s).length;
}

String _humanSize(int bytes) {
  if (bytes < 1024) return '$bytes o';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} Ko';
  return '${(bytes / 1024 / 1024).toStringAsFixed(2)} Mo';
}

class PdfScreen extends StatefulWidget {
  final Translator translator;
  const PdfScreen(this.translator, {super.key});

  @override
  State<PdfScreen> createState() => _PdfScreenState();
}

class _PdfScreenState extends State<PdfScreen> {
  int _dpi = 150;
  int _quality = 70;
  bool _busy = false;
  String _result = '';

  /* the rate of progress of the run, 0 to 1: null keeps the bar on
     the indeterminate rail ( the page count of the file could not
     be read or the rasterisation is still running ) */
  double? _progress;

  /* every core of the machine takes part in the encode: the pool of
     the run counts them */
  final int _cores = Platform.numberOfProcessors;

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    return GlassCard(
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
      Text(t('pdf-title'),
          style: const TextStyle(fontSize: kFsHeading, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      Text(t('pdf-help'),
          style: const TextStyle(fontSize: kFsBody, color: Colors.grey)),
      const SizedBox(height: 6),
      /* the engine of the compression and the cores of the run: the
         raster reads the file through pdfium, the encode writes the
         JPEG, the assembly rebuilds the PDF */
      const Text(
          'Moteur : pdfium ( package printing ) + JPEG ( package image ) + assemblage ( package pdf )',
          style: TextStyle(
              fontSize: kFsLabel, color: Colors.grey)),
      Text('Cœurs : $_cores',
          style: const TextStyle(fontSize: kFsLabel, color: Colors.grey)),
      const SizedBox(height: 14),
      Row(children: [
        Text('${t('pdf-dpi')} : '),
        DropdownButton<int>(
          value: _dpi,
          items: const [
            DropdownMenuItem(value: 72, child: Text('72')),
            DropdownMenuItem(value: 96, child: Text('96')),
            DropdownMenuItem(value: 150, child: Text('150')),
            DropdownMenuItem(value: 220, child: Text('220')),
          ],
          onChanged: (v) => setState(() => _dpi = v ?? _dpi),
        ),
        const SizedBox(width: 24),
        Expanded(
          child: Row(children: [
            Text('${t('pdf-quality')} : '),
            Expanded(
              child: Semantics(
                label: t('pdf-quality'),
                child: Slider(
                value: _quality.toDouble(),
                min: 30,
                max: 95,
                divisions: 13,
                label: '$_quality',
                onChanged: (v) => setState(() => _quality = v.round()),
              ),
              ),
            ),
            SizedBox(width: 40, child: Text('$_quality')),
          ]),
        ),
      ]),
      const SizedBox(height: 10),
      Wrap(spacing: 10, runSpacing: 8, children: [
        FilledButton.icon(
          onPressed: _busy ? null : _compress,
          icon: const Icon(Icons.compress),
          label: Text(t('pdf-choose')),
        ),
        if (_busy)
          const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2)),
      ]),
      if (_busy) ...[
        const SizedBox(height: 10),
        /* the rate of progress of the run: the indeterminate rail
           when the page count stays unknown, the percentage of the
           encoded pages otherwise */
        LinearProgressIndicator(value: _progress),
        if (_progress != null)
          Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('${(_progress! * 100).round()} %',
                  style: const TextStyle(fontSize: kFsLabel, color: Colors.grey))),
      ],
      if (_result.isNotEmpty) ...[
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(.06),
            borderRadius: BorderRadius.circular(10),
          ),
          child: SelectableText(_result,
              style: const TextStyle(fontSize: kFsBody)),
        ),
      ],
    ]));
  }

  Future<void> _compress() async {
    final t = widget.translator;
    final file = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'PDF', extensions: ['pdf'])
    ]);
    if (file == null) return;
    final input = File(file.path);
    final inputBytes = await input.readAsBytes();
    setState(() {
      _busy = true;
      _result = '';
      _progress = null;
    });
    try {
      /* the plugin answers first: its raster call runs unawaited, a
         missing or silent plugin would leave the stream mute and the
         spinner busy for ever, the capability check turns that into
         a readable error instead */
      final info = await Printing.info();
      if (!info.canRaster) throw Exception('canRaster: false');
      final total = _pageCount(inputBytes);
      final doc = pw.Document();
      /* the raster runs first, page by page: the plugin hands the
         pages over one at a time, the PNG of every page is kept for
         the pool */
      final pngs = <Uint8List>[];
      final dims = <(int, int)>[];
      var rastered = 0;
      await for (final page
          in Printing.raster(inputBytes, dpi: _dpi.toDouble())) {
        pngs.add(await page.toPng());
        dims.add((page.width, page.height));
        rastered++;
        if (total > 0 && mounted) {
          setState(() => _progress = rastered * .5 / total);
        }
      }
      if (pngs.isEmpty) throw Exception('no page rasterised');
      /* the JPEG encode runs on every core: a pool of workers takes
         the pages from the shared cursor, one core one worker, the
         main isolate only collects the results and builds the
         document */
      final workers = _cores.clamp(1, pngs.length);
      final jpgs = List<Uint8List?>.filled(pngs.length, null);
      var next = 0;
      var done = 0;
      Future<void> worker() async {
        for (;;) {
          final i = next++;
          if (i >= pngs.length) return;
          final quality = _quality;
          jpgs[i] = await compute(_encodeJpeg, (pngs[i], quality));
          done++;
          if (mounted) {
            setState(
                () => _progress = .5 + done * .5 / pngs.length);
          }
        }
      }

      await Future.wait([for (var k = 0; k < workers; k++) worker()]);
      var pages = 0;
      for (var i = 0; i < pngs.length; i++) {
        final jpg = jpgs[i];
        if (jpg == null) continue;
        final (w, h) = dims[i];
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat(w * 72.0 / _dpi, h * 72.0 / _dpi),
            margin: pw.EdgeInsets.zero,
            build: (c) => pw.Center(
                child: pw.Image(pw.MemoryImage(jpg), fit: pw.BoxFit.cover)),
          ),
        );
        pages++;
      }
      if (pages == 0) throw Exception('no page encoded');
      final outputBytes = await doc.save();
      /* the suggested name keeps the name of the original file, the
         suffix of the compression follows the language of the
         interface, the extension stays ( the shared helper of the
         lot 215 strips it once for every feature ) */
      final base = pdfFileBaseName(file.path);
      final saved =
          await saveBytes('$base-${t('pdf-compressed')}.pdf', outputBytes);
      if (saved && mounted) {
        setState(() {
          _result = '$pages ${t('pdf-pages')}\n'
              '${t('pdf-before')} : ${_humanSize(inputBytes.length)} → '
              '${t('pdf-after')} : ${_humanSize(outputBytes.length)} '
              '(${(100 - outputBytes.length * 100 / inputBytes.length).toStringAsFixed(0)} % ${t('pdf-smaller')})';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _result = '${t('pdf-error')} ($e)');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }
}

/* PDF page organiser: the document opens through pdfium ( package
   pdfrx ), the pages show as a grid of live thumbnails, the tiles
   reorder by drag and drop ( package reorderable_grid ), a tap
   selects, the small buttons of every tile pivot or delete the
   page. The exports run through the model of the screen: the PDF
   output rebuilds a true pdfium document from the pages kept (
   the vectors stay vectors, nothing rasterises ), the JPEG output
   renders every kept page at the chosen resolution and numbers the
   files of the series. All under an MIT or related Apache license.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:reorderable_grid/reorderable_grid.dart';

import 'package:lestang_outils/core/backup.dart';
import 'package:lestang_outils/core/glass_card.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/features/tools/pdf_pages_model.dart';

/* The engine of the organiser and the source of the page sizes, the
   pdfium render keeps the vectors of the document intact until the
   JPEG export asks for pixels */
class PdfPagesScreen extends StatefulWidget {
  final Translator translator;
  const PdfPagesScreen(this.translator, {super.key});

  @override
  State<PdfPagesScreen> createState() => _PdfPagesScreenState();
}

class _PdfPagesScreenState extends State<PdfPagesScreen> {
  PdfDocument? _doc;
  List<PdfPageModel> _pages = [];
  String _base = '';
  int _dpi = 150;
  int _quality = 90;
  bool _busy = false;
  String _result = '';

  /* the rate of progress of the export, 0 to 1: null keeps the bar on
     the indeterminate rail */
  double? _progress;

  @override
  void dispose() {
    /* the engine document holds native memory, the screen never
       leaks it: an open document dies with its screen */
    _doc?.dispose();
    super.dispose();
  }

  bool get _anySelected => _pages.any((p) => p.selected);

  PdfPageRotation _rotationOf(PdfPageModel m) =>
      PdfPageRotation.values[(m.rotation ~/ 90) % 4];

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    return GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t('pdf-pages-titre'),
          style: const TextStyle(fontSize: kFsHeading, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      Text(t('pdf-pages-aide'),
          style: const TextStyle(fontSize: kFsBody, color: Colors.grey)),
      const SizedBox(height: 6),
      const Text(
          'Moteur : pdfium ( package pdfrx ) + JPEG ( package image ) + glisser-déposer ( package reorderable_grid )',
          style: TextStyle(fontSize: kFsLabel, color: Colors.grey)),
      const SizedBox(height: 12),
      Wrap(spacing: 10, runSpacing: 8, children: [
        FilledButton.icon(
          onPressed: _busy ? null : _open,
          icon: const Icon(Icons.folder_open),
          label: Text(t('pdf-pages-ouvrir')),
        ),
        if (_doc != null) ...[
          OutlinedButton.icon(
            onPressed: _busy ? null : _close,
            icon: const Icon(Icons.close),
            label: Text(t('pdf-pages-fermer')),
          ),
          OutlinedButton.icon(
            onPressed: _busy || _pages.isEmpty
                ? null
                : () {
                    final on = !_anySelected;
                    setState(() {
                      for (final p in _pages) {
                        p.selected = on;
                      }
                    });
                  },
            icon: Icon(_anySelected
                ? Icons.deselect
                : Icons.select_all),
            label: Text(_anySelected ? t('pdf-pages-aucun') : t('pdf-pages-tout')),
          ),
        ],
      ]),
      if (_doc != null) ...[
        const SizedBox(height: 10),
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
            onChanged: _busy ? null : (v) => setState(() => _dpi = v ?? _dpi),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Row(children: [
              Text('${t('pdf-qualite')} : '),
              Expanded(
                child: Semantics(
                  label: t('pdf-qualite'),
                  child: Slider(
                    value: _quality.toDouble(),
                    min: 30,
                    max: 95,
                    divisions: 13,
                    label: '$_quality',
                    onChanged: _busy
                        ? null
                        : (v) => setState(() => _quality = v.round()),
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
            onPressed: _busy || _pages.isEmpty ? null : _exportPdf,
            icon: const Icon(Icons.picture_as_pdf),
            label: Text(t('pdf-pages-export-pdf')),
          ),
          FilledButton.icon(
            onPressed: _busy || _pages.isEmpty ? null : _exportJpeg,
            icon: const Icon(Icons.image),
            label: Text(t('pdf-pages-export-jpeg')),
          ),
          if (_busy)
            const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2)),
        ]),
        if (_pages.isNotEmpty)
          Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                  '${_pages.length} ${t('pdf-pages')}${_anySelected ? ', ${exportPages(_pages).length} ${t('pdf-pages-selection')}' : ''}',
                  style:
                      const TextStyle(fontSize: kFsLabel, color: Colors.grey))),
        if (_busy)
          Padding(
              padding: const EdgeInsets.only(top: 10),
              child: LinearProgressIndicator(value: _progress)),
      ],
      if (_result.isNotEmpty) ...[
        const SizedBox(height: 10),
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
      if (_pages.isNotEmpty)
        Expanded(
            child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: ReorderableGridView.extent(
                  maxCrossAxisExtent: 200,
                  childAspectRatio: 0.62,
                  onReorder: (oldIndex, newIndex) => setState(
                      () => reorderPages(_pages, oldIndex, newIndex)),
                  children: [
                    for (var i = 0; i < _pages.length; i++) _tile(i),
                  ],
                ))),
    ]));
  }

  /* One tile of the grid: the live thumbnail of the page ( pdfium
     renders it, the rotation of the model overrides the one of the
     page ), the badge of the original number, a tap selects, the
     small buttons pivot and delete */
  Widget _tile(int index) {
    final t = widget.translator;
    final m = _pages[index];
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      key: ValueKey('page-${m.number}'),
      padding: const EdgeInsets.all(4),
      child: Material(
        color: m.selected
            ? Theme.of(context).colorScheme.primary.withOpacity(.25)
            : glassFill(dark),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(
                color: m.selected
                    ? Theme.of(context).colorScheme.primary
                    : glassBorder(dark),
                width: m.selected ? 2 : 1)),
        child: InkWell(
          onTap: _busy
              ? null
              : () => setState(() => m.selected = !m.selected),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Expanded(
                child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: SizedBox(
                        width: double.infinity,
                        child: PdfPageView(
                          document: _doc,
                          pageNumber: m.number,
                          rotationOverride: _rotationOf(m),
                          alignment: Alignment.center,
                          backgroundColor: Colors.white,
                        )))),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 2, 2),
              child: Row(children: [
                Text('${m.number}',
                    style: const TextStyle(
                        fontSize: kFsLabel, color: Colors.grey)),
                const Spacer(),
                SizedBox(
                    width: 30,
                    height: 30,
                    child: IconButton(
                        tooltip: t('pdf-pages-pivoter'),
                        padding: EdgeInsets.zero,
                        iconSize: 16,
                        onPressed: _busy
                            ? null
                            : () => setState(
                                () => m.rotation = (m.rotation + 90) % 360),
                        icon: const Icon(Icons.rotate_90_degrees_cw))),
                SizedBox(
                    width: 30,
                    height: 30,
                    child: IconButton(
                        tooltip: t('supprimer'),
                        padding: EdgeInsets.zero,
                        iconSize: 16,
                        onPressed: _busy
                            ? null
                            : () => setState(() => _pages.removeAt(index)),
                        icon: const Icon(Icons.delete_outline))),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  void _close() {
    /* the grid rebuilds without the document first, the thumbnails
       never render against a disposed engine document */
    final old = _doc;
    setState(() {
      _doc = null;
      _pages = [];
      _result = '';
      _progress = null;
    });
    old?.dispose();
  }

  Future<void> _open() async {
    final t = widget.translator;
    final file = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'PDF', extensions: ['pdf'])
    ]);
    if (file == null) return;
    setState(() {
      _busy = true;
      _result = '';
      _progress = null;
    });
    try {
      /* the document API runs before any pdfrx widget builds, the
         engine wants its one time init first */
      await pdfrxFlutterInitialize();
      final doc = await PdfDocument.openFile(file.path);
      final old = _doc;
      setState(() {
        _doc = doc;
        _base = file.path
            .split(RegExp(r'[\\/]'))
            .last
            .replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), '');
        _pages = [
          for (var i = 1; i <= doc.pages.length; i++) PdfPageModel(i)
        ];
      });
      old?.dispose();
    } catch (e) {
      if (mounted) setState(() => _result = '${t('pdf-pages-erreur')} ($e)');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  /* The PDF export keeps the pages intact: a new pdfium document
     takes the pages of the run one by one, each one wrapped in its
     rotation, the encoder writes a true PDF, the vectors and the
     text of the source never rasterise */
  Future<void> _exportPdf() async {
    final t = widget.translator;
    final doc = _doc;
    if (doc == null) return;
    final pages = exportPages(_pages);
    setState(() {
      _busy = true;
      _result = '';
      _progress = null;
    });
    try {
      final out = await PdfDocument.createNew(sourceName: '$_base.pdf');
      try {
        out.pages = [
          for (final m in pages)
            doc.pages[m.number - 1].rotatedTo(_rotationOf(m))
        ];
        final bytes = await out.encodePdf();
        final saved =
            await saveBytes('$_base-${t('pdf-pages-organisé')}.pdf', bytes);
        if (saved && mounted) {
          setState(() => _result =
              '${pages.length} ${t('pdf-pages')} ${t('pdf-pages-enregistré')}');
        }
      } finally {
        await out.dispose();
      }
    } catch (e) {
      if (mounted) setState(() => _result = '${t('pdf-pages-erreur')} ($e)');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  /* The JPEG export renders every kept page at the chosen DPI, the
     numbers of the series grow one by one and jump over the names
     already taken in the folder, the writes never overwrite */
  Future<void> _exportJpeg() async {
    final t = widget.translator;
    final doc = _doc;
    if (doc == null) return;
    final pages = exportPages(_pages);
    final dir = await getDirectoryPath(
        confirmButtonText: t('pdf-pages-export-jpeg'));
    if (dir == null) return;
    setState(() {
      _busy = true;
      _result = '';
      _progress = 0.0;
    });
    try {
      final taken = <String>{};
      try {
        for (final entry in Directory(dir).listSync()) {
          taken.add(entry.uri.pathSegments.last);
        }
      } catch (_) {
        /* an empty or silent folder simply starts at 001 */
      }
      var n = firstFreeNumber(taken, _base);
      var done = 0;
      for (final m in pages) {
        final page = doc.pages[m.number - 1].rotatedTo(_rotationOf(m));
        final scale = _dpi / 72.0;
        /* the pixel size of the render grows with the DPI of the
           run, the clamp keeps the giant pages of the PDF posters
           inside a sane buffer */
        final w = (page.width * scale).round().clamp(1, 8192).toInt();
        final h = (page.height * scale).round().clamp(1, 8192).toInt();
        final rendered = await page.render(
            width: w, height: h, fullWidth: w.toDouble(), fullHeight: h.toDouble());
        if (rendered == null) throw Exception('render: ${m.number}');
        try {
          final jpeg = await compute(bgraToJpeg,
              (rendered.pixels, rendered.width, rendered.height, _quality));
          if (jpeg == null) throw Exception('encode: ${m.number}');
          await File('$dir/${jpegName(_base, n)}').writeAsBytes(jpeg, flush: true);
          n++;
        } finally {
          rendered.dispose();
        }
        done++;
        if (mounted) {
          setState(() => _progress = done / pages.length);
        }
      }
      if (mounted) {
        setState(() => _result =
            '$done ${t('pdf-pages')} ${t('pdf-pages-enregistré')}');
      }
    } catch (e) {
      if (mounted) setState(() => _result = '${t('pdf-pages-erreur')} ($e)');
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

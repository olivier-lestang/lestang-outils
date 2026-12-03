/* PDF page organiser: the document opens through pdfium ( package
   pdfrx ), the pages show as a grid of live thumbnails, the tiles
   reorder by drag and drop ( package reorderable_grid ), a tap
   selects, the small buttons of every tile pivot or delete the
   page. The block spans the whole tool zone ( the full layout of
   the glass card, lot 162 ), the thumbnails grow with Ctrl + wheel
   or a pinch of two fingers, a double click opens one page over
   the whole block, the Escape key or the button of the corner comes
   back to the grid. The PDF export answers twice: the original
   pages keep their vectors, the compressed run rasterises them (
   the DPI and the JPEG quality of the run ). All under an MIT or
   related Apache license. SPDX-License-Identifier: MIT. */
import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HardwareKeyboard, LogicalKeyboardKey;
import 'package:pdfrx/pdfrx.dart';
import 'package:pdf/pdf.dart' as pdfx;
import 'package:pdf/widgets.dart' as pw;
import 'package:reorderable_grid/reorderable_grid.dart';

import 'package:lestang_outils/core/backup.dart';
import 'package:lestang_outils/core/glass_card.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/features/tools/pdf_pages_model.dart';

/* the floor and the ceiling of the thumbnail zoom: the wheel and
   the pinch clamp the tile extent inside, a page stays readable
   and the giant tiles never push the grid out of the window */
const double kThumbMin = 110.0, kThumbMax = 420.0;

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

  /* the width the grid aims at for one tile: the wheel of the mouse
     with the Ctrl key and the pinch of two fingers move it */
  double _extent = 200;

  /* the index of the page shown over the whole block, null keeps
     the grid of the thumbnails on stage */
  int? _zoomed;

  /* the controller of the page view of the zoom: it lives once per
     zoom, a controller built again at every rebuild would cut the
     swipes of the user in the middle of their fling */
  PageController? _pageController;

  @override
  void dispose() {
    /* the engine document holds native memory, the screen never
       leaks it: an open document dies with its screen */
    _pageController?.dispose();
    _doc?.dispose();
    super.dispose();
  }

  bool get _anySelected => _pages.any((p) => p.selected);

  PdfPageRotation _rotationOf(PdfPageModel m) =>
      PdfPageRotation.values[(m.rotation ~/ 90) % 4];

  void _setExtent(double v) {
    final clamped = v.clamp(kThumbMin, kThumbMax).toDouble();
    if (clamped != _extent) setState(() => _extent = clamped);
  }

  void _zoomTo(int index) {
    if (index < 0 || index >= _pages.length) return;
    _pageController?.dispose();
    setState(() {
      _zoomed = index;
      _pageController = PageController(initialPage: index);
    });
  }

  void _closeZoom() {
    if (_zoomed == null) return;
    final old = _pageController;
    setState(() {
      _zoomed = null;
      _pageController = null;
    });
    /* the page view still reads its controller while the frame
       tears it down, the disposal waits for the end of the frame */
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    return GlassCard(
        full: true,
        padding: 20,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t('pdf-pages-titre'),
              style: const TextStyle(
                  fontSize: kFsHeading, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(t('pdf-pages-aide'),
              style:
                  const TextStyle(fontSize: kFsBody, color: Colors.grey)),
          const SizedBox(height: 10),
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
                icon: Icon(_anySelected ? Icons.deselect : Icons.select_all),
                label: Text(
                    _anySelected ? t('pdf-pages-aucun') : t('pdf-pages-tout')),
              ),
            ],
          ]),
          if (_doc != null) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 10, runSpacing: 8, children: [
              FilledButton.icon(
                onPressed: _busy || _pages.isEmpty ? null : _exportOriginal,
                icon: const Icon(Icons.picture_as_pdf),
                label: Text(t('pdf-pages-origine')),
              ),
              FilledButton.icon(
                onPressed: _busy || _pages.isEmpty ? null : _exportCompressed,
                icon: const Icon(Icons.compress),
                label: Text(t('pdf-pages-compression')),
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
            const SizedBox(height: 8),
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
                onChanged:
                    _busy ? null : (v) => setState(() => _dpi = v ?? _dpi),
              ),
              const SizedBox(width: 16),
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
                  SizedBox(width: 30, child: Text('$_quality')),
                ]),
              ),
            ]),
            Text(t('pdf-pages-reglages-note'),
                style:
                    const TextStyle(fontSize: kFsMicro, color: Colors.grey)),
            if (_pages.isNotEmpty)
              Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                      '${_pages.length} ${t('pdf-pages')}${_anySelected ? ', ${exportPages(_pages).length} ${t('pdf-pages-selection')}' : ''}',
                      style: const TextStyle(
                          fontSize: kFsLabel, color: Colors.grey))),
            if (_busy)
              Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: LinearProgressIndicator(value: _progress)),
          ],
          if (_result.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SelectableText(_result,
                    style: const TextStyle(fontSize: kFsBody))),
          if (_pages.isNotEmpty)
            Expanded(
                child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    /* the grid of the thumbnails answers the zoom of
                       the wheel ( Ctrl held ) and of the pinch, the
                       whole page answers the double click */
                    child: _zoomed == null ? _grid(t) : _zoomView(t)))
          else
            Expanded(
                child: Center(
                    child: _busy
                        ? const SizedBox.shrink()
                        : Text(t('pdf-pages-ouvrir'),
                            style: const TextStyle(
                                fontSize: kFsBody, color: Colors.grey)))),
        ]));
  }

  /* the raw pointers of the pinch: a Listener keeps out of the
     gesture arena, the drag of a tile keeps its own recognizer, the
     zoom only answers the day two fingers live on the screen */
  final Map<int, Offset> _pointers = {};
  double? _pinchStart, _pinchExtent;

  double _pinchDistance() {
    final positions = _pointers.values.toList();
    return (positions[0] - positions[1]).distance;
  }

  /* The grid of the thumbnails: the wheel of the mouse with Ctrl
     held grows the tiles, a pinch of two fingers does the same on
     a touch screen, a double click ( or a double tap ) opens one
     page over the whole block */
  Widget _grid(Translator t) {
    final area = ReorderableGridView.extent(
      maxCrossAxisExtent: _extent,
      childAspectRatio: 0.62,
      onReorder: (oldIndex, newIndex) =>
          setState(() => reorderPages(_pages, oldIndex, newIndex)),
      children: [
        for (var i = 0; i < _pages.length; i++) _tile(t, i),
      ],
    );
    return Tooltip(
        message: t('pdf-pages-zoom'),
        child: Listener(
            /* the wheel of the mouse zooms the tiles when Ctrl is
               held ( the pointer events carry no modifier, the
               hardware keyboard answers ) */
            onPointerSignal: (signal) {
              if (signal is PointerScrollEvent &&
                  HardwareKeyboard.instance.isControlPressed &&
                  !_busy) {
                _setExtent(_extent - signal.scrollDelta.dy / 4);
              }
            },
            /* the pinch of two fingers grows and shrinks the tiles:
               the distance between the two fingers multiplies the
               extent the pinch starts from */
            onPointerDown: (e) {
              _pointers[e.pointer] = e.localPosition;
              if (_pointers.length == 2) {
                _pinchStart = _pinchDistance();
                _pinchExtent = _extent;
              }
            },
            onPointerMove: (e) {
              if (!_pointers.containsKey(e.pointer)) return;
              _pointers[e.pointer] = e.localPosition;
              if (_pointers.length == 2 &&
                  !_busy &&
                  _pinchStart != null &&
                  _pinchStart! > 1 &&
                  _pinchExtent != null) {
                _setExtent(_pinchExtent! * _pinchDistance() / _pinchStart!);
              }
            },
            onPointerUp: (e) => _pointers.remove(e.pointer),
            onPointerCancel: (e) => _pointers.remove(e.pointer),
            child: area));
  }

  /* One tile of the grid: the live thumbnail of the page ( pdfium
     renders it, the rotation of the model overrides the one of the
     page ), the badge of the original number, a tap selects, a
     double click opens the page over the whole block, the small
     buttons pivot and delete ( 40 px of touch surface each ) */
  Widget _tile(Translator t, int index) {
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
          onDoubleTap: _busy ? null : () => _zoomTo(index),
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
                    width: 40,
                    height: 40,
                    child: IconButton(
                        tooltip: t('pdf-pages-pivoter'),
                        padding: EdgeInsets.zero,
                        iconSize: 18,
                        onPressed: _busy
                            ? null
                            : () => setState(
                                () => m.rotation = (m.rotation + 90) % 360),
                        icon: const Icon(Icons.rotate_90_degrees_cw))),
                SizedBox(
                    width: 40,
                    height: 40,
                    child: IconButton(
                        tooltip: t('supprimer'),
                        padding: EdgeInsets.zero,
                        iconSize: 18,
                        onPressed: _busy
                            ? null
                            : () {
                                setState(() {
                                  _pages.removeAt(index);
                                  if (_pages.isEmpty) _closeZoom();
                                });
                              },
                        icon: const Icon(Icons.delete_outline))),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  /* The page opened over the whole block: the swipe of a finger or
     a trackpad walks the pages, the pinch and the wheel of the
     mouse pan and zoom inside the page, the Escape key and the
     button of the corner come back to the grid */
  Widget _zoomView(Translator t) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): _closeZoom,
        },
        child: Focus(
            autofocus: true,
            child: Stack(children: [
              Positioned.fill(
                  child: PageView.builder(
                itemCount: _pages.length,
                controller: _pageController!,
                onPageChanged: (i) => setState(() => _zoomed = i),
                itemBuilder: (context, i) {
                  final m = _pages[i];
                  return InteractiveViewer(
                      maxScale: 8,
                      child: Center(
                          child: AspectRatio(
                              aspectRatio: _aspectRatioOf(m),
                              child: PdfPageView(
                                document: _doc,
                                pageNumber: m.number,
                                rotationOverride: _rotationOf(m),
                                alignment: Alignment.center,
                                backgroundColor: Colors.white,
                              ))));
                },
              )),
              Positioned(
                  top: 8,
                  right: 8,
                  /* a small pill of glass over the page, the chip
                     keeps its own size ( a nested glass card would
                     stretch over the whole area ) */
                  child: Material(
                      color: glassFillStrong(dark),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: glassBorder(dark))),
                      child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                child: Text('${_zoomed! + 1} / ${_pages.length}',
                                    style: const TextStyle(
                                        fontSize: kFsLabel,
                                        color: Colors.grey))),
                            SizedBox(
                                width: 40,
                                height: 40,
                                child: IconButton(
                                    tooltip: t('pdf-pages-pivoter'),
                                    padding: EdgeInsets.zero,
                                    iconSize: 18,
                                    onPressed: () => setState(() {
                                          final m = _pages[_zoomed!];
                                          m.rotation =
                                              (m.rotation + 90) % 360;
                                        }),
                                    icon: const Icon(
                                        Icons.rotate_90_degrees_cw))),
                            SizedBox(
                                width: 40,
                                height: 40,
                                child: IconButton(
                                    tooltip: t('pdf-pages-retour'),
                                    padding: EdgeInsets.zero,
                                    iconSize: 18,
                                    onPressed: _closeZoom,
                                    icon: const Icon(Icons.grid_view))),
                          ])))),
            ])));
  }

  /* the true aspect ratio of the page once rotated: the page view
     letterboxes by itself, the ratio keeps the white page from
     stretching on the wide screens */
  double _aspectRatioOf(PdfPageModel m) {
    final page = _doc?.pages[m.number - 1];
    final w = page?.width ?? 595.0;
    final h = page?.height ?? 842.0;
    final swap = ((m.rotation ~/ 90) % 2) == 1;
    return swap ? h / w : w / h;
  }

  void _close() {
    /* the grid rebuilds without the document first, the thumbnails
       never render against a disposed engine document */
    final old = _doc;
    setState(() {
      _doc = null;
      _pages = [];
      _zoomed = null;
      final oldController = _pageController;
      _pageController = null;
      _result = '';
      _progress = null;
      if (oldController != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => oldController.dispose());
      }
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
        _zoomed = null;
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

  /* The pages of one run: the selection when it holds one page at
     least, every displayed page otherwise */
  List<PdfPageModel> _kept() => exportPages(_pages);

  /* The original export keeps the pages intact: a new pdfium
     document takes the pages of the run one by one, each one
     wrapped in its rotation, the encoder writes a true PDF, the
     vectors and the text of the source never rasterise */
  Future<void> _exportOriginal() async {
    final t = widget.translator;
    final doc = _doc;
    if (doc == null) return;
    final pages = _kept();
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

  /* The compressed export rasterises the kept pages: every page
     renders at the DPI of the run, the encode writes the JPEG of
     the quality of the run, the assembly of the package pdf glues
     the images on pages of the size of the source. The text
     becomes an image, the file shrinks, the run of the compressor
     answers the same trade */
  Future<void> _exportCompressed() async {
    final t = widget.translator;
    final doc = _doc;
    if (doc == null) return;
    final pages = _kept();
    setState(() {
      _busy = true;
      _result = '';
      _progress = 0.0;
    });
    try {
      final document = pw.Document();
      var done = 0;
      for (final m in pages) {
        final page = doc.pages[m.number - 1].rotatedTo(_rotationOf(m));
        final jpeg = await _renderJpeg(page);
        document.addPage(pw.Page(
          pageFormat:
              pdfx.PdfPageFormat(page.width, page.height),
          margin: pw.EdgeInsets.zero,
          build: (c) => pw.Center(
              child: pw.Image(pw.MemoryImage(jpeg), fit: pw.BoxFit.cover)),
        ));
        done++;
        if (mounted) {
          setState(() => _progress = done / pages.length);
        }
      }
      final bytes = await document.save();
      final saved =
          await saveBytes('$_base-${t('pdf-compressé')}.pdf', bytes);
      if (saved && mounted) {
        setState(() => _result =
            '${pages.length} ${t('pdf-pages')} ${t('pdf-pages-enregistré')}');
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

  /* One page to a JPEG buffer: the render of pdfium at the DPI of
     the run, the encode of the package image at the quality of the
     run, the bytes answer to the compressed export and to the
     JPEG series of the folder */
  Future<Uint8List> _renderJpeg(PdfPage page) async {
    final scale = _dpi / 72.0;
    /* the pixel size of the render grows with the DPI of the
       run, the clamp keeps the giant pages of the PDF posters
       inside a sane buffer */
    final w = (page.width * scale).round().clamp(1, 8192).toInt();
    final h = (page.height * scale).round().clamp(1, 8192).toInt();
    final rendered = await page.render(
        width: w,
        height: h,
        fullWidth: w.toDouble(),
        fullHeight: h.toDouble());
    if (rendered == null) throw Exception('render: ${page.pageNumber}');
    try {
      final jpeg = await compute(bgraToJpeg,
          (rendered.pixels, rendered.width, rendered.height, _quality));
      if (jpeg == null) throw Exception('encode: ${page.pageNumber}');
      return jpeg;
    } finally {
      rendered.dispose();
    }
  }

  /* The JPEG export renders every kept page at the chosen DPI, the
     numbers of the series grow one by one and jump over the names
     already taken in the folder, the writes never overwrite */
  Future<void> _exportJpeg() async {
    final t = widget.translator;
    final doc = _doc;
    if (doc == null) return;
    final pages = _kept();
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
        final jpeg = await _renderJpeg(page);
        await File('$dir/${jpegName(_base, n)}')
            .writeAsBytes(jpeg, flush: true);
        n++;
        done++;
        if (mounted) {
          setState(() => _progress = done / pages.length);
        }
      }
      if (mounted) {
        setState(() =>
            _result = '$done ${t('pdf-pages')} ${t('pdf-pages-enregistré')}');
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

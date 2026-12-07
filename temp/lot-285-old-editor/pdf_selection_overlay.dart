/* The overlay of the text selection over one page of the zoom
   ( lot 238 ): a long press loads the words of the page from the
   confined worker ( never before, the read of the user is the only
   reason to ask ), the drag walks the span word by word and the
   lines of the selection paint exactly like the hits of the search.
   The floating bar carries the copy and, from the lot 239, the
   highlight and the note.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart' hide TextSelection;

import 'package:lestang_outils/core/l10n.dart' show Translator;
import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart';
import 'package:lestang_outils/pdf_editor/render_worker/pdf_render_client.dart';

/// The state of the selection, shared with the screen: the copy of
/// the screen reads the text, the export of the lot 239 reads the
/// line rects.
class PdfSelectionController extends ChangeNotifier {
  final Map<String, List<TextWord>> _cache = {};
  String _key = '';
  List<TextWord> _words = const [];
  int _anchor = -1;
  int _extent = -1;
  bool active = false;

  String get key => _key;
  List<TextWord> get words => _words;
  TextSelection get selection => TextSelection(_anchor, _extent);
  bool get hasSpan => _anchor >= 0 && _extent >= 0;
  List<TextWord> get span {
    if (!hasSpan || _words.isEmpty) return const [];
    final lo = selection.lo.clamp(0, _words.length - 1);
    final hi = selection.hi.clamp(0, _words.length - 1);
    return _words.sublist(lo, hi + 1);
  }
  String get text => spanText(span);

  void attach(String key, List<TextWord> words) {
    _key = key;
    _words = words;
    _anchor = -1;
    _extent = -1;
    notifyListeners();
  }

  void cache(String key, List<TextWord> words) => _cache[key] = words;
  List<TextWord>? cached(String key) => _cache[key];
  void begin(int w) {
    _anchor = w;
    _extent = w;
    notifyListeners();
  }
  void extendTo(int w) {
    if (_anchor >= 0) {
      _extent = w;
      notifyListeners();
    }
  }
  void clear() {
    if (_anchor >= 0) {
      _anchor = -1;
      _extent = -1;
      notifyListeners();
    }
  }
}

/// The overlay itself: the gestures, the painting and the bar.
class PdfSelectionOverlay extends StatefulWidget {
  final PdfSelectionController controller;
  final PdfRenderClient? client;
  final String path;
  final int page;
  final int quarterTurns;
  final double baseW, baseH, dispW, dispH;
  final bool dark;
  final Translator translator;
  final VoidCallback? onCopy;
  final VoidCallback? onHighlight;
  final void Function(double pdfX, double pdfY)? onNote;
  const PdfSelectionOverlay({
    super.key,
    required this.controller,
    required this.client,
    required this.path,
    required this.page,
    required this.quarterTurns,
    required this.baseW,
    required this.baseH,
    required this.dispW,
    required this.dispH,
    required this.dark,
    required this.translator,
    this.onCopy,
    this.onHighlight,
    this.onNote,
  });

  @override
  State<PdfSelectionOverlay> createState() => _PdfSelectionOverlayState();
}

class _PdfSelectionOverlayState extends State<PdfSelectionOverlay> {
  bool _loading = false;
  bool _noteMode = false;

  String get _key => '${widget.path}|${widget.page}';

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onCtl);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onCtl);
    super.dispose();
  }

  void _onCtl() {
    if (mounted) setState(() {});
  }

  /* the words of the page come from the worker once, on the first
     long press: the cache of the controller keeps them for the
     next visits of the page */
  Future<void> _ensureWords() async {
    final c = widget.controller;
    final cached = c.cached(_key);
    if (cached != null) {
      c.attach(_key, cached);
      return;
    }
    final client = widget.client;
    if (client == null || _loading) return;
    setState(() => _loading = true);
    try {
      final raw = await client.text(widget.path, widget.page);
      final words = raw == null
          ? const <TextWord>[]
          : buildTextWords(raw.text, raw.rects);
      c.cache(_key, words);
      if (mounted) c.attach(_key, words);
    } catch (_) {
      /* a dead shard answers null, the selection stays empty */
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _pick(Offset local, double scale, bool begin) {
    final c = widget.controller;
    if (c.words.isEmpty) return;
    final pdf = displayPointToPdf(local.dx / scale, local.dy / scale,
        widget.quarterTurns, widget.baseW, widget.baseH,
        widget.dispW, widget.dispH);
    final i = hitWordIndex(c.words, pdf[0], pdf[1]);
    if (i < 0) return;
    if (begin) {
      c.begin(i);
    } else {
      c.extendTo(i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    if (!c.active) return const SizedBox.shrink();
    if (c.key != _key) {
      /* the page of the zoom changed: the span of the elder dies */
      c.attach(_key, c.cached(_key) ?? const <TextWord>[]);
    }
    return LayoutBuilder(builder: (context, box) {
      final scale = widget.dispW > 0 ? box.maxWidth / widget.dispW : 1.0;
      final span = c.span;
      final rects = <List<double>>[];
      for (final r in spanLineRects(span)) {
        final d = pdfRectToDisplay(r[0], r[1], r[2], r[3],
            widget.quarterTurns, widget.baseW, widget.baseH,
            widget.dispW, widget.dispH);
        rects.add(
            [d[0] * scale, d[1] * scale, d[2] * scale, d[3] * scale]);
      }
      final barAt = rects.isEmpty
          ? null
          : Offset(rects.first[0],
              (rects.first[1] - 46).clamp(0.0, box.maxHeight - 42));
      return Stack(children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPressStart: (d) async {
            await _ensureWords();
            if (mounted) _pick(d.localPosition, scale, true);
          },
          onPanUpdate: (d) => _pick(d.localPosition, scale, false),
          onTapDown: (d) {
            if (_noteMode && widget.onNote != null) {
              final pdf = displayPointToPdf(d.localPosition.dx / scale,
                  d.localPosition.dy / scale, widget.quarterTurns,
                  widget.baseW, widget.baseH, widget.dispW,
                  widget.dispH);
              widget.onNote!(pdf[0], pdf[1]);
              setState(() => _noteMode = false);
            } else {
              c.clear();
            }
          },
          child: CustomPaint(
              painter: _SelectionPainter(rects, widget.dark),
              size: Size.infinite),
        ),
        if (barAt != null && span.isNotEmpty)
          Positioned(
            left: barAt.dx.clamp(
                0.0, (box.maxWidth - 170).clamp(0.0, 1e9)),
            top: barAt.dy,
            child: _bar(c),
          ),
      ]);
    });
  }

  Widget _bar(PdfSelectionController c) {
    final t = widget.translator;
    final dark = widget.dark;
    return Material(
      color: dark ? const Color(0xff152a3a) : const Color(0xffe2e6f0),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _b(Icons.copy, t('pdf-sel-copie'), widget.onCopy),
          if (widget.onHighlight != null)
            _b(Icons.format_color_fill, t('pdf-sel-surligner'),
                widget.onHighlight),
          if (widget.onNote != null)
            _b(Icons.note_add, t('pdf-sel-note'), () {
              setState(() => _noteMode = !_noteMode);
            }),
          _b(Icons.select_all, t('pdf-sel-tout'), () {
            if (c.words.isNotEmpty) {
              c.begin(0);
              c.extendTo(c.words.length - 1);
            }
          }),
        ]),
      ),
    );
  }

  Widget _b(IconData icon, String tip, VoidCallback? on) {
    return SizedBox(
      width: 36,
      height: 36,
      child: IconButton(
        tooltip: tip,
        padding: EdgeInsets.zero,
        iconSize: 18,
        onPressed: on,
        icon: Icon(icon),
      ),
    );
  }
}

/* The wash of the selected lines, the same blue as the hits of the
   search, a little deeper */
class _SelectionPainter extends CustomPainter {
  final List<List<double>> rects;
  final bool dark;
  _SelectionPainter(this.rects, this.dark);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (dark ? Colors.blueAccent : Colors.blue).withOpacity(0.30)
      ..style = PaintingStyle.fill;
    for (final r in rects) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTRB(r[0], r[1], r[2], r[3]),
              const Radius.circular(3)),
          paint);
    }
  }
  @override
  bool shouldRepaint(covariant _SelectionPainter old) =>
      old.rects.length != rects.length || old.dark != dark;
}

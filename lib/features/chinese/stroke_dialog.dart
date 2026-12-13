/* The stroke dialog: tap a word of the HSK list and every character
   sits in its practice square with the ghost of the strokes to come;
   the medians of Make Me a Hanzi feed a simulated brush, every stroke
   swells and tapers like ink, the strokes write themselves one by one,
   the replay button restarts the writing and the speaker reads the
   whole word with the voice of the system.
   SPDX-License-Identifier: MIT. */
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:lestang_outils/shared/floating_box.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/features/chinese/hsk_data.dart';
import 'package:lestang_outils/features/chinese/hsk_french.dart';
import 'package:lestang_outils/features/chinese/hanzi_strokes.dart';
import 'package:lestang_outils/features/chinese/speech.dart';

/* the word carries its meaning in the language of the user when the
   French table covers it, in English otherwise */
String hskMeaning(HskWord word, String language) =>
    language == 'fr' ? hskFrench(word.hanzi) ?? word.meaning : word.meaning;

/* the writing of one word: the strokes of every character run on one
   controller, the characters without a median table stay plain */
Future<void> showStrokeDialog(
    BuildContext context, HskWord word, Translator translator) {
  return showFloatingBox<void>(
      context: context,
      builder: (context) =>
          _StrokeDialog(word: word, translator: translator));
}

class _StrokeDialog extends StatefulWidget {
  final HskWord word;
  final Translator translator;
  const _StrokeDialog({required this.word, required this.translator});

  @override
  State<_StrokeDialog> createState() => _StrokeDialogState();
}

class _StrokeDialogState extends State<_StrokeDialog>
    with SingleTickerProviderStateMixin {
  late final List<List<List<Offset>>?> _chars;
  late final int _strokes;
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    /* the medians of every character of the word, in the writing
       order; a character without an entry keeps its null */
    _chars = [
      for (final r in widget.word.hanzi.runes)
        hanziStrokes(String.fromCharCode(r))
    ];
    var total = 0;
    for (final c in _chars) {
      total += c?.length ?? 0;
    }
    _strokes = total;
    _controller = AnimationController(
        vsync: this, duration: Duration(milliseconds: 420 * _strokes));
    if (_strokes > 0) _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _speak() async {
    final ok = await hskSpeech.speak(widget.word.hanzi);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.translator('hsk-without-voice'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    final scheme = Theme.of(context).colorScheme;
    const side = 158.0;
    final meaning = hskMeaning(widget.word, t.language);
    return SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
      Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(widget.word.hanzi,
                      style: const TextStyle(
                          fontSize: 26, fontWeight: FontWeight.w600)),
                  const SizedBox(width: 12),
                  Text(widget.word.pinyin,
                      style: TextStyle(
                          fontSize: 16,
                          color: Theme.of(context).hintColor)),
                  if (widget.word.radical.isNotEmpty) ...[
                    const SizedBox(width: 12),
                    Text('${t('hsk-radicals')} : ${widget.word.radical}',
                        style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(context).hintColor)),
                  ],
                ]),
                if (meaning.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(meaning,
                      style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).hintColor)),
                ],
              ])),
      Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => Wrap(spacing: 10, runSpacing: 10, children: [
            for (var i = 0; i < _chars.length; i++)
              SizedBox(
                  width: side,
                  height: side,
                  child: _CharBox(
                      char: String.fromCharCode(
                          widget.word.hanzi.runes.elementAt(i)),
                      strokes: _chars[i],
                      progress: _strokes == 0
                          ? 0
                          : _controller.value * _strokes -
                              _strokesBefore(i),
                      dark: scheme.onSurface,
                      ghost: scheme.onSurface.withOpacity(.15),
                      accent: scheme.primary)),
          ]))),
      Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            TextButton.icon(
                onPressed: _strokes == 0
                    ? null
                    : () => _controller.forward(from: 0),
                icon: const Icon(Icons.replay),
                label: Text(t('hsk-replay'))),
            TextButton.icon(
                onPressed: _speak,
                icon: const Icon(Icons.volume_up),
                label: Text(t('hsk-listen'))),
          ])),
    ]));
  }

  /* the strokes of the characters before the i-th one: the global
     progress of the controller shares itself between the boxes */
  int _strokesBefore(int index) {
    var total = 0;
    for (var i = 0; i < index; i++) {
      total += _chars[i]?.length ?? 0;
    }
    return total;
  }
}

/* one practice square: the rice grid of the copybook, the ghost of the
   strokes to come, the strokes already written, and the brush running
   along the current stroke */
class _CharBox extends StatelessWidget {
  final String char;
  final List<List<Offset>>? strokes;
  final double progress;
  final Color dark, ghost, accent;
  const _CharBox(
      {required this.char,
      required this.strokes,
      required this.progress,
      required this.dark,
      required this.ghost,
      required this.accent});

  @override
  Widget build(BuildContext context) {
    final s = strokes;
    return Container(
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ghost)),
        child: s == null || s.isEmpty
            ? Center(
                child: Text(char,
                    style: const TextStyle(
                        fontSize: 64, fontWeight: FontWeight.w300)))
            : ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CustomPaint(
                    painter: _StrokePainter(s, progress, dark, ghost, accent),
                    size: Size.infinite)),
      );
  }
}

/* the painter of one character: the medians of Make Me a Hanzi live on
   a 1024 canvas, the square scales them; the brush follows the median
   of every stroke and lets the ink swell, every stroke keeps the width
   profile of a hand writing with a soft brush */
class _StrokePainter extends CustomPainter {
  final List<List<Offset>> strokes;
  final double progress;
  final Color dark, ghost, accent;
  const _StrokePainter(this.strokes, this.progress,
      this.dark, this.ghost, this.accent);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 1024;
    canvas.save();
    canvas.scale(scale);

    /* the rice grid of the copybook: the two axes and the two
       diagonals, as light as the ghost of the strokes */
    final grid = Paint()
      ..color = ghost
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1 / scale;
    final gridPath = Path()
      ..moveTo(512, 0)
      ..lineTo(512, 1024)
      ..moveTo(0, 512)
      ..lineTo(1024, 512)
      ..moveTo(0, 0)
      ..lineTo(1024, 1024)
      ..moveTo(1024, 0)
      ..lineTo(0, 1024);
    canvas.drawPath(gridPath, grid);

    final ink = Paint()
      ..color = dark
      ..style = PaintingStyle.fill;
    final ghostInk = Paint()
      ..color = ghost
      ..style = PaintingStyle.fill;
    final brush = Paint()
      ..color = accent
      ..style = PaintingStyle.fill;

    final done = progress.floor();
    for (var i = 0; i < strokes.length; i++) {
      if (i < done) {
        canvas.drawPath(_brushPath(strokes[i], 1.0), ink);
      } else if (i > done) {
        canvas.drawPath(_brushPath(strokes[i], 1.0), ghostInk);
      }
    }
    /* the stroke under the brush: the ink fills the shape up to the
       running tip, then the whole stroke sits with its taper */
    if (done >= 0 && done < strokes.length) {
      final f = progress - done;
      final pts = strokes[done];
      if (f >= 1) {
        canvas.drawPath(_brushPath(pts, 1.0, taper: true), ink);
      } else {
        canvas.drawPath(_brushPath(pts, f), brush);
        /* the wet tip of the brush at the end of the ink */
        final tip = _pointAt(pts, f);
        canvas.drawCircle(tip, _widthAt(pts, f) / 2, brush);
      }
    }
    canvas.restore();
  }

  /* the width of the brush at the fraction t of the stroke: the entry
     swells over the first tenth, the exit tapers over the last fifth
     of a completed stroke, a short stroke becomes a leaf-shaped dot */
  double _widthAt(List<Offset> pts, double t, {bool taper = false}) {
    final len = _length(pts);
    final max = len < 45.0 ? 78.0 : 96.0;
    final entry = math.min(1.0, t / 0.10);
    var w = max * entry;
    if (len < 45.0) {
      /* a dot: both ends taper to a point */
      w *= 1.0 - 0.8 * t;
    } else if (taper && t > 0.80) {
      w *= 1.0 - 0.70 * (t - 0.80) / 0.20;
    }
    return w;
  }

  double _length(List<Offset> pts) {
    var total = 0.0;
    for (var i = 1; i < pts.length; i++) {
      total += (pts[i] - pts[i - 1]).distance;
    }
    return total;
  }

  Offset _pointAt(List<Offset> pts, double t) {
    final total = _length(pts);
    var walk = t * total;
    for (var i = 1; i < pts.length; i++) {
      final d = (pts[i] - pts[i - 1]).distance;
      if (walk <= d) {
        final k = d == 0 ? 0.0 : (walk / d).clamp(0.0, 1.0);
        return Offset(pts[i - 1].dx + (pts[i].dx - pts[i - 1].dx) * k,
            pts[i - 1].dy + (pts[i].dy - pts[i - 1].dy) * k);
      }
      walk -= d;
    }
    return pts.last;
  }

  /* the filled shape of the brush along the median, up to the fraction
     tEnd: the line resamples every few units, the width follows the
     profile, the two offset ribbons close into one polygon */
  Path _brushPath(List<Offset> pts, double tEnd, {bool taper = false}) {
    final total = _length(pts);
    if (total < 1) {
      return Path()..addOval(Rect.fromCircle(center: pts.first, radius: 12));
    }
    final steps = math.max(8, (total * tEnd / 6).ceil());
    final left = <Offset>[];
    final right = <Offset>[];
    Offset? normal;
    for (var i = 0; i <= steps; i++) {
      final t = tEnd * i / steps;
      final p = _pointAt(pts, t);
      final ahead = _pointAt(pts, math.min(1.0, t + 0.02));
      final behind = _pointAt(pts, math.max(0.0, t - 0.02));
      final dir = ahead - behind;
      if (dir.distance > 0.001) {
        normal = Offset(-dir.dy, dir.dx) / dir.distance;
      }
      final n = normal ?? const Offset(0, 1);
      final w = _widthAt(pts, t, taper: taper) / 2;
      left.add(p + n * w);
      right.add(p - n * w);
    }
    final path = Path()..moveTo(left.first.dx, left.first.dy);
    for (var i = 1; i < left.length; i++) {
      path.lineTo(left[i].dx, left[i].dy);
    }
    for (var i = right.length - 1; i >= 0; i--) {
      path.lineTo(right[i].dx, right[i].dy);
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(_StrokePainter old) =>
      old.progress != progress || old.strokes != strokes;
}

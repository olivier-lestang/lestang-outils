/* The stroke dialog: tap a word of the HSK list and every character
   sits in its practice square with the ghost of the strokes to come;
   the medians of Make Me a Hanzi write themselves stroke by stroke,
   like a hand holding the brush, the replay button restarts the
   writing and the speaker reads the whole word with the voice of the
   system.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

import '../floating_box.dart';
import '../l10n.dart';
import 'hsk_data.dart';
import 'hanzi_strokes.dart';
import 'speech.dart';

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
          SnackBar(content: Text(widget.translator('hsk-sans-voix'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    final scheme = Theme.of(context).colorScheme;
    final side = 158.0;
    return SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
      Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(children: [
            Text(widget.word.hanzi,
                style: const TextStyle(
                    fontSize: 26, fontWeight: FontWeight.w600)),
            const SizedBox(width: 12),
            Text(widget.word.pinyin,
                style: TextStyle(
                    fontSize: 16, color: Theme.of(context).hintColor)),
            if (widget.word.radical.isNotEmpty) ...[
              const SizedBox(width: 12),
              Text('${t('hsk-radicaux')} : ${widget.word.radical}',
                  style: TextStyle(
                      fontSize: 13, color: Theme.of(context).hintColor)),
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
                label: Text(t('hsk-rejouer'))),
            TextButton.icon(
                onPressed: _speak,
                icon: const Icon(Icons.volume_up),
                label: Text(t('hsk-ecouter'))),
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
   strokes to come, the strokes already written, and the pen running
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
   a 1024 canvas, the square scales them; every stroke already written
   draws in full, the current one follows its own line up to the
   running tip, the ones to come stay a thin ghost */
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

    final full = Paint()
      ..color = dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 72
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final skeleton = Paint()
      ..color = ghost
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final pen = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 74
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final tip = Paint()
      ..color = accent
      ..style = PaintingStyle.fill;

    final done = progress.floor();
    for (var i = 0; i < strokes.length; i++) {
      if (i < done) {
        canvas.drawPath(_path(strokes[i]), full);
      } else if (i > done) {
        canvas.drawPath(_path(strokes[i]), skeleton);
      }
    }
    /* the stroke under the pen: the line grows along its own median,
       the tip of the pen sits at its end */
    if (done >= 0 && done < strokes.length) {
      final f = progress - done;
      final pts = strokes[done];
      if (f >= 1) {
        canvas.drawPath(_path(pts), full);
      } else {
        final partial = _partial(pts, f);
        if (partial.length > 1) {
          canvas.drawPath(_path(partial), pen);
        }
        final end = partial.last;
        canvas.drawCircle(Offset(end.dx, end.dy), 37, tip);
      }
    }
    canvas.restore();
  }

  Path _path(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    return path;
  }

  /* the stroke cut at the fraction f of its own length: the whole
     points before the cut, an interpolated point on the cut segment */
  List<Offset> _partial(List<Offset> pts, double f) {
    var total = 0.0;
    final lengths = <double>[];
    for (var i = 1; i < pts.length; i++) {
      final d = (pts[i] - pts[i - 1]).distance;
      lengths.add(d);
      total += d;
    }
    var walk = f * total;
    for (var i = 0; i < lengths.length; i++) {
      if (walk <= lengths[i] || i == lengths.length - 1) {
        final d = lengths[i] == 0 ? 0.0 : (walk / lengths[i]).clamp(0.0, 1.0);
        return [
          ...pts.sublist(0, i + 1),
          Offset(pts[i].dx + (pts[i + 1].dx - pts[i].dx) * d,
              pts[i].dy + (pts[i + 1].dy - pts[i].dy) * d),
        ];
      }
      walk -= lengths[i];
    }
    return pts;
  }

  @override
  bool shouldRepaint(_StrokePainter old) =>
      old.progress != progress || old.strokes != strokes;
}

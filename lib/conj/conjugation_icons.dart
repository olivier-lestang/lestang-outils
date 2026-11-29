/* The conjugation icons: a small flag and the two letters of the
   language, laid over it on a dark badge.
   One coloured icon per language, English included.
   SPDX-License-Identifier: MIT. */
import 'dart:math' as math;

import 'package:flutter/material.dart';

/* A 24x16 flag: solid stripes laid side by side ( DecoratedBox, fixed
   sizes, no Expanded or ColoredBox which do not render in the icon
   slot of the NavigationRail ). */
Widget _stripe(Color c, double w, double h) => DecoratedBox(
    decoration: BoxDecoration(color: c), child: SizedBox(width: w, height: h));

/* The horizontal-stripe flags: germany, poland, czechia ( spain keeps
   its official quarters of red and yellow and its coat of arms, drawn
   by _SpainPainter ). */
const _horizontalFlags = <String, List<Color>>{
  'de': [Color(0xff000000), Color(0xffdd0000), Color(0xffffce00)],
  'pl': [Color(0xffffffff), Color(0xffdc143c)],
  'cs': [Color(0xffffffff), Color(0xffd7141a), Color(0xff11489e)],
};

/* The vertical-stripe tricolours: france ( 2020 charter, France blue
   and Marianne red ), italy, romania. */
const _verticalFlags = <String, List<Color>>{
  'fr': [Color(0xff000091), Color(0xffffffff), Color(0xffe1000f)],
  'it': [Color(0xff008c45), Color(0xfff4f5f0), Color(0xffcd212a)],
  'ro': [Color(0xff002b7f), Color(0xfffcd116), Color(0xffce1126)],
};

/* Spain and Portugal keep their official coats of arms, drawn by
   _SpainPainter and _PortugalPainter at the scale of the flag. */

const _codes = <String, String>{
  'fr': 'FR',
  'en': 'EN',
  'es': 'ES',
  'it': 'IT',
  'pt': 'PT',
  'de': 'DE',
  'pl': 'PL',
  'cs': 'CS',
  'ro': 'RO',
};

/* China: the red field and the five yellow stars of the flag, drawn
   with a CustomPaint sized like the other flags ( 24x16 ). */
class _ChinaPainter extends CustomPainter {
  const _ChinaPainter();

  void _star(Canvas canvas, Offset c, double r) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final rr = i.isEven ? r : r * .382;
      final o = Offset(c.dx + rr * math.cos(a), c.dy + rr * math.sin(a));
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    p.close();
    canvas.drawPath(p, Paint()..color = const Color(0xffffde00));
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xffde2910));
    _star(canvas, const Offset(5, 5), 3);
    for (final o in const [
      Offset(10, 2),
      Offset(12, 4),
      Offset(12, 7),
      Offset(10, 9)
    ]) {
      _star(canvas, o, 1);
    }
  }

  @override
  bool shouldRepaint(_ChinaPainter oldDelegate) => false;
}

/* The blue of the frame of the flags of the panel, the blue of the
   site every other icon of the panel wears. */
const panelFlagBlue = Color(0xff2563eb);

/* Spain, official: the red quarter top and bottom, the yellow half in
   the middle, and the coat of arms on the yellow stripe: the castle
   of Castile over the lion of Leon, simplified to the scale of a
   24x16 flag. */
class _SpainPainter extends CustomPainter {
  const _SpainPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final red = Paint()..color = const Color(0xffaa151b);
    final yellow = Paint()..color = const Color(0xfff1bf00);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 24, 4), red);
    canvas.drawRect(const Rect.fromLTWH(0, 12, 24, 4), red);
    canvas.drawRect(const Rect.fromLTWH(0, 4, 24, 8), yellow);
    /* the coat of arms, on the left of the middle: the red quarter of
       the castle, its three yellow battlements, then the white quarter
       of the lion with its red body */
    canvas.drawRect(const Rect.fromLTWH(4.4, 5.4, 3.2, 2.6), red);
    canvas.drawRect(const Rect.fromLTWH(4.9, 6.1, .55, 1.5), yellow);
    canvas.drawRect(const Rect.fromLTWH(5.7, 6.1, .55, 1.5), yellow);
    canvas.drawRect(const Rect.fromLTWH(6.5, 6.1, .55, 1.5), yellow);
    canvas.drawRect(const Rect.fromLTWH(4.4, 8.0, 3.2, 2.6),
        Paint()..color = const Color(0xffffffff));
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(5.0, 8.6, 2.0, 1.4), const Radius.circular(.3)),
        red);
  }

  @override
  bool shouldRepaint(_SpainPainter oldDelegate) => false;
}

/* Portugal, official: the green of the revolution over two fifths, the
   red of the old regime over three, the armillary sphere of the
   explorations on the boundary and the white shield with its five
   blue besants inside. */
class _PortugalPainter extends CustomPainter {
  const _PortugalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(const Rect.fromLTWH(0, 0, 24 * 2 / 5, 16),
        Paint()..color = const Color(0xff046a38));
    canvas.drawRect(const Rect.fromLTWH(24 * 2 / 5, 0, 24 * 3 / 5, 16),
        Paint()..color = const Color(0xffda291c));
    final gold = Paint()
      ..color = const Color(0xffffe900)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8;
    /* the armillary sphere, centred on the boundary of the colours */
    canvas.drawCircle(const Offset(24 * 2 / 5, 8), 3.3, gold);
    canvas.drawLine(const Offset(24 * 2 / 5, 4.7), const Offset(24 * 2 / 5, 11.3), gold);
    canvas.drawLine(const Offset(24 * 2 / 5 - 3.3, 8),
        const Offset(24 * 2 / 5 + 3.3, 8), gold);
    /* the shield of the five besants, white with its blue dots */
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(24 * 2 / 5, 8), width: 1.8, height: 4.2),
            const Radius.circular(.4)),
        Paint()..color = const Color(0xffffffff));
    final blue = Paint()..color = const Color(0xff001e5c);
    canvas.drawCircle(const Offset(24 * 2 / 5, 6.8), .2, blue);
    canvas.drawCircle(const Offset(24 * 2 / 5 - .45, 8), .2, blue);
    canvas.drawCircle(const Offset(24 * 2 / 5 + .45, 8), .2, blue);
    canvas.drawCircle(const Offset(24 * 2 / 5 - .45, 9.2), .2, blue);
    canvas.drawCircle(const Offset(24 * 2 / 5 + .45, 9.2), .2, blue);
  }

  @override
  bool shouldRepaint(_PortugalPainter oldDelegate) => false;
}

/* The frame of every flag of the panel: the same height for every
   country, a blue border all around, square corners ( the flag fills
   the 30x20 field inside the 1.5 px frame ). */
Widget _framed(Widget flag) => Container(
      width: 33,
      height: 23,
      decoration: const BoxDecoration(
          border: Border.fromBorderSide(
              BorderSide(color: panelFlagBlue, width: 1.5))),
      alignment: Alignment.center,
      child: SizedBox(
        width: 30,
        height: 20,
        child: FittedBox(fit: BoxFit.fill, child: flag),
      ),
    );

/* The plain flag of China, without the letters, for the HSK button. */
Widget chinaFlag() => _framed(const SizedBox(
      width: 24,
      height: 16,
      child: CustomPaint(painter: _ChinaPainter()),
    ));

/* The plain flag of a conjugation language, without the two letters
   and their badge, for the buttons of the side panel. */
Widget plainFlag(String language) => _framed(_flag(language));

/* The flag itself, square ( the rounded corners of the first version
   left with the panel of lot 91 ). */
Widget _flag(String language) {
  if (language == 'en') {
    return ClipRect(child: _unionJack());
  }
  if (language == 'zh') {
    return const SizedBox(
        width: 24,
        height: 16,
        child: CustomPaint(painter: _ChinaPainter()));
  }
  if (language == 'es') {
    return const SizedBox(
        width: 24, height: 16, child: CustomPaint(painter: _SpainPainter()));
  }
  if (language == 'pt') {
    return const SizedBox(
        width: 24, height: 16, child: CustomPaint(painter: _PortugalPainter()));
  }
  Widget solid(List<Color> colors, bool horizontal) {
    final n = colors.length;
    return SizedBox(
      width: 24,
      height: 16,
      child: horizontal
          ? Column(children: [
              for (final c in colors) _stripe(c, 24, 16 / n),
            ])
          : Row(children: [
              for (final c in colors) _stripe(c, 24 / n, 16),
            ]),
    );
  }

  final vertical = _verticalFlags[language];
  if (vertical != null) return solid(vertical, false);
  final stripes = _horizontalFlags[language] ?? const [Color(0xff7d1f2e)];
  return solid(stripes, true);
}

/* The simplified union jack: blue background, white then red saltires,
   white cross then red cross on top. */
Widget _unionJack() {
  const blue = Color(0xff012169);
  const white = Color(0xffffffff);
  const red = Color(0xffc8102e);
  const w = 24.0, h = 16.0;
  final diag = math.atan2(h, w);
  Widget saltire(Color color, double thickness) => Transform.rotate(
        angle: diag,
        child: Container(
            width: 34, height: thickness, color: color), // diagonal /
      );
  Widget saltireCrossed(Color color, double thickness) => Transform.rotate(
        angle: -diag,
        child: Container(
            width: 34, height: thickness, color: color), // diagonal \
      );
  return SizedBox(
    width: w,
    height: h,
    child: Stack(alignment: Alignment.center, children: [
      const Positioned.fill(child: ColoredBox(color: blue)),
      // the two saltires, wide white then narrow red
      saltire(white, 5),
      saltireCrossed(white, 5),
      saltire(red, 2.5),
      saltireCrossed(red, 2.5),
      // the upright cross: wide white then narrow red
      Align(
        alignment: Alignment.center,
        child: Container(width: w, height: 6, color: white),
      ),
      Align(
        alignment: Alignment.center,
        child: Container(width: 6, height: h, color: white),
      ),
      Align(
        alignment: Alignment.center,
        child: Container(width: w, height: 3, color: red),
      ),
      Align(
        alignment: Alignment.center,
        child: Container(width: 3, height: h, color: red),
      ),
    ]),
  );
}

/* The icon of a conjugation language: the flag plus the two letters of
   the language on a semi-transparent badge. */
Widget conjugIcon(String language) {
  final code = _codes[language] ?? language.toUpperCase();
  return SizedBox(
    width: 26,
    height: 24,
    child: Stack(alignment: Alignment.center, children: [
      /* the flag, slightly raised to stay readable */
      Transform.translate(
        offset: const Offset(0, -1),
        child: _flag(language),
      ),
      /* the two letters of the language, on a dark badge */
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
        decoration: BoxDecoration(
            color: Colors.black.withOpacity(.65),
            borderRadius: BorderRadius.circular(3)),
        child: Text(code,
            style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                height: 1)),
      ),
    ]),
  );
}
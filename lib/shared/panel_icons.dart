/* The three icons of the side panel drawn after the mockup of the
   canvas ( the PDF document, the gear of the settings, the
   information circle ): the paths and the weights come from the SVG
   of the mockup, the colour from the IconTheme of the button, like
   every other icon of the panel.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

/* The icons live in the 24x24 viewport of the mockup, the painter
   scales them to the 30x30 box of the button. */
double _k(Size size) => size.width / 24;

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/* The PDF document of the compressor: the sheet with its folded
   corner and the letters PDF in the middle. */
class _PdfPainter extends CustomPainter {
  const _PdfPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final k = _k(size);
    final paint = _stroke(color, 1.7 * k);
    /* the sheet: the rounded corners of the mockup span 1.4, the
       cubic control of a quarter circle sits at 0.5523 of the radius */
    const r = 1.4, c = 0.773; // 1.4 * 0.5523
    final path = Path()
      ..moveTo(6 * k, 2.6 * k)
      ..lineTo(14.4 * k, 2.6 * k)
      ..lineTo(20 * k, 8 * k)
      ..lineTo(20 * k, (20 - r) * k)
      ..cubicTo(20 * k, (20 - r + c) * k, (18.6 + r - c) * k, 21.4 * k,
          18.6 * k, 21.4 * k)
      ..lineTo((6 + r) * k, 21.4 * k)
      ..cubicTo((6 + r - c) * k, 21.4 * k, 4.6 * k, (20 - r + c) * k,
          4.6 * k, 20 * k)
      ..lineTo(4.6 * k, (4 + r) * k)
      ..cubicTo(4.6 * k, (4 + r - c) * k, (6 - r + c) * k, 2.6 * k,
          6 * k, 2.6 * k)
      ..close();
    canvas.drawPath(path, paint);
    /* the folded corner of the sheet */
    final fold = Path()
      ..moveTo(14.2 * k, 3 * k)
      ..lineTo(14.2 * k, 8 * k)
      ..lineTo(20 * k, 8 * k);
    canvas.drawPath(fold, paint);
    /* the letters PDF, centred in the sheet */
    final tp = TextPainter(
      text: TextSpan(
          text: 'PDF',
          style: TextStyle(
              color: color,
              fontSize: 5.4 * k,
              fontWeight: FontWeight.w700)),
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    tp.paint(canvas, Offset(12 * k - tp.width / 2, 16.6 * k - tp.height));
  }

  @override
  bool shouldRepaint(_PdfPainter oldDelegate) => oldDelegate.color != color;
}

/* The gear of the settings: the eight teeth of the mockup and the
   empty hub. */
class _GearPainter extends CustomPainter {
  const _GearPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final k = _k(size);
    final path = Path();
    const pts = <double>[
      10.2, 2.8, 13.8, 2.8, 14.3, 5.4, 16.3, 6.6, 18.8, 5.6,
      20.6, 8.7, 18.6, 10.5, 18.6, 12.8, 20.6, 14.6, 18.8, 17.7,
      16.3, 16.7, 14.3, 17.9, 13.8, 20.5, 10.2, 20.5, 9.7, 17.9,
      7.7, 16.7, 5.2, 17.7, 3.4, 14.6, 5.4, 12.8, 5.4, 10.5,
      3.4, 8.7, 5.2, 5.6, 7.7, 6.6, 9.7, 5.4,
    ];
    path.moveTo(pts[0] * k, pts[1] * k);
    for (var i = 2; i < pts.length; i += 2) {
      path.lineTo(pts[i] * k, pts[i + 1] * k);
    }
    path.close();
    canvas.drawPath(path, _stroke(color, 1.6 * k));
    canvas.drawCircle(Offset(12 * k, 12 * k), 2.8 * k, _stroke(color, 1.6 * k));
  }

  @override
  bool shouldRepaint(_GearPainter oldDelegate) => oldDelegate.color != color;
}

/* The information circle: the ring and the dot over the stem of the
   letter i. */
class _InfoPainter extends CustomPainter {
  const _InfoPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final k = _k(size);
    canvas.drawCircle(Offset(12 * k, 12 * k), 9.2 * k, _stroke(color, 1.7 * k));
    canvas.drawLine(Offset(12 * k, 11 * k), Offset(12 * k, 16.4 * k),
        _stroke(color, 1.9 * k));
    canvas.drawLine(Offset(12 * k, 7.4 * k), Offset(12 * k, 7.6 * k),
        _stroke(color, 1.9 * k));
  }

  @override
  bool shouldRepaint(_InfoPainter oldDelegate) => oldDelegate.color != color;
}

/* One icon of the panel in a 30x30 box: the colour comes from the
   IconTheme of the button, read at build time. */
Widget _panelIcon(CustomPainter Function(Color color) builder) => SizedBox(
      width: 30,
      height: 30,
      child: Builder(
        builder: (context) => CustomPaint(
          painter: builder(
              IconTheme.of(context).color ?? const Color(0xff2563eb)),
        ),
      ),
    );

/* the PDF document of the compressor */
/// The PDF glyph of the side panel.
Widget pdfIcon() => _panelIcon((color) => _PdfPainter(color));

/* the gear of the settings */
/// The gear glyph of the side panel.
Widget settingsIcon() => _panelIcon((color) => _GearPainter(color));

/* the information circle */
/// The info glyph of the side panel.
Widget infoIcon() => _panelIcon((color) => _InfoPainter(color));

/* Pure PDF page builder for one already encoded JPEG.
   The decoder stays inside the image sandbox. SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

/// The geometry of one image fitted inside an A4 page.
class PdfImagePageGeometry {
  const PdfImagePageGeometry(
      this.pageWidth, this.pageHeight, this.drawWidth, this.drawHeight,
      this.x, this.y);

  final double pageWidth;
  final double pageHeight;
  final double drawWidth;
  final double drawHeight;
  final double x;
  final double y;
}

/// Fits the image with a 36 point margin and preserves its ratio.
PdfImagePageGeometry fitPdfImagePage(int pixelWidth, int pixelHeight) {
  if (pixelWidth <= 0 || pixelHeight <= 0) {
    throw ArgumentError('image dimensions must be positive');
  }
  const margin = 36.0;
  final landscape = pixelWidth > pixelHeight;
  final pageWidth = landscape ? 841.89 : 595.28;
  final pageHeight = landscape ? 595.28 : 841.89;
  final availableW = pageWidth - 2 * margin;
  final availableH = pageHeight - 2 * margin;
  final scale = math.min(availableW / pixelWidth, availableH / pixelHeight);
  final drawWidth = math.max(1, (pixelWidth * scale).round());
  final drawHeight = math.max(1, (pixelHeight * scale).round());
  return PdfImagePageGeometry(
    pageWidth,
    pageHeight,
    drawWidth.toDouble(),
    drawHeight.toDouble(),
    (pageWidth - drawWidth) / 2,
    (pageHeight - drawHeight) / 2,
  );
}

String _pdfNumber(num value) {
  if (value == value.roundToDouble()) return '${value.round()}';
  return value.toStringAsFixed(2)
      .replaceAll(RegExp(r'0+$'), '')
      .replaceAll(RegExp(r'\.$'), '');
}

/// Builds a one-page PDF whose only image is [jpeg].
/// The caller must provide a JPEG produced by the confined worker.
Uint8List buildPdfImagePage(
    Uint8List jpeg, int pixelWidth, int pixelHeight) {
  if (jpeg.isEmpty) throw ArgumentError('jpeg must not be empty');
  final g = fitPdfImagePage(pixelWidth, pixelHeight);
  final out = BytesBuilder();
  out.add(ascii.encode('%PDF-1.4\n'));
  final offsets = <int>[0, 0, 0, 0, 0, 0];

  void object(int number, String dictionary, [List<int>? stream]) {
    offsets[number] = out.length;
    out.add(ascii.encode('${number} 0 obj\n${dictionary}\n'));
    if (stream != null) {
      out.add(ascii.encode('stream\n'));
      out.add(stream);
      out.add(ascii.encode('\nendstream\n'));
    }
    out.add(ascii.encode('endobj\n'));
  }

  object(1, '<< /Type /Catalog /Pages 2 0 R >>');
  object(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 >>');
  object(3,
      '<< /Type /Page /Parent 2 0 R '
      '/MediaBox [0 0 ${_pdfNumber(g.pageWidth)} ${_pdfNumber(g.pageHeight)}] '
      '/Resources << /XObject << /Im0 4 0 R >> >> /Contents 5 0 R >>');
  object(4,
      '<< /Type /XObject /Subtype /Image /Width ${pixelWidth} /Height ${pixelHeight} '
      '/ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode '
      '/Length ${jpeg.length} >>',
      jpeg);
  final content = ascii.encode(
      'q\n${_pdfNumber(g.drawWidth)} 0 0 ${_pdfNumber(g.drawHeight)} '
      '${_pdfNumber(g.x)} ${_pdfNumber(g.y)} cm\n/Im0 Do\nQ\n');
  object(5, '${<< /Length ${content.length} >>', content);

  final xref = out.length;
  out.add(ascii.encode('xref\n0 6\n0000000000 65535 f \n'));
  for (var i = 1; i <= 5; i++) {
    out.add(ascii.encode(
        '${offsets[i].toString().padLeft(10, '0')} 00000 n \n'));
  }
  out.add(ascii.encode('trailer\n<< /Size 6 /Root 1 0 R >>\n'
      'startxref\n${xref}\n%%EOF\n'));
  return Uint8List.fromList(out.takeBytes());
}

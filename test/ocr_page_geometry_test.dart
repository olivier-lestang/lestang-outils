import 'package:lestang_outils/pdf_editor/ocr/ocr_worker_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('recognize geometry stays optional and paired', () {
    expect(ocrRecognizeCmd(), <String, dynamic>{'cmd': 'recognize'});
    expect(
        ocrRecognizeCmd(pageWidthPt: 595, pageHeightPt: 842),
        <String, dynamic>{
          'cmd': 'recognize',
          'pageWidthPt': 595.0,
          'pageHeightPt': 842.0,
        });
    expect(ocrRecognizeCmd(pageWidthPt: 595),
        <String, dynamic>{'cmd': 'recognize'});
    expect(ocrRecognizeCmd(pageHeightPt: 842),
        <String, dynamic>{'cmd': 'recognize'});
  });

  test('compare and realign commands carry the processed page geometry', () {
    expect(ocrCompareCmd(595, 842), <String, dynamic>{
      'cmd': 'compare',
      'compareV': ocrCompareProtocolVersion,
      'pageWidthPt': 595.0,
      'pageHeightPt': 842.0,
      'grayLevels': 140,
      'threshold': 140,
    });
    expect(ocrRealignCmd(595, 842, 90), <String, dynamic>{
      'cmd': 'realign',
      'deskewV': deskewProtocolVersion,
      'pageWidthPt': 595.0,
      'pageHeightPt': 842.0,
      'quality': 90,
    });
  });
}

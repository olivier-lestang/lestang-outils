/* The non latin scripts of the PDF text strings ( lot 248 ): the
   shared decoder of the lot 219 walks the Chinese, Korean and
   Arabic strings of the producers ( UTF-16BE with its mark, hex
   strings, naive UTF-8, and the unmarked UTF-16BE of the CJK via
   the script ranges ): the mojibake of the panel is gone for every
   script. SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_docinfo/pdf_docinfo.dart';

void main() {
  test('a Chinese title in UTF-16BE with its BOM decodes clean', () {
    /* "你好世界" in UTF-16BE with the mark */
    const raw = '/Title <FEFF4F60597D4E16754C>';
    expect(scanDocInfo(raw).title, '你好世界');
  });

  test('a Korean title in UTF-16BE with its BOM decodes clean', () {
    /* "한국어" in UTF-16BE with the mark */
    const raw = '/Title <FEFFD55CAD6DC5B4>';
    expect(scanDocInfo(raw).title, '한국어');
  });

  test('an Arabic title in UTF-16BE with its BOM decodes clean', () {
    /* "العربية" in UTF-16BE with the mark */
    const raw = '/Title <FEFF06270644063906310628064A0629>';
    expect(scanDocInfo(raw).title, 'العربية');
  });

  test('a CJK literal of naive UTF-8 never reads as UTF-16', () {
    /* the six UTF-8 bytes of a two character CJK title travel as
       a literal string, one byte per code unit */
    const raw = '/Title (\u00e6\u00a0\u0087\u00e9\u00a2\u0098)';
    expect(scanDocInfo(raw).title, '标题');
  });

  test('the unmarked UTF-16BE of a CJK producer decodes clean', () {
    /* "日本語" without the mark: the script ranges answer */
    final bytes = <int>[0x65, 0xE5, 0x67, 0x2C, 0x8A, 0x9E];
    expect(decodePdfTextBytes(bytes), '日本語');
  });

  test('a latin1 string still keeps its floor ( lot 219)', () {
    expect(decodePdfTextBytes([0x44, 0xE9, 0x63]), 'D\u00e9c');
  });

  test('a Bengali title in UTF-16BE with its BOM decodes clean', () {
    /* the Bengali word of the lot 249, UTF-16BE with the mark */
    const raw = '/Title <FEFF09AC09BE09B209BE>';
    expect(scanDocInfo(raw).title, '\u09AC\u09BE\u09B2\u09BE');
  });

  test('a Myanmar title in UTF-16BE with its BOM decodes clean', () {
    const raw = '/Title <FEFF100010011002>';
    expect(scanDocInfo(raw).title, '\u1000\u1001\u1002');
  });

  test('the unmarked UTF-16BE of a Bengali producer decodes clean', () {
    /* lot 249: the Bengali range answers */
    final bytes = <int>[0x09, 0xAC, 0x09, 0xBE, 0x09, 0xB2, 0x09, 0xBE];
    expect(decodePdfTextBytes(bytes), '\u09AC\u09BE\u09B2\u09BE');
  });

  test('the unmarked UTF-16BE of a Myanmar producer decodes clean', () {
    /* lot 249: the Myanmar range answers */
    final bytes = <int>[0x10, 0x00, 0x10, 0x01];
    expect(decodePdfTextBytes(bytes), '\u1000\u1001');
  });
}

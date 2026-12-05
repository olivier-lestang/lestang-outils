/* The tests of the shared PDF base names ( lot 215 ): the strip of
   the trailing extension answers every label of the app. Pure
   Dart, no engine, the VM walks it.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/pdf_names.dart';

void main() {
  group('pdfFileBaseName', () {
    test('a plain pdf keeps its name without the extension', () {
      expect(pdfFileBaseName(r'C:\Docs\SV25-FR.pdf'), 'SV25-FR');
      expect(pdfFileBaseName('/home/user/report.pdf'), 'report');
    });

    test('the extension strips once, a real double stays honest',
        () {
      /* the lot 215: a doubled extension on disk keeps one of its
         own, the label never invents a strip the file never had */
      expect(pdfFileBaseName(r'C:\Docs\a.pdf.pdf'), 'a.pdf');
    });

    test('the match ignores the case and the name keeps its case',
        () {
      expect(pdfFileBaseName('/tmp/Manual.PDF'), 'Manual');
    });

    test('a name with no extension stays whole', () {
      expect(pdfFileBaseName('/tmp/notes'), 'notes');
      expect(pdfFileBaseName('/tmp/backup.old'), 'backup.old');
    });

    test('the folder splits on both separators', () {
      expect(pdfFileBaseName(r'C:\a\b\c.pdf'), 'c');
      expect(pdfFileBaseName('a/b/c.pdf'), 'c');
    });
  });
}

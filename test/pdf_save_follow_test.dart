/* The follow of the lot 363: the file the user chose becomes the
   file of the tab, the memory of the home left behind arms only
   when the old home answered unreachable.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/pdf_editor_v2_screen.dart'
    show isUncPath, strandedFromOf;

void main() {
  test('a UNC path answers true', () {
    expect(isUncPath('\\\\FREEBOX\\Partage\\doc.pdf'), isTrue);
    expect(isUncPath('//FREEBOX/Partage/doc.pdf'), isTrue);
  });

  test('a local drive answers false', () {
    expect(isUncPath('C:\\Users\\olivl\\doc.pdf'), isFalse);
    expect(isUncPath('doc.pdf'), isFalse);
  });

  test('the memory arms only for an unreachable network home', () {
    expect(
        strandedFromOf(
            '\\\\FREEBOX\\p\\doc.pdf', 'C:\\d\\doc.pdf', false),
        '\\\\FREEBOX\\p\\doc.pdf');
    expect(
        strandedFromOf(
            '\\\\FREEBOX\\p\\doc.pdf', 'C:\\d\\doc.pdf', true),
        isNull);
    expect(strandedFromOf('C:\\old\\doc.pdf', 'C:\\d\\doc.pdf', false),
        isNull);
    expect(strandedFromOf('C:\\doc.pdf', 'C:\\doc.pdf', false), isNull);
  });
}

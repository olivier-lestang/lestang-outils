successfully downloaded text file (SHA: 832e6025f74e51132ff90b32092285420ae9697d)/* The hand over of the system files ( lot 178 ): the filter of
   the arguments and the single instance read like the models of
   the core, the keys of the registry stay on the machine of the
   user ( reg.exe answers there ).
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/pdf_default.dart';

void main() {
  test('the argument filter keeps the real PDF alone', () {
    final base = Directory.systemTemp.path;
    final pdf =
        File('$base${Platform.pathSeparator}lot178-teste.pdf');
    pdf.writeAsStringSync('pdf');
    try {
      /* the flags of the engine stay out, a missing file never
         reaches the organiser, the case of the extension never
         blocks the pass */
      expect(pdfFromArguments(['--flavor', pdf.path]), pdf.path);
      expect(pdfFromArguments(['--flavor']), null);
      expect(
          pdfFromArguments(
              [pdf.path.replaceFirst('teste', 'inconnu')]),
          null);
      /* the case of the extension never blocks the pass: an upper
         case .PDF is a real PDF when the file exists under this name */
      final upper =
          File('$base${Platform.pathSeparator}lot178-teste2.PDF');
      upper.writeAsStringSync('pdf');
      try {
        expect(pdfFromArguments([upper.path]), upper.path);
      } finally {
        upper.deleteSync();
      }
      /* a path mangled in every case exists on the machines whose file
         system keeps no case ( Windows, the default volume of macOS ),
         Linux and a case sensitive volume answer null: the machine
         itself answers the question, never the name of the platform */
      final caseBlind = File(pdf.path.toUpperCase()).existsSync();
      if (caseBlind) {
        expect(pdfFromArguments([pdf.path.toUpperCase()]),
            pdf.path.toUpperCase());
      } else {
        expect(pdfFromArguments([pdf.path.toUpperCase()]), null);
      }
    } finally {
      pdf.deleteSync();
    }
  });

  test('the first run claims the lock, the second one hands over',
      () async {
    /* the locks of the files answer per handle on Windows alone */
    if (!Platform.isWindows) return;
    final first = PdfHandOver();
    final second = PdfHandOver();
    expect(first.claim(), true);
    /* the second run meets the lock of the first one */
    expect(second.claim(), false);
    var seen = '';
    first.watch((path) => seen = path);
    second.handOver('C:\\exemple.pdf');
    /* the watch reads at every half second */
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    expect(seen, 'C:\\exemple.pdf');
    first.dispose();
    second.dispose();
  }, timeout: const Timeout(Duration(seconds: 5)));

  test('the association texts follow the interface language ( lot 215 )',
      () {
    /* the display name of the ProgId ( the "Open with" flyout )
       and the description of the capabilities read the language of
       the interface: French in French, English everywhere else */
    expect(pdfProgIdName('fr'), 'Document PDF Lestang Outils');
    expect(pdfProgIdName('en'), 'Lestang Outils PDF document');
    expect(pdfCapabilityDescription('fr'),
        'Organiseur et editeur de PDF de Lestang Outils');
    expect(pdfCapabilityDescription('en'),
        'PDF organiser and editor of Lestang Outils');
  });
}

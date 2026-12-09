/* Lot 256: the New entry of the backstage. The blank A4 PDF builds
   here byte by byte ( no engine, no dependency: a catalog, one
   page, an empty stream, the xref table the offsets compute ),
   then the temp file opens through the sandbox worker like any
   other document. */
// SPDX-License-Identifier: MIT.

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'entry_button.dart';
import '../../model/pdf_editor_actions.dart';
import '../../model/pdf_editor_state.dart';
import '../../io/pdf_view_log.dart';

/// Builds the bytes of a one-page blank A4 PDF: the offsets of the
/// xref table compute while the objects append, so the file never
/// lies about itself ( the test walks it back ).
Uint8List blankPdfBytes() {
  final objects = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
        '/Resources << >> /Contents 4 0 R >>',
    '<< /Length 0 >>\nstream\n\nendstream',
  ];
  final out = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(out.length);
    out
      ..write('${i + 1} 0 obj\n')
      ..write(objects[i])
      ..write('\nendobj\n');
  }
  final xrefAt = out.length;
  out
    ..write('xref\n0 ${objects.length + 1}\n')
    ..write('0000000000 65535 f \n');
  for (final o in offsets) {
    out
      ..write(o.toString().padLeft(10, '0'))
      ..write(' 00000 n \n');
  }
  out
    ..write('trailer\n')
    ..write('<< /Size ${objects.length + 1} /Root 1 0 R >>\n')
    ..write('startxref\n$xrefAt\n%%EOF\n');
  return Uint8List.fromList(out.toString().codeUnits);
}

/// Writes the blank document to the temp folder and opens it.
Future<void> createBlankDocument(
    Translator t, PdfEditorActions a) async {
  try {
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}${Platform.pathSeparator}${t('pdf-file-new-name')}';
    await File(path).writeAsBytes(blankPdfBytes(), flush: true);
    pdfViewLog('new blank document written');
    await a.openPath(path);
  } catch (e) {
    pdfViewLog('new blank document failed (${e.runtimeType})');
  }
}

/// The New entry of the backstage.
Widget buildNewButton(Translator t, PdfEditorViewState s,
    PdfEditorActions a, VoidCallback onClose) {
  return backstageEntry(Icons.note_add_outlined, t('pdf-file-new'),
      !s.busy, () {
    pdfViewLog('backstage: new document');
    onClose();
    createBlankDocument(t, a);
  });
}

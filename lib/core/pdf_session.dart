/* The shared doors of the PDF organiser ( lot 184 ): the dirty flag
   of the open tabs ( the app asks before it leaves the organiser or
   closes the window ), the save request of the confirmations ( the
   organiser exports the annotated file when the user picks save )
   and the session file whose JSON survives a crash. The pure
   encode/decode of the session lives in pdf_pages_model, the tests
   walk it. SPDX-License-Identifier: MIT. */
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Whether one open tab carries unsaved changes: the guards of the
/// navigation and of the window read it before they let the user go.
final ValueNotifier<bool> pdfPagesDirty = ValueNotifier<bool>(false);

/// The save button of a confirmation bumps it: the organiser answers
/// with an annotated export and completes [pdfSaveCompleter].
final ValueNotifier<int> pdfPagesSaveRequest = ValueNotifier<int>(0);

/// The answer of the organiser to a save request, true when the
/// annotated export landed on the disk.
Completer<bool>? pdfSaveCompleter;

/// Whether a freshly started window restores the saved session
/// ( lot 197 ): the first editor window of the app does, a window
/// detached from a tab drag ( --new-window ) opens on its file
/// alone and leaves the session to the window it came from.
final ValueNotifier<bool> pdfSessionRestoreEnabled =
    ValueNotifier<bool>(true);

/// The name of the session file in the support directory of the app.
const String pdfSessionFileName = 'pdf-session.json';

/// The session file: the support directory of the app survives a
/// crash, the temp directory would not.
Future<File> pdfSessionFile() async {
  final dir = await getApplicationSupportDirectory();
  return File('${dir.path}/$pdfSessionFileName');
}

/// Writes the session atomically ( a temp file renamed over ), a
/// failed write never blocks the editor.
Future<void> writePdfSession(String encoded) async {
  if (kIsWeb) return;
  try {
    final f = await pdfSessionFile();
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(encoded, flush: true);
    await tmp.rename(f.path);
  } catch (_) {
    /* a read only support directory never loses the editor */
  }
}

/// Deletes the session file, called when the window closes cleanly
/// with nothing unsaved left.
Future<void> clearPdfSession() async {
  if (kIsWeb) return;
  try {
    final f = await pdfSessionFile();
    if (await f.exists()) await f.delete();
  } catch (_) {
    /* a missing file is the goal already */
  }
}

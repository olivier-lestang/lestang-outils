/* Lot 321: the automatic draft. While a tab holds marks the
   screen walks the annotated bytes into a temp file every five
   minutes ( lot 322, the cadence of the market ), the original
   of the user never hears about it: a crash costs minutes of
   work, the recovery proposes the annotations of the draft at
   the reopening. Pure walks first, the io never throws.
   SPDX-License-Identifier: MIT. */

import 'dart:io';

import 'package:lestang_outils/pdf_editor_v2/io/pdf_view_log.dart';

/// Lot 321: the prefix of the automatic drafts, a temp file that
/// never wears the name of the user.
const String kDraftPrefix = 'lestang-v2-draft-';

/// The FNV-1a hash of [s] as eight hex chars. The same string
/// answers the same hash across the sessions and the platforms,
/// the draft path of a document stays stable. Pure.
String fnv1a32Hex(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h.toRadixString(16).padLeft(8, '0');
}

/// The file name of the draft of [docPath]. Pure.
String draftNameOf(String docPath) =>
    '$kDraftPrefix${fnv1a32Hex(docPath)}.pdf';

/// The full path of the draft of [docPath], [folder] answers the
/// tests, the system temp folder walks by default.
String draftPathOf(String docPath, {String? folder}) =>
    '${folder ?? Directory.systemTemp.path}/'
    '${draftNameOf(docPath)}';

/// True when [name] wears the draft prefix. Pure.
bool isDraftFile(String name) => name.startsWith(kDraftPrefix);

/// Lot 321: true when the draft named [name] of [modified] age
/// walks out at [now], the same window the edit temps keep, so
/// one purge walks both. Pure.
bool isStaleDraft(String name, DateTime modified, DateTime now,
    {Duration maxAge = const Duration(hours: 24)}) {
  if (!isDraftFile(name)) return false;
  return !now.isBefore(modified.add(maxAge));
}

/// Writes the draft of the annotated bytes. The walk never
/// throws: a folder that refuses answers the log, the app keeps
/// walking.
Future<void> writeDraft(String path, List<int> bytes) async {
  try {
    await File(path).writeAsBytes(bytes, flush: true);
  } catch (e) {
    pdfViewLog('v2 draft write failed: $e');
  }
}

/// True when the draft sits on the disk, a folder that refuses
/// answers false.
Future<bool> draftExists(String path) async {
  try {
    /* lot 321: the await walks the future inside the try, the
       catch answers a folder that refuses */
    return await File(path).exists();
  } catch (_) {
    return false;
  }
}

/// Deletes one draft, a miss stays silent, the walk never
/// throws.
Future<void> deleteDraft(String path) async {
  try {
    final f = File(path);
    if (await f.exists()) await f.delete();
  } catch (e) {
    pdfViewLog('v2 draft delete failed: $e');
  }
}

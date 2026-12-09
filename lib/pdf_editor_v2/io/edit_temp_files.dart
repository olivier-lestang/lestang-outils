/* Lot 317: the temp files of the page walks. The undo history of
   the page operations ( lot 311 ) rebuilds the document into a
   temp file every step, the prefix tells them apart, the history
   deletes them as it walks. A crash of the app leaves them
   behind: this module owns the prefix, the delete of one temp and
   the startup purge. The stale walk is pure ( the injected clock
   of the tests ), the io walk behind it never throws, the app
   starts whatever the folder holds.
   SPDX-License-Identifier: MIT. */

import 'dart:io';

import 'package:lestang_outils/pdf_editor_v2/io/pdf_view_log.dart';

import 'draft_files.dart' show isStaleDraft;

/// Lot 311: the prefix of the temp files of the page walks, the
/// original file of the user never wears it.
const String kEditTempPrefix = 'lestang-v2-edit-';

/// True when [path] wears the prefix of the page walks.
bool isEditTempFile(String path) {
  final name = path.split(RegExp(r'[/\\]')).last;
  return name.startsWith(kEditTempPrefix);
}

/// Deletes one temp of the page undo history, a miss answers the
/// log, the editor keeps walking.
Future<void> deleteEditTempFile(String path) async {
  try {
    await File(path).delete();
  } catch (e) {
    pdfViewLog('v2 edit temp delete failed: $e');
  }
}

/// Lot 317: true when one temp of [modified] age walks out at
/// [now]. Only the temps of the prefix answer, a file younger
/// than [maxAge] stays ( another window of the app may hold it ),
/// the boundary sits at [modified] plus [maxAge]. Pure, the tests
/// read it with an injected clock.
bool isStaleEditTemp(String name, DateTime modified, DateTime now,
    {Duration maxAge = const Duration(hours: 24)}) {
  if (!name.startsWith(kEditTempPrefix)) return false;
  return !now.isBefore(modified.add(maxAge));
}

/// Lot 317: the startup purge. Every stale temp of the system
/// folder walks off the disk ( the orphans a crash left behind ),
/// the count answers. Lot 321 adds the stale drafts of the same
/// window, one walk clears both. The walk never throws: a locked
/// or missing file stays for the next start, a broken folder
/// answers the log alone. The io stays here, the screen only asks
/// once.
Future<int> purgeEditTemps(
    {Duration maxAge = const Duration(hours: 24), DateTime? now}) async {
  final at = now ?? DateTime.now();
  var count = 0;
  try {
    await for (final e in Directory.systemTemp.list()) {
      if (e is! File) continue;
      final name = e.uri.pathSegments.last;
      try {
        /* lot 321: one read of the stats, the edit temps and the
           drafts share the walk and the window */
        final modified = await e.lastModified();
        if (!isStaleEditTemp(name, modified, at, maxAge: maxAge) &&
            !isStaleDraft(name, modified, at, maxAge: maxAge)) {
          continue;
        }
        await e.delete();
        count++;
      } catch (_) {
        /* a temp the platform locks or the stats refuse stays,
           the next start asks again */
      }
    }
  } catch (e) {
    pdfViewLog('v2 edit temp purge failed: $e');
    return count;
  }
  if (count > 0) {
    pdfViewLog('v2 edit temps purged: $count ( the orphans a crash '
        'left behind )');
  }
  return count;
}

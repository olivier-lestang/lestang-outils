/* Saving a file produced by the app, cross-platform.
   - desktop: native system dialog ( file_selector, getSaveLocation );
   - Android: getSaveLocation is not implemented there by file_selector;
     the file is then written to the app storage and offered through the
     system share sheet ( save to Downloads, Drive, e-mail... );
   - any other platform without a dialog: documents folder of the app.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

const _mimes = {
  'pdf': 'application/pdf',
  'json': 'application/json',
};

/* Lot 545: macOS App Sandbox grants the exact user-selected target,
   not a sibling of it. Stage the bytes in the container temporary
   directory, then rename to the granted target. A refused rename falls
   back to a direct write with a diagnostic: the save is preserved, but
   atomicity is only promised when the rename lands. */
Future<void> writeFileAtomic(
  String path,
  List<int> bytes, {
  /* Tests inject a real directory instead of initializing a platform
     channel; production answers the container temporary directory. */
  Future<Directory> Function()? temporaryDirectory,
}) async {
  if (!kIsWeb && Platform.isMacOS) {
    await _writeFileAtomicMacOS(
        path, bytes,
        temporaryDirectory: temporaryDirectory ?? getTemporaryDirectory);
    return;
  }
  await _writeFileAtomicSibling(path, bytes);
}

Future<void> _writeFileAtomicMacOS(
  String path,
  List<int> bytes, {
  required Future<Directory> Function() temporaryDirectory,
}) async {
  final dir = await temporaryDirectory();
  final tmp = File(
      '${dir.path}/lestang-${pid}-${DateTime.now().microsecondsSinceEpoch}.tmp');
  await tmp.writeAsBytes(bytes, flush: true);
  try {
    await tmp.rename(path);
    debugPrint('writeFileAtomic: rename landed on macOS');
  } catch (error) {
    debugPrint(
        'writeFileAtomic: rename refused on macOS (${error.runtimeType}); '
        'direct write fallback');
    try {
      await tmp.delete();
    } catch (_) {}
    await File(path).writeAsBytes(bytes, flush: true);
  }
}

/* Lot 348: the atomic dress of every write of the app: the bytes
   land in a temporary SIBLING of the destination first ( the
   rename never crosses a volume ), then one rename replaces the
   target. A crash midway never leaves a half written file
   behind: the destination keeps its previous bytes until the
   new ones are complete ( the choice of the 10/12, the complete
   rewrite at each save, makes the atom matter even more ). The
   rename of Dart replaces an existing target on every platform
   the app serves, a refused rename ( a target a reader holds
   locked, a full disk ) throws and the temporary drops: the
   caller answers the error the way a write error always
   answered. */
Future<void> _writeFileAtomicSibling(String path, List<int> bytes) async {
  final tmp = File(
      '$path.lestang-${DateTime.now().millisecondsSinceEpoch}.tmp');
  await tmp.writeAsBytes(bytes, flush: true);
  try {
    await tmp.rename(path);
  } catch (_) {
    try {
      await tmp.delete();
    } catch (_) {}
    rethrow;
  }
}

/* Writes [bytes] to a file named [name]. Returns false if the user
   cancels; throws on a write error. Lot 326: the chosen path walks
   back to the caller through saveBytesAs, the document names
   itself after the file the user picked. */
/// Saves [bytes] under [name], null when the user cancels, the
/// chosen path on success; throws on a write error.
Future<String?> saveBytesAs(String name, List<int> bytes) async {
  final ext = name.contains('.')
      ? name.substring(name.lastIndexOf('.') + 1).toLowerCase()
      : '';
  if (!kIsWeb && Platform.isAndroid) {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$name');
    await writeFileAtomic(file.path, bytes);
    final res = await Share.shareXFiles([
      XFile(file.path, mimeType: _mimes[ext] ?? 'application/octet-stream')
    ]);
    return res.status == ShareResultStatus.success ? file.path : null;
  }
  try {
    final location = await getSaveLocation(
      suggestedName: name,
      acceptedTypeGroups: ext.isEmpty
          ? const <XTypeGroup>[]
          : [
              XTypeGroup(label: ext.toUpperCase(), extensions: [ext]),
            ],
    );
    if (location == null) return null;
    await writeFileAtomic(location.path, bytes);
    return location.path;
  } on UnimplementedError {
    final dir = await getApplicationDocumentsDirectory();
    final path = '${dir.path}/$name';
    await writeFileAtomic(path, bytes);
    return path;
  }
}

/// The bool dress of saveBytesAs, false when the user cancels.
Future<bool> saveBytes(String name, List<int> bytes) async =>
    (await saveBytesAs(name, bytes)) != null;
/* Text variant: encodes to UTF-8 then saves. */
/// Saves [text] as UTF-8 under [name] in the backup folder.
Future<bool> saveText(String name, String text) =>
    saveBytes(name, utf8.encode(text));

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
    await file.writeAsBytes(bytes, flush: true);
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
    await File(location.path).writeAsBytes(bytes, flush: true);
    return location.path;
  } on UnimplementedError {
    final dir = await getApplicationDocumentsDirectory();
    final path = '${dir.path}/$name';
    await File(path).writeAsBytes(bytes, flush: true);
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

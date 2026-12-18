/* Lot 474: the password of an open rides a sidecar of RAW bytes.

   The channel between the app and its confined workers stays on
   files ( the native spawn of the platform hands no pipe to Dart,
   lot 195 ), so whatever the open carries is written to the working
   folder. Until this lot the password rode the JSON of the request,
   escaped, in a file the worker kept until it read it: the plaintext
   of a protected document slept on the disk, in a copy of the
   folder, in the page cache of the system.

   The password now lands in sec-<token>-<id>.bin, raw, with no
   escaping and no structure. The writer wipes the buffer it encoded,
   the worker wipes the one it read and deletes the file in the same
   gesture, and the JSON names the sidecar ( passFile ) instead of
   the secret. What the two sides cannot wipe is the String pdfium
   itself asks for: it lives the length of the open, never longer,
   and the tests pin the wipe of the bytes.
   SPDX-License-Identifier: MIT. */

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:lestang_outils/core/file_channel/file_channel.dart'
    show secretFileName;

/// Writes the password of one request into the in/ folder, raw, and
/// answers the name the request names, null when [password] is empty
/// ( a file the worker opens without a word ).
String? writeOpenSecret(
    String inDir, String token, int id, String? password) {
  if (password == null || password.isEmpty) return null;
  final name = secretFileName(token, id);
  final bytes = utf8.encode(password);
  try {
    File('$inDir/$name').writeAsBytesSync(bytes, flush: true);
  } finally {
    /* the buffer of this side leaves wiped, whatever the disk
       answered */
    bytes.fillRange(0, bytes.length, 0);
  }
  return name;
}

/// Reads and DELETES the sidecar the request names, and wipes the
/// buffer it read. The String it answers is the one pdfium asks for;
/// it dies with the open.
String? readOpenSecret(Map<String, dynamic> r, String inDir) {
  final name = r['passFile'];
  if (name is! String || name.isEmpty) return null;
  final f = File('$inDir/$name');
  Uint8List? bytes;
  try {
    if (!f.existsSync()) return null;
    bytes = f.readAsBytesSync();
    return utf8.decode(bytes);
  } catch (_) {
    return null;
  } finally {
    if (bytes != null) bytes.fillRange(0, bytes.length, 0);
    try {
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
  }
}

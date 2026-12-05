/* The recently opened files of the reader ( lot 186 ): a most
   recently used list, the newest file first, one entry per path,
   capped, kept in the preferences as a JSON array. Pure code, the
   test suite walks it.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';

import 'package:lestang_outils/core/pdf_names.dart' show pdfFileBaseName;

/// The cap of the list.
const int kRecentCap = 12;

/// The key of the preference.
const String kRecentPrefKey = 'pdf-recent-files';

/// Adds [path] at the head of the list: a path already present moves
/// to the head, no twin stays, the list never grows past [cap].
List<String> recentAdd(List<String> current, String path,
    {int cap = kRecentCap}) {
  if (path.isEmpty) return current;
  final out = <String>[path];
  for (final p in current) {
    if (p != path) out.add(p);
  }
  return out.length > cap ? out.sublist(0, cap) : out;
}

/// Removes one path from the list.
List<String> recentRemove(List<String> current, String path) => [
      for (final p in current)
        if (p != path) p
    ];

/// Encodes the list for the preference.
String recentEncode(List<String> list) => jsonEncode(list);

/// Decodes the preference, an empty list when the text is not one.
List<String> recentDecode(String text) {
  try {
    final v = jsonDecode(text);
    if (v is List) {
      return [for (final e in v) if (e is String && e.isNotEmpty) e];
    }
  } catch (_) {
    /* a broken preference reads as an empty list */
  }
  return const [];
}

/// The name without the extension, the label of one entry ( the
/// shared helper of the lot 215, one strip for every feature ).
String recentLabel(String path) => pdfFileBaseName(path);

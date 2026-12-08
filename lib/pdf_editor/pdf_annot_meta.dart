/* Lot 287: the standard metadata of the annotations the editor
   writes ( ISO 32000-1:2008, 12.5.2 annotation dictionaries and
   7.9.4 dates ): the author /T, the creation date /CreationDate,
   the modification date /M and the unique name /NM. The dates
   carry the UTC offset of the machine ( the local time plus its
   offset, the same instant as UTC, the form Acrobat writes ), so
   every reader shows the same moment. Pure, the tests walk it.
   SPDX-License-Identifier: MIT. */

import 'dart:io' show Platform;

import 'pdf_annots.dart' show newAnnotNm;

/// One PDF date with the UTC offset of [d] ( ISO 32000-1, 7.9.4 ):
/// D:YYYYMMDDHHmmSS+HH'mm' ( the sign is - when the offset is
/// negative, +00'00' for UTC ). The local time plus its offset
/// names the same instant as UTC and every reader parses it.
String pdfAnnotDateTz(DateTime d) {
  String two(int v) => v.toString().padLeft(2, '0');
  final off = d.timeZoneOffset;
  final sign = off.isNegative ? '-' : '+';
  final a = off.abs();
  return 'D:'
      + d.year.toString().padLeft(4, '0')
      + two(d.month)
      + two(d.day)
      + two(d.hour)
      + two(d.minute)
      + two(d.second)
      + sign
      + two(a.inHours)
      + "'"
      + two(a.inMinutes % 60)
      + "'";
}

/// The author of the annotations: the preference when the user
/// set one ( the settings panel ), the account name of the machine
/// otherwise, empty on the platforms without one.
String annotAuthor({String? pref}) {
  final p = pref == null ? '' : pref.trim();
  if (p.isNotEmpty) return p;
  try {
    final env = Platform.environment;
    return env['USERNAME'] ?? env['USER'] ?? '';
  } catch (_) {
    return '';
  }
}

/// The metadata bundle every annotation of the editor wears.
class AnnotMeta {
  const AnnotMeta({
    required this.author,
    required this.created,
    required this.modified,
    required this.nm,
  });

  /// The /T author.
  final String author;

  /// The /CreationDate.
  final String created;

  /// The /M modification date.
  final String modified;

  /// The /NM unique name ( a UUID v4 ).
  final String nm;
}

/// The metadata of one new annotation: [now] defaults to the
/// current instant, [author] overrides the machine account.
AnnotMeta annotMeta({String? author, DateTime? now}) {
  final n = now ?? DateTime.now();
  return AnnotMeta(
    author: annotAuthor(pref: author),
    created: pdfAnnotDateTz(n),
    modified: pdfAnnotDateTz(n),
    nm: newAnnotNm(),
  );
}

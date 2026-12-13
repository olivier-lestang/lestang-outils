/* Lot 290: the bookmarks panel of the rail: the outline of the
   document flattened into rows ( depth, title, page ), a tap walks
   the stage to the page of the row.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// The outline ( bookmarks ) of the current document in the rail.
class BookmarksPanel extends StatelessWidget {
  const BookmarksPanel({
    super.key,
    required this.dark,
    required this.translator,
    required this.rows,
    required this.onGo,
  });

  final bool dark;
  final Translator translator;
  final List<OutlineRow> rows;
  final ValueChanged<int> onGo;

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(dark);
    final t = translator;
    if (rows.isEmpty) {
      return Center(
        child: Text(t('pdf-v2-panel-bookmarks'),
            style: TextStyle(fontSize: 12, color: p.muted)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 6),
      itemCount: rows.length,
      itemBuilder: (context, i) {
        final row = rows[i];
        final depth = row[0] as int;
        final title = row[1] as String;
        final page = row[2] as int;
        return ListTile(
          dense: true,
          contentPadding:
              EdgeInsets.only(left: 8.0 + depth * 14, right: 8),
          leading:
              Icon(Icons.bookmark_outline, size: 14, color: p.accent),
          title: Text(title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: p.text)),
          trailing: Text('$page',
              style: TextStyle(fontSize: 10, color: p.muted)),
          onTap: () => onGo(page),
        );
      },
    );
  }
}

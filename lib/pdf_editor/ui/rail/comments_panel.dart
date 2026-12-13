/* Lot 320: the comments panel of the rail: the marks of the
   document walk in as rows, a search field filters them ( the
   accents and the case fold away ), a tap walks the stage to the
   page of the mark and selects it. The panel stays dumb: the rows
   and the opening callback arrive from the snapshot.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'comment_row.dart';

/// The comments of the current document in the rail.
class CommentsPanel extends StatefulWidget {
  const CommentsPanel({
    super.key,
    required this.dark,
    required this.translator,
    required this.rows,
    required this.onOpen,
  });

  final bool dark;
  final Translator translator;
  final List<PdfCommentRow> rows;
  final void Function(int page, int mark) onOpen;

  @override
  State<CommentsPanel> createState() => _CommentsPanelState();
}

class _CommentsPanelState extends State<CommentsPanel> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(widget.dark);
    final t = widget.translator;
    final rows = widget.rows
        .where((r) => commentRowMatches(r, _query.text))
        .toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 2),
        child: TextField(
          controller: _query,
          decoration: InputDecoration(
            isDense: true,
            hintText: t('pdf-v2-comments-search'),
            prefixIcon: Icon(Icons.search, size: 15, color: p.muted),
          ),
          onChanged: (_) => setState(() {}),
        ),
      ),
      Expanded(
        child: rows.isEmpty
            ? Center(
                child: Text(
                  t(widget.rows.isEmpty
                      ? 'pdf-v2-comments-none'
                      : 'pdf-v2-comments-none-found'),
                  style: TextStyle(fontSize: 12, color: p.muted),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 6),
                itemCount: rows.length,
                itemBuilder: (context, i) {
                  final r = rows[i];
                  return ListTile(
                    dense: true,
                    contentPadding:
                        const EdgeInsets.only(left: 8, right: 8),
                    leading: Icon(
                      Icons.mode_comment_outlined,
                      size: 14,
                      color: Color(0xff000000 | r.color),
                    ),
                    title: Text(
                      r.text.isEmpty ? r.tool : r.text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: p.text),
                    ),
                    subtitle: r.author.isEmpty
                        ? null
                        : Text(
                            r.author,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                TextStyle(fontSize: 10, color: p.muted),
                          ),
                    trailing: Text(
                      '${r.page}',
                      style:
                          TextStyle(fontSize: 10, color: p.muted),
                    ),
                    onTap: () => widget.onOpen(r.page, r.mark),
                  );
                },
              ),
      ),
    ]);
  }
}

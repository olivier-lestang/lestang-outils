/* Lot 419: the comments panel of the rail, the threads of the
   mockup: the Nouveau commentaire button opens the thread of the
   selected object, the filter bar reads the search, the author,
   the status and the page of the mockup ( the labels in black,
   the borders in kGray500 on the light theme ), then 45 px of
   empty air walk before the list. The threads sit 54 px apart,
   every thread owns its fold, its pills and its composers ( the
   widgets of comment_thread_view ), the panel stays dumb: the
   store of the screen owns every rule, the actions bundle walks
   the mutations.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/comment_threads.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

import 'comment_row.dart';
import 'comment_thread_view.dart';

/// The comment threads of the current document in the rail.
class CommentThreadsPanel extends StatefulWidget {
  const CommentThreadsPanel({
    super.key,
    required this.dark,
    required this.translator,
    required this.threads,
    required this.selfAuthor,
    required this.hasDocument,
    this.actions,
  });

  final bool dark;
  final Translator translator;

  /// The threads of the active document, oldest first.
  final List<PdfCommentThread> threads;

  /// The author of the session, their own words open on a tap.
  final String selfAuthor;

  /// False on the empty stage, the Nouveau commentaire sleeps.
  final bool hasDocument;

  /// The walks of the panel, null when nobody wired them.
  final CommentPanelActions? actions;

  @override
  State<CommentThreadsPanel> createState() => _CommentThreadsPanelState();
}

class _CommentThreadsPanelState extends State<CommentThreadsPanel> {
  final _query = TextEditingController();
  final _page = TextEditingController();

  /// The author filter, empty answers all.
  String _author = '';

  /// The status filter of the bar.
  PdfThreadStatusFilter _status = PdfThreadStatusFilter.all;

  /// The display flags of the settings wheel ( avatar, lock,
  /// marking, status pill ), shared by every thread.
  CommentDisplayFlags _flags = const CommentDisplayFlags();

  @override
  void dispose() {
    _query.dispose();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(widget.dark);
    final t = widget.translator;
    final filtered = filterCommentThreads(
      widget.threads,
      query: _query.text,
      author: _author,
      status: _status,
      page: int.tryParse(_page.text.trim()) ?? 0,
    );
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
        child: _newButton(),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
        child: _filterBar(p, t),
      ),
      /* lot 419: the mockup walks 45 px of empty air between the
         filter bar and the threads */
      const SizedBox(height: 45),
      Expanded(
        child: widget.threads.isEmpty
            ? _empty(p, t('pdf-v2-comments-none'))
            : filtered.isEmpty
                ? _empty(p, t('pdf-v2-comments-none-found'))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(10, 4, 10, 12),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: 54),
                    itemBuilder: (context, i) => CommentThreadView(
                      key: ValueKey('thread-${filtered[i].id}'),
                      dark: widget.dark,
                      translator: t,
                      thread: filtered[i],
                      selfAuthor: widget.selfAuthor,
                      flags: _flags,
                      actions: widget.actions,
                      onDisplayFlag: (key, on) => setState(
                          () => _flags = _flags.withFlag(key, on)),
                    ),
                  ),
      ),
    ]);
  }

  Widget _empty(Palette p, String label) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.mode_comment_outlined, size: 24, color: p.muted),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: p.muted)),
          ),
        ]),
      );

  /* the Nouveau commentaire button: the thread of the selected
     object opens or is born, the button sleeps on the empty
     stage */
  Widget _newButton() {
    final p = editorPalette(widget.dark);
    final t = widget.translator;
    final on = widget.hasDocument && widget.actions?.onNewComment != null;
    return InkWell(
      onTap: on ? () => widget.actions?.onNewComment?.call() : null,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
              color: widget.dark ? p.border : kThreadGray500),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.add_comment_outlined,
              size: 14,
              color: on ? p.accent : p.muted),
          const SizedBox(width: 7),
          Text(t('pdf-thread-new'),
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: on ? p.text : p.muted)),
        ]),
      ),
    );
  }

  /* the filter bar of the mockup: the search, the author, the
     status and the page read side by side, the labels sit in
     black, the borders in kGray500 on the light theme */
  Widget _filterBar(Palette p, Translator t) {
    return Row(children: [
      Expanded(
        child: _field(
          controller: _query,
          hint: t('pdf-v2-comments-search'),
          prefix: Icon(Icons.search, size: 13, color: p.text2),
        ),
      ),
      const SizedBox(width: 6),
      _authorMenu(p, t),
      const SizedBox(width: 6),
      _statusMenu(p, t),
      const SizedBox(width: 6),
      SizedBox(
        width: 54,
        child: _field(controller: _page, hint: t('pdf-thread-filter-page')),
      ),
    ]);
  }

  Widget _field({
    required TextEditingController controller,
    required String hint,
    Widget? prefix,
  }) {
    final p = editorPalette(widget.dark);
    return TextField(
      controller: controller,
      style: TextStyle(fontSize: 11, color: p.text),
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 7, vertical: 6),
        hintText: hint,
        hintStyle: TextStyle(fontSize: 10, color: p.text),
        prefixIcon: prefix,
        prefixIconConstraints:
            const BoxConstraints(minWidth: 22, minHeight: 20),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: BorderSide(
              color: widget.dark ? p.border : kThreadGray500),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: BorderSide(color: p.accent),
        ),
      ),
    );
  }

  /* the author menu: the label reads Auteur, the entries walk
     the authors of the threads and Tous answers all */
  Widget _authorMenu(Palette p, Translator t) {
    final authors = commentThreadAuthors(widget.threads);
    return PopupMenuButton<String>(
      onSelected: (v) => setState(() => _author = v),
      initialValue: _author,
      color: p.chrome,
      elevation: 14,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side:
              BorderSide(color: widget.dark ? p.border : kThreadGray500)),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: '',
          height: 34,
          child: Text(t('pdf-thread-filter-all'),
              style: TextStyle(fontSize: 11, color: p.text)),
        ),
        for (final a in authors)
          PopupMenuItem(
            value: a,
            height: 34,
            child: Text(a,
                style: TextStyle(fontSize: 11, color: p.text)),
          ),
      ],
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
              color: widget.dark ? p.border : kThreadGray500),
        ),
        child: Row(children: [
          Text(_author.isEmpty ? t('pdf-thread-filter-author') : _author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: p.text)),
          const SizedBox(width: 3),
          Icon(Icons.arrow_drop_down, size: 13, color: p.text2),
        ]),
      ),
    );
  }

  /* the status menu: the label reads Statut, the entries walk
     the five review states of the standard and Tous answers all */
  Widget _statusMenu(Palette p, Translator t) {
    Widget labelOf(PdfThreadStatusFilter f) {
      switch (f) {
        case PdfThreadStatusFilter.all:
          return Text(t('pdf-thread-filter-all'),
              style: TextStyle(fontSize: 11, color: p.text));
        case PdfThreadStatusFilter.none:
        case PdfThreadStatusFilter.accepted:
        case PdfThreadStatusFilter.rejected:
        case PdfThreadStatusFilter.cancelled:
        case PdfThreadStatusFilter.completed:
          return Row(children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                  color: f == PdfThreadStatusFilter.all
                      ? p.text2
                      : threadStateDot(_stateOf(f)),
                  shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
                f == PdfThreadStatusFilter.none
                    ? t('pdf-thread-status-none')
                    : t(pdfReviewStateKey(_stateOf(f))),
                style: TextStyle(fontSize: 11, color: p.text)),
          ]);
      }
    }

    return PopupMenuButton<PdfThreadStatusFilter>(
      onSelected: (v) => setState(() => _status = v),
      initialValue: _status,
      color: p.chrome,
      elevation: 14,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side:
              BorderSide(color: widget.dark ? p.border : kThreadGray500)),
      itemBuilder: (_) => [
        for (final f in PdfThreadStatusFilter.values)
          PopupMenuItem(
            value: f,
            height: 34,
            child: labelOf(f),
          ),
      ],
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
              color: widget.dark ? p.border : kThreadGray500),
        ),
        child: Row(children: [
          Text(
              _status == PdfThreadStatusFilter.all
                  ? t('pdf-thread-status')
                  : _status == PdfThreadStatusFilter.none
                      ? t('pdf-thread-status-none')
                      : t(pdfReviewStateKey(_stateOf(_status))),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: p.text)),
          const SizedBox(width: 3),
          Icon(Icons.arrow_drop_down, size: 13, color: p.text2),
        ]),
      ),
    );
  }
}

PdfReviewState _stateOf(PdfThreadStatusFilter f) {
  switch (f) {
    case PdfThreadStatusFilter.none:
      return PdfReviewState.none;
    case PdfThreadStatusFilter.accepted:
      return PdfReviewState.accepted;
    case PdfThreadStatusFilter.rejected:
      return PdfReviewState.rejected;
    case PdfThreadStatusFilter.cancelled:
      return PdfReviewState.cancelled;
    case PdfThreadStatusFilter.completed:
      return PdfReviewState.completed;
    case PdfThreadStatusFilter.all:
      return PdfReviewState.none;
  }
}

/* Lot 320: the rows panel keeps its seat beside the threads,
   the marks walk of the panels test and the digest still
   read through this door. */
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

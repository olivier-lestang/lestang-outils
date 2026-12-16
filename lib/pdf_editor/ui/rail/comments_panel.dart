/* Lot 419: the comments panel of the rail, the threads of the
   mockup: the Nouveau commentaire button opens the thread of the
   selected object, the filter bar reads the search, the status, the
   author and the page of the mockup ( the labels in black, the
   borders in kGray500 on the light theme ), then 45 px of empty air
   walk before the list. The threads sit 54 px apart, every thread
   owns its fold, its pills and its composers ( the widgets of
   comment_thread_view ), the panel stays dumb: the store of the
   screen owns every rule, the actions bundle walks the mutations.
   Lot 421: the metrics of the HTML page, read one by one: the body
   wears 10 px of air above and below and 8 px on the sides, the
   Nouveau commentaire button reads 11.5 px weight 700 in a 7 px
   rounded frame at the right of its row, the search and the three
   filters stand 24 px tall in 7 px rounded frames, the three
   filters read Statut, Auteur and Page in that order and the page
   picks its number in a menu, no field asks to type it.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/model/comment_threads.dart';
import 'package:lestang_outils/shared/fit_text.dart';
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
    this.selectedUid = -1,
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

  /// Lot 422: the uid of the object selected on the stage, -1 when
  /// nobody. The thread anchored on it is the thread in force: its
  /// frame and the frames of its replies wear the red of the charte,
  /// the way of the .cthread.cur of the mockup.
  final int selectedUid;

  @override
  State<CommentThreadsPanel> createState() => _CommentThreadsPanelState();
}

class _CommentThreadsPanelState extends State<CommentThreadsPanel> {
  final _query = TextEditingController();

  /// The author filter, empty answers all.
  String _author = '';

  /// The status filter of the bar.
  PdfThreadStatusFilter _status = PdfThreadStatusFilter.all;

  /// The page filter, zero answers all the pages.
  int _page = 0;

  /// The display flags of the settings wheel ( avatar, lock,
  /// marking, status pill ), shared by every thread.
  CommentDisplayFlags _flags = const CommentDisplayFlags();

  /// Lot 422: the thread a tap on its title put in force ( the
  /// threads without an object of the page, the note another editor
  /// wrote, answer no uid ), null while nobody tapped.
  int? _focusId;

  /// Lot 422: the scroll of the list, the bar paints in its gutter.
  final _scroll = ScrollController();

  @override
  void dispose() {
    _query.dispose();
    _scroll.dispose();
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
      page: _page,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
          child: Row(children: [
            const Spacer(),
            _newButton(p, t),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
          child: _filterBar(p, t),
        ),
        /* lot 419: the mockup walks 45 px of empty air between the
           filter bar and the threads */
        const SizedBox(height: 45),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
            child: widget.threads.isEmpty
                ? _empty(p, t('pdf-v2-comments-none'))
                : filtered.isEmpty
                    ? _empty(p, t('pdf-v2-comments-none-found'))
                    : Scrollbar(
                        controller: _scroll,
                        thumbVisibility: true,
                        thickness: 6,
                        radius: const Radius.circular(8),
                        child: ListView.builder(
                          controller: _scroll,
                          padding: const EdgeInsets.only(right: 8),
                          itemCount: filtered.length,
                          itemBuilder: (context, i) => CommentThreadView(
                            key: ValueKey('thread-${filtered[i].id}'),
                            dark: widget.dark,
                            translator: t,
                            thread: filtered[i],
                            selfAuthor: widget.selfAuthor,
                            flags: _flags,
                            actions: widget.actions,
                            current: _isCurrent(filtered[i]),
                            onFocus: () =>
                                setState(() => _focusId = filtered[i].id),
                            onDisplayFlag: (key, on) => setState(
                                () => _flags = _flags.withFlag(key, on)),
                          ),
                        ),
                      ),
          ),
        ),
      ],
    );
  }

  /// Lot 422: the thread in force: the one whose object sits
  /// selected on the stage, or the one a tap on its title picked.
  bool _isCurrent(PdfCommentThread thread) =>
      _focusId == thread.id ||
      (thread.markUid >= 0 && thread.markUid == widget.selectedUid);

  /* the words of the mockup under the filters: 10.5 px on a 17 px
     line, no pictogram, the block stays at the left edge */
  Widget _empty(Palette p, String label) => Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 4, 2, 14),
          child: Text(label,
              style: TextStyle(
                  fontSize: 10.5, height: 17 / 10.5, color: p.muted)),
        ),
      );

  /* the Nouveau commentaire button: the link of the mockup at the
     right of its row, the thread of the selected object opens or is
     born, the button sleeps on the empty stage */
  Widget _newButton(Palette p, Translator t) {
    final on = widget.hasDocument && widget.actions?.onNewComment != null;
    return InkWell(
      onTap: on ? () => widget.actions?.onNewComment?.call() : null,
      borderRadius: BorderRadius.circular(7),
      hoverColor: p.hover,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: p.chrome,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: threadButtonBorder(widget.dark, p)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.mode_comment_outlined,
              size: 12, color: on ? p.accent : p.muted),
          const SizedBox(width: 6),
          Text(t('pdf-thread-new'),
              style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  height: 15 / 11.5,
                  color: on ? threadInk(widget.dark, p) : p.muted)),
        ]),
      ),
    );
  }

  /* the filter bar of the mockup: the search, then the status, the
     author and the page, 24 px tall, 5 px apart */
  Widget _filterBar(Palette p, Translator t) {
    return Row(children: [
      Expanded(child: _searchField(p, t)),
      const SizedBox(width: 5),
      _statusMenu(p, t),
      const SizedBox(width: 5),
      _authorMenu(p, t),
      const SizedBox(width: 5),
      _pageMenu(p, t),
    ]);
  }

  Widget _searchField(Palette p, Translator t) {
    final showHint = _query.text.isEmpty;
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: threadInputWash(widget.dark),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: threadButtonBorder(widget.dark, p)),
      ),
      child: Row(children: [
        Icon(Icons.search, size: 11, color: p.muted),
        const SizedBox(width: 5),
        Expanded(
          /* lot 430: the invite of the field walks the shared module
             of the long labels ( FitText ) on the very line box of the
             field, so it is centred in the frame by construction and it
             narrows its words instead of overflowing a narrow rail. The
             invite lost its three dots: a text the user did not type
             does not trail off, it NAMES the field. */
          child: Align(
            alignment: Alignment.center,
            child: SizedBox(
              /* the same explicit width as the box of the bar: a Stack of
                 positioned children alone answers the smallest of its
                 constraints, the invite then measured a box of 0 px */
              width: double.infinity,
              height: 15,
              child: Stack(children: [
                if (showHint)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: LayoutBuilder(
                        builder: (ctx, c) => Align(
                          alignment: Alignment.centerLeft,
                          child: FitText(
                            text: t('pdf-v2-comments-search'),
                            style: TextStyle(fontSize: 10.5, color: p.muted),
                            maxWidth: c.maxWidth,
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: TextField(
                    controller: _query,
                    onChanged: (_) => setState(() {}),
                    style: TextStyle(
                        fontSize: 10.5,
                        height: 15 / 10.5,
                        color: threadInk(widget.dark, p)),
                    strutStyle: const StrutStyle(
                        fontSize: 10.5,
                        height: 15 / 10.5,
                        forceStrutHeight: true),
                    decoration: const InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  /* one filter of the bar: the label of the mockup in 10 px weight
     600, the chevron of the menu at its right, the accent frame
     while the filter answers */
  Widget _filterFrame(Palette p, String label, {required bool on}) {
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: p.chrome,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
            color: on ? p.accent : threadButtonBorder(widget.dark, p)),
      ),
      /* lot 436: the label of a filter sits on the MIDDLE of its
         frame, on both axes. The frame is a fixed box of 24 px, the row
         states the centre of its cross axis, and the line of the words
         carries kInkCenteredHeight: a line of the whole em box leaves
         the descender space of the words empty under the baseline and
         the label reads a hair low, Olivier saw Auteur, Statut and Page
         ride under the middle of their boxes. */
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
        Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                height: kInkCenteredHeight,
                color: on ? p.accent : threadInk(widget.dark, p))),
        const SizedBox(width: 4),
        Icon(Icons.keyboard_arrow_down_outlined,
            size: 11, color: on ? p.accent : p.muted),
      ]),
    );
  }

  /* the status menu: the label reads Statut, the entries walk the
     five review states of the standard and Tous answers all */
  Widget _statusMenu(Palette p, Translator t) {
    Widget labelOf(PdfThreadStatusFilter f) {
      if (f == PdfThreadStatusFilter.all) {
        return Text(t('pdf-thread-filter-all'),
            style: TextStyle(fontSize: 10.5, color: p.text));
      }
      final s = _stateOf(f);
      return Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
              color: threadStateDot(s), shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(t(pdfReviewStateKey(s)),
            style: TextStyle(fontSize: 10.5, color: p.text)),
      ]);
    }

    final label = _status == PdfThreadStatusFilter.all
        ? t('pdf-thread-status')
        : _status == PdfThreadStatusFilter.none
            ? t('pdf-thread-status-none')
            : t(pdfReviewStateKey(_stateOf(_status)));
    return PopupMenuButton<PdfThreadStatusFilter>(
      tooltip: t('pdf-thread-status'),
      onSelected: (v) => setState(() => _status = v),
      initialValue: _status,
      color: p.chrome,
      elevation: 14,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: threadButtonBorder(widget.dark, p))),
      itemBuilder: (_) => [
        for (final f in PdfThreadStatusFilter.values)
          PopupMenuItem(
            value: f,
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: labelOf(f),
          ),
      ],
      child: _filterFrame(p, label,
          on: _status != PdfThreadStatusFilter.all),
    );
  }

  /* the author menu: the label reads Auteur, the entries walk the
     authors of the threads and Tous answers all */
  Widget _authorMenu(Palette p, Translator t) {
    final authors = commentThreadAuthors(widget.threads);
    return PopupMenuButton<String>(
      tooltip: t('pdf-thread-filter-author'),
      onSelected: (v) => setState(() => _author = v),
      initialValue: _author,
      color: p.chrome,
      elevation: 14,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: threadButtonBorder(widget.dark, p))),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: '',
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(t('pdf-thread-filter-all'),
              style: TextStyle(fontSize: 10.5, color: p.text)),
        ),
        for (final a in authors)
          PopupMenuItem(
            value: a,
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(a,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10.5, color: p.text)),
          ),
      ],
      child: _filterFrame(
          p, _author.isEmpty ? t('pdf-thread-filter-author') : _author,
          on: _author.isNotEmpty),
    );
  }

  /* the page menu: the label reads Page, the entries walk the pages
     the threads live on and Tous answers all of them */
  Widget _pageMenu(Palette p, Translator t) {
    final pages = <int>{
      for (final th in widget.threads) th.page,
    }.toList()
      ..sort();
    return PopupMenuButton<int>(
      tooltip: t('pdf-thread-filter-page'),
      onSelected: (v) => setState(() => _page = v),
      initialValue: _page,
      color: p.chrome,
      elevation: 14,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: threadButtonBorder(widget.dark, p))),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 0,
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(t('pdf-thread-filter-all'),
              style: TextStyle(fontSize: 10.5, color: p.text)),
        ),
        for (final n in pages)
          PopupMenuItem(
            value: n,
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text('${t('pdf-thread-filter-page')} $n',
                style: TextStyle(fontSize: 10.5, color: p.text)),
          ),
      ],
      child: _filterFrame(
          p,
          _page == 0
              ? t('pdf-thread-filter-page')
              : '${t('pdf-thread-filter-page')} $_page',
          on: _page != 0),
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
        /* lot 430: the same framed box of 24 px as the threads panel,
           the same invite of the shared module, no three dots */
        child: Container(
          height: 24,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: threadInputWash(widget.dark),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: threadButtonBorder(widget.dark, p)),
          ),
          child: Row(children: [
            Icon(Icons.search, size: 11, color: p.muted),
            const SizedBox(width: 5),
            Expanded(
              child: Align(
                alignment: Alignment.center,
                child: SizedBox(
                  /* the same explicit width as the box of the bar */
                  width: double.infinity,
                  height: 15,
                  child: Stack(children: [
                    if (_query.text.isEmpty)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: LayoutBuilder(
                            builder: (ctx, c) => Align(
                              alignment: Alignment.centerLeft,
                              child: FitText(
                                text: t('pdf-v2-comments-search'),
                                style:
                                    TextStyle(fontSize: 10.5, color: p.muted),
                                maxWidth: c.maxWidth,
                              ),
                            ),
                          ),
                        ),
                      ),
                    Positioned.fill(
                      child: TextField(
                        controller: _query,
                        style: TextStyle(
                            fontSize: 10.5,
                            height: 15 / 10.5,
                            color: threadInk(widget.dark, p)),
                        strutStyle: const StrutStyle(
                            fontSize: 10.5,
                            height: 15 / 10.5,
                            forceStrutHeight: true),
                        decoration: const InputDecoration(
                          isCollapsed: true,
                          border: InputBorder.none,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ]),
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

/* Lot 421: the thread and the message of the comments panel, the
   mockup as Flutter widgets, the frames and the metrics of the HTML
   page read one by one. The thread rides a 3 px frame of kBlack40
   around its whole body and its head wears the strip of the mockup:
   6 px of air, the pictogram of the kind in the colour of its
   object, the label in 12 px weight 600, the page and the count in
   10 px weight 600 pushed to the right, the chevron of the fold at
   the far right. The message reads 7 px of padding, its avatar 21
   px, its name in 12 px weight 600 on the baseline of its 10 px
   date, its words in 12 px on a 17 px line at 27 px of the head
   ( the inset of the avatar ), the quote of a highlight in 11 px
   italic behind a 2 px amber rule, and its buttons: 19 px tall,
   10 px weight 600, the kGray500 frame of the light theme, Save
   wearing the red of the primary buttons. A reply nests 12 px on
   the right and wears the 2 px frame of its depth ( 1 px from the
   third level ). The walks of the mockup ( the lock, the marking,
   the review states, the fold, the locate ) call the actions
   bundle, the store behind owns every rule, the view stays dumb.
   Lot 422: the card rides the shared FramedCard ( the head band
   follows the arc of the frame, the square corners of the band no
   longer cut the round ones ), the head of a message holds its
   avatar, its name, its date and its four buttons on ONE row ( the
   lock, the marking and the settings as 19 px squares, the status
   alone as a pill ), the thread in force wears the red of the
   charte on its frame and on the frames of its replies, a reply
   keeps 7 px of air from its siblings, and the settings wheel
   carries the Supprimer of a message and of the replies under it.
    */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/pixel_snap.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/model/comment_threads.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/ink_badge.dart';
import 'package:lestang_outils/shared/framed_card.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// Lot 437: the composer of a reply reads a fixed height of five
/// lines of text.
const int kComposerLines = 5;
const double kComposerLineH = 15.0;

/// The gray border of the light theme ( the kGray500 of the
/// charte ), the border of every small button of the mockup.
const Color kThreadGray500 = Color(0xFF6B7280);

/// The kBlack40 of the charte: the frame of a thread, the frame of
/// a reply, the frame of a reply of reply.
const Color kThreadBlack40 = Color(0x40000000);

/// The dark twin of kBlack40, the frame of the threads in the dark
/// theme ( the 3a4350 of the mockup ).
const Color kThreadBlack40Dark = Color(0xFF3A4350);

/// The ground of an input of the panel ( the input-bg of the
/// mockup, light then dark ).
const Color kThreadInputBg = Color(0xFFFFFFFF);
const Color kThreadInputBgDark = Color(0xFF1F2630);

/// The border of an input of the panel ( the input-bd of the
/// mockup, light then dark ).
const Color kThreadInputBorder = Color(0xFFD7DBE1);
const Color kThreadInputBorderDark = Color(0xFF454F5C);

/// The strip of the head of a thread ( the --strip of the mockup,
/// light then dark ): a step above the panel, a step below the
/// messages.
const Color kThreadHeadBg = Color(0xFFF5F6F8);
const Color kThreadHeadBgDark = Color(0xFF1B2129);

/// The amber rule of the quote of a highlight.
const Color kThreadQuoteRule = Color(0xFFF1C40F);

/// The frame of one thread and of one reply.
Color threadFrame(bool dark) =>
    dark ? kThreadBlack40Dark : kThreadBlack40;

/// The wash of the head of a thread.
Color threadHeadWash(bool dark) => dark ? kThreadHeadBgDark : kThreadHeadBg;

/// The border of the small buttons of a message: kGray500 on the
/// light theme, the bd2 of the mockup on the dark one.
Color threadButtonBorder(bool dark, Palette p) =>
    dark ? p.borderStrong : kThreadGray500;

/// The ground of an input of the panel.
Color threadInputWash(bool dark) =>
    dark ? kThreadInputBgDark : kThreadInputBg;

/// The border of an input of the panel.
Color threadInputEdge(bool dark) =>
    dark ? kThreadInputBorderDark : kThreadInputBorder;

/// The ink the mockup paints black on the light theme: the name,
/// the words, the head, the count, the date, the quote and the
/// buttons.
Color threadInk(bool dark, Palette p) =>
    dark ? p.text : const Color(0xFF000000);

/// The wash of the marking when it is on: the light green of the
/// charte, the dark green of the dark theme.
Color threadMarkWash(bool dark) =>
    dark ? const Color(0xFF16351F) : const Color(0xFFE2F9E7);

/// The green of the checkmark of the marking.
Color threadMarkInk(bool dark) =>
    dark ? const Color(0xFF86EFAC) : const Color(0xFF166534);

/// The wash of the lock while the message stays locked: the pink of
/// the charte, the dark pink of the dark theme.
Color threadLockWash(bool dark) =>
    dark ? const Color(0xFF4A2833) : const Color(0xFFFDEEF2);

/// The dot of one review state, every state reads its colour.
Color threadStateDot(PdfReviewState state) {
  switch (state) {
    case PdfReviewState.none:
      return const Color(0xFFD97706);
    case PdfReviewState.accepted:
      return const Color(0xFF16A34A);
    case PdfReviewState.rejected:
      return const Color(0xFFDC2626);
    case PdfReviewState.cancelled:
      return const Color(0xFF6B7280);
    case PdfReviewState.completed:
      return const Color(0xFF2563EB);
  }
}

/// The wash of the pill of one review state ( the charte of the
/// mockup: kGreenSoft, kRedSoft, kAmberSoft, kBlueSoft, kGray100 ).
Color threadStateWash(PdfReviewState state) {
  switch (state) {
    case PdfReviewState.none:
      return const Color(0xFFECEEF2);
    case PdfReviewState.accepted:
      return const Color(0xFFEFFAF2);
    case PdfReviewState.rejected:
      return const Color(0xFFFDECEA);
    case PdfReviewState.cancelled:
      return const Color(0xFFFDF6E7);
    case PdfReviewState.completed:
      return const Color(0xFFEEF4FE);
  }
}

/// The ink of the pill of one review state.
Color threadStateInk(PdfReviewState state) {
  switch (state) {
    case PdfReviewState.none:
      return const Color(0xFF24292F);
    case PdfReviewState.accepted:
      return const Color(0xFF166534);
    case PdfReviewState.rejected:
      return const Color(0xFF991B1B);
    case PdfReviewState.cancelled:
      return const Color(0xFF78350F);
    case PdfReviewState.completed:
      return const Color(0xFF1E40AF);
  }
}

/// The strong colour of one review state, the one the menu fills
/// its pills with ( kBlack, kGreen, kRed, kAmber, kBlue ).
Color threadStateStrong(PdfReviewState state) {
  switch (state) {
    case PdfReviewState.none:
      return const Color(0xFF000000);
    case PdfReviewState.accepted:
      return const Color(0xFF166534);
    case PdfReviewState.rejected:
      return const Color(0xFF991B1B);
    case PdfReviewState.cancelled:
      return const Color(0xFF78350F);
    case PdfReviewState.completed:
      return const Color(0xFF1E40AF);
  }
}

/// The glyph of one review state ( the CSTICON of the mockup ).
IconData threadStateIcon(PdfReviewState state) {
  switch (state) {
    case PdfReviewState.none:
      return Icons.info_outline;
    case PdfReviewState.accepted:
      return Icons.check;
    case PdfReviewState.rejected:
      return Icons.close;
    case PdfReviewState.cancelled:
      return Icons.block;
    case PdfReviewState.completed:
      return Icons.done_all;
  }
}

/// The pictogram of one kind of thread.
IconData threadKindIcon(PdfThreadKind kind) {
  switch (kind) {
    case PdfThreadKind.highlight:
      return Icons.highlight_alt_outlined;
    case PdfThreadKind.note:
      return Icons.sticky_note_2_outlined;
    case PdfThreadKind.textbox:
      return Icons.notes;
    case PdfThreadKind.rect:
      return Icons.crop_square_outlined;
    case PdfThreadKind.ellipse:
      return Icons.circle_outlined;
    case PdfThreadKind.line:
      return Icons.horizontal_rule;
  }
}

/// The display flags of the settings wheel: the avatar, the lock,
/// the marking and the status pill read or hide, the flags ride
/// the whole panel ( the wheel of every thread walks them ).
class CommentDisplayFlags {
  const CommentDisplayFlags({
    this.avatar = true,
    this.lock = true,
    this.mark = true,
    this.status = true,
  });

  final bool avatar;
  final bool lock;
  final bool mark;
  final bool status;

  CommentDisplayFlags withFlag(String key, bool on) {
    switch (key) {
      case 'avatar':
        return CommentDisplayFlags(
            avatar: on, lock: lock, mark: mark, status: status);
      case 'lock':
        return CommentDisplayFlags(
            avatar: avatar, lock: on, mark: mark, status: status);
      case 'mark':
        return CommentDisplayFlags(
            avatar: avatar, lock: lock, mark: on, status: status);
      case 'status':
        return CommentDisplayFlags(
            avatar: avatar, lock: lock, mark: mark, status: on);
    }
    return this;
  }

  bool of(String key) {
    switch (key) {
      case 'avatar':
        return avatar;
      case 'lock':
        return lock;
      case 'mark':
        return mark;
      case 'status':
        return status;
    }
    return true;
  }
}

/// One thread of the comments panel with its messages and its
/// composers.
class CommentThreadView extends StatefulWidget {
  const CommentThreadView({
    super.key,
    required this.dark,
    required this.translator,
    required this.thread,
    required this.selfAuthor,
    required this.flags,
    this.actions,
    this.onDisplayFlag,
    this.onFocus,
    this.current = false,
  });

  final bool dark;
  final Translator translator;
  final PdfCommentThread thread;

  /// Lot 422: true while the thread is the one in force ( the object
  /// on the stage is the one of its anchor, or the user just tapped
  /// its title ): the frame of the thread and the frames of its
  /// replies wear the accent of the charte, the red kRedPrimary.
  final bool current;

  /// Lot 422: a tap on the title of the thread walks here first, the
  /// panel keeps the thread in force when its anchor is not an
  /// object of the page ( the note another editor wrote ).
  final VoidCallback? onFocus;

  /// The author of the session: their own words open on a tap.
  final String selfAuthor;

  /// The display flags of the settings wheel.
  final CommentDisplayFlags flags;

  /// The walks of the panel, null when nobody wired them.
  final CommentPanelActions? actions;

  /// Walks one display flag of the settings wheel ( the flags
  /// live in the panel, every thread shares them ).
  final void Function(String key, bool on)? onDisplayFlag;

  @override
  State<CommentThreadView> createState() => _CommentThreadViewState();
}

class _CommentThreadViewState extends State<CommentThreadView> {
  final _rootCtl = TextEditingController();
  final _replyCtl = TextEditingController();
  final _editCtl = TextEditingController();
  final _replyFocus = FocusNode();
  final _editFocus = FocusNode();

  /// The message the reply composer answers, null when closed.
  int? _replyTo;

  /// The message the edit composer rewrites, null when closed.
  int? _editing;

  @override
  void dispose() {
    _rootCtl.dispose();
    _replyCtl.dispose();
    _editCtl.dispose();
    _replyFocus.dispose();
    _editFocus.dispose();
    super.dispose();
  }

  void _sendRoot() {
    final words = _rootCtl.text.trim();
    if (words.isEmpty) {
      widget.actions?.onCancelRoot?.call(widget.thread.id);
    } else {
      widget.actions?.onSendRoot?.call(widget.thread.id, words);
    }
  }

  void _sendReply(int parentId) {
    final words = _replyCtl.text.trim();
    if (words.isEmpty) return;
    widget.actions?.onReply?.call(widget.thread.id, parentId, words);
    _replyCtl.clear();
    setState(() => _replyTo = null);
  }

  void _sendEdit(int messageId) {
    final words = _editCtl.text.trim();
    if (words.isNotEmpty) {
      widget.actions?.onEditMessage?.call(widget.thread.id, messageId, words);
    }
    setState(() => _editing = null);
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.thread;
    final p = editorPalette(widget.dark);
    /* lot 422: the card rides the shared module, the head band
       follows the arc of the frame; the replies of the root are
       drawn ONCE, by the message of the root ( the double walk of
       lot 421 mounted every reply twice ) */
    return FramedCard(
      margin: const EdgeInsets.only(bottom: 54),
      background: p.chrome,
      frame: widget.current ? p.accent : threadFrame(widget.dark),
      frameWidth: 3,
      radius: 8,
      header: _header(p),
      headerWash: threadHeadWash(widget.dark),
      headerBorder: Border(bottom: BorderSide(color: p.border)),
      child: t.collapsed
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.fromLTRB(9, 8, 9, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (t.root.text.isEmpty)
                    _freshRoot(p)
                  else
                    _message(t.root, 0),
                ],
              ),
            ),
    );
  }

  /* the head of the thread: the strip of the mockup, the pictogram
     of the kind in the colour of its object, the label in 12 px
     weight 600, the page and the count pushed to the right, the
     chevron of the fold at the far right; a tap on the label walks
     the stage to the anchored object, a tap on the chevron folds */
  Widget _header(Palette p) {
    final t = widget.thread;
    final tr = widget.translator;
    final meta = tr(t.messageCount == 1
            ? 'pdf-thread-meta-one'
            : 'pdf-thread-meta-many')
        .replaceAll('{page}', '${t.page}')
        .replaceAll('{n}', '${t.messageCount}');
    final ink = threadInk(widget.dark, p);
    /* lot 422: the band wears no wash of its own, the shared card
       paints it under the whole corner of the block */
    return Row(children: [
        Expanded(
          child: InkWell(
            onTap: widget.actions?.onLocate == null && widget.onFocus == null
                ? null
                : () {
                    widget.onFocus?.call();
                    widget.actions?.onLocate?.call(t);
                  },
            hoverColor: p.hover,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(9, 6, 4, 6),
              child: Row(children: [
                Icon(threadKindIcon(t.kind),
                    size: 13,
                    color: Color(0xFF000000 | t.color)
                        .withValues(alpha: 0.9)),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    tr(pdfThreadKindKey(t.kind)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        height: 14 / 12,
                        color: ink),
                  ),
                ),
              ]),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 2),
          child: Text(meta,
              maxLines: 1,
              style: TextStyle(
                  fontSize: 10, fontWeight: FontWeight.w600, color: ink)),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 5),
          child: InkWell(
            onTap: widget.actions?.onToggleCollapse == null
                ? null
                : () => widget.actions?.onToggleCollapse?.call(t.id),
            borderRadius: BorderRadius.circular(4),
            hoverColor: p.hover,
            child: SizedBox(
              width: 18,
              height: 18,
              child: Icon(
                t.collapsed
                    ? Icons.keyboard_arrow_right_outlined
                    : Icons.expand_more,
                size: 13,
                color: p.muted,
              ),
            ),
          ),
        ),
      ]);
  }

  /* the composer of a fresh thread: the root stays empty, the
     words of the composer are its words; an empty save cancels
     the thread, no ghost stays behind */
  Widget _freshRoot(Palette p) {
    final t = widget.thread;
    final tr = widget.translator;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _head(t.root, p),
      const SizedBox(height: 4),
      _composer(
        controller: _rootCtl,
        hint: tr('pdf-thread-compose-hint'),
        autofocus: true,
        onSend: _sendRoot,
        onCancel: () => widget.actions?.onCancelRoot?.call(t.id),
      ),
    ]);
  }

  /* lot 422: the head of one message holds ONE row, the way of the
     .cmh of the mockup: the avatar, the name and the date, then the
     four buttons to the right of the time, the lock, the marking
     and the settings as 19 px squares, the status alone as its
     pill; a long name gives way ( the row never wraps ) */
  Widget _head(PdfCommentMessage m, Palette p) {
    return Row(children: [
      if (widget.flags.avatar) ...[
        _avatar(m.author),
        const SizedBox(width: 6),
      ],
      Flexible(child: _meta(m, p)),
      if (widget.flags.lock) ...[
        const SizedBox(width: 4),
        _lockButton(m),
      ],
      if (widget.flags.mark) ...[
        const SizedBox(width: 4),
        _markButton(m),
      ],
      if (widget.flags.status) ...[
        const SizedBox(width: 4),
        _statusMenu(m),
      ],
      const SizedBox(width: 4),
      _settingsWheel(m),
    ]);
  }

  /* the name and the time share one baseline box: the bottom of the
     time sits on the bottom of the name, whatever the size of each */
  Widget _meta(PdfCommentMessage m, Palette p) {
    final ink = threadInk(widget.dark, p);
    final date = pdfThreadDateLabel(m.created);
    final edited = m.modified == null
        ? null
        : widget.translator('pdf-thread-edited')
            .replaceAll('{date}', pdfThreadDateLabel(m.modified!));
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Flexible(
          child: Text(m.author.isEmpty ? '?' : m.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: ink)),
        ),
        const SizedBox(width: 6),
        Text(date, style: TextStyle(fontSize: 10, color: ink)),
        if (edited != null) ...[
          const SizedBox(width: 4),
          Flexible(
            child: Text(edited,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10, color: p.muted)),
          ),
        ],
      ],
    );
  }

  /* lot 437: the letters of the avatar sit on the MIDDLE of the
     circle: a Center owns the box and the line of the words carries
     the ink-centred height, so the ink of the initials, not the em
     box of the font, reads the centre. Lot 607: the line and the
     circle walk the physical grid ( core/pixel_snap.dart ), the
     initials stop straddling two rows. */
  Widget _avatar(String author) {
    final c = Color(threadAvatarColor(author));
    return Container(
      width: snapPx(21, dprOf(context)),
      height: snapPx(21, dprOf(context)),
      decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      child: Center(
        child: Text(threadInitials(author),
            style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                height: snappedInkHeight(9, dprOf(context)),
                color: Colors.white)),
      ),
    );
  }

  /* one message: its head, the quote of the root of a highlight,
     its words ( the field of its own author opens the edit ), its
     buttons, its composers, then its replies */
  Widget _message(PdfCommentMessage m, int depth) {
    final t = widget.thread;
    final p = editorPalette(widget.dark);
    final own = m.author == widget.selfAuthor && !m.locked;
    final editing = _editing == m.id;
    final inset = widget.flags.avatar ? 27.0 : 0.0;
    /* lot 422: the replies of the thread in force wear the accent
       on their frame too, the way of .cthread.cur .cmsg.d1 of the
       mockup */
    final frame = depth >= 1
        ? Border.all(
            color: widget.current ? p.accent : threadFrame(widget.dark),
            width: depth == 1 ? 2 : 1)
        : null;
    return Container(
      margin: EdgeInsets.only(left: depth == 0 ? 0 : 12),
      padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
      decoration: BoxDecoration(
        color: p.chrome,
        borderRadius: BorderRadius.circular(7),
        border: frame,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _head(m, p),
          if (t.quote != null && t.quote!.isNotEmpty && depth == 0)
            _quote(t.quote!, p, inset),
          if (editing)
            _editField(m, p, inset)
          else
            _words(m, own, p, inset),
          const SizedBox(height: 4),
          _actions(m, p, inset, editing),
          if (_replyTo == m.id) ...[
            const SizedBox(height: 6),
            _composer(
              controller: _replyCtl,
              hint: widget.translator('pdf-thread-reply-hint'),
              focus: _replyFocus,
              onSend: () => _sendReply(m.id),
              onCancel: () => setState(() => _replyTo = null),
            ),
          ],
          if (m.replies.isNotEmpty && depth < 32)
            _replies(m.replies, depth + 1),
        ],
      ),
    );
  }

  /* lot 422: the replies of one message keep 7 px of air from each
     other, the gap of the .creplies of the mockup ( the siblings of
     lot 421 touched ) */
  Widget _replies(List<PdfCommentMessage> replies, int depth) => Padding(
        padding: const EdgeInsets.only(top: 7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < replies.length; i++) ...[
              if (i > 0) const SizedBox(height: 7),
              _message(replies[i], depth),
            ],
          ],
        ),
      );

  /* the quote of the page text: 11 px italic behind a 2 px amber
     rule, the block keeps the inset of the words */
  Widget _quote(String words, Palette p, double inset) {
    return Padding(
      padding: EdgeInsets.only(left: inset, top: 2, bottom: 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(7, 1, 0, 1),
        decoration: const BoxDecoration(
          border: Border(
            left: BorderSide(color: kThreadQuoteRule, width: 2),
          ),
        ),
        child: Text(words,
            style: TextStyle(
                fontSize: 11,
                fontStyle: FontStyle.italic,
                color: threadInk(widget.dark, p))),
      ),
    );
  }

  /* the words of one message: their own author reads them in the
     field of the mockup ( the one pixel rounded rect of an input ),
     a click opens the edit below the same rect */
  Widget _words(PdfCommentMessage m, bool own, Palette p, double inset) {
    final style = TextStyle(
        fontSize: 12,
        height: 17 / 12,
        color: threadInk(widget.dark, p));
    if (!own) {
      return Padding(
        padding: EdgeInsets.only(left: inset, top: 3, bottom: 4),
        child: Text(m.text, style: style),
      );
    }
    return Padding(
      padding: EdgeInsets.only(left: inset, top: 3, bottom: 4),
      child: InkWell(
        onTap: () {
          _editCtl.text = m.text;
          setState(() => _editing = m.id);
        },
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 5, 8, 6),
          decoration: BoxDecoration(
            color: threadInputWash(widget.dark),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: threadInputEdge(widget.dark)),
          ),
          child: Text(m.text, style: style),
        ),
      ),
    );
  }

  /* the edit of one message: the field climbs to five lines, the
     red frame of the composer, the buttons under it */
  Widget _editField(PdfCommentMessage m, Palette p, double inset) {
    return Padding(
      padding: EdgeInsets.only(left: inset, top: 3, bottom: 4),
      child: SizedBox(
        height: 96,
        child: TextField(
          controller: _editCtl,
          focusNode: _editFocus,
          autofocus: true,
          maxLines: null,
          expands: true,
          textAlignVertical: TextAlignVertical.top,
          style: TextStyle(
              fontSize: 12, height: 17 / 12, color: threadInk(widget.dark, p)),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.fromLTRB(8, 5, 8, 6),
            filled: true,
            fillColor: threadInputWash(widget.dark),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide(color: p.accent),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide(color: p.accent),
            ),
          ),
        ),
      ),
    );
  }

  /* the row under the words: Reply alone, at the inset of the
     words; while the edit is open, Reply keeps the left edge and
     Save and Cancel stand against the right one.
     Lot 437: while the REPLY composer is open, the Reply button
     disappears, the field is enough ( the mockup of Acrobat does
     the same ); it comes back when the composer closes, on the
     save as on the cancel. */
  Widget _actions(
      PdfCommentMessage m, Palette p, double inset, bool editing) {
    final tr = widget.translator;
    final replying = _replyTo == m.id;
    return Padding(
      padding: EdgeInsets.only(left: inset),
      child: Row(children: [
        if (!replying)
          _smallButton(
            label: tr('pdf-thread-reply'),
            icon: Icons.reply,
            onTap: () {
              _replyCtl.clear();
              setState(() => _replyTo = m.id);
              _replyFocus.requestFocus();
            },
          ),
        if (editing) ...[
          const Spacer(),
          _smallButton(
            label: tr('pdf-thread-save'),
            primary: true,
            onTap: () => _sendEdit(m.id),
          ),
          const SizedBox(width: 6),
          _smallButton(
            label: tr('pdf-thread-cancel'),
            onTap: () => setState(() => _editing = null),
          ),
        ],
      ]),
    );
  }

  /* the small button of the mockup: 19 px tall, 10 px weight 600,
     the kGray500 frame, the red of the primary buttons for Save */
  Widget _smallButton({
    required String label,
    required VoidCallback onTap,
    IconData? icon,
    bool primary = false,
  }) {
    final p = editorPalette(widget.dark);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(5),
      hoverColor: primary ? p.accentHover : p.hover,
      child: Container(
        height: 19,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: primary ? p.accent : p.chrome,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: threadButtonBorder(widget.dark, p)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            Icon(icon,
                size: 11,
                color: primary
                    ? Colors.white
                    : threadInk(widget.dark, p)),
            const SizedBox(width: 4),
          ],
          Text(label,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  height: 13 / 10,
                  color:
                      primary ? Colors.white : threadInk(widget.dark, p))),
        ]),
      ),
    );
  }

  /* the lock as a lone glyph: the pink wash and the red of the
     charte while the message stays locked */
  Widget _lockButton(PdfCommentMessage m) {
    final tr = widget.translator;
    final p = editorPalette(widget.dark);
    return _iconButton(
      icon: m.locked ? Icons.lock_outlined : Icons.lock_open_outlined,
      tooltip: tr(m.locked ? 'pdf-thread-unlock' : 'pdf-thread-lock'),
      on: m.locked,
      onTap: () =>
          widget.actions?.onToggleLock?.call(widget.thread.id, m.id),
      wash: threadLockWash(widget.dark),
      ink: p.accent,
    );
  }

  /* the marking: the lone checkmark, gray while unmarked, the green
     of the charte on its light green wash while marked; a locked
     message keeps the state on show without lending an ear */
  Widget _markButton(PdfCommentMessage m) {
    final tr = widget.translator;
    return _iconButton(
      icon: Icons.check,
      tooltip:
          tr(m.marked ? 'pdf-thread-unmark' : 'pdf-thread-mark'),
      on: m.marked,
      onTap: m.locked
          ? null
          : () => widget.actions
              ?.onToggleMarked?.call(widget.thread.id, m.id),
      wash: threadMarkWash(widget.dark),
      ink: threadMarkInk(widget.dark),
    );
  }

  Widget _iconButton({
    required IconData icon,
    required String tooltip,
    required bool on,
    required VoidCallback? onTap,
    Color? wash,
    Color? ink,
  }) {
    final p = editorPalette(widget.dark);
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 500),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        hoverColor: p.hover,
        child: Container(
          width: 19,
          height: 19,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? (wash ?? p.chrome) : p.chrome,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: threadButtonBorder(widget.dark, p)),
          ),
          child: Icon(icon,
              size: 12,
              color: on
                  ? (ink ?? p.accent)
                  : (widget.dark ? p.muted : threadInk(widget.dark, p))),
        ),
      ),
    );
  }

  /* the status of one message: the bare word Statut while no
     choice landed, the pill of the state after, one frame only and
     the tint of the state through the interior; the menu walks the
     five states of the standard in two columns, the left one
     none / cancelled / completed, the right one rejected /
     accepted, the state in force filled with its strong colour */
  Widget _statusMenu(PdfCommentMessage m) {
    final tr = widget.translator;
    final p = editorPalette(widget.dark);
    final enabled =
        !m.locked && widget.actions?.onSetStatus != null;
    final chip = _statusChip(m);
    if (!enabled) return chip;
    return PopupMenuButton<PdfReviewState>(
      tooltip: tr('pdf-thread-status'),
      color: p.chrome,
      elevation: 14,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: threadButtonBorder(widget.dark, p))),
      onSelected: (s) =>
          widget.actions?.onSetStatus?.call(widget.thread.id, m.id, s),
      itemBuilder: (context) => [
        PopupMenuItem<PdfReviewState>(
          enabled: false,
          padding: const EdgeInsets.all(6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _statusColumn(context, m, const [
                PdfReviewState.none,
                PdfReviewState.cancelled,
                PdfReviewState.completed,
              ]),
              const SizedBox(width: 6),
              _statusColumn(context, m, const [
                PdfReviewState.rejected,
                PdfReviewState.accepted,
              ]),
            ],
          ),
        ),
      ],
      child: chip,
    );
  }

  Widget _statusColumn(BuildContext context, PdfCommentMessage m,
      List<PdfReviewState> states) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final s in states)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _statusPick(context, m, s),
          ),
      ],
    );
  }

  Widget _statusPick(
      BuildContext context, PdfCommentMessage m, PdfReviewState s) {
    final tr = widget.translator;
    final p = editorPalette(widget.dark);
    final on = m.status == s;
    final ink = on ? Colors.white : threadStateStrong(s);
    return InkWell(
      onTap: () => Navigator.of(context).pop(s),
      borderRadius: BorderRadius.circular(99),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: on ? threadStateStrong(s) : p.chrome,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: threadButtonBorder(widget.dark, p)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            width: 16,
            child: Icon(threadStateIcon(s), size: 10, color: ink),
          ),
          const SizedBox(width: 3),
          Text(tr(pdfReviewStateKey(s)),
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  height: 13 / 10,
                  color: ink)),
        ]),
      ),
    );
  }

  Widget _statusChip(PdfCommentMessage m) {
    final tr = widget.translator;
    final p = editorPalette(widget.dark);
    if (m.status == null) {
      /* lot 437: the bare word Statut walks the shared badge module */
      return InkBadge(
        label: tr('pdf-thread-status'),
        tone: threadButtonBorder(widget.dark, p),
        fill: p.chrome,
        ink: threadInk(widget.dark, p),
        height: 19,
        fontSize: 10,
        padH: 7,
        radius: 5,
      );
    }
    final s = m.status!;
    return InkBadge(
      label: tr(pdfReviewStateKey(s)),
      tone: threadStateInk(s),
      fill: threadStateWash(s),
      ink: threadStateInk(s),
      icon: threadStateIcon(s),
      iconSize: 10,
      height: 19,
      fontSize: 10,
      padH: 8,
      radius: 4,
    );
  }

  /* the settings wheel: the four display toggles of the mockup ( the
     red checkmark tells the state at work, the bare label the
     stop ), then the Supprimer of lot 422: it walks the message and
     every reply under it away, the store owns the rule. The wheel
     stands on every message, the way of the mockup ( the gear of a
     head carries the id of its message ). */
  Widget _settingsWheel(PdfCommentMessage m) {
    final tr = widget.translator;
    final p = editorPalette(widget.dark);
    final canDelete = widget.actions?.onDeleteMessage != null;
    final entries = <PopupMenuEntry<String>>[
      for (final e in const [
        ('avatar', 'pdf-thread-settings-avatar'),
        ('lock', 'pdf-thread-lock-column'),
        ('mark', 'pdf-thread-mark-column'),
        ('status', 'pdf-thread-status'),
      ])
        PopupMenuItem(
          value: e.$1,
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            SizedBox(
              width: 13,
              child: Icon(
                widget.flags.of(e.$1) ? Icons.check : null,
                size: 12,
                color: p.accent,
              ),
            ),
            const SizedBox(width: 6),
            Text(tr(e.$2),
                style: TextStyle(
                    fontSize: 10.5,
                    color: widget.flags.of(e.$1) ? p.text : p.muted)),
          ]),
        ),
      if (canDelete) ...[
        const PopupMenuDivider(height: 9),
        PopupMenuItem(
          value: 'delete',
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            Icon(Icons.delete_outline, size: 12, color: p.accent),
            const SizedBox(width: 6),
            Text(tr('delete'),
                style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: p.accent)),
          ]),
        ),
      ],
    ];
    return PopupMenuButton<String>(
      tooltip: tr('pdf-thread-settings'),
      color: p.chrome,
      elevation: 14,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      position: PopupMenuPosition.under,
      shadowColor: const Color(0x57000000),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: threadButtonBorder(widget.dark, p))),
      itemBuilder: (_) => entries,
      onSelected: (key) {
        if (key == 'delete') {
          widget.actions?.onDeleteMessage?.call(widget.thread.id, m.id);
          return;
        }
        widget.onDisplayFlag?.call(key, !widget.flags.of(key));
      },
      child: _wheelSeat(p),
    );
  }

  Widget _wheelSeat(Palette p) {
    return Container(
      width: 19,
      height: 19,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.chrome,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: threadButtonBorder(widget.dark, p)),
      ),
      child: Icon(Icons.settings_outlined,
          size: 12,
          color: widget.dark ? p.muted : threadInk(widget.dark, p)),
    );
  }

  /* the composer of the mockup: the field of the words, then its
     buttons against the right edge, Save wearing the red of the
     primary buttons */
  Widget _composer({
    required TextEditingController controller,
    required String hint,
    required VoidCallback onSend,
    required VoidCallback onCancel,
    bool autofocus = false,
    FocusNode? focus,
  }) {
    final p = editorPalette(widget.dark);
    final tr = widget.translator;
    final inset = widget.flags.avatar ? 27.0 : 0.0;
    return Padding(
      padding: EdgeInsets.only(left: inset, top: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          /* lot 437: the composer reads a FIXED height of five lines of
             text ( 5 x 15 px of line + the 10 px of padding ), it never
             grows under the fingers, the mockup of Acrobat does the
             same */
          SizedBox(
            height: kComposerLines * kComposerLineH + 10,
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
              decoration: BoxDecoration(
                color: threadInputWash(widget.dark),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: threadInputEdge(widget.dark)),
              ),
              child: TextField(
                controller: controller,
                focusNode: focus,
                autofocus: autofocus,
                style: TextStyle(
                    fontSize: 11.5,
                    height: kComposerLineH / 11.5,
                    color: threadInk(widget.dark, p)),
                maxLines: null,
                minLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                decoration: InputDecoration(
                  isDense: true,
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: hint,
                  hintStyle: TextStyle(fontSize: 11, color: p.muted),
                ),
                onSubmitted: (_) => onSend(),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            _smallButton(
                label: tr('pdf-thread-save'), primary: true, onTap: onSend),
            const SizedBox(width: 6),
            _smallButton(
                label: tr('pdf-thread-cancel'), onTap: onCancel),
          ]),
        ],
      ),
    );
  }
}

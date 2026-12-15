/* Lot 419: the thread and the message of the comments panel, the
   mockup as Flutter widgets: the header of the thread wears the
   pictogram of its kind in the colour of its object, its label in
   12 px weight 600 and its count in 10 px weight 600; the message
   wears its avatar, its name in 12 px weight 600, its date in
   10 px on the baseline of the name, the lock and the marking
   and the status pill and the settings wheel; the words read in
   12 px on a 17 px line, the quote of a highlight reads in 11 px
   italic, and the buttons answer, save and cancel read in 10 px
   weight 600 with the kGray500 border of the light theme. The
   thread owns its composers: the root one while its words stay
   empty, the reply one under the message that answered, the edit
   one on the words of their own author. The walks of the mockup
   ( the lock, the marking, the review states, the fold, the
   locate ) call the actions bundle, the store behind owns every
   rule, the view stays dumb.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/comment_threads.dart';
import 'package:lestang_outils/shared/palette_editor.dart';


/// The gray border of the light theme ( the kGray500 of the
/// charte ), the border of the palette answers the dark one.
const Color kThreadGray500 = Color(0xFF6B7280);

/// The wash of the marking when it is on: the light green of the
/// charte, the dark green of the dark theme.
Color _markBg(bool dark) =>
    dark ? const Color(0xFF16351F) : const Color(0xFFE2F9E7);

/// The green of the checkmark of the marking.
Color _markInk(bool dark) =>
    dark ? const Color(0xFF86EFAC) : const Color(0xFF166534);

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
  });

  final bool dark;
  final Translator translator;
  final PdfCommentThread thread;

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
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _header(),
      if (!t.collapsed) ...[
        const SizedBox(height: 6),
        if (t.root.text.isEmpty)
          _freshRoot()
        else ...[
          _message(t.root, 0),
          if (t.root.replies.isNotEmpty) _replies(t.root.replies, 1),
        ],
      ],
    ]);
  }

  /* the header: the chevron of the fold, the pictogram of the
     kind in the colour of the object, the label and the count; a
     tap on the label walks the stage to the anchored object */
  Widget _header() {
    final t = widget.thread;
    final tr = widget.translator;
    final p = editorPalette(widget.dark);
    final meta = tr(t.messageCount == 1
            ? 'pdf-thread-meta-one'
            : 'pdf-thread-meta-many')
        .replaceAll('{page}', '${t.page}')
        .replaceAll('{n}', '${t.messageCount}');
    return Row(children: [
      InkWell(
        onTap: widget.actions?.onToggleCollapse == null
            ? null
            : () => widget.actions?.onToggleCollapse?.call(t.id),
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Icon(
            t.collapsed
                ? Icons.keyboard_arrow_right_outlined
                : Icons.expand_more,
            size: 18,
            color: p.text2,
          ),
        ),
      ),
      const SizedBox(width: 2),
      Expanded(
        child: InkWell(
          onTap: widget.actions?.onLocate == null
              ? null
              : () => widget.actions?.onLocate?.call(t),
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(children: [
              Icon(threadKindIcon(t.kind),
                  size: 15,
                  color: Color(0xFF000000 | t.color).withValues(alpha: 0.9)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  tr(pdfThreadKindKey(t.kind)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.text),
                ),
              ),
              const SizedBox(width: 8),
              Text(meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: p.text2)),
            ]),
          ),
        ),
      ),
    ]);
  }

  /* the composer of a fresh thread: the root stays empty, the
     words of the composer are its words; an empty save cancels
     the thread, no ghost stays behind */
  Widget _freshRoot() {
    final t = widget.thread;
    final tr = widget.translator;
    final p = editorPalette(widget.dark);
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _authorLine(t.root),
            const SizedBox(height: 4),
            _composer(
              controller: _rootCtl,
              hint: tr('pdf-thread-compose-hint'),
              autofocus: true,
              onSend: _sendRoot,
              onCancel: () =>
                  widget.actions?.onCancelRoot?.call(t.id),
            ),
          ]),
    );
  }

  Widget _authorLine(PdfCommentMessage m) {
    final p = editorPalette(widget.dark);
    final date = pdfThreadDateLabel(m.created);
    final edited = m.modified == null
        ? null
        : widget.translator('pdf-thread-edited')
            .replaceAll('{date}', pdfThreadDateLabel(m.modified!));
    return Row(crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic, children: [
          if (widget.flags.avatar) ...[
            _avatar(m.author),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(m.author.isEmpty ? '?' : m.author,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.text)),
          ),
          const SizedBox(width: 6),
          Text(date,
              style: TextStyle(fontSize: 10, color: p.text)),
          if (edited != null) ...[
            const SizedBox(width: 4),
            Flexible(
              child: Text(edited,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10, color: p.text2)),
            ),
          ],
        ]);
  }

  Widget _avatar(String author) {
    final c = Color(threadAvatarColor(author));
    final initials = threadInitials(author);
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      child: Text(initials,
          style: const TextStyle(
              fontSize: 9, fontWeight: FontWeight.w600, color: Colors.white)),
    );
  }

  /* one message: the author line on the baseline, the quote of a
     highlight, the words on a 17 px line, the buttons of the
     mockup, then its replies under it */
  Widget _message(PdfCommentMessage m, int depth) {
    final t = widget.thread;
    final p = editorPalette(widget.dark);
    final own = m.author == widget.selfAuthor && !m.locked;
    final editing = _editing == m.id;
    return Padding(
      padding: EdgeInsets.only(left: depth == 0 ? 4 : 18, top: depth == 0 ? 0 : 14),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _authorLine(m),
            if (t.quote != null &&
                t.quote!.isNotEmpty &&
                depth == 0) ...[
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
                decoration: BoxDecoration(
                    color: p.hover, borderRadius: BorderRadius.circular(4)),
                child: Text(t.quote!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: p.text)),
              ),
            ],
            const SizedBox(height: 4),
            if (editing)
              _composer(
                controller: _editCtl,
                hint: '',
                focus: _editFocus,
                onSend: () => _sendEdit(m.id),
                onCancel: () => setState(() => _editing = null),
              )
            else
              InkWell(
                onTap: own
                    ? () {
                        _editCtl.text = m.text;
                        setState(() => _editing = m.id);
                      }
                    : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1),
                  child: Text(m.text,
                      style: TextStyle(
                          fontSize: 12,
                          height: 17 / 12,
                          color: p.text)),
                ),
              ),
            const SizedBox(height: 5),
            _buttonsRow(m),
            if (_replyTo == m.id) ...[
              const SizedBox(height: 5),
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
          ]),
    );
  }

  Widget _replies(List<PdfCommentMessage> replies, int depth) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [for (final r in replies) _message(r, depth)]);

  /* the row of the small buttons: reply, lock, marking, status
     pill and, on the root, the settings wheel; the flags of the
     settings hide the lock, the marking and the pill */
  Widget _buttonsRow(PdfCommentMessage m) {
    final t = widget.thread;
    final tr = widget.translator;
    final p = editorPalette(widget.dark);
    final a = widget.actions;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _pillButton(tr('pdf-thread-reply'), () {
          _replyCtl.clear();
          setState(() => _replyTo = m.id);
          _replyFocus.requestFocus();
        }),
        if (widget.flags.lock)
          _iconButton(
            icon: m.locked ? Icons.lock_outlined : Icons.lock_open_outlined,
            tooltip: tr(m.locked ? 'pdf-thread-unlock' : 'pdf-thread-lock'),
            on: m.locked,
            onTap: () => a?.onToggleLock?.call(t.id, m.id),
            wash: p.accentSoft,
          ),
        if (widget.flags.mark)
          _iconButton(
            icon: Icons.check,
            tooltip: tr(m.marked
                ? 'pdf-thread-unmark'
                : 'pdf-thread-mark'),
            on: m.locked ? false : m.marked,
            onTap: m.locked ? null : () => a?.onToggleMarked?.call(t.id, m.id),
            wash: _markBg(widget.dark),
            ink: _markInk(widget.dark),
            big: true,
          ),
        if (widget.flags.status) _statusPill(m),
        if (m.id == t.root.id) _settingsWheel(),
      ],
    );
  }

  /* the status pill: "Statut" while no choice landed, the label
     of the state and its dot after; the menu walks the five
     states of the standard ( the "A examiner" of the None ) */
  Widget _statusPill(PdfCommentMessage m) {
    final tr = widget.translator;
    final p = editorPalette(widget.dark);
    final items = <PopupMenuEntry<PdfReviewState>>[
      for (final s in PdfReviewState.values)
        PopupMenuItem(
          value: s,
          height: 34,
          child: Row(children: [
            Container(
              width: 7,
              height: 7,
              decoration:
                  BoxDecoration(color: threadStateDot(s), shape: BoxShape.circle),
            ),
            const SizedBox(width: 7),
            Text(tr(pdfReviewStateKey(s)),
                style: TextStyle(fontSize: 11, color: p.text)),
            if (m.status == s) ...[
              const SizedBox(width: 6),
              Icon(Icons.check, size: 12, color: p.accent),
            ],
          ]),
        ),
    ];
    final label = m.status == null
        ? tr('pdf-thread-status')
        : tr(pdfReviewStateKey(m.status!));
    return PopupMenuButton<PdfReviewState>(
      enabled: !m.locked &&
          widget.actions?.onSetStatus != null,
      tooltip: tr('pdf-thread-status'),
      onSelected: (s) =>
          widget.actions?.onSetStatus?.call(widget.thread.id, m.id, s),
      initialValue: m.status,
      color: p.chrome,
      elevation: 14,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
              color: widget.dark ? p.border : kThreadGray500)),
      itemBuilder: (_) => items,
      child: Container(
        height: 22,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
              color: widget.dark ? p.border : kThreadGray500),
        ),
        child: Row(children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
                color: m.status == null
                    ? p.text2
                    : threadStateDot(m.status!),
                shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: p.text)),
        ]),
      ),
    );
  }

  /* the settings wheel: the four display toggles of the mockup,
     the menu reads its strong shadow and its kGray500 border */
  Widget _settingsWheel() {
    final tr = widget.translator;
    final p = editorPalette(widget.dark);
    final entries = <PopupMenuEntry<String>>[
      for (final e in const [
        ('avatar', 'pdf-thread-settings-avatar'),
        ('lock', 'pdf-thread-lock-column'),
        ('mark', 'pdf-thread-mark-column'),
        ('status', 'pdf-thread-status'),
      ])
        PopupMenuItem(
          value: e.$1,
          height: 34,
          child: Row(children: [
            Icon(
              widget.flags.of(e.$1) ? Icons.check_box_outlined
                  : Icons.check_box_outline_blank_outlined,
              size: 14,
              color: p.accent,
            ),
            const SizedBox(width: 7),
            Text(tr(e.$2),
                style: TextStyle(fontSize: 11, color: p.text)),
          ]),
        ),
    ];
    return PopupMenuButton<String>(
      tooltip: tr('pdf-thread-settings'),
      color: p.chrome,
      elevation: 14,
      shadowColor: const Color(0x57000000),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
              color: widget.dark ? p.border : kThreadGray500)),
      itemBuilder: (_) => entries,
      onSelected: (key) =>
          widget.onDisplayFlag?.call(key, !widget.flags.of(key)),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Icon(Icons.settings_outlined, size: 13, color: p.text2),
      ),
    );
  }

  /* the small pill button of the mockup: 10 px weight 600, the
     kGray500 border of the light theme, the height of the status
     pill */
  Widget _pillButton(String label, VoidCallback onTap) {
    final p = editorPalette(widget.dark);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        height: 22,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
              color: widget.dark ? p.border : kThreadGray500),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: p.text)),
      ),
    );
  }

  /* the pictogram seat of the lock and the marking: a square
     22 px, the wash of the charte answers the active state, the
     icon keeps the accent of the palette ( the marking reads the
     green of the charte and the doubled stroke of the mockup ) */
  Widget _iconButton({
    required IconData icon,
    required String tooltip,
    required bool on,
    required VoidCallback? onTap,
    required Color wash,
    Color? ink,
    bool big = false,
  }) {
    final p = editorPalette(widget.dark);
    return Tooltip(
      message: tooltip,
      wait: const Duration(milliseconds: 500),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? wash : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
                color: on
                    ? (widget.dark ? p.border : kThreadGray500)
                    : Colors.transparent),
          ),
          child: Icon(icon,
              size: big ? 17 : 13,
              color: on
                  ? (ink ?? p.accent)
                  : p.text2.withValues(alpha: 0.55)),
        ),
      ),
    );
  }

  /* the composer: the field of the words, the save and the
     cancel of the mockup under it */
  Widget _composer({
    required TextEditingController controller,
    required String hint,
    required VoidCallback onSend,
    required VoidCallback onCancel,
    bool autofocus = false,
    FocusNode? focus,
  }) {
    final p = editorPalette(widget.dark);
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: p.chrome,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
            color: widget.dark ? p.border : kThreadGray500),
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              focusNode: focus,
              autofocus: autofocus,
              style: TextStyle(fontSize: 12, color: p.text),
              maxLines: 4,
              minLines: 1,
              decoration: InputDecoration(
                isDense: true,
                hintText: hint,
                hintStyle: TextStyle(fontSize: 11, color: p.text2),
                border: InputBorder.none,
              ),
              onSubmitted: (_) => onSend(),
            ),
            const SizedBox(height: 5),
            Row(children: [
              _pillButton(widget.translator('pdf-thread-save'), onSend),
              const SizedBox(width: 6),
              _pillButton(widget.translator('pdf-thread-cancel'), onCancel),
            ]),
          ]),
    );
  }
}

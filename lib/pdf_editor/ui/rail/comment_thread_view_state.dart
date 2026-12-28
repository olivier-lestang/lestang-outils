part of 'comment_thread_view.dart';

/* Module: the private state, composers and message actions of the thread.
   This part shares the widget library so the state remains encapsulated. */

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

part of 'screen.dart';

/// Document opening, commands and save actions of the editor state.
abstract class _PdfEditorScreenActions extends _PdfEditorScreenState {

  /* lot 339: the pool builds on the first OCR walk and never
     throws, the spawns walk inside it ( a refusal answers the
     recognize of the caller, the walk answers its dialog ).
     Lot 350: the spawn pins the pack the languages dialog
     picked, a change of the pick kills the pool, the next
     recognize spawns the models of the new pack. */
  /* lot 350: the pick of the languages dialog: the pool dies (
     its workers walk the models of the old pack ), the next
     recognize builds the workers of the new pick */
  // ------------------------------------------------------- actions

  @override
  Future<void> open() async {
    /* lot 383: the pool builds WHILE the file dialog browses: the
       first open of a session spent its nine seconds of sandbox
       spawns ( the ACL, the hardening, three workers ) between the
       click and the answer, the protected document asked its
       password only after the dead zone; the pre-warm rides the
       browsing of the picker, the request leaves the moment the
       file answers */
    unawaited(_ensureClient());
    final f = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'PDF', extensions: ['pdf'])
    ]);
    if (f != null) await openPath(f.path);
  }

  @override
  Future<void> openPath(String path) async {
    /* lot 346: a file that left the disk never reaches the worker (
       the lot 291 loop read its refusal as a protected document and
       asked for a password three times ), the dialog says the file
       is gone and offers to walk it out of the recents */
    if (!kIsWeb && !File(path).existsSync()) {
      pdfViewLog('recent file gone: $path');
      final t = widget.translator;
      /* lot 366: the box of the template replaces the raw SDK one (
         lot 346 ): the title says it all, no message, the close
         verb answers the cancel and the delete the confirm */
      final gone = await showSharedConfirm(
        context,
        t,
        title: t('pdf-recent-missing'),
        confirm: t('delete'),
        cancel: t('pdf-default-close'),
      );
      if (gone == true) forgetRecent(path);
      return;
    }
    setState(() => _busy = true);
    try {
      final client = await _ensureClient();
      /* lot 353: the refusal of an open answers its reason, the
         password dialog walks a protected document alone: a
         file that resists its copy or its parse never wears
         the mask of a password */
      var refusal = '';
      void note(String reason) => refusal = reason;
      var wdoc = client == null
          ? null
          : await client.open(path, onRefused: note);
      /* lot 291: a protected document asks its password, three
         tries at most */
      var tries = 0;
      while (wdoc == null &&
          client != null &&
          mounted &&
          refusal == 'password' &&
          tries < 3) {
        final pwd = await _askPassword(again: tries > 0);
        if (pwd == null || pwd.isEmpty) break;
        tries++;
        wdoc = await client.open(path,
            password: pwd, onRefused: note);
      }
      if (wdoc == null) {
        pdfViewLog('open refused by the worker ( $refusal )'
            ': $path');
        final t = widget.translator;
        if (refusal != 'password') {
          /* lot 384: the box of the template replaces the raw SDK
             one ( the barrier wash and the red button of the
             mockup ), the title says it all, no message.
             lot 414: the certificate lock is the one that owns a
             cause, it rides under the statement */
          final cause = openRefusalMessageKey(refusal);
          await showSharedMessage(context, t,
              title: t(openRefusalTitleKey(refusal)),
              message: cause == null ? null : t(cause));
        } else if (tries >= 3) {
          /* lot 384: three refused words answer their word, the
             silence of the lot 291 loop never leaves the user
             alone again */
          await showSharedMessage(context, t,
              title: t('pdf-pass-title'),
              message: t('pdf-pass-final'));
        }
        return;
      }
      /* lot 412: the protection of a document is the /Encrypt it
         carried, not the password typed this once: a file whose user
         password is empty, and a sandbox copy the worker already
         decrypted, open without a dialog and still wear their lock ( the
         lot 291 flag set inside the dialog loop called both "Non
         protégé" ). */
      final isProtected = wdoc.crypt != null;
      final i = _docs.indexWhere((d) => d.path == path);
      if (i >= 0) {
        setState(() {
          _active = i;
          _signals.editingText.value = false;
          _busy = false;
        });
        _syncFromDoc();
        return;
      }
      /* lot 354: the read only badge of the status bar answers
         the file that refuses its write. Lot 359: the OPEN takes
         the deny-write handle itself, the readers of the other
         programs never wait, the writers answer a sharing
         violation while the tab lives. Lot 366: the seat asks
         again politely before the badge lands, a holder that
         lives a blink ( the antivirus, the preview of the shell
         dialog ) never wears it at once */
      final lock = kIsWeb
          ? null
          : await FileWriteLock.acquirePatiently(path);
      final readOnly = lock == null;
      final bytes = await File(path).length();
      final doc = _EditorDoc(path, pdfFileBaseName(path), wdoc.pageCount,
          _sizeLabel(bytes), wdoc.sizes,
          isProtected: isProtected,
          readOnly: readOnly,
          lock: lock,
          crypt: wdoc.crypt,
          author: _author);
      /* lot 371: the signature facts of the open document, read on
         the original bytes; a certified file answers its crypt
         report */
      final facts = await _sigFactsOf(client, path);
      doc.sigStatus = facts.sigStatus;
      doc.docMdp = facts.docMdp;
      doc.certified = facts.docMdp != 0;
      doc.perm = editorPermissionsOf(crypt: doc.crypt, docMdp: facts.docMdp);
      /* lot 471: a certificate ENCRYPTION is not a certification. The
         lock badge already names the scheme ( pdf-crypt-pubsec ), and
         the certified badge is the statement of a /Perms /DocMDP
         signature ( lot 472 ): an encrypted file that carries none is
         not certified. The two words answered the one flag, so every
         file locked by a certificate claimed a certification it never
         had ( ISO 32000-2, 12.8.2.2: the certification is a signature,
         the encryption is a lock ). */
      /* lot 332: the state of the open lands as the base of the
         unified history, every op the marks store lands pushes
         its step after itself */
      doc.marks.onOp =
          () => doc.history.push(_stepOf(doc), label: doc.marks.lastOp);
      doc.history.base(_stepOf(doc));
      setState(() {
        _docs.add(doc);
        _active = _docs.length - 1;
        _signals.editingText.value = false;
        _pageCache.removeWhere((k) => k.startsWith('$path|'));
        _busy = false;
      });
      _syncFromDoc();
      _remember(path);
      /* lot 321: a draft of a past session answers the reopened
         document first, one import answers either way: a yes
         reads the draft ( it holds every mark, the ones the file
         carries too ), a no walks back to the plain file */
      unawaited(_openAnnots(doc));
      pdfViewLog('opened $path ( ${wdoc.pageCount} pages )');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /* lot 355: the reload of a freed document. The other program
     may have SAVED before it left: the bytes on the disk tell a
     new story, the copy of the sandbox walks out with the close,
     the open answers a fresh copy, the tab keeps its seat. The
     marks of the old story walk out with the reload, the confirm
     asks first when the work is not saved. */
  Future<void> _reloadFreedDoc(_EditorDoc d) async {
    final t = widget.translator;
    if (docHasUnsavedChanges(
        modified: d.modified,
        marksCount: d.marks.count,
        savedMarks: d.savedMarks)) {
      final go = await showSharedConfirm(
        context,
        t,
        title: t('pdf-reload-ask'),
        confirm: t('yes'),
        cancel: t('cancel'),
      );
      if (go != true) return;
    }
    setState(() => _busy = true);
    try {
      final client = await _ensureClient();
      /* lot 355: the close walks FIRST, the copy of the sandbox
         leaves with the handle and the open answers the fresh
         bytes of the disk */
      unawaited(_client?.closeDoc(d.path));
      var refusal = '';
      void note(String reason) => refusal = reason;
      var wdoc = client == null
          ? null
          : await client.open(d.path, onRefused: note);
      var tries = 0;
      while (wdoc == null &&
          client != null &&
          mounted &&
          refusal == 'password' &&
          tries < 3) {
        final pwd = await _askPassword(again: tries > 0);
        if (pwd == null || pwd.isEmpty) break;
        tries++;
        wdoc = await client.open(d.path,
            password: pwd, onRefused: note);
      }
      if (wdoc == null) {
        pdfViewLog('reload refused by the worker '
            '( $refusal ): ${d.path}');
        if (refusal != 'password') {
          /* lot 384: the box of the template replaces the raw SDK
             one, the title says it all, no message.
             lot 414: the certificate lock is the one that owns a
             cause, it rides under the statement */
          final cause = openRefusalMessageKey(refusal);
          await showSharedMessage(context, t,
              title: t(openRefusalTitleKey(refusal)),
              message: cause == null ? null : t(cause));
        } else if (tries >= 3) {
          /* lot 384: three refused words answer their word, the
             silence of the lot 291 loop never leaves the user
             alone again */
          await showSharedMessage(context, t,
              title: t('pdf-pass-title'),
              message: t('pdf-pass-final'));
        }
        /* the badge walks back to its read only seat, the probe
           starts again, lot 359: the held handle leaves first
           ( the probe re-asks it on its next pass ) */
        d.lock?.release();
        d.lock = null;
        if (mounted) {
          setState(() => d.freed = false);
          _syncFromDoc();
        }
        return;
      }
      /* lot 412: the protection of a document is the /Encrypt it
         carried, not the password typed this once ( see the open ). */
      final isProtected = wdoc.crypt != null;
      final bytes = await File(d.path).length();
      /* lot 359: the lock the probe acquired walks to the fresh
         document ( the held handle answers writable, a second
         ask would answer against the tab itself ) */
      final lock = d.lock;
      final readOnly = lock == null;
      /* lot 355: the fresh document keeps the seat and the page
         of the tab, the marks of the old story walk out with
         the copy */
      final fresh = _EditorDoc(d.path, d.name, wdoc.pageCount,
          _sizeLabel(bytes), wdoc.sizes,
          isProtected: isProtected,
          readOnly: readOnly,
          lock: lock,
          crypt: wdoc.crypt,
          author: _author);
      /* lot 371: the reloaded document reads its signature facts
         again on the original bytes */
      final facts = await _sigFactsOf(client, d.path);
      fresh.sigStatus = facts.sigStatus;
      fresh.docMdp = facts.docMdp;
      fresh.certified = facts.docMdp != 0;
      fresh.perm =
          editorPermissionsOf(crypt: fresh.crypt, docMdp: facts.docMdp);
      /* lot 471: the reload answered the same confusion as the open, see
         the certified field of _EditorDoc */
      fresh.currentPage =
          d.currentPage.clamp(1, wdoc.pageCount);
      fresh.marks.onOp = () =>
          fresh.history.push(_stepOf(fresh), label: fresh.marks.lastOp);
      fresh.history.base(_stepOf(fresh));
      if (mounted) {
        setState(() {
          final i = _docs.indexOf(d);
          if (i >= 0) {
            _docs[i] = fresh;
            /* lot 359: the held handle walks with the swap */
            d.lock = null;
          }
          _pageCache.removeWhere(
              (k) => k.startsWith('${d.path}|'));
          _busy = false;
        });
        if (!_docs.contains(d)) {
          /* lot 359: the tab left meanwhile, the handle of the
             gone story walks off with it */
          d.lock?.release();
          d.lock = null;
        }
      }
      /* lot 321: the draft of the old story walks out, the next
         edit starts a new one */
      unawaited(deleteDraft(draftPathOf(d.path)));
      _draftKey = null;
      d.history.dispose();
      _deleteRealignSnapshots(d);
      unawaited(_openAnnots(fresh));
      _syncFromDoc();
      pdfViewLog('reloaded ${d.path} '
          '( ${wdoc.pageCount} pages )');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /* lot 298: the annotations the file already carries ( the
     objects a third party wrote, PDF-XChange and friends ) walk
     into the marks store of the document, so they answer the
     selection, the move, the resize and the info dialog: the
     read runs in a background isolate, the seats ride along so
     the save drops them before it writes the marks back. A
     failed import ( encrypted file, exotic structure ) stays
     silent, the document opens plain. Lot 321: [from] answers
     the recovery of a draft, the walk reads that file instead
     while the marks land as unsaved ones ( the pastille and the
     save of the tab react as usual ). */
  /* lot 321: the automatic draft. The timer asks every five
     minutes ( lot 322 ): a tab without unsaved marks answers
     nothing, the
     key of the last write ( the path and the five depths ) skips
     the walk of an idle session, a weak machine never pays twice
     for the same state. The annotated bytes reach a temp file of
     the draft module, the original of the user never hears about
     it, the io never throws. The draft keys on the path the tab
     holds: after a page operation the path becomes a temp, the
     draft of the old path walks out with the purge of a day. */
  /* lot 321: the boot of the annotations. A draft of a past
     session answers the reopened document first: a yes imports
     the marks of the draft as unsaved ones ( the pastille
     reacts, the save writes them natively ), a no deletes the
     draft, the plain file answers in both cases where the
     draft says nothing. The offer never blocks the boot, the
     question never asks twice for the same file. */
  /// The password dialog of a protected document ( lot 291 ): the
  /// password stays in memory, it never lands on disk. Lot 383: the
  /// box of the template replaces the raw SDK one and its STATE owns
  /// the controller, the dispose walks the unmount of the box after
  /// its exit animation; the lot 291 box disposed the controller the
  /// moment the pop future answered, the word still lived inside the
  /// animating route and the tree crashed at the protected open.
  Future<String?> _askPassword({bool again = false}) {
    final t = widget.translator;
    return showPdfEditorPassword(
      context,
      t,
      title: t('pdf-pass-title'),
      /* lot 386: the protected line of the croquis answers under
         the title */
      message: t('pdf-pass-protected'),
      error: again ? t('pdf-pass-error') : null,
      note: t('pdf-pass-note'),
    );
  }

  @override
  Future<void> closeDocument() async {
    if (_doc == null) return;
    await _closeDocAt(_active);
  }

  /// Lot 319: one close path for every tab, front or background:
  /// the worker doc, the history and the temp file always walk off
  /// together, and a modified tab asks before it goes.
  Future<void> _closeDocAt(int i) async {
    if (i < 0 || i >= _docs.length) return;
    final d = _docs[i];
    if (docHasUnsavedChanges(
          modified: d.modified,
          marksCount: d.marks.count,
          savedMarks: d.savedMarks,
        ) &&
        !await showCloseConfirm(context, widget.translator, d.name)) {
      return;
    }
    /* lot 359: the deny-write handle leaves with the tab,
       before the temp of the tab walks off the disk */
    d.lock?.release();
    d.lock = null;
    unawaited(_client?.closeDoc(d.path));
    /* lot 311: the temps of the closed tab walk off the disk, its
       history and the file it holds when it wears the prefix */
    d.history.dispose();
    _deleteRealignSnapshots(d);
    if (isEditTempFile(d.path)) unawaited(deleteEditTempFile(d.path));
    /* lot 321: the closed tab takes its draft along, a save or a
       confirm close ends the story */
    unawaited(deleteDraft(draftPathOf(d.path)));
    if (!mounted) return;
    setState(() {
      final wasActive = _active == i;
      _docs.removeAt(i);
      _pageCache.removeWhere((k) => k.startsWith('${d.path}|'));
      if (_active > i) _active--;
      if (_docs.isEmpty) {
        _active = -1;
      } else if (wasActive) {
        _active = _active.clamp(0, _docs.length - 1);
      }
      if (wasActive) _signals.editingText.value = false;
    });
    _syncFromDoc();
    pdfViewLog('closed ${d.path}');
  }

  @override
  void toggleRail() =>
      _signals.railOn.value = !_signals.railOn.value;

  @override
  void goToPage(int page) => _showVisiblePage(page);

  /* lot 426: the ONE door of the page on stage. The rail ( the
     thumbnail in force ) and the status bar ( the number of its
     field ) read the signal this function writes, so the two never
     answer two pages. The walk to a page of the rail, of the field,
     of the outline and of the search calls goToPage, the scroll of
     the viewer calls this function straight: whichever road the
     user takes, the seat of the document and the two readers move
     together. No setState here: the zones of the shell subscribe to
     the signal, a scroll of the stage never rebuilds the window. */
  void _showVisiblePage(int page) {
    final d = _doc;
    if (d == null || d.pageCount <= 0) return;
    final p = page.clamp(1, d.pageCount);
    if (_signals.page.value == p) return;
    d.currentPage = p;
    _signals.page.value = p;
  }

  @override
  void stepPage(int delta) {
    final d = _doc;
    if (d != null) goToPage(d.currentPage + delta);
  }

  /* lot 360: the bounds of the zoom live in the viewer, the
     badge of the pinch announces the same ceiling the settle
     applies */
  @override
  void setZoomPercent(double percent) => _signals.zoom.value =
      percent.clamp(kZoomMinPercent, kZoomMaxPercent);

  @override
  void zoomDelta(double deltaPercent) =>
      setZoomPercent(_signals.zoom.value + deltaPercent);

  @override
  void setLayoutMode(int mode) => _signals.layout.value = mode % 3;

  @override
  void cycleViewMode() =>
      setLayoutMode(_signals.layout.value + 1);

  @override
  void fitWidth() {
    final avail = _viewW - (railOnWidth());
    setZoomPercent(avail / 595.0 / 1.2 * 100);
  }

  @override
  void fitHeight() {
    final avail = _viewH - 40 - 30 - 100 - 28;
    setZoomPercent(avail / 842.0 / 1.2 * 100);
  }

  double railOnWidth() => _signals.railOn.value ? 200 + 26 : 26;

  @override
  void toggleTheme() {
    _themeMode = _themeMode == 'light'
        ? 'dark'
        : _themeMode == 'dark'
            ? 'system'
            : 'light';
    widget.onThemeModeChanged?.call(_themeMode);
  }

  @override
  void setInterfaceLang(String lang) => widget.onLanguageChanged?.call(lang);

  @override
  void minimizeWindow() {
    if (kDesktopWindow) unawaited(windowManager.minimize());
  }

  @override
  void maximizeOrRestoreWindow() {
    if (!kDesktopWindow) return;
    unawaited(windowManager.isMaximized().then((max) {
      return max ? windowManager.unmaximize() : windowManager.maximize();
    }));
  }

  @override
  void closeWindow() {
    if (kDesktopWindow) unawaited(windowManager.close());
  }

  void _setTool(String tool) {
    _signals.tool.value = tool;
    _signals.editingText.value = false;
  }

  @override
  void runCommand(String command, [int? uid, String? name]) {
    pdfViewLog('runCommand $command');
    pdfViewLog('runCommand $command');
    if (!isEditorCommand(command)) {
      pdfViewLog('runCommand unknown id: $command');
    }
    /* lot 472: the /P of the /Encrypt and the certification of the
       document refuse HERE, before any state changes: the button
       stays visible but answers its reason, the way the readers of
       reference refuse the command instead of losing the work at
       the save */
    final perms = _doc?.perm ?? const EditorPermissions.free();
    final blocked = permissionRefusalKeyOf(perms, command);
    if (blocked != null) {
      pdfViewLog('runCommand refused by the permissions ( '
          '${perms.docMdp} ): $command');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('${widget.translator('pdf-crypt-perms-title')}'
                ' : ${widget.translator(blocked)}')));
      }
      return;
    }
    switch (command) {
      case 'b_hand':
        /* lot 450: the hand button arms the hand tool, the drag
           of the mouse pans the stage */
        _setTool('hand');
        break;
      case 'b_select':
        _setTool('select');
        break;
      case 'b_textbox':
      case 'b_note':
        _setTool('text');
        break;
      case 'b_rect':
        _setTool('rect');
        break;
      case 'b_ellipse':
        _setTool('ellipse');
        break;
      case 'b_line':
        _setTool('line');
        break;
      case 'b_arrow':
        _setTool('arrow');
        break;
      case 'b_highlight':
        _setTool('highlight');
        break;
      case 'b_pencil':
        _setTool('freehand');
        break;
      case 'b_markRedact':
        _setTool('redact');
        break;
      case 'b_eraser':
        _setTool('eraser');
        break;
      case 'b_reloadFreed':
        {
          final d = _doc;
          if (d != null && d.readOnly && d.freed) {
            unawaited(_reloadFreedDoc(d));
          }
        }
        break;
      case 'b_bookmarkPanel':
        _signals.railPanel.value = RailPanel.bookmarks;
        _signals.railOn.value = true;
        unawaited(_loadOutline());
        break;
      case 'b_commentList':
        _signals.railPanel.value = RailPanel.comments;
        _signals.railOn.value = true;
        break;
      case 'b_layoutSingle':
        setLayoutMode(0);
        break;
      case 'b_layoutTwo':
        setLayoutMode(1);
        break;
      case 'b_layoutContinuous':
        setLayoutMode(2);
        break;
      case 'b_zoomIn':
        zoomDelta(10);
        break;
      case 'b_zoomOut':
        zoomDelta(-10);
        break;
      case 'b_fitWidth':
        fitWidth();
        break;
      case 'b_fitPage':
        fitHeight();
        break;
      /* lot 347: the Format commands of the selected mark ( the
         dispatch gates them on the kind of the selection ) */
      case 'b_objRotate':
      case 'b_objRotateL': {
        final dm = _doc;
        if (dm != null) {
          dm.marks.rotateSelected(command == 'b_objRotate' ? 90 : -90);
          _notifyMarks();
          pdfViewLog('v2 mark rotated ${command == 'b_objRotate' ? 90 : -90}');
        }
        break;
      }
      /* lot 353: the opacity button cycles the four steps of the
         ribbon on the selected mark ( 100, 75, 50, 25 % ) */
      case 'b_opacity': {
        final dm = _doc;
        if (dm != null) {
          dm.marks.stepOpacitySelected();
          _notifyMarks();
        }
        break;
      }
      /* lot 358: the paragraph and the colours of the format
         strip act for real: the line spacing cycles its
         steps, the align buttons write the justification,
         the colour buttons open the palette */
      case 'b_lineSpacing': {
        final dm = _doc;
        if (dm != null) {
          dm.marks.stepLineSpacingSelected();
          _notifyMarks();
        }
        break;
      }
      case 'b_alignL':
      case 'b_alignC':
      case 'b_alignR': {
        final dm = _doc;
        if (dm != null) {
          dm.marks.alignSelected(
              command == 'b_alignL' ? 0 : command == 'b_alignC' ? 1 : 2);
          _notifyMarks();
        }
        break;
      }
      case 'b_borderColor':
      case 'b_fillColor':
        unawaited(_pickMarkColor(command == 'b_fillColor'));
        break;
      case 'b_bold':
      case 'b_italic':
        _toggleRunFlag(command == 'b_bold');
        break;
      case 'b_setDefault':
        _freezeMarkDefaults();
        break;
      case 'b_themeLight':
        _themeMode = 'light';
        widget.onThemeModeChanged?.call('light');
        break;
      case 'b_themeDark':
        _themeMode = 'dark';
        widget.onThemeModeChanged?.call('dark');
        break;
      case 'b_themeSystem':
        _themeMode = 'system';
        widget.onThemeModeChanged?.call('system');
        break;
      /* lot 288: the page operations of the organize tab */
      case 'b_rotateL':
        _rotatePages(-90);
        break;
      case 'b_rotateR':
        _rotatePages(90);
        break;
      case 'b_deletePage':
        _deleteSelectedPages();
        break;
      case 'b_duplicatePage':
        _duplicateSelectedPages();
        break;
      case 'b_extractPage':
        unawaited(_extractSelectedPages());
        break;
      /* lot 299: the clipboard buttons of the home ribbon, the
         same walk as the shortcuts: the tiles of the rail win
         over the mark of the stage */
      case 'b_copy':
        _copySelection();
        break;
      case 'b_cut':
        _cutSelection();
        break;
      case 'b_paste':
        _pasteSelection();
        break;
      /* lot 334: the dispatch rides the single door, the commands
         the ribbon owned answer here with the rest of the table */
      case 'b_undo':
        undoMark();
        break;
      case 'b_redo':
        redoMark();
        break;
      case 'b_find':
        toggleSearch();
        break;
      case 'b_blankPage':
      case 'b_insertPage':
        unawaited(insertBlank());
        break;
      case 'b_insertFromFile':
        unawaited(insertPdf());
        break;
      case 'b_imagePage':
        unawaited(_insertImagePage());
        break;
      case 'b_imageFromFile':
        unawaited(_insertImageMark());
        break;
      case 'b_toJpg':
        unawaited(exportJpeg());
        break;
      case 'b_compress':
        unawaited(exportCompressed());
        break;
      case 'b_railV':
        toggleRail();
        break;
      /* lot 338b: the OCR of the convert tab rides the confined
         ocr worker, the bundled PP-OCRv6 models answer inside the
         sandbox of the child process */
      case 'b_ocr':
        unawaited(_runOcr());
        break;
      /* lot 510: realign redresses the pixels in the confined worker and
         installs one JPEG quality 90 per corrected page in a temporary PDF. */
      case 'b_realign':
        unawaited(_runRealign());
        break;
      /* lot 349: the languages of the recognition answer their
         own dialog, the block of the croquis of the 10/12 */
      case 'b_ocrLangs':
        unawaited(_ocrLanguages());
        break;
      /* lot 634: the four layer commands reuse the selected mark and
         land one ordinary undo step through MarksStore. */
      case 'layer:front':
      case 'layer:forward':
      case 'layer:backward':
      case 'layer:back': {
        final d = _doc;
        if (d == null || d.marks.selected < 0) {
          pdfViewLog('layer reorder refused: no selected mark');
          break;
        }
        final uid = d.marks.marks[d.marks.selected].uid;
        final move = command == 'layer:front'
            ? LayerMove.front
            : command == 'layer:forward'
                ? LayerMove.forward
                : command == 'layer:backward'
                    ? LayerMove.backward
                    : LayerMove.back;
        if (!d.marks.reorderLayer(d.currentPage, uid, move)) {
          pdfViewLog('layer reorder refused: edge or unknown uid');
          break;
        }
        _notifyMarks();
        _notifySelection();
        break;
      }
      case 'layer:rename':
      case 'layer:visibility':
      case 'layer:lock': {
        final d = _doc;
        if (d == null) break;
        if (command == 'layer:rename' && name == null) {
          pdfViewLog('layer rename refused: no name');
          break;
        }
        final targetUid = uid ??
            (d.marks.selected >= 0
                ? d.marks.marks[d.marks.selected].uid
                : -1);
        if (targetUid < 0) {
          pdfViewLog('layer attribute refused: no selected mark');
          break;
        }
        _runLayerAttribute(command, targetUid, name: name);
        break;
      }
      default:
        pdfViewLog('v2: command $command not wired yet');
    }
  }

  /// Lot 636: the layer attribute commands of the panel. They walk
  /// the same permission gate as the four reordering commands and
  /// land one ordinary undo step through MarksStore.
  void _runLayerAttribute(String command, int uid, {String? name}) {
    final d = _doc;
    if (d == null) return;
    final perms = d.perm;
    final blocked = permissionRefusalKeyOf(perms, command);
    if (blocked != null) {
      pdfViewLog('layer attribute refused by the permissions: $command');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(widget.translator('pdf-crypt-perms-title')
                + ' : ' + widget.translator(blocked))));
      }
      return;
    }
    final changed = switch (command) {
      'layer:rename' =>
        d.marks.renameLayer(d.currentPage, uid, name ?? ''),
      'layer:visibility' =>
        d.marks.toggleLayerVisibility(d.currentPage, uid),
      'layer:lock' => d.marks.toggleLayerLock(d.currentPage, uid),
      _ => false,
    };
    if (!changed) {
      pdfViewLog('layer attribute refused: $command');
      return;
    }
    d.modified = true;
    _notifyMarks();
    _notifySelection();
  }

  /* The business actions of the old editor ( exports, marks ... )
     walk the log door until their lot wires them. */

  /* lot 288: a page plan is applied by rebuilding the document:
     the assembler turns the plan into new bytes, the result lands
     in a temp file the worker reopens, the marks follow their pages
     through the remap of the plan. Lot 307: the assembly walks the
     stage isolate, the engine of pdfrx owns the worker that speaks
     to pdfium. */
  /* lot 311: the light state of one instant of the document, the
     bytes stay on the disk, the snapshot owns deep copies of the
     marks alone. Lot 332: the unified history trades these steps
     after every undoable walk of the document. */
  /* lot 332: the restore of a step of the same file: the file
     never hears about it, the marks, the selection and the flags
     of the instant walk back in place, no worker, no busy */
  /* lot 332: the restore of a step of another file: the worker
     reopens it, the marks and the flags ride along, the busy
     flag guards the walk */
  /* lot 311: the file of the snapshot becomes the file of the
     tab: the worker opens it, the old one closes, the deep copies
     of the marks walk into the store, the cache of the old file
     drops. The byte count reads for the size label only, the
     bytes never cross an isolate. */
  /* The rotation walks the selected tiles, the tile on stage when
     nothing is selected. */
  void _rotatePages(int delta) {
    final d = _doc;
    if (d == null || _busy) return;
    unawaited(_applyPlan(
        rotatePlan(identityPlan(d.pageCount), d.sel, d.currentPage, delta),
        label: kOpPageRotate));
  }

  void _deleteSelectedPages() {
    final d = _doc;
    if (d == null || _busy) return;
    final plan = deletePlan(identityPlan(d.pageCount), d.sel);
    if (plan.length == d.pageCount) return;
    unawaited(_applyPlan(plan, label: kOpPageDelete));
  }

  void _duplicateSelectedPages() {
    final d = _doc;
    if (d == null || _busy) return;
    unawaited(_applyPlan(duplicatePlan(identityPlan(d.pageCount), d.sel),
        label: kOpPageDuplicate));
  }

  /* lot 355: the honest no of the protected files: the save, the
     annotated export and the extract refuse to rewrite a
     document the engine opened through a password, the words
     tell it instead of the silent no-op of the old days */
  Future<void> _protectedSaveRefused() async {
    final t = widget.translator;
    await showSharedMessage(
      context,
      t,
      title: t('pdf-save-protected-title'),
      message: t('pdf-save-protected-body'),
    );
  }

  /* The extraction writes the kept tiles as their own PDF, the
     destination dialog answers ( the shared helper of lot 215 ). */
  /* lot 287: the annotated bytes of the active document: every
     mark lands in the /Annots of its page as a native annotation
     ( ISO 32000-1 ) with its appearance stream and its metadata,
     the stamper runs in a background isolate. Null without marks. */
  /* lot 313: the TrueType bytes the wide runs ask: the scan of
     the runs walks the map of the families ( no parse, the
     answer is static ), the root bundle loads the fonts the
     words really need, a family the user never downloaded never
     blocks the save ( the run keeps its gap of always, the
     truth stays in /RC, the log tells it ). Lot 314: the
     license of each font answers before the save, a font that
     forbids the embedding never loads */
  /* The destination is always asked ( the shared helper of lot
     215 ), the app never writes over the file it reads. A
     successful save clears the modified dot of the tab.
     Lot 326: the file the user chose names the document when the
     save adopts it ( the title bar and the tab follow, the
     suggestion of the next save keeps the bare name ), and a
     refused write tells the user on screen, the journal alone
     never hides it. */
  /* lot 287: the save writes the annotated copy when the document
     holds marks, the original bytes otherwise ( the contract of
     the interface ). */
  @override
  Future<void> save() async {
    final d = _doc;
    if (d == null || _busy) return;
    /* lot 524: the save asks one question, the policy answers
       before a single byte is built: the rules with a security
       incidence live in the native core ( native/pdf_policy ),
       the pure Dart twin walks the same clauses when the symbols
       are absent, the words of the refusal answer the user */
    final policy = savePolicyOf(
        perm: d.perm,
        sigStatus: d.sigStatus,
        certified: d.certified,
        protected: d.isProtected,
        contentChanged: d.modified,
        marksChanged: d.marks.count != d.savedMarks);
    if (!policy.allowed) {
      if (policy.protectedRefusal) {
        await _protectedSaveRefused();
      } else {
        pdfViewLog('save refused by the permissions ( ${d.perm.docMdp} )'
            ': ${d.path}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('${widget.translator('pdf-crypt-perms-title')}'
                  ' : ${widget.translator(policy.refusalKey!)}')));
        }
      }
      return;
    }
    final redacting = _hasRedactionMarks(d);
    if (redacting && policy.incremental) {
      /* Lot 635: a signed or certified source keeps its incremental
         road, but a redaction needs a COMPLETE rewrite. Refuse it
         instead of silently leaving the original text recoverable. */
      if (mounted) {
        await showSharedMessage(
          context,
          widget.translator,
          title: widget.translator('pdf-save-failed'),
          message: widget.translator('pdf-redaction-refused'),
        );
      }
      return;
    }
    final base = d.name;
    Uint8List? annotated;
    try {
      annotated = await _bytesForMarks(d);
    } catch (e) {
      pdfViewLog('v2 redacted save failed: $e');
      if (mounted) {
        await showSharedMessage(
          context,
          widget.translator,
          title: widget.translator('pdf-save-failed'),
          message: '${widget.translator('pdf-save-failed-text')}\n\n$e',
        );
      }
      return;
    }
    /* lot 303: a save without marks copies the ORIGINAL bytes, a
       file a producer left broken would carry its broken page
       types into the copy ( pdfium readers, Chrome, Edge, would
       answer white ): the copy heals the same way every task
       does */
    final bytes =
        annotated ?? repairPageTypeBytes(await File(d.path).readAsBytes());
    /* lot 324: the save signs the /Info of the file: the Producer
       walks to the name and the version of the editor, the
       ModDate to the moment ( the D: form of the annots ), the
       words of the author cross untouched. Lot 348: the words
       ride a COMPLETE rewrite ( the choice of the 10/12 ): one
       xref stream answers, no /Prev chain, the second /ID
       regenerates at every save, the history of the incremental
       layers of the source drops away. Lot 371 ( the decision of
       Olivier, 12/12 ): a SIGNED or CERTIFIED file only accepts an
       INCREMENTAL save here ( append-only, /Prev, the second /ID
       regenerates ): the signature of the original never breaks */
    final dateTz = pdfAnnotDateTz(DateTime.now());
    /* Lot 635: a redaction never takes the append-only road, even
       when the ordinary policy would ask for one. */
    final incremental = policy.incremental;
    final saved = incremental
        ? await compute(stampSaveInfoTask, (bytes, dateTz))
        : await compute(saveRewriteTask, (bytes, dateTz));
    if (incremental) {
      pdfViewLog('v2 save incremental ( signed/certified ): ${d.path}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(widget.translator('pdf-save-incremental'))));
      }
    }

    await _saveBytes('$base.pdf', saved, adoptName: true, follow: true);
  }
}

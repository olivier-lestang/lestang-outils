part of 'screen.dart';

/// Export, selection, search and document-state actions of the editor.
abstract class _PdfEditorScreenView extends _PdfEditorScreenActions {

  @override
  Future<void> saveAs() => save();

  /* the save and the share wear one semantics ( lot 256 ): on the
     mobile the shared helper routes the bytes through the system
     share sheet, on the desktop the destination dialog answers */
  @override
  Future<void> share() => save();

  /* lot 291: the print dialog of lot 227 owns the page choice, the
     picked pages assemble through the lot 288 assembler, the
     annotated copy prints when the document carries marks. */
  @override
  Future<void> printDocument() async {
    final d = _doc;
    if (d == null || _busy) return;
    final client = await _ensureClient();
    if (client == null) return;
    setState(() => _busy = true);
    try {
      var path = d.path;
      var opened = false;
      if (d.marks.count > 0) {
        final annotated = await _bytesForMarks(d);
        if (annotated != null) {
          path = '${Directory.systemTemp.path}/lestang-v2-print-'
              '${DateTime.now().millisecondsSinceEpoch}.pdf';
          await File(path).writeAsBytes(annotated, flush: true);
          opened = await client.open(path) != null;
          if (!opened) path = d.path;
        }
      }
      try {
        final t = widget.translator;
        final selection = await showDialog<Set<int>>(
          context: context,
          builder: (c) => PdfPrintSelectionDialog(
            translator: t.call,
            pageCount: d.pageCount,
            thumbnail: (i) {
              final s = i >= 0 &&
                      i < d.sizes.length &&
                      d.sizes[i].length >= 2
                  ? d.sizes[i]
                  : const [595.0, 842.0];
              /* lot 609: the dialog owns its fit: a giant page asks
                 the scale that fits its own pixel budget (
                 overviewScaleOf of the machine profile, ADR 0017 ),
                 never the 0.25 of the box alone */
              return client.renderJpeg(
                  path,
                  i + 1,
                  overviewScaleOf(s[0], s[1], 0.25, kOverviewTilePixels),
                  pri: 2);
            },
          ),
        );
        if (selection == null || selection.isEmpty) return;
        final order = [...selection]..sort();
        /* lot 307: the stage isolate, never compute ( see the
           _applyPlan walk above ) */
        final bytes = await assemblePagesTask((
          [await File(path).readAsBytes()],
          [for (final i in order) [0, i + 1, 0]],
        ));
        await Printing.layoutPdf(
            onLayout: (_) async => bytes, name: '${d.name}.pdf');
      } finally {
        if (opened) unawaited(client.closeDoc(path));
      }
    } catch (e) {
      pdfViewLog('v2 print failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Future<void> exportOriginal() async {
    final d = _doc;
    if (d == null) return;
    final t = widget.translator;
    await _saveBytes(
        '${d.name}-${t('pdf-pages-organized')}.pdf',
        /* lot 303: the original heals in its copy, the broken
           page types never travel into an export */
        repairPageTypeBytes(await File(d.path).readAsBytes()));
  }

  @override
  Future<void> optimize() => exportCompressed();

  @override
  Future<void> makeDefault() async {
    final t = widget.translator;
    final go = await showSharedConfirm(
      context,
      t,
      title: t('pdf-pages-default'),
      message: t('pdf-pages-default-help'),
      confirm: t('pdf-pages-default'),
      cancel: t('cancel'),
    );
    if (go != true || !mounted) return;
    final done = await registerPdfReader();
    if (!mounted) return;
    await showSharedMessage(
      context,
      t,
      title: t('pdf-pages-default'),
      message:
          done ? t('pdf-pages-default-ok') : t('pdf-pages-default-failed'),
    );
  }

  @override
  Future<void> openTools() async => widget.onOpenTools?.call();

  /* lot 288: the page selection of the thumbnails, one tile per
     long press, the ribbon walks every tile at once. */
  @override
  void toggleSelectAll() {
    final d = _doc;
    if (d == null) return;
    d.sel = toggleAllOf(d.sel);
    _notifySelection();
  }

  @override
  void togglePageSelect(int page) {
    final d = _doc;
    if (d == null || page < 1 || page > d.sel.length) return;
    d.sel = toggleAtOf(d.sel, page - 1);
    _notifySelection();
  }

  /* lot 302: the plain tap of a thumbnail tile selects the page
     and walks it on stage, the walk of Foxit and PDF-XChange: a
     tap then Ctrl+C ( or the Copier of the ribbon ) carries the
     page, the operations of the ribbon answer the tapped tile
     alone. The Ctrl tap keeps the door of the multi-selection.
     Lot 326: the plain tap anchors the range of the Shift tap. */
  @override
  void selectPageTile(int page) {
    final d = _doc;
    if (d == null || page < 1 || page > d.pageCount) return;
    d.currentPage = page;
    d.sel = [for (var i = 1; i <= d.pageCount; i++) i == page];
    _selAnchor = page;
    _signals.page.value = page;
    _notifySelection();
  }

  /* lot 326: the Shift tap of a tile selects the whole span that
     runs from the anchored tile to the tapped one, the group
     operations of the ribbon answer the span at once; the anchor
     keeps its seat, a second Shift tap extends or shrinks the
     span around it */
  void _selectPageRange(int to) {
    final d = _doc;
    if (d == null || to < 1 || to > d.pageCount) return;
    final from = _selAnchor >= 1 ? _selAnchor : d.currentPage;
    d.currentPage = to;
    final lo = from < to ? from : to;
    final hi = from < to ? to : from;
    d.sel = [for (var i = 1; i <= d.pageCount; i++) i >= lo && i <= hi];
    _signals.page.value = to;
    _notifySelection();
  }

  /* lot 326: the Ctrl drag of a thumbnail tile copies the page
     instead of moving it: the plan walks the assembler like the
     move, the original keeps its seat */
  void copyPage(int from, int to) {
    final d = _doc;
    if (d == null || _busy) return;
    if (from < 1 || from > d.pageCount || to < 1 || to > d.pageCount) {
      return;
    }
    unawaited(_applyPlan(copyPagePlan(identityPlan(d.pageCount), from, to),
        label: kOpPageDuplicate));
  }

  /* lot 300: the drag of a thumbnail tile moves the page: the
     plan walks the assembler, the stage reloads behind it. */
  @override
  void movePage(int from, int to) {
    final d = _doc;
    if (d == null || _busy) return;
    if (from < 1 || from > d.pageCount || to < 1 || to > d.pageCount) return;
    unawaited(_applyPlan(movePlan(identityPlan(d.pageCount), from, to),
        label: kOpPageMove));
  }

  @override
  Future<void> insertBlank() async {
    final d = _doc;
    if (d == null || _busy) return;
    await _applyPlan(insertBlankPlan(identityPlan(d.pageCount), d.sel),
        label: kOpPageBlank);
  }

  @override
  Future<void> insertPdf() async {
    final d = _doc;
    if (d == null || _busy) return;
    final f = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'PDF', extensions: ['pdf'])
    ]);
    if (f == null) return;
    final bytes = await File(f.path).readAsBytes();
    await _applyPlan(
        insertDocPlan(identityPlan(d.pageCount), d.sel, 1),
        extraSrcs: [bytes],
        label: kOpPageInsert);
  }

  /* lot 290: the search of the document, the outline lives in the
     bookmarks panel of the rail, the history is the File backstage
     with its recent documents.
     lot 430: the one door of the search is the box of the title bar.
     The bandeau that opened under the strip of the tabs walked out
     with the Ctrl+F of the old road: the command puts the caret in
     the field of the bar and selects the query it already holds, so
     a second Ctrl+F starts a new search on the same words. */
  @override
  void toggleSearch() {
    _selectAllFind();
    _findFocus.requestFocus();
    _signals.searchOn.value = true;
  }

  /// Lot 430: the whole query of the search under the caret.
  void _selectAllFind() {
    if (_findCtrl.text.isEmpty) return;
    _findCtrl.selection = TextSelection(
        baseOffset: 0, extentOffset: _findCtrl.text.length);
  }

  /// Lot 430: the signal of the search follows the caret of the field.
  void _onFindFocus() {
    final on = _findFocus.hasFocus;
    if (_signals.searchOn.value != on) _signals.searchOn.value = on;
  }

  /// Lot 430: one query of the field, the hits of the answer and the
  /// stage on the first of them ( the words of a search of one
  /// letter answer nothing, the walk of the worker would cost more
  /// than it tells ).
  Future<void> _findRun(String query) async {
    final q = query.trim();
    if (q.length < 2) {
      if (_findHits.isNotEmpty || _findAt != 0) {
        setState(() {
          _findHits = const <SearchHit>[];
          _findAt = 0;
        });
      }
      return;
    }
    final hits = await _search(q);
    /* the answer of a query the field left behind never lands */
    if (!mounted || _findCtrl.text.trim() != q) return;
    setState(() {
      _findHits = hits;
      _findAt = 0;
    });
    if (hits.isNotEmpty) goToPage(hits.first.page);
  }

  /// Lot 430: the walk of the hits, Enter walks on and Shift+Enter
  /// back, the ring of the counts.
  void _findStep(int delta) {
    if (_findHits.isEmpty) {
      unawaited(_findRun(_findCtrl.text));
      return;
    }
    final n = _findHits.length;
    final at = ((_findAt + delta) % n + n) % n;
    setState(() => _findAt = at);
    goToPage(_findHits[at].page);
  }

  /// Lot 430: Enter in the field of the search.
  void _findSubmitted() {
    final back = HardwareKeyboard.instance.isShiftPressed;
    _findStep(back ? -1 : 1);
  }

  /// Lot 430: the tail of the box ("2/7"), empty without a hit.
  String get _findTail =>
      _findHits.isEmpty ? '' : '${_findAt + 1}/${_findHits.length}';

  @override
  void toggleOutline() {
    if (_signals.railOn.value &&
        _signals.railPanel.value == RailPanel.bookmarks) {
      _signals.railOn.value = false;
      return;
    }
    _signals.railPanel.value = RailPanel.bookmarks;
    _signals.railOn.value = true;
    unawaited(_loadOutline());
  }

  /// The outline of the open document, flattened for the rail.
  Future<void> _loadOutline() async {
    final d = _doc;
    final client = _client;
    if (d == null || client == null) return;
    try {
      final nodes = await client.outline(d.path);
      if (!mounted) return;
      setState(() => _outline = flattenOutline(nodes));
    } catch (e) {
      pdfViewLog('v2 outline failed: $e');
    }
  }

  /// One query against the sandbox worker, the hits ride back.
  Future<List<SearchHit>> _search(String query) async {
    final d = _doc;
    final client = _client;
    if (d == null || client == null) return const [];
    try {
      return await client.search(d.path, query);
    } catch (e) {
      pdfViewLog('v2 search failed: $e');
      return const [];
    }
  }

  /// One opened file lands at the head of the recents.
  void _remember(String path) {
    if (kIsWeb) return;
    final next = recentAdd(_recents, path);
    setState(() => _recents = next);
    unawaited(SharedPreferences.getInstance().then(
        (sp) => sp.setString(kRecentPrefKey, recentEncode(next))));
  }

  /// Lot 346: a recent that left the disk walks out of the list ( the
  /// removal button of the backstage and the gone-file dialog walk
  /// here ), the removal persists the same way the remember writes.
  @override
  void forgetRecent(String path) {
    if (kIsWeb) return;
    final next = recentRemove(_recents, path);
    setState(() => _recents = next);
    unawaited(SharedPreferences.getInstance().then(
        (sp) => sp.setString(kRecentPrefKey, recentEncode(next))));
  }

  @override
  void showHistory() => setState(() => _backstage = true);

  @override
  void showDocInfo() {
    final d = _doc;
    final client = _client;
    final t = widget.translator;
    if (d == null || client == null) return;
    showSharedMessage(
      context,
      t,
      title: t('info'),
      content: FutureBuilder<(Map<String, dynamic>, int)>(
          future: _docFacts(client, d.path),
          builder: (c, snap) {
            final info = snap.data?.$1 ?? const {};
            final sigs = snap.data?.$2 ?? 0;
            /* lot 367: the raw crypt map never prints as is, its
               translated rows walk instead */
            final crypt = d.crypt ?? info['crypt'];
            final rows = <String>[
              for (final e in info.entries)
                if (e.key != 'crypt') '${e.key}: ${e.value}',
              if (crypt is Map) ..._cryptRows(crypt, t.call),
              sigs == 0
                  ? t('pdf-sig-none')
                  : '${t('pdf-sig-title')}: $sigs',
              /* lot 371: the explicit status of the document ( the
                 decision of Olivier, 12/12 ): signed valid or
                 partial, certified, and the warning of an
                 encrypted signed file ( its decrypted copy breaks
                 the ByteRange ) */
              if (d.sigStatus == 'valid') t('pdf-sig-valid'),
              if (d.sigStatus == 'partial') t('pdf-sig-partial'),
              if (d.certified) t('pdf-sig-certified'),
              if (crypt != null && d.sigStatus != 'none')
                t('pdf-sig-encrypted-warn'),
              if (d.sigStatus != 'none' || d.certified)
                t('pdf-save-incremental'),
            ];
            return ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SingleChildScrollView(
                  child: Text(rows.join('\n'))),
            );
          },
      ),
    );
  }

  /// The raw document information and the signature count.
  Future<(Map<String, dynamic>, int)> _docFacts(
      PdfRenderClient client, String path) async {
    final info =
        await client.docInfoRaw(path) ?? <String, dynamic>{};
    final sigs = await client.signatures(path);
    return (info, sigs.length);
  }

  /// Lot 371: the signature status of [path], read on the ORIGINAL
  /// bytes ( the raw /ByteRange seats of the skeleton ) crossed with
  /// the cryptographic verdicts of the worker. The decrypted sandbox
  /// copy would break the ByteRange of an encrypted signed file.
  Future<({String sigStatus, int docMdp})> _sigFactsOf(
      PdfRenderClient? client, String path) async {
    if (client == null) return (sigStatus: 'none', docMdp: 0);
    try {
      final src = await File(path).readAsBytes();
      final rawSigs = readSignaturesRaw(src);
      /* lot 472: the same bytes answer the certification signature
         ( /Perms /DocMDP ) the gates of the session read */
      final level = readDocMdp(src);
      final infos = await client.signatures(path);
      return (
        sigStatus:
            sigStatusOf(rawSigs, src.length, [for (final i in infos) i.valid]),
        docMdp: level?.p ?? 0,
      );
    } catch (_) {
      return (sigStatus: 'none', docMdp: 0);
    }
  }

  /// Lot 367: the l10n key of the crypt scheme of [d], '' when the
  /// file carries no readable /Encrypt: the lock badge of the status
  /// bar translates it.
  String _cryptKeyOf(_EditorDoc? d) {
    final c = d?.crypt;
    if (c == null) return '';
    final k = c['labelKey'];
    return k is String ? k : '';
  }

  /// Lot 367: the translated rows of the crypt report of the info
  /// dialog: the scheme, the revision, the open mode and the granted
  /// / denied permissions. The password never rides the report.
  List<String> _cryptRows(
      Map<dynamic, dynamic> c, String Function(String) t) {
    final labelKey = c['labelKey'] is String
        ? c['labelKey'] as String
        : 'pdf-crypt-unknown';
    final r = c['r'] is int ? c['r'] as int : 0;
    final bits = c['lengthBits'] is int ? c['lengthBits'] as int : 0;
    final openKey = c['userEmpty'] == true
        ? 'pdf-crypt-open-free'
        : c['ownerValid'] == true
            ? 'pdf-crypt-open-owner'
            : 'pdf-crypt-open-user';
    String keysOf(dynamic v) => v is List
        ? [for (final k in v) if (k is String) t(k)].join(', ')
        : '';
    return <String>[
      t('pdf-crypt-title'),
      '${t(labelKey)} · R$r · $bits ${t('pdf-crypt-bits')}',
      t(openKey),
      t('pdf-crypt-perms-title'),
      if (keysOf(c['permsGranted']).isNotEmpty)
        '${t('pdf-crypt-granted')}: ${keysOf(c['permsGranted'])}',
      if (keysOf(c['permsDenied']).isNotEmpty)
        '${t('pdf-crypt-denied')}: ${keysOf(c['permsDenied'])}',
    ];
  }

  @override
  void showDiagnostics() {
    final d = _doc;
    final t = widget.translator;
    showSharedMessage(
      context,
      t,
      title: t('pdf-diag-title'),
      message:
          '${d?.name ?? ''}\n'
          '${d?.pageCount ?? 0} p.\n'
          '${d?.sizeLabel ?? ''}\n'
          '${t('pdf-diag-incidents')}: 0',
    );
  }

  /* lot 287: the annotated copy as native annotations with their
     metadata ( author, dates, appearance ), asked destination. */
  @override
  Future<void> exportAnnotated() async {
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
    final t = widget.translator;
    Uint8List? annotated;
    try {
      annotated = await _bytesForMarks(d);
    } catch (e) {
      pdfViewLog('v2 redacted export failed: $e');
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
    var bytes = annotated ?? await File(d.path).readAsBytes();
    /* lot 300: the save compresses the whole file the way Foxit
       and PDF-XChange do: the objects inside object streams, the
       cross reference as a filtered xref stream, the incremental
       history flattened away. The task answers the original bytes
       when the file resists ( encrypted, broken ), the save then
       keeps what it read. */
    /* lot 348: the annotated copy of a PLAIN file rides the
       complete rewrite of the save: the signature of the lot 324
       lands first ( in memory ), the rewrite of the lot 300 flattens
       every layer behind it, one xref stream answers, no /Prev
       chain, and the second /ID regenerates at every save. Lot 371
       ( the decision of Olivier, 12/12 ): a SIGNED or CERTIFIED
       file only accepts the INCREMENTAL save here too, the
       signature rides the annotated copy unbroken */
    final dateTz = pdfAnnotDateTz(DateTime.now());
    final incremental = redacting ? false : policy.incremental;
    bytes = incremental
        ? await compute(stampSaveInfoTask, (bytes, dateTz))
        : await compute(saveRewriteTask, (bytes, dateTz));
    if (incremental) {
      pdfViewLog('v2 export annotated incremental ( signed/certified )'
          ': ${d.path}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(widget.translator('pdf-save-incremental'))));
      }
    }
    final name =
        '${d.name}-${t('pdf-pages-annotated')}.pdf';
    await _saveBytes(name, bytes);
  }

  @override
  Future<void> exportCompressed() async {
    final d = _doc;
    if (d == null || _busy) return;
    final t = widget.translator;
    setState(() => _busy = true);
    try {
      final jpegs = await _exportJpegs(d);
      if (jpegs == null || jpegs.isEmpty) return;
      final bytes = await compute(compressTask, (jpegs, d.sizes));
      await _saveBytes(
          '${d.name}-${t('pdf-pages-compressed')}.pdf', bytes);
    } catch (e) {
      pdfViewLog('v2 exportCompressed failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Future<void> exportPdfa() async {
    final d = _doc;
    if (d == null || _busy) return;
    setState(() => _busy = true);
    try {
      final jpegs = await _exportJpegs(d);
      if (jpegs == null || jpegs.isEmpty) return;
      final bytes = await compute(pdfaTask, (jpegs, d.sizes, d.name));
      await _saveBytes('${d.name}-PDFA.pdf', bytes);
    } catch (e) {
      pdfViewLog('v2 exportPdfa failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Future<void> exportJpeg() async {
    final d = _doc;
    if (d == null || _busy) return;
    final t = widget.translator;
    final dir = await getDirectoryPath(
        confirmButtonText: t('pdf-pages-export-jpeg'));
    if (dir == null) return;
    setState(() => _busy = true);
    try {
      /* lot 517: the tiles the rail selected answer the export, every
         page otherwise ( the DPI and the quality of the backstage keep
         their seats ) */
      final picked = <int>[
        for (var i = 0; i < d.sel.length; i++)
          if (d.sel[i]) i + 1,
      ];
      final jpegs = picked.isEmpty
          ? await _exportJpegs(d)
          : await _exportJpegs(d, pages: picked);
      if (jpegs == null || jpegs.isEmpty) return;
      final taken = <String>{};
      try {
        for (final e in Directory(dir).listSync()) {
          taken.add(e.uri.pathSegments.last);
        }
      } catch (_) {
        /* an empty folder simply starts at 001 */
      }
      var n = firstFreeNumber(taken, d.name);
      for (final jpeg in jpegs) {
        await File('$dir/${jpegName(d.name, n)}')
            .writeAsBytes(jpeg, flush: true);
        n++;
      }
    } catch (e) {
      pdfViewLog('v2 exportJpeg failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /* lot 338 + 339: the OCR walk of the convert tab ( b_ocr ). The
     tiles the rail selected answer, the page on stage otherwise:
     every page renders through the pdf worker at 144 dpi and the
     JPEG bytes walk to the pool of the confined OCR workers, the
     pinned models and the onnxruntime run inside their sandbox
     and this process keeps its memory flat. The pages walk
     CONCURRENT, the pool answers one page per worker, the order
     of the answer follows the order of the pages. The words land
     in a dialog, a refusal or a death answers its own line, no
     word is faked. */
  /* lot 349: the dialog of the languages the recognition
     reads ( the croquis of the 10/12 ): the base pack button on
     one side, the sorted scrollable list of the selected pack
     in the middle, one button per installed pack on the other
     side, the row mirrors under RTL. Lot 350: the pick rides
     to the pool, the next recognize walks the new models. */
  /* lot 338b: the answer of the walk, one honest line or the
     recognized text, the words stay selectable for a copy */
  /* lot 332: the unified walk. The history holds every undoable
     walk of the document in order ( a mark gesture, a paste, a
     text edit, a page operation ), the undo trades the current
     state against the previous entry: a step of another file
     reopens it, a step of the same file restores the marks in
     place. */
  @override
  void undoMark() {
    final d = _doc;
    if (d == null || _busy || !d.history.canUndo) return;
    final snap =
        d.history.undo(_stepOf(d), label: d.history.topUndoLabel);
    if (snap == null) return;
    if (snap.path != d.path) {
      unawaited(_restorePageStep(d, snap));
      return;
    }
    setState(() => _restoreInPlace(d, snap));
    pdfViewLog('v2 undo: ${d.marks.count} marks left');
  }

  /* lot 425: the list of the steps of the title bar walks n steps
     at once. One walk of the history trades one state, so n steps
     are n walks: the undo of the row answers the last one, the
     list answers the span ( Word and Excel read their list the
     same way ). The guard of every walk keeps the run safe while
     a worker holds the document. */
  void undoSteps(int steps) {
    for (var i = 0; i < steps; i++) {
      undoMark();
    }
  }

  void redoSteps(int steps) {
    for (var i = 0; i < steps; i++) {
      redoMark();
    }
  }

  @override
  void redoMark() {
    final d = _doc;
    if (d == null || _busy || !d.history.canRedo) return;
    final snap = d.history.redo();
    if (snap == null) return;
    if (snap.path != d.path) {
      unawaited(_restorePageStep(d, snap));
      return;
    }
    setState(() => _restoreInPlace(d, snap));
    pdfViewLog('v2 redo: ${d.marks.count} marks');
  }

  @override
  void setDpi(int dpi) {
    if (dpi >= 36 && dpi <= 600) _dpi = dpi;
  }

  @override
  void setQuality(int quality) {
    if (quality >= 10 && quality <= 100) _quality = quality;
  }

  /// Lot 295: the author the new annotations carry, the field of
  /// the General section reads it.
  @override
  String get authorName => _author;

  /// Lot 295: the field of the General section sets the author:
  /// every open document wears it on its next mark, the hover
  /// shows it, the save writes it as the /T of the annotations (
  /// ISO 32000-1 ). An empty name walks back to the account of
  /// the machine, the default the boot reads when the user never
  /// set one. The preference writes once the typing rests.
  @override
  void setAuthor(String name) {
    var n = name.trim();
    if (n.isEmpty) n = annotAuthor();
    if (n == _author) return;
    _author = n;
    for (final d in _docs) {
      d.marks.author = n;
      d.threads.author = n;
    }
    _notifyMarks();
    _authorTimer?.cancel();
    _authorTimer = Timer(const Duration(milliseconds: 600), () {
      unawaited(SharedPreferences.getInstance()
          .then((sp) => sp.setString('pdf-annot-author', n)));
    });
    pdfViewLog('v2 annot author set');
  }

  /* lot 328: the digests of the observables. After every mutation
     of a store the screen rebuilds the digest, the zones that
     watch it rebuild alone, the whole window never pays for a
     mark that moved one page. */
  EditorMarks _marksDigest() {
    final d = _doc;
    final ms = d?.marks.marks;
    /* lot 347: the Format categories follow the kind of the
       selected mark ( the typewriter answers a text, every other
       object answers an object ), the selection bumps land here */
    final si = d?.marks.selected ?? -1;
    final selKind = si >= 0 && ms != null && si < ms.length
        ? (ms[si].type == PdfMarkType.typewriter ? 'text' : 'object')
        : 'none';
    /* lot 419: the threads whose anchor walked away ( the
         erasure of the object, the undo of its birth ) leave
         before the digest reads */
    if (d != null) {
      d.threads.pruneOrphans([for (final m in d.marks.marks) m.uid]);
    }
    return EditorMarks(
      count: d?.marks.count ?? 0,
      selKind: selKind,
      /* lot 422: the uid of the selected object, the comments panel
         wears the red border on the thread of that anchor */
      selUid: si >= 0 && ms != null && si < ms.length ? ms[si].uid : -1,
      /* lot 332: the unified history answers the buttons, the
         marks and the page operations walk one list */
      canUndo: d != null && d.history.canUndo,
      canRedo: d != null && d.history.canRedo,
      /* lot 320: the marks of the tab walk in as the comment rows
         of the rail panel, the panel filters them and opens them */
      comments: [
        if (ms != null)
          for (var i = 0; i < ms.length; i++)
            PdfCommentRow(
              page: ms[i].page,
              mark: i,
              tool: widget.translator(markToolKey(ms[i].type)),
              author: ms[i].author ?? '',
              text: ms[i].text,
              color: ms[i].color,
            ),
      ],
      /* lot 419: the threads of the document and the author of
         the session walk in */
      threads: d?.threads.threads ?? const [],
      selfAuthor: d?.marks.author ?? '',
      /* lot 426: the wording of the two stacks of the history, the
         list of the chevrons of the title bar reads it ( the depth
         of each stack answers the length of its list ) */
      undoLabels: d?.history.undoLabels ?? const [],
      redoLabels: d?.history.redoLabels ?? const [],
    );
  }
}

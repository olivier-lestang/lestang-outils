/* Lot 357: the OCR block of the editor screen lives in
   this part of its library: the window class keeps its fields
   and its overrides, the private walks read them from the
   extension, nothing moves in behaviour, the main file
   breathes.
   SPDX-License-Identifier: MIT. */

part of 'screen.dart';

extension _ScreenOcr on _PdfEditorScreenState {
  OcrWorkerPool _ensureOcr() => _ocr ??= OcrWorkerPool(
      spawn: () => OcrWorkerClient.start(pack: _ocrPackId));


  void _setOcrPack(String? id) {
    if (id == _ocrPackId) return;
    _ocrPackId = id;
    unawaited(_ocr?.dispose());
    _ocr = null;
  }


  Future<void> _runOcr() async {
    final d = _doc;
    if (d == null || _busy) return;
    final client = await _ensureClient();
    if (client == null) return;
    final ocr = _ensureOcr();
    final t = widget.translator;
    final pages = ocrPagesToWalk(d.sel, d.currentPage);
    pdfViewLog('v2 ocr start: ${pages.length} page(s) of ${d.pageCount}, '
        'tiles ${_tilesSelected(d)}, pack ${_ocrPackId ?? 'socle'}');
    _rerender(() => _busy = true);
    var failed = false;
    var rendered = 0;
    var wordsFound = 0;
    var wordsKept = 0;
    final texts = <String>[];
    try {
      /* lot 341: the render worker cooks one page at a time, the
         recognizes leave AS EACH jpeg answers: the pool chews
         the pages already rendered while the render worker
         produces the next one, the wall time of a walk reads
         like the longest of the two lines, not their sum. The
         order of the answers follows the order of the pages, a
         page without its render never asks the pool */
      /* lot 479: the raster of a page is no longer one 300 dpi for
         every file ( lot 400 ). It follows the SIZE of the page and
         the two budgets of the reference ( ocr_raster.dart ): the
         short side never stands under the 736 of the limit_side_len,
         the long side never passes the 4000 of the max_side_limit,
         and the base stays the 300 dpi the reference recommends for
         a PDF. A scan at 150 dpi, a scan at 600 dpi, an A6 label and
         an A0 poster all render inside that window, because the dpi
         of the FILE never enters the walk: a page has a size in
         points, not a resolution. The boxes of the words come back in
         the pixels of THAT page, so every page keeps its own scale. */
      final scales = <int, double>{};
      /* lot 479: the pool multiplies every scale it asks of its shards
         by the profile of the machine ( 0,85 on a small one, 0,75 in
         the energy saver, the lot 242 ): the boxes map back through the
         scale the raster REALLY has, not through the one we asked */
      final lighten = client.renderScaleFactor;
      /* lot 400: every answer keeps its page, the words ride the
         document at their boxes once the walk ends */
      final answers =
          <MapEntry<int, Future<List<OcrWorkerWord>?>>>[];
      for (final p in pages) {
        /* lot 479: the scale of THIS page, asked of the policy of
           ocr_raster.dart ( the 300 dpi of the lot 399 as its base, the
           736 of the reference as a floor for a small page, the 4000 of
           its max_side_limit as a ceiling ) and cached with the answer,
           so the boxes map back through the raster they were read in */
        final size = _pageSizeOf(p);
        final asked = ocrRasterScale(size[0], size[1]);
        scales[p] = asked * lighten;
        final jpeg = await client.renderJpeg(d.path, p, asked);
        if (jpeg == null) {
          /* lot 392: a page the render never answered means the
             models were never asked of it ( a copy absent from
             the pool, a shard that died, a page the worker
             refused ): the walk counts the refusal, the dialog
             reads a walk that did not complete, never a
             document without text */
          pdfViewLog('v2 ocr page $p: no render, the models never asked');
          continue;
        }
        rendered++;
        answers.add(MapEntry(p, ocr.recognize(jpeg).then((words) {
          if (words == null || words.isEmpty) return words;
          /* lot 397: the scores of the page tell the story of the
             cut: a clean print answers 0.9+, a crop the head
             reads through a blur answers 0.3 to 0.5, junk sits
             near zero, and the best word names which of the three
             walked */
          var sum = 0.0;
          var low = words.first.score;
          var top = words.first;
          for (final w in words) {
            sum += w.score;
            if (w.score < low) low = w.score;
            if (w.score > top.score) top = w;
          }
          var peek = top.text;
          if (peek.length > 24) peek = peek.substring(0, 24);
          final joined = words.map((w) => w.text).join(' ').trim();
          final tokens = joined.isEmpty
              ? 0
              : joined.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).length;
          pdfViewLog('v2 ocr page $p: ${words.length} boxes, '
              '$tokens words, score '
              'min ${low.toStringAsFixed(3)} '
              'mean ${(sum / words.length).toStringAsFixed(3)} '
              'max ${top.score.toStringAsFixed(3)}, best "$peek"');
          return words;
        })));
      }
      final done = await Future.wait(
          [for (final a in answers) a.value]);
      for (var i = 0; i < done.length; i++) {
        final words = done[i];
        if (words == null) {
          failed = true;
          break;
        }
        /* lot 400: the kept words of the page ride the document
           at their boxes, a fresh walk replaces the layer of
           the page whatever it read */
        final kept = ocrKeepConfident(words);
        final placed = <PageOcrWord>[];
        for (final w in kept) {
          /* lot 479: the scale of the page of THIS answer, never a
             global 300 dpi ( the fallback keeps the base of the
             reference for a page whose render never told ) */
          final pw = ocrWordToPage(
              w, scales[answers[i].key] ?? kOcrRasterDpi / 72.0);
          if (pw.text.isNotEmpty) placed.add(pw);
        }
        d.ocrWords[answers[i].key] = placed;
        if (words.isEmpty) continue;
        /* lot 361: the words walk the text pipeline before the
           dialog shows them: the confidence filter drops the
           doubtful ones, the NFC composition folds the split
           diacritics, the line bands read the flow */
        wordsFound += words.length;
        wordsKept += kept.length;
        if (kept.length != words.length) {
          pdfViewLog('v2 ocr page: '
              '${words.length - kept.length} low score dropped');
        }
        final text = ocrPageText(words);
        if (text.isNotEmpty) texts.add(text);
      }
    } catch (e) {
      pdfViewLog('v2 ocr failed: $e');
      failed = true;
    } finally {
      if (mounted) _rerender(() => _busy = false);
    }
    /* lot 392: the counts of the walk tell its story, the dialog
       answers it instead of one message for the three of them */
    final end = ocrWalkEnd(
        pages: pages.length,
        rendered: rendered,
        wordsFound: wordsFound,
        wordsKept: wordsKept,
        pagesWithText: texts.length);
    pdfViewLog('v2 ocr end ($end): $rendered/${pages.length} pages '
        'rendered, $wordsFound words read, $wordsKept kept, '
        '${texts.length} pages of text, failed $failed');
    if (!mounted) return;
    if (failed) {
      await _ocrDialog(t('pdf-ocr-failed'));
      return;
    }
    final key = ocrEndKey(end);
    if (key != null) {
      await _ocrDialog(t(key));
      return;
    }
    await _ocrDialog(texts.join('\n\n'), selectable: true);
  }


  /// Lot 510: realign the current page or the selected tiles as pixels. The
  /// confined worker measures and resamples without loading OCR models; the
  /// working PDF receives one JPEG quality 90 per corrected page. The original
  /// file is never overwritten and the temporary document is installed once.
  Future<void> _runRealign() async {
    final d = _doc;
    if (d == null || _busy) return;
    final client = await _ensureClient();
    if (client == null || !mounted || _busy || !identical(_doc, d)) return;
    final ocr = _ensureOcr();
    final t = widget.translator;
    final pages = ocrPagesToWalk(d.sel, d.currentPage);
    if (pages.isEmpty) return;
    if (d.marks.count > 0 || d.threads.threads.isNotEmpty) {
      pdfViewLog('v2 realign refused: marks or comments');
      await showSharedMessage(
        context,
        t,
        title: t('pdf-ribbon-realign'),
        content: SizedBox(
          width: 520,
          child: SelectableText(t('pdf-realign-marks')),
        ),
      );
      return;
    }
    final stopwatch = Stopwatch()..start();
    var showResult = false;
    var run = 0;
    OcrRealignWalkSummary? summary;
    ValueNotifier<OcrRealignProgressSnapshot>? progress;
    String? realignSnapshotPath;
    var realignInstalled = false;
    _rerender(() => _busy = true);
    try {
      final src = await File(d.path).readAsBytes();
      final rawInspections =
          await compute(inspectPdfRealignPagesTask, (src, pages));
      if (!mounted || !identical(_doc, d)) return;
      final unsupported = <int>[];
      final unsupportedReasons = <int, String>{};
      final covered = <int>[];
      for (final raw in rawInspections) {
        final page = raw['page'];
        if (page is! int) throw StateError('bad realign inspection');
        if (raw['ok'] != true) {
          unsupported.add(page);
          unsupportedReasons[page] = '${raw['reason']}'.trim();
        } else if (raw['coveredText'] == true) {
          covered.add(page);
        }
      }
      if (unsupported.isNotEmpty) {
        pdfViewLog('v2 realign unsupported pages: $unsupported, '
            'reasons: $unsupportedReasons');
        await showSharedMessage(
          context,
          t,
          title: t('pdf-ribbon-realign'),
          content: SizedBox(
            width: 520,
            child: SelectableText(t('pdf-realign-unsupported')
                .replaceFirst('{pages}', unsupported.join(', '))),
          ),
        );
        return;
      }
      if (covered.isNotEmpty) {
        final go = await showSharedConfirm(
          context,
          t,
          title: t('pdf-realign-covered-text')
              .replaceFirst('{pages}', covered.join(', ')),
          confirm: t('yes'),
          cancel: t('cancel'),
        );
        if (go != true || !mounted || !identical(_doc, d)) return;
      }

      /* Lot 523: the JPEG quality of the corrected pages answers its
         own fold-out menu before the walk starts, the 90 of the road
         keeps the default. */
      final quality = await showDialog<int>(
        context: context,
        builder: (dialog) => RealignOptionsDialog(
            t: t.t, initialQuality: _realignQuality),
      );
      if (quality == null || !mounted || !identical(_doc, d)) return;
      _realignQuality = quality;
      /* Lot 523: the direct DCT road. A page the inspection proved to
         be one bare /DCTDecode full-page image feeds the deskew worker
         with its ORIGINAL bytes: no render, no q80 tile between the
         scan and the redressement, the same number of JPEG generations
         as NAPS2. The eligibility gates mirror the worker ( the aspect
         of the image must read like the page, the worst-case expanded
         cache stays inside the budgets of the render road ); a slice
         that fails the probe falls back to the ordinary render inside
         the walk. */
      final direct = <int, List<int>>{};
      for (final raw in rawInspections) {
        final page = raw['page'];
        if (raw['ok'] != true || page is! int) continue;
        final offset = raw['jpegOffset'];
        final length = raw['jpegLength'];
        final imageWidth = raw['imageWidth'];
        final imageHeight = raw['imageHeight'];
        final widthPt = raw['widthPt'];
        final heightPt = raw['heightPt'];
        if (offset is! int || length is! int ||
            imageWidth is! int || imageHeight is! int ||
            widthPt is! num || heightPt is! num) {
          continue;
        }
        if (offset <= 0 || length <= 0) continue;
        /* lot 525: the gate walks the native policy core, the
           /Decode table of an inverted scan answers the ordinary
           render instead of a negative slice */
        if (!realignDirectRoadEligible(
            imageHasDecode: raw['imageHasDecode'] == true,
            imageWidth: imageWidth,
            imageHeight: imageHeight,
            pageWidthPt: widthPt.toDouble(),
            pageHeightPt: heightPt.toDouble())) {
          continue;
        }
        direct[page] = <int>[offset, length, imageWidth, imageHeight];
      }
      pdfViewLog('v2 realign direct road: ${direct.keys.toList()} '
          'of ${pages.length} page(s)');

      run = ++_realignRun;
      final tracker = OcrRealignProgressTracker(pages.length);
      final progressView = ValueNotifier<OcrRealignProgressSnapshot>(tracker.snapshot);
      progress = progressView;
      final replacements = <int, List<dynamic>>{};
      final walk = OcrRealignWalk(
        pages: pages,
        pageSizeOf: _pageSizeOf,
        renderScaleFactor: client.renderScaleFactor,
        render: (page, asked) async {
          final slice = direct[page];
          if (slice != null) {
            final bytes = await compute(realignDirectJpegTask,
                (d.path, slice[0], slice[1], slice[2], slice[3]));
            if (bytes != null) {
              pdfViewLog('v2 realign page $page: direct jpeg, '
                  '${bytes.length} bytes of the embedded scan');
              return bytes;
            }
            pdfViewLog('v2 realign page $page: direct jpeg refused, '
                'the ordinary render answers');
          }
          /* lot 525: the realign asks the bare page, the live
             /Annots of the replaced pages never cook twice */
          return client.renderJpeg(d.path, page, asked, annotations: false);
        },
        submit: (page, jpeg, widthPt, heightPt, onProgress) =>
            ocr.realign(page, jpeg,
                pageWidthPt: widthPt,
                pageHeightPt: heightPt,
                quality: _realignQuality,
                onProgress: onProgress),
        apply: (page, result) {
          if (!mounted || run != _realignRun || !identical(_doc, d) ||
              !result.applied) {
            return;
          }
          final jpeg = result.jpegBytes;
          if (jpeg == null) {
            throw StateError('missing realigned JPEG');
          }
          replacements[page] = <dynamic>[
            page,
            jpeg,
            result.outputWidth,
            result.outputHeight,
            result.outputPageWidthPt,
            result.outputPageHeightPt,
            sha256.convert(jpeg).toString(),
            covered.contains(page),
          ];
        },
        cancelPool: ocr.cancelRealign,
        tracker: tracker,
        publish: () {
          if (mounted && run == _realignRun && identical(_doc, d) &&
              identical(_realignProgress, progressView)) {
            progressView.value = tracker.snapshot;
          }
        },
        isCurrent: () =>
            mounted && run == _realignRun && identical(_doc, d),
        log: pdfViewLog,
      );
      _realignProgress = progressView;
      _realignCancel = walk.cancel;
      pdfViewLog('v2 realign start: ${pages.length} page(s) of ${d.pageCount}, '
          'tiles ${_tilesSelected(d)}, pack ${_ocrPackId ?? 'socle'}');
      _rerender(() => _busy = true);
      showResult = true;
      summary = await walk.run();
      if (!mounted || run != _realignRun || !identical(_doc, d)) return;

      if (replacements.isNotEmpty) {
        /* Lot 511: keep the exact bytes from before this realignment on
           disk. The snapshot is temporary and is never the user's original. */
        final snapshot = File('${Directory.systemTemp.path}/'
            'lestang-v2-edit-realign-${DateTime.now().microsecondsSinceEpoch}-'
            '$run.pdf');
        realignSnapshotPath = snapshot.path;
        d.realignSnapshotPaths.add(snapshot.path);
        await snapshot.writeAsBytes(src, flush: true);
        final bytes = await compute(replacePdfPagesWithJpegTask,
            (src, [for (final replacement in replacements.values) replacement]));
        if (!mounted || run != _realignRun || !identical(_doc, d)) return;
        final tmp = File('${Directory.systemTemp.path}/lestang-v2-edit-'
            '${DateTime.now().millisecondsSinceEpoch}.pdf');
        await tmp.writeAsBytes(bytes, flush: true);
        final opened = await client.open(tmp.path);
        if (opened == null) {
          throw StateError('the realigned document was refused by the worker');
        }
        unawaited(client.closeDoc(d.path));
        if (!mounted) return;
        _rerender(() {
          _pageCache.removeWhere((key) => key.startsWith('${d.path}|'));
          d.realignUndo = d.realignUndo.recordRealign(
            snapshotPath: snapshot.path,
            pages: replacements.keys,
            ocrWords: d.ocrWords,
          );
          for (final page in replacements.keys) {
            d.ocrWords.remove(page);
          }
          /* The new temporary file is locked before the old handle leaves. */
          final newLock = FileWriteLock.acquire(tmp.path);
          d.lock?.release();
          d.lock = newLock;
          d.path = tmp.path;
          d.pageCount = opened.pageCount;
          d.sizes = opened.sizes;
          d.sizeLabel = _sizeLabel(bytes.length);
          d.modified = true;
          _syncFromDoc();
        });
        realignInstalled = true;
        try {
          d.history.push(_stepOf(d), label: t('pdf-ribbon-realign'));
        } catch (error) {
          /* The file is installed; a history failure must not report a failed
             realign after a successful installation. */
          pdfViewLog('v2 realign history failed after install: $error');
        }
      }
    } catch (error) {
      pdfViewLog('v2 realign failed: $error');
      if (showResult) summary = null;
    } finally {
      if (realignSnapshotPath != null && !realignInstalled) {
        d.realignSnapshotPaths.remove(realignSnapshotPath);
        unawaited(deleteEditTempFile(realignSnapshotPath));
      }
      stopwatch.stop();
      if (progress != null && mounted &&
          identical(_realignProgress, progress)) {
        _realignProgress = null;
        _realignCancel = null;
        _rerender(() => _busy = false);
        progress.dispose();
      } else if (mounted) {
        _rerender(() => _busy = false);
      }
    }
    if (!showResult || !mounted || run != _realignRun ||
        !identical(_doc, d)) {
      return;
    }
    pdfViewLog('v2 realign end in ${stopwatch.elapsedMilliseconds} ms: '
        '${summary?.processed} processed, ${summary?.applied} applied, '
        '${summary?.failed} failed, ${summary?.rendered} rendered, '
        'cancelled ${summary?.cancelled}');

    final body = StringBuffer();
    if (summary?.cancelled == true) {
      body.writeln(t('pdf-realign-cancelled'));
      body.writeln();
    }
    if (summary == null) {
      body.write(t('pdf-ocr-failed'));
    } else {
      body.write(t('pdf-realign-summary')
          .replaceFirst('{processed}', '${summary.processed}')
          .replaceFirst('{applied}', '${summary.applied}')
          .replaceFirst('{failed}', '${summary.failed}'));
    }
    await showSharedMessage(
      context,
      t,
      title: t('pdf-ribbon-realign'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: SelectableText(body.toString()),
        ),
      ),
    );
  }


  /// Restores the exact pre-realign pages requested by the user. The
  /// current PDF remains source 0 and each snapshot becomes an extra
  /// source of the existing page assembler.
  Future<void> _undoRealignPages(Iterable<int> requested) async {
    final d = _doc;
    if (d == null || _busy) return;
    final pages = requested
        .where(d.realignUndo.canUndoPage)
        .toSet()
        .toList();
    if (pages.isEmpty) return;
    final plan = d.realignUndo.restorePlan(pages);
    if (plan == null) return;
    _rerender(() => _busy = true);
    try {
      final extraSrcs = <Uint8List>[];
      for (final path in plan.snapshotPaths) {
        extraSrcs.add(await File(path).readAsBytes());
      }
      if (!mounted || !identical(_doc, d)) return;
      final restoredWords = <int, List<PageOcrWord>>{};
      for (final page in plan.restoredPages) {
        final backup =
            d.realignUndo.backups[d.realignUndo.pageIds[page - 1]]!;
        restoredWords[page] = cloneRealignOcrWords(backup.ocrWords);
      }
      await _applyPlan(
        plan.pages,
        extraSrcs: extraSrcs,
        label: widget.translator('pdf-realign-undo'),
        busyAlready: true,
        restoredOcrWords: restoredWords,
      );
    } catch (error) {
      pdfViewLog('v2 realign undo failed: $error');
    } finally {
      if (mounted) _rerender(() => _busy = false);
    }
  }


  Future<void> _ocrLanguages() async {
    final run = await showDialog<bool>(
      context: context,
      builder: (dialog) => OcrLanguagesDialog(
          translator: widget.translator,
          initialPackId: _ocrPackId,
          onPackChanged: _setOcrPack),
    );
    /* the run button ( and the Enter key, lot 386 ) pops a true:
       the recognition walks the moment the box closes, a close
       without a run answers nothing */
    if (run == true) await _runOcr();
  }


  Future<void> _ocrDialog(String body, {bool selectable = false}) async {
    final t = widget.translator;
    await showSharedMessage(
      context,
      t,
      title: t('pdf-ribbon-recognize-text'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: selectable ? SelectableText(body) : Text(body),
        ),
      ),
    );
  }


  /// Renders the pages of [d] as JPEGs at the chosen DPI, the pages
  /// of [pages] when the selection answers, every page otherwise.
  /// Lot 517: the re-encode of the renders walks the confined image
  /// worker, the native core answers the chosen quality and drops
  /// everything the decoder ignored ( the bytes after the EOI ),
  /// the pure Dart task of the lot 289 is gone. When the document
  /// carries marks, the annotated copy answers instead.
  Future<List<Uint8List>?> _exportJpegs(_EditorDoc d, {List<int>? pages}) async {
    final client = await _ensureClient();
    if (client == null) return null;
    var path = d.path;
    var opened = false;
    if (d.marks.count > 0) {
      final annotated = await _annotatedBytes(d);
      if (annotated != null) {
        path = '${Directory.systemTemp.path}/lestang-v2-exp-'
            '${DateTime.now().millisecondsSinceEpoch}.pdf';
        await File(path).writeAsBytes(annotated, flush: true);
        opened = await client.open(path) != null;
        if (!opened) path = d.path;
      }
    }
    try {
      final scale = _dpi / 72.0;
      final walk = pages ?? [for (var p = 1; p <= d.pageCount; p++) p];
      final jpegs = <Uint8List>[];
      for (final p in walk) {
        final raw = await client.renderJpeg(path, p, scale);
        if (raw == null) return null;
        jpegs.add(await _recompressJpeg(raw));
      }
      return jpegs;
    } finally {
      if (opened) unawaited(client.closeDoc(path));
    }
  }

  /// Lot 517: one rendered page walks the confined image worker for
  /// its re-encode: the native core answers the chosen quality, the
  /// source bytes of the render never meet a decoder of the UI
  /// process. The temp file leaves the disk once the answer rode
  /// back.
  Future<Uint8List> _recompressJpeg(Uint8List raw) async {
    final src = File('${Directory.systemTemp.path}/lestang-v2-exp-'
        '${DateTime.now().microsecondsSinceEpoch}.jpg');
    try {
      await src.writeAsBytes(raw, flush: true);
      final answer = await ImageSandboxClient.convertFile(src.path,
          options: ImageSandboxOptions(jpegQuality: _quality));
      return answer.bytes;
    } finally {
      try {
        src.deleteSync();
      } catch (_) {
        /* the temp sweep removes a file a locked answer left */
      }
    }
  }

}

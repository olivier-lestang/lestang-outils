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


  /// Lot 509: realign the current page or the selected tiles without replacing
  /// the original page. Rendering is sequential, OCR calls are parallel and
  /// every valid answer lands in memory as soon as it arrives.
  Future<void> _runRealign() async {
    final d = _doc;
    if (d == null || _busy) return;
    final client = await _ensureClient();
    if (client == null || !mounted || _busy || !identical(_doc, d)) return;
    final ocr = _ensureOcr();
    final t = widget.translator;
    final pages = ocrPagesToWalk(d.sel, d.currentPage);
    final run = ++_realignRun;
    final tracker = OcrRealignProgressTracker(pages.length);
    final progress =
        ValueNotifier<OcrRealignProgressSnapshot>(tracker.snapshot);
    final stopwatch = Stopwatch()..start();
    final walk = OcrRealignWalk(
      pages: pages,
      pageSizeOf: _pageSizeOf,
      renderScaleFactor: client.renderScaleFactor,
      render: (page, asked) => client.renderJpeg(d.path, page, asked),
      submit: (page, jpeg, onProgress) =>
          ocr.realign(page, jpeg, onProgress: onProgress),
      apply: (page, result, words) {
        if (!mounted || run != _realignRun || !identical(_doc, d)) return;
        d.ocrWords[page] = words;
        d.ocrTexts[page] = result.text;
        _rerender(() {});
      },
      cancelPool: ocr.cancelRealign,
      tracker: tracker,
      publish: () {
        if (mounted && run == _realignRun && identical(_doc, d)) {
          progress.value = tracker.snapshot;
        }
      },
      isCurrent: () =>
          mounted && run == _realignRun && identical(_doc, d),
      log: pdfViewLog,
    );
    _realignProgress = progress;
    _realignCancel = walk.cancel;
    pdfViewLog('v2 realign start: ${pages.length} page(s) of ${d.pageCount}, '
        'tiles ${_tilesSelected(d)}, pack ${_ocrPackId ?? 'socle'}');
    _rerender(() => _busy = true);

    OcrRealignWalkSummary? summary;
    try {
      summary = await walk.run();
    } catch (error) {
      pdfViewLog('v2 realign walk failed: $error');
    } finally {
      stopwatch.stop();
      if (mounted && identical(_realignProgress, progress)) {
        _realignProgress = null;
        _realignCancel = null;
        _rerender(() => _busy = false);
        progress.dispose();
      }
    }
    if (summary == null) {
      pdfViewLog('v2 realign end after ${stopwatch.elapsedMilliseconds} ms: '
          'walk error');
    } else {
      pdfViewLog('v2 realign end in ${stopwatch.elapsedMilliseconds} ms: '
          '${summary.processed} processed, ${summary.applied} applied, '
          '${summary.failed} failed, ${summary.rendered} rendered, '
          'cancelled ${summary.cancelled}');
    }
    if (!mounted || run != _realignRun || !identical(_doc, d)) return;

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


  /// Renders every page of [d] as a JPEG at the chosen DPI and
  /// re-encodes at the chosen quality in an isolate. When the
  /// document carries marks, the annotated copy answers instead.
  Future<List<Uint8List>?> _exportJpegs(_EditorDoc d) async {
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
      final raw = <Uint8List>[];
      for (var p = 1; p <= d.pageCount; p++) {
        final jpeg = await client.renderJpeg(path, p, scale);
        if (jpeg == null) return null;
        raw.add(jpeg);
      }
      return await compute(qualityTask, (raw, _quality));
    } finally {
      if (opened) unawaited(client.closeDoc(path));
    }
  }

}

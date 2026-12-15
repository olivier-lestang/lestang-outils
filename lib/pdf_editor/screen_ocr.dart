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
      /* lot 400: the render walks at 300 dpi ( 300 pixels every
         72 points ), the boxes of the words come back in the
         pixels of that render and map back to the points of
         the page */
      const pxPerPt = 300 / 72;
      /* lot 400: every answer keeps its page, the words ride the
         document at their boxes once the walk ends */
      final answers =
          <MapEntry<int, Future<List<OcrWorkerWord>?>>>[];
      for (final p in pages) {
        /* lot 397: 216 dpi, not 144: the glyphs of a scan answer the
   recognition head at their native height, the crops the 48
   pixels of the input want, instead of a doubled blur that
   drops every word under the confidence floor. Lot 399: 300 dpi,
   the top of the 200-300 dpi the doc recommends for the PDFs:
   a scan keeps its native pixels, the det boxes land near the
   48 px of the rec frame and the resize never stretches the gaps
   between the glyphs into quote strokes */
final jpeg = await client.renderJpeg(d.path, p, pxPerPt);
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
          final pw = ocrWordToPage(w, pxPerPt);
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

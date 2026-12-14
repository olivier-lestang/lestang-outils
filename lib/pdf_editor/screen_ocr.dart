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
    final pages = <int>[
      if (_tilesSelected(d))
        for (var i = 0; i < d.sel.length; i++)
          if (d.sel[i]) i + 1
      else
        d.currentPage,
    ];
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
      final answers = <Future<List<OcrWorkerWord>?>>[];
      for (final p in pages) {
        final jpeg = await client.renderJpeg(d.path, p, 2.0);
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
        answers.add(ocr.recognize(jpeg).then((words) {
          if (words != null && words.isNotEmpty) {
            pdfViewLog('v2 ocr page $p: ${words.length} words');
          }
          return words;
        }));
      }
      final done = await Future.wait(answers);
      for (final words in done) {
        if (words == null) {
          failed = true;
          break;
        }
        if (words.isEmpty) continue;
        /* lot 361: the words walk the text pipeline before the
           dialog shows them: the confidence filter drops the
           doubtful ones, the NFC composition folds the split
           diacritics, the line bands read the flow */
        wordsFound += words.length;
        final kept = ocrKeepConfident(words);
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

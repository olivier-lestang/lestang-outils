/* Lot 357: the IO block of the editor screen lives in
   this part of its library: the window class keeps its fields
   and its overrides, the private walks read them from the
   extension, nothing moves in behaviour, the main file
   breathes.
    */

part of 'screen.dart';

extension _ScreenIo on _PdfEditorScreenState {
  Future<void> _importAnnots(_EditorDoc d, {String? from}) async {
    try {
      final src = await File(from ?? d.path).readAsBytes();
      /* lot 302: the /Rotate of every page rides along, the marks
         land in the display frame the worker reports. Lot 306: the
         origin of the box of the page rides along too, a page
         drawn off the zero corner keeps its annotations in place */
      final rots = await compute(readPageRotations, src);
      final origins = await compute(readPageOrigins, src);
      final seats =
          await compute(importAnnotsTask, (src, d.sizes, rots, origins));
      /* lot 420: the threads the file carries ( the words of the
         markups, the /IRT of their replies, the sticky notes of the
         other editors ), read in the same opening */
      final notes = <PdfSeatNote>[];
      final raw = await compute(readThreadNotesTask, src);
      for (final m in raw) {
        final n = PdfSeatNote.fromMap(m);
        if (n != null) notes.add(n);
      }
      /* lot 420: a file whose only annotations are the sticky notes
         of another editor carries no mark and still opens with its
         threads, the pin of the note seats them */
      if ((seats.isEmpty && notes.isEmpty) || !mounted) return;
      _rerender(() {
        final ms = <PdfMarkModel>[];
        final nums = <int>[];
        for (final s in seats) {
          final m = s['m'] as Map<String, dynamic>;
          ms.add(PdfMarkModel(
            type: PdfMarkType.values[m['t'] as int],
            page: m['p'] as int,
            x: (m['x'] as num).toDouble(),
            y: (m['y'] as num).toDouble(),
            w: (m['w'] as num).toDouble(),
            h: (m['h'] as num).toDouble(),
            points: (m['pts'] as List)
                .whereType<num>()
                .map((e) => e.toDouble())
                .toList(),
            text: (m['txt'] as String?) ?? '',
            color: (m['c'] as num?)?.toInt() ?? 0xffdc2626,
            fontSize: (m['fs'] as num?)?.toDouble() ?? 14,
            dashed: m['d'] == 1,
            /* lot 351: the /CA of the imported annot rides back
               into the mark */
            opacity: (m['o'] as num?)?.toDouble() ?? 1.0,            align: (m['al'] as num?)?.toInt() ?? 0,
            lineSpacing: (m['lh'] as num?)?.toDouble() ?? 1.0,
            fillColor: (m['fc'] as num?)?.toInt(),
            /* lot 340: the angle of the rotation handle rides
               along, the annots of the wild writers answer 0 */
            rotation: (m['rot'] as num?)?.toInt() ?? 0,
            /* lot 312: the styled fragments of the imported
               typewriter ride along, a broken list answers the
               plain words */
            runs: runsFromMaps(
                (m['runs'] as List?)
                    ?.whereType<Map>()
                    .map((e) => Map<String, dynamic>.from(e))
                    .toList()) ??
                const [],
            imageBytes: (m['ib'] as List?)?.whereType<int>().toList(),
            imageWidth: (m['iw'] as num?)?.toInt() ?? 0,
            imageHeight: (m['ih'] as num?)?.toInt() ?? 0,
            author: (m['a'] as String?),
            created: (m['cr'] as String?),
            modified: (m['mo'] as String?),
            layerName: (m['ln'] as String?) ?? '',
            annotFlags: (m['fl'] as num?)?.toInt() ?? 4,
          ));
          nums.add(s['n'] as int);
        }
        final uids = d.marks.seedImported(ms, nums);
        /* lot 420: the seats of the annotations seat the marks ( the
           thread of an object follows it ), the roots without a
           markup ( the sticky notes of another editor ) answer -1 */
        final seatUids = <int, int>{};
        for (var i = 0; i < nums.length && i < uids.length; i++) {
          seatUids[nums[i]] = uids[i];
        }
        d.threads.restore(threadsFromSeatNotes(notes,
            markUids: seatUids, origins: origins));
        _notifyMarks();
        /* lot 332: the seeded state answers the unified history:
           the base walks onto it while no op landed, the import
           walks as a step otherwise ( a mark drawn before the
           read finished undoes first, the chronology stays
           honest ) */
        if (d.history.stepless) {
          d.history.rebase(_stepOf(d));
        } else {
          d.history.push(_stepOf(d));
        }
        pdfViewLog('v2 imported ${ms.length} annots from ${d.name}');
      });
    } catch (e) {
      pdfViewLog('v2 annot import skipped: $e');
    }
  }


  Future<void> _autosaveDraft() async {
    final d = _doc;
    if (d == null || _busy || d.marks.count == 0) return;
    if (!docHasUnsavedChanges(
      modified: d.modified,
      marksCount: d.marks.count,
      savedMarks: d.savedMarks,
    )) {
      return;
    }
    final key = '${d.path}|${d.marks.count}|${d.marks.opsCount}|'
        '${d.marks.redoCount}|${d.history.undoCount}|'
        '${d.history.redoCount}';
    if (key == _draftKey) return;
    try {
      final bytes = await _bytesForMarks(d);
      if (bytes == null) return;
      await writeDraft(draftPathOf(d.path), bytes);
      _draftKey = key;
      pdfViewLog('v2 draft saved ( ${d.marks.count} marks )');
    } catch (e) {
      pdfViewLog('v2 draft save failed: $e');
    }
  }


  Future<void> _openAnnots(_EditorDoc d) async {
    final draft = draftPathOf(d.path);
    if (await draftExists(draft)) {
      final t = widget.translator;
      final go = await showSharedConfirm(
        context,
        t,
        title: t('pdf-v2-draft-found-title'),
        message: t('pdf-v2-draft-found-body').replaceFirst('{name}', d.name),
        confirm: t('pdf-v2-draft-recover'),
        cancel: t('cancel'),
        barrierDismissible: false,
      );
      if (go == true) {
        await _importAnnots(d, from: draft);
        await deleteDraft(draft);
        pdfViewLog('v2 draft recovered for ${d.path}');
        return;
      }
      await deleteDraft(draft);
    }
    await _importAnnots(d);
  }


  /* Lot 428: [label] is the wording of the walk, the glossary key of
     the command the user just asked ( a paste, a drop, a turn, a
     move ). The unified history lands it with the state, so the
     chevron of the title bar names the step instead of counting it:
     the old road pushed every page walk with no label at all and the
     list read "Annuler 2" whatever the user had done ( Olivier saw
     it on a copy and paste of pages ). */
  /* Lot 500: the existing Insert > Image command places the photo as
     a native Stamp annotation on the current page. The new image page
     command stays separate: it builds a whole PDF page instead. */
  Future<void> _insertImageMark() async {
    final d = _doc;
    if (d == null || _busy) return;
    final f = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'Images',
          extensions: ['jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp'])]
    );
    if (f == null) return;
    _rerender(() => _busy = true);
    try {
      /* Lot 515: the import walks the pure plan of the module, the
         screen owns no codec logic anymore: JPEG quality 90, the
         ICC profile kept, the ceiling of the pages on stage, the
         core shrinks to it and never upscales. */
      final plan = importPlanForPointSizes(d.sizes);
      final decoded = await ImageSandboxClient.decodeFile(f.path,
          options: ImageSandboxOptions(
              jpegQuality: plan.quality, convertMaxSide: plan.maxSide));
      final i = d.currentPage - 1;
      if (i < 0 || i >= d.sizes.length || d.sizes[i].length < 2) {
        throw StateError('page image absente');
      }
      final pw = d.sizes[i][0], ph = d.sizes[i][1];
      if (pw <= 0 || ph <= 0 || decoded.width <= 0 || decoded.height <= 0) {
        throw StateError('dimensions image invalides');
      }
      final scale = (pw * 0.8 / decoded.width < ph * 0.8 / decoded.height)
          ? pw * 0.8 / decoded.width
          : ph * 0.8 / decoded.height;
      final w = decoded.width * scale, h = decoded.height * scale;
      d.marks.add(PdfMarkModel(
        type: PdfMarkType.image,
        page: d.currentPage,
        x: (pw - w) / 2,
        y: (ph - h) / 2,
        w: w,
        h: h,
        imageBytes: decoded.jpeg,
        imageWidth: decoded.width,
        imageHeight: decoded.height,
      ));
      d.modified = true;
      _notifyMarks();
    } catch (e) {
      pdfViewLog('v2 image annotation failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              '${widget.translator('pdf-ribbon-image-from-file')} : $e'),
        ));
      }
    } finally {
      if (mounted) _rerender(() => _busy = false);
    }
  }

  Future<void> _insertImagePage() async {
    final d = _doc;
    if (d == null || _busy) return;
    final f = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'Images',
          extensions: ['jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp'])
    ]);
    if (f == null) return;
    _rerender(() => _busy = true);
    try {
      /* Lot 515: the import walks the pure plan of the module, the
         screen owns no codec logic anymore: JPEG quality 90, the
         ICC profile kept, the ceiling of the pages on stage, the
         core shrinks to it and never upscales. */
      final plan = importPlanForPointSizes(d.sizes);
      final decoded = await ImageSandboxClient.decodeFile(f.path,
          options: ImageSandboxOptions(
              jpegQuality: plan.quality, convertMaxSide: plan.maxSide));
      final page = buildPdfImagePage(decoded.jpeg, decoded.width, decoded.height);
      await _applyPlan(
        insertDocPlan(identityPlan(d.pageCount), d.sel, 1),
        extraSrcs: [page],
        label: kOpPageInsert,
        busyAlready: true,
      );
    } catch (e) {
      pdfViewLog('v2 image page failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              '${widget.translator('pdf-ribbon-image-page')} : $e'),
        ));
      }
    } finally {
      if (mounted) _rerender(() => _busy = false);
    }
  }

  Future<void> _applyPlan(List<PageRef> plan,
      {List<Uint8List>? extraSrcs,
      String label = '',
      bool busyAlready = false,
      Map<int, List<PageOcrWord>>? restoredOcrWords}) async {
    final d = _doc;
    if (d == null || (_busy && !busyAlready)) return;
    final previousRealign = d.realignUndo;
    final previousOcrWords = _copyOcrWordsForHistory(d.ocrWords);
    if (plan.isEmpty) {
      pdfViewLog('v2 page op refused: the plan is empty');
      return;
    }
    _rerender(() => _busy = true);
    try {
      final srcs = [
        await File(d.path).readAsBytes(),
        ...?extraSrcs,
      ];
      /* lot 307: the assembly answers on the stage isolate, the
         engine of pdfrx walks its own worker for the pdfium calls
         ( a compute isolate refused the Flutter init of the task
         after the pdfrx 3.2.0 upgrade ) */
      final bytes = await assemblePagesTask((
        srcs,
        [for (final e in plan) [e.doc, e.page, e.rotation]],
      ));
      final tmp = File('${Directory.systemTemp.path}/lestang-v2-edit-'
          '${DateTime.now().millisecondsSinceEpoch}.pdf');
      await tmp.writeAsBytes(bytes, flush: true);
      final client = await _ensureClient();
      final w = client == null ? null : await client.open(tmp.path);
      if (w == null) {
        pdfViewLog('v2 page op refused by the worker: ${tmp.path}');
        return;
      }
      unawaited(client?.closeDoc(d.path));
      if (!mounted) return;
      _rerender(() {
        _pageCache.removeWhere((k) => k.startsWith('${d.path}|'));
        /* Lot 511: follow the same plan for the selectable OCR layer.
           A restored snapshot page receives its saved words; an ordinary
           page keeps its words only when the plan does not rotate it. */
        final nextOcrWords = <int, List<PageOcrWord>>{};
        for (var i = 0; i < plan.length; i++) {
          final e = plan[i];
          final restored = restoredOcrWords?[i + 1];
          if (restored != null) {
            nextOcrWords[i + 1] = cloneRealignOcrWords(restored);
            continue;
          }
          if (e.doc != 0 || normRotation(e.rotation) != 0 ||
              e.page < 1 || e.page > d.pageCount) {
            continue;
          }
          final words = previousOcrWords[e.page];
          if (words != null) {
            nextOcrWords[i + 1] = cloneRealignOcrWords(words);
          }
        }
        d.ocrWords
          ..clear()
          ..addAll(nextOcrWords);
        d.realignUndo = previousRealign.remap(plan);
        /* lot 302: the marks of a page whose plan entry wears a
           rotation follow the quarter turn of the display, before
           the remap renames their page: the sizes of the worker
           were captured above, they are the display sizes of the
           page BEFORE the turn. The entries of the plan always
           carry the delta of THIS operation ( every plan walks
           out of identityPlan ), an identity entry reads 0. */
        for (final e in plan) {
          final r = normRotation(e.rotation);
          if (e.doc != 0 || r == 0) continue;
          final i = e.page - 1;
          if (i < 0 || i >= d.sizes.length || d.sizes[i].length < 2) {
            continue;
          }
          d.marks.rotatePageDisplay(
              e.page, r, d.sizes[i][0], d.sizes[i][1]);
        }
        /* lot 311: the faithful remap, every occurrence of a page
           of the plan owns its marks ( the first moves, a paste
           or a duplicate lands fresh copies on the others ), the
           legacy first-wins map left the pasted pages empty */
        d.marks.remapPagesOfPlan(plan);
        /* lot 359: the lock follows the file the tab holds */
        d.lock?.release();
        d.lock = FileWriteLock.acquire(tmp.path);
        d.path = tmp.path;
        d.pageCount = w.pageCount;
        d.sizes = w.sizes;
        d.sizeLabel = _sizeLabel(bytes.length);
        d.sel = List.filled(w.pageCount, false);
        d.currentPage = d.currentPage.clamp(1, w.pageCount);
        d.modified = true;
        _syncFromDoc();
      });
      pdfViewLog('v2 page op applied: ${w.pageCount} pages');
      /* lot 332: the state AFTER the plan lands as one step of
         the unified history, the file and the marks ride
         together, a refused or failed plan never lands a step */
      d.history.push(_stepOf(d), label: label);
    } catch (e) {
      pdfViewLog('v2 page op failed: $e');
    } finally {
      if (mounted) _rerender(() => _busy = false);
    }
  }


  Map<int, List<PageOcrWord>> _copyOcrWordsForHistory(
      Map<int, List<PageOcrWord>> source) => {
        for (final e in source.entries)
          e.key: cloneRealignOcrWords(e.value),
      };


  void _restoreOcrWords(
      _EditorDoc d, Map<int, List<PageOcrWord>> source) {
    d.ocrWords
      ..clear()
      ..addAll(_copyOcrWordsForHistory(source));
  }


  PageSnapshot _stepOf(_EditorDoc d) => PageSnapshot(
        path: d.path,
        marks: [for (final m in d.marks.marks) m.cloneMark()],
        selection: List.of(d.sel),
        currentPage: d.currentPage,
        savedMarks: d.savedMarks,
        modified: d.modified,
        temp: isEditTempFile(d.path),
        ocrWords: _copyOcrWordsForHistory(d.ocrWords),
        realignUndo: d.realignUndo,
      );


  void _restoreInPlace(_EditorDoc d, PageSnapshot snap) {
    d.marks.restore([for (final m in snap.marks) m.cloneMark()]);
    d.sel = List.of(snap.selection);
    d.currentPage = snap.currentPage.clamp(1, d.pageCount);
    d.modified = snap.modified;
    d.savedMarks = snap.savedMarks;
    _restoreOcrWords(d, snap.ocrWords);
    d.realignUndo = snap.realignUndo;
    _syncFromDoc();
  }


  Future<void> _restorePageStep(_EditorDoc d, PageSnapshot snap) async {
    _rerender(() => _busy = true);
    try {
      await _restoreSnapshot(d, snap);
    } catch (e) {
      pdfViewLog('v2 page undo failed: $e');
    } finally {
      if (mounted) _rerender(() => _busy = false);
    }
  }


  Future<void> _restoreSnapshot(_EditorDoc d, PageSnapshot snap) async {
    final oldPath = d.path;
    final byteCount = await File(snap.path).length();
    final client = await _ensureClient();
    final w = client == null ? null : await client.open(snap.path);
    if (w == null) {
      pdfViewLog('v2 page undo refused by the worker: ${snap.path}');
      return;
    }
    unawaited(client?.closeDoc(oldPath));
    if (!mounted) return;
    _rerender(() {
      _pageCache.removeWhere((k) => k.startsWith('$oldPath|'));
      d.marks.restore([for (final m in snap.marks) m.cloneMark()]);
      /* lot 359: the lock follows the file the tab holds */
      d.lock?.release();
      d.lock = FileWriteLock.acquire(snap.path);
      d.path = snap.path;
      d.pageCount = w.pageCount;
      d.sizes = w.sizes;
      d.sizeLabel = _sizeLabel(byteCount);
      d.sel = List.of(snap.selection);
      d.currentPage = snap.currentPage.clamp(1, w.pageCount);
      d.modified = snap.modified;
      d.savedMarks = snap.savedMarks;
      _restoreOcrWords(d, snap.ocrWords);
      d.realignUndo = snap.realignUndo;
      _syncFromDoc();
    });
  }


  Future<void> _extractSelectedPages() async {
    final d = _doc;
    if (d == null || _busy) return;
    /* lot 355: the protected files answer an honest no, the
       complete rewrite cannot recalculate the encryption */
    if (d.isProtected) {
      await _protectedSaveRefused();
      return;
    }
    final t = widget.translator;
    final plan = extractPlan(identityPlan(d.pageCount), d.sel);
    try {
      final src = await File(d.path).readAsBytes();
      /* lot 307: the stage isolate, never compute ( see the
         _applyPlan walk above ) */
      final bytes = await assemblePagesTask((
        [src],
        [for (final e in plan) [e.doc, e.page, e.rotation]],
      ));
      /* lot 324: the extract signs its own name the way the save
         does: the engine of the assembly never answers PDFium
         anymore, the words of the original cross untouched.
         Lot 348: the signature rides a COMPLETE rewrite, the
         answer holds one xref stream, no /Prev chain, and the
         second /ID regenerates */
      final signed = await compute(
          saveRewriteTask, (bytes, pdfAnnotDateTz(DateTime.now())));
      await _saveBytes(
          '${d.name}-${t('pdf-pages-selection')}.pdf', signed);
    } catch (e) {
      pdfViewLog('v2 extract failed: $e');
    }
  }


  /// Lot 635: true when at least one opaque redaction box rides the
  /// document. Every output road asks [_bytesForMarks], so a redacted
  /// page is rasterized instead of travelling as a removable annotation.
  bool _hasRedactionMarks(_EditorDoc d) =>
      d.marks.marks.any((m) => m.type == PdfMarkType.redact);

  /// The bytes of the marks for save, export, print and autosave.
  /// A redaction refuses a protected or signed source: an incremental
  /// update would keep the original content reachable in /Prev.
  Future<Uint8List?> _bytesForMarks(_EditorDoc d) async {
    if (!_hasRedactionMarks(d)) return _annotatedBytes(d);
    if (d.isProtected || needsIncrementalSave(d.sigStatus, d.certified)) {
      throw StateError(
          'redaction refused for a protected or signed document');
    }
    return _redactedBytes(d);
  }

  /// Bakes every mark into a temporary PDF, renders each page that
  /// carries a redaction at the OCR raster scale, replaces those pages
  /// with their JPEG and finishes with a COMPLETE rewrite. The old page
  /// objects become unreachable, so the original text cannot be recovered
  /// from an incremental revision of the answer.
  Future<Uint8List> _redactedBytes(_EditorDoc d) async {
    final stamped = await _annotatedBytes(d);
    if (stamped == null) {
      throw StateError('redaction could not stamp the marks');
    }
    final client = await _ensureClient();
    if (client == null) {
      throw StateError('redaction has no render worker');
    }
    final tmp = File('${Directory.systemTemp.path}/lestang-v2-edit-redact-'
        '${DateTime.now().microsecondsSinceEpoch}.pdf');
    var opened = false;
    try {
      await tmp.writeAsBytes(stamped, flush: true);
      final w = await client.open(tmp.path);
      if (w == null) {
        throw StateError('the redacted temporary document was refused');
      }
      opened = true;
      final pages = <int>{
        for (final m in d.marks.marks)
          if (m.type == PdfMarkType.redact) m.page,
      }.toList()..sort();
      final replacements = <List<dynamic>>[];
      for (final page in pages) {
        final size = page >= 1 && page <= w.sizes.length &&
                w.sizes[page - 1].length >= 2
            ? w.sizes[page - 1]
            : _pageSizeOf(page);
        final jpeg = await client.renderJpeg(
            tmp.path, page, ocrRasterScale(size[0], size[1]),
            annotations: true);
        if (jpeg == null) {
          throw StateError('redaction page $page has no render');
        }
        final dimensions = pdfJpegSize(jpeg);
        if (dimensions == null || dimensions.length < 2) {
          throw StateError('redaction page $page has no JPEG dimensions');
        }
        replacements.add(<dynamic>[
          page,
          jpeg,
          dimensions[0],
          dimensions[1],
          size[0],
          size[1],
          sha256.convert(jpeg).toString(),
          true,
        ]);
      }
      if (replacements.isEmpty) {
        throw StateError('redaction has no page to replace');
      }
      final replaced = await compute(replacePdfPagesWithJpegTask,
          (stamped, replacements));
      /* Lot 635: the complete rewrite is the security boundary. It
         drops the unreachable original streams instead of appending an
         incremental /Prev layer that a reader could still follow. */
      final rewritten = await compute(saveRewriteTask,
          (replaced, pdfAnnotDateTz(DateTime.now())));
      return rewritten;
    } finally {
      if (opened) await client.closeDoc(tmp.path);
      try {
        await tmp.delete();
      } catch (_) {
        /* the temp sweep removes a file a locked answer left */
      }
    }
  }

  Future<Uint8List?> _annotatedBytes(_EditorDoc d) async {
    /* lot 420: the comments of the tab write themselves in the file
       with its marks, the empty roots of a composer that was never
       sent alone stay out ( a ghost annotation never lands ), and a
       tab that holds only threads still saves them */
    final threads = [
      for (final t in d.threads.threads)
        if (threadWorthSaving(t)) t,
    ];
    if (d.marks.count == 0 && threads.isEmpty) return null;
    final src = await File(d.path).readAsBytes();
    /* lot 302: the /Rotate of every page of the file on disk, the
       annotations write themselves in the unrotated user space.
       Lot 306: the origin of the box of the page translates the
       walk, a page drawn off the zero corner keeps its marks in
       place */
    final rots = await compute(readPageRotations, src);
    final origins = await compute(readPageOrigins, src);
    final annots = annotsFromMarks(d.marks.marks, d.sizes,
        author: _author,
        /* lot 300: the localized name of the tool rides as the
           /Subj of the annotation, the comment lists of the
           readers show it */
        subjectOf: (type) => widget.translator(markToolKey(type)),
        rotations: rots,
        origins: origins,
        /* lot 420: the roots and the replies of the comments ride
           the same update, /IRT chains the messages */
        threads: threads);
    if (annots.isEmpty) return null;
    /* lot 311: the idempotent save, the task reads every seat of
       the source itself and drops them all before the marks
       write back ( ours of a previous save, the ones of a third
       party, the ones a pasted page baked in ): a save on a save
       never doubles an annotation again. Lot 313: the fonts of
       the wide runs load on the root isolate, the task shapes
       the pieces and embeds the subsets */
    final assets = await _wideFontAssets(annots);
    return compute(stampAnnotsSaveTask, (
      src,
      [for (final a in annots) a.toMap()],
      assets,
    ));
  }


  Future<Map<String, Uint8List>> _wideFontAssets(
      List<PdfAnnot> annots) async {
    final keys = <String>{};
    for (final a in annots) {
      for (final r in a.runs ?? const <Map<String, dynamic>>[]) {
        final tx = r['tx'];
        if (tx is! String) continue;
        for (final cp in tx.runes) {
          if (cp == 0x0a || pdfCp1252(cp) >= 0) continue;
          final k = PdfTextEncoder.familyOf(cp);
          if (k != null) keys.add(k);
        }
      }
    }
    final out = <String, Uint8List>{};
    for (final k in keys) {
      try {
        final data = await rootBundle.load('assets/fonts/$k.ttf');
        final bytes = data.buffer
            .asUint8List(data.offsetInBytes, data.lengthInBytes);
        /* lot 314: the license of the font reads before the save:
           the fsType field of its OS/2 table decides, a font that
           forbids the embedding never rides the PDF, the run
           keeps its gap and the log tells the law */
        if (!PdfTtfFont.parse(k, bytes).embeddingAllowed) {
          pdfViewLog('v2 font embedding restricted: $k ( the '
              'license refuses, the wide runs keep their gap )');
          continue;
        }
        out[k] = bytes;
      } on PdfFontException {
        pdfViewLog('v2 font broken: $k ( the wide runs keep their '
            'truth in /RC, the appearance leaves a gap )');
      } catch (_) {
        pdfViewLog('v2 font asset missing: $k ( the wide runs keep '
            'their truth in /RC, the appearance leaves a gap )');
      }
    }
    return out;
  }


  Future<void> _saveBytes(String suggestedName, Uint8List bytes,
      {bool adoptName = false, bool follow = false}) async {
    final d = _doc;
    if (d == null || _busy) return;
    _rerender(() => _busy = true);
    try {
      /* lot 359: the write and the rename of its atom walk free
         of the held handle, the lock comes back with the file
         the tab holds after */
      d.lock?.release();
      d.lock = null;
      final dest = await saveBytesAs(suggestedName, bytes);
      if (dest != null) {
        pdfViewLog('v2 save: ${d.path} -> $dest');
        /* lot 321: a save tells the draft its work is done, the
           next edit starts a new story */
        unawaited(deleteDraft(draftPathOf(d.path)));
        _draftKey = null;
        if (mounted) {
          _rerender(() {
            d.modified = false;
            d.savedMarks = d.marks.count;
            if (adoptName) {
              /* the basename of the chosen file drops its .pdf:
                 the title bar adds it back, the plan of the next
                 save suggests the bare name */
              final slash = dest.lastIndexOf(Platform.pathSeparator);
              var base = slash >= 0 ? dest.substring(slash + 1) : dest;
              final dot = base.toLowerCase().lastIndexOf('.pdf');
              if (dot > 0 && dot == base.length - 4) {
                base = base.substring(0, dot);
              }
              if (base.isNotEmpty) d.name = base;
            }
          });
        }
        /* lot 363: the save that saves the tab: the file the user
           chose becomes the file of the tab ( the refonte of the
           lot 326 ), the worker reopens it, the cache of the old
           path drops, the recents welcome the new home. The
           exports never walk this road, the temps of the old
           story stay for the purge of the next start */
        if (follow && dest != d.path) {
          final old = d.path;
          final client = await _ensureClient();
          final wdoc = client == null ? null : await client.open(dest);
          if (wdoc != null && mounted) {
            final reachable = await File(old).exists();
            unawaited(_client?.closeDoc(old));
            _rerender(() {
              d.path = dest;
              _pageCache.removeWhere((k) => k.startsWith('$old|'));
              d.strandedFrom = strandedFromOf(old, dest, reachable);
            });
            _remember(dest);
            pdfViewLog('v2 save follows: $old -> $dest');
          } else {
            pdfViewLog('v2 save follow refused by the worker: $dest');
          }
        }
      }
    } catch (e) {
      pdfViewLog('v2 save failed: $e');
      if (mounted) {
        await showSharedMessage(
          context,
          widget.translator,
          title: widget.translator('pdf-save-failed'),
          message: '${widget.translator('pdf-save-failed-text')}\n\n$e',
        );
      }
    } finally {
      /* lot 362: the lock comes back on the file the tab holds,
         whatever the road of the save answered ( the rename of
         the atomic write orphaned the old handle, a cancelled or
         failed write never drops the seat silently ), a refused
         re-acquisition answers the read only badge and wakes the
         probe again. Lot 366: the ask walks the polite road, the
         fresh bytes of the rename meet the antivirus pass */
      if (!kIsWeb && _docs.contains(d)) {
        d.lock = await FileWriteLock.acquirePatiently(d.path);
        d.readOnly = d.lock == null;
        d.freed = false;
        if (mounted) _rerender(_syncFromDoc);
      }
      if (mounted) _rerender(() => _busy = false);
    }
  }

}

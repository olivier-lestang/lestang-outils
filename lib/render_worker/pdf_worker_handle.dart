/* Request handling for the confined PDF worker.
   This textual part keeps the handler in the same library as its private
   context and helpers; it is not compiled as a separate module. */

part of 'pdf_worker_main.dart';

extension _PdfWorkerHandle on _PdfWorkerContext {
  Future<Map<String, dynamic>> handle(Map<String, dynamic> r) async {
    /* lot 229: the version of the channel rides every request, a
       parent from a newer build reads its error instead of a
       silent mismatch ( the pair ships inside one binary, the
       number tells a mixed run in the log ) */
    final v = r['v'];
    if (v is int && v > channelProtocolVersion) {
      return {'ok': false, 'error': 'protocol version'};
    }
    final cmd = r['cmd'];
    if (cmd == 'ping') return {'ok': true, 'pong': true};
    if (cmd == 'open') {
      final path = r['path'];
      if (path is! String) return {'ok': false, 'error': 'no path'};
      /* lot 225: the password of an encrypted file rides the open
         request, the worker never asks the user, the parent owns
         the dialog and the retries */
      final pass = r['pass'];
      /* lot 474: the password rides a sidecar of raw bytes, read and
         deleted here, its buffer wiped. The legacy 'pass' field of an
         older parent stays read, and nothing of either walks a log. */
      final secret = readOpenSecret(r, inDir.path);
      /* lot 255: a foreign producer can write the /Type of a page
         as a literal string ( PDF-XChange 11 does on its annotated
         pages ): pdfium rejects the whole dictionary, the page
         answers the default size and never renders. The copy of
         the sandbox rides the repair BEFORE the open, the file of
         the user never changes, and a page that reads right the
         first time asks no retry and no stale cache */
      /* lot 462: the bytes of the copy are read ONCE. The repair and
         the skeleton walked two reads of the same file: on the 173 MB
         files of Foxit that is 346 MB through the heap of a child
         confined to its job, before the parse and the core */
      final tRead = DateTime.now();
      var all = File(path).readAsBytesSync();
      final repaired = repairPageTypeStrings(all);
      if (repaired != null) {
        File(path).writeAsBytesSync(repaired);
        all = repaired;
        wlog('lot 255: the page types of $path read repaired');
      }
      wlog('lot 462: the read of $path took '
          '${DateTime.now().difference(tRead).inMilliseconds} ms '
          '( ${(all.length / 1048576).toStringAsFixed(1)} MB )');
      /* lot 367: the crypt report rides the open answer, computed
         on the skeleton BEFORE a decrypted copy rewrites it */
      Map<String, dynamic>? crypt;
      String? skel;
      /* lot 413: the /Encrypt of the skeleton is parsed ONCE and its
         password checked ONCE. The report cost four checks ( the user
         entry twice, the owner entry, then the file key again ) and
         the refusal below two more, and each of them is a whole
         algorithm 2.B on an R6 or an AES-GCM file: a second of AES at
         every open. The report and the paths below share this one. */
      EncryptInfo? encOpen;
      PasswordCheck? checkOpen;
      final pwOpen = secret ?? (pass is String ? pass : '');
      final tReport = DateTime.now();
      try {
        skel = skeletonOfBytes(all, path: path, log: wlog);
        encOpen = parseEncrypt(skel);
        final e = encOpen;
        if (e != null) {
          final check = checkPasswordOf(e, pwOpen);
          checkOpen = check;
          crypt = cryptReport(e, pwOpen, check);
          /* lot 368: a signed file answers it; the signature covers
             the encrypted original, not a decrypted copy */
          crypt['signed'] = skel.contains('/ByteRange');
          final schemeRead = crypt['scheme'];
          wlog('lot 413: the report of $path took '
              '${DateTime.now().difference(tReport).inMilliseconds} ms '
              '( $schemeRead, one check )');
        }
      } catch (_) {
        crypt = null;
      }
      /* lot 412: the copy of a file this worker already decrypted carries
         no /Encrypt any more, so its own skeleton answers "unprotected":
         the report of the ciphertext it came from rides every later open
         of that copy ( the AES-GCM file of the 15/12 read "Non protégé"
         on its second open ). */
      crypt ??= encState[path]?.crypt;
      /* lot 412: some opens are a dead end pdfium walks anyway, and the
         walk is slow: 7.2 s for a probe without a password, 5.8 s with
         the right one, 55 ms on the copy once cleared ( measured on the
         AES-GCM file of the 15/12 ). [pdfiumHopeless] names them. */
      final hopeless = pdfiumHopeless(crypt, pass is String ? pass : null);
      if (hopeless) {
        wlog('lot 412: pdfium is not asked for $path ( '
            '${crypt?['scheme']} ), the core answers instead');
      }
      final t0 = DateTime.now();
      /* lot 434: every path that answers an open now answers the same
         shape, and the measure of the core path ( lot 413 ) rides it.
         The three paths that walk the core ( the memory pass of the
         lot 433, the file pass of the lot 405, the bytes pass of the
         lot 367 ) return early, and the line that measured them sat
         AFTER their return: on this machine the only durations the log
         ever carried were the ones of the opens that FAILED. */
      Map<String, dynamic> answerOpen(
          PdfDocument doc, DateTime since, String how,
          {Uint8List? renderBytes, String? renderPassword}) {
        final previous = docs.remove(path);
        if (!identical(previous, doc)) {
          Object? failure;
          try {
            previous?.dispose();
          } catch (e) {
            failure = e;
          }
          try {
            portableRender.remember(path,
                bytes: renderBytes,
                password: renderPassword ?? pwOpen);
          } catch (e) {
            failure ??= e;
          }
          if (failure != null) {
            doc.dispose();
            throw failure;
          }
        }
        docs[path] = doc;
        wlog('lot 413: the core path of $path answered in '
            '${DateTime.now().difference(since).inMilliseconds} ms '
            '( $how )');
        return {
          'ok': true,
          'doc': WorkerDoc(path, doc.pages.length, [
            for (final p in doc.pages) [p.width, p.height],
          ], crypt: crypt).toMap(),
        };
      }

      try {
        if (hopeless) {
          throw const _PdfiumSkipped(
              'the core owns this open, pdfium was not asked');
        }
        final doc = await PdfDocument.openFile(path,
            passwordProvider: pwOpen.isNotEmpty
                ? createSimplePasswordProvider(pwOpen)
                : null);
        wlog('lot 412: pdfium answered $path in '
            '${DateTime.now().difference(t0).inMilliseconds} ms');
        /* the password validates the /U and /O entries of the
           report but never rides the answer */
        return answerOpen(doc, t0, 'direct file');
      } catch (e) {
        if (e is! _PdfiumSkipped) {
          wlog('lot 412: pdfium refused $path after '
              '${DateTime.now().difference(t0).inMilliseconds} ms ( $e )');
        }
        /* lot 367: an encrypted file whose password validates ( or whose
           user password is empty ) that pdfium still refuses: the
           sandbox copy is decrypted in place by the crypt panel and the
           open retries on the clear copy. The file of the user never
           changes, only the sandbox copy walks here. lot 390: the list
           of schemes the note used to carry is gone, and rightly so: no
           scheme reads differently here, every stream of every one of
           them goes through the per-object key of algorithm 3.1 since
           the lot 381 ( the reading that kept an AES-256 file out of
           the derivation is dead, so it has no branch to describe ). */
        if (skel != null) {
          final tCore = DateTime.now();
          var opens = false;
          try {
            /* lot 413: the dictionary and the check of the report above
               answer here, no second parse and no second 2.B */
            final enc = encOpen;
            final pw = pwOpen;
            final check = checkOpen;
            opens = check != null && (check.userOk || check.ownerOk);
            /* lot 411: the SESSION of the core derives the file key from
               the password and KEEPS it. The isolate holds a handle, never
               a key: the derivation of the lots 369-405 that answered the
               key to Dart is now the account of a password, not a secret
               the heap carries for the whole session.
               A runner that carries no session ( a build of the lots
               before, the CI runner, the web target ) answers null here
               and the worker keeps fileKeyOf, exactly as it did. */
            /* lot 413: a password the check already refused opens no
               session, the core would walk the very same 2.B to answer
               null, and the key of the check is the one below */
            final fk = check?.fileKey;
            /* lot 432: the check above emptied the dictionary and walked
               2.B, so its file key IS the key of the session. Adopting it
               pays the derivation once; the password stays for a key the
               check left empty and for a core older than this lot. */
            final session = (enc != null && opens)
                ? (adoptCryptSession(enc, fk) ?? openCryptSession(enc, pw))
                : null;
            /* lot 494: the report says whether the OS really locked the
               pages of the key, not only that the core asked for it. */
            if (crypt != null && session != null) {
              crypt['keyLocked'] = session.keyLocked;
            }
            if (opens && session == null) {
              /* lot 431: the core names the exception it trapped, if any: a
                 refused argument and a thrown std::string used to read the
                 same from here */
              final why = cryptCoreLastError();
              if (why != null) wlog('crypt core: $why');
            }
            if (enc != null && (session != null || fk != null)) {
              /* lot 405: the pass works FILE TO FILE when the native export
                 resolves. The ciphertext is not lost, it moves: the sandbox
                 copy is RENAMED to <path>.cipher, the core reads it and
                 writes the clear copy to <path>, and encState keeps the
                 path for the signature check ( the /ByteRange digest covers
                 the ciphertext, see verify_encrypted ). Dart never holds the
                 document, and a 500 MB scan holds two buffers in the core
                 instead of four. */
              final cipherPath = '$path.cipher';
              final filePass = nativePdfFilePass();
              final core = session;
              /* lot 433: the CLEAR copy no longer touches the disk when the
                 core answers it in memory. The ciphertext leaves the path
                 ( renamed <path>.cipher, kept for the signature check ) and
                 the clear bytes go straight to pdfium. A core older than
                 this lot, a refused pass or a pdfium that will not take the
                 bytes falls through to the file pass below, which logs its
                 own line: the fallback keeps the document open, never the
                 promise. */
              if (core != null) {
                try {
                  final cipher = File(cipherPath);
                  if (cipher.existsSync()) cipher.deleteSync();
                  File(path).renameSync(cipherPath);
                  final tMem = DateTime.now();
                  /* lot 462: the clear of the whole file walked the
                     core without a word before it: the run of the
                     17/12 timed out at 87 s on the AES-GCM file of
                     173 MB and the log could not say where the time
                     went ( the report of the skeleton took 250 ms ) */
                  wlog('lot 462: the core clear of $path starts '
                      '( ${(File(cipherPath).lengthSync() / 1048576)
                          .toStringAsFixed(1)} MB, ${enc.scheme.name} )');
                  final clear = cryptSessionClearBytes(core, cipherPath);
                  /* lot 434: the core and pdfium are two costs, and the
                     line below used to add them into one number */
                  final tDec =
                      DateTime.now().difference(tMem).inMilliseconds;
                  if (clear != null && clear.allClear) {
                    final tRead = DateTime.now();
                    try {
                      final doc = await PdfDocument.openData(clear.bytes,
                          sourceName: path);
                      encState[path] = WorkerEncState(enc, cipherPath,
                          session: core, crypt: crypt);
                      wlog('lot 433: the clear copy of $path stayed in '
                          'memory ( ${clear.bytes.length} bytes, '
                          '${enc.scheme.name}, the core cleared them in '
                          '$tDec ms, pdfium read them in '
                          '${DateTime.now().difference(tRead).inMilliseconds} '
                          'ms, no clear file )');
                      return answerOpen(doc, tCore, 'memory, no clear file',
                          renderBytes: clear.bytes, renderPassword: '');
                    } catch (e) {
                      wlog('lot 433: pdfium refused the clear bytes of '
                          '$path ( $e ), the file pass answers');
                    }
                  } else if (clear != null) {
                    wlog('lot 433: the memory pass of $path did not clear '
                        'every stream, the file pass answers');
                  }
                  /* the ciphertext goes back where it came from: the file
                     pass below reads it and writes its own copy */
                  try {
                    File(cipherPath).renameSync(path);
                  } catch (_) {
                    /* the file pass answers its own error */
                  }
                } catch (e) {
                  wlog('lot 433: the memory pass failed on $path ( $e )');
                  try {
                    if (!File(path).existsSync() &&
                        File(cipherPath).existsSync()) {
                      File(cipherPath).renameSync(path);
                    }
                  } catch (_) {
                    /* the file pass answers its own error */
                  }
                }
              }
              var done = false;
              if (core != null || (filePass != null && fk != null)) {
                try {
                  final cipher = File(cipherPath);
                  if (cipher.existsSync()) cipher.deleteSync();
                  File(path).renameSync(cipherPath);
                  final r = core != null
                      ? core.decryptFile(cipherPath, path)
                      : filePass!(enc, fk!, cipherPath, path);
                  if (r != null && r.wrote && r.allClear) {
                    encState[path] = WorkerEncState(enc, cipherPath,
                        session: core, crypt: crypt);
                    done = true;
                    wlog('lot 405: the sandbox copy of $path was decrypted in '
                        'place, file to file ( scheme ${enc.scheme.name} )');
                    if (core != null) {
                      wlog('lot 411: the key of $path lives in the core, the '
                          'Dart heap never held it');
                    }
                  } else {
                    /* nothing usable was written: a refusal writes nothing,
                       a failed write may leave a partial file. The ciphertext
                       goes back where it came from, the bytes pass below
                       reads it */
                    try {
                      final out = File(path);
                      if (out.existsSync()) out.deleteSync();
                      cipher.renameSync(path);
                    } catch (_) {
                      /* the bytes pass below answers its own error */
                    }
                    if (r != null) {
                      wlog('lot 405: the file pass refused $path, the bytes '
                          'pass answers');
                    }
                  }
                } catch (e) {
                  wlog('lot 405: the file pass failed on $path ( $e )');
                  try {
                    final out = File(path);
                    if (out.existsSync()) out.deleteSync();
                    File(cipherPath).renameSync(path);
                  } catch (_) {
                    /* the bytes pass below answers its own error */
                  }
                }
              }
              /* lot 411: a session that could not write the copy leaves at
                 once, its key with it. The bytes pass below walks the C++
                 core again ( lot 612: no key is ever derived in Dart ),
                 so the next open of that document walks the core again. */
              if (!done) core?.close();
              /* lot 412: the file pass that WROTE the clear copy answers
                 HERE. The block of the lot 405 only logged its success and
                 fell through to the refusal below: the caller saw "no
                 password" on a copy that was already clear, the tab said
                 the file was unprotected, and the next open of that same
                 copy asked nothing at all ( the rewritten copy carries no
                 /Encrypt any more ). */
              if (done) {
                try {
                  final doc = await PdfDocument.openFile(path);
                  return answerOpen(
                      doc, tCore, 'file pass, the copy is clear',
                      renderPassword: '');
                } catch (e) {
                  wlog('lot 412: the clear copy of $path still refuses '
                      'the open ( $e )');
                  /* a clear copy pdfium still refuses: the ciphertext
                     goes back where it came from and the session leaves
                     with it, so the next open starts from the state this
                     one started from */
                  encState.remove(path)?.close();
                  try {
                    final out = File(path);
                    if (out.existsSync()) out.deleteSync();
                    File(cipherPath).renameSync(path);
                  } catch (_) {
                    /* the refusal below answers the error of the open */
                  }
                }
              }
              /* lot 413: the key of the check, never a second
                 derivation of the same password */
              final bfk = done ? null : fk;
              if (!done && bfk != null) {
                /* lot 391: ONE read of the sandbox copy. The bytes served the
                   pass, and the signature state ( which needs the CIPHERTEXT )
                   read the same file a second time: a second copy of the
                   document sat in the heap while the decrypted one went
                   back to the disk. */
                final orig = File(path).readAsBytesSync();
                final res = decryptPdfBytes(enc, bfk, orig);
                /* all or nothing: only a copy whose every stream was
                   cleared is written back and reopened without the
                   password; otherwise pdfium already refused with the
                   password and the refusal below answers */
                if (res.allStreamsClear) {
                  /* lot 372: keep the original ciphertext before the
                     in-place rewrite, the signatures of an encrypted
                     file verify on it ( the /Contents strings get
                     decrypted at verify time, see verify_encrypted ).
                     lot 405: it lands next to the copy as the file pass
                     would have left it, so one reader serves both. */
                  try {
                    File(cipherPath).writeAsBytesSync(orig, flush: false);
                    encState[path] = WorkerEncState(enc, cipherPath,
                        fk: bfk, crypt: crypt);
                  } catch (_) {
                    encState.remove(path)?.close();
                  }
                  File(path).writeAsBytesSync(res.bytes);
                  wlog('lot 367: the sandbox copy of $path was decrypted in '
                      'place ( scheme ${enc.scheme.name}, ${res.engine} )');
                  final doc = await PdfDocument.openFile(path);
                  return answerOpen(
                      doc, tCore, 'bytes pass, the copy is clear',
                      renderPassword: '');
                } else if (res.engine != 'native') {
                  /* lot 391: the engines of the lots before ( 'dart',
                     'native+dart', 'dart-after-native-veto' ) traced a
                     Dart pass here. Lot 612 left 'native' the only answer
                     of decryptPdfBytes, so this trace is the guard of a
                     pass that never walks, not the road. */
                  wlog('lot 391: the pass refused $path ( ${res.engine} )');
                }
              }
            }
          } catch (_) {
            /* the decrypted retry never masks the original error */
          }
          /* lot 434: only a core path that answered NOTHING reaches
             this line; the ones that answer measure themselves in
             answerOpen, before their return.
             lot 435: and only when a session was asked. A probe without
             a password opens no session and walks none of the three
             paths, so the line announced "answered nothing" on every
             probe of every protected document, which reads like a
             refusal of the core where nothing was ever asked of it (
             the log of the 16/12 carried one per document, 0 ms ). */
          if (opens) {
            wlog('lot 413: the core path of $path answered nothing in '
                '${DateTime.now().difference(tCore).inMilliseconds} ms');
          }
        }
        /* lot 353: the refusal answers its reason, a protected
           document alone wears the mask of a password, the
           parent never asks the password of a broken file;
            lot 373: 'locked' for a certificate-locked file */
        var reason = 'broken';
        try {
          /* lot 413: the skeleton of this open answers again, the copy
             walked back to its ciphertext carries the same bytes */
          final s = skel;
          reason = openRefusalReasonOf(s ?? skeletonOf(path, log: wlog));
        } catch (_) {
          /* the reason never masks the error of the open */
        }
        /* lot 460: pdfium names the cause it met itself: a
           document that wants a password answers so, whatever our
           window saw before. The dialog opens on that word alone,
           and a broken file keeps its own ( its message carries
           no password ) */
        if (reason == 'broken' && pdfiumSaysPassword(e)) {
          reason = 'password';
        }
        return {'ok': false, 'error': '$e',
            'reason': reason};
      }
    }
    if (cmd == 'render') {
      final path = r['path'];
      final page = r['page'];
      final scale = r['scale'];
      final rot = r['rot'];
      final invert = r['invert'] == true;
      /* lot 329: the editing view asks its pages bare, the
         annotations of the file are baked into the raster of
         pdfium: the import of the lot 321 already holds them
         as marks, the view hides the originals here so a
         move or a delete never leaves a ghost underneath; the
         reader, the print dialog and the exports keep the
         annotated pages, the save of the editor drops every
         seat of the file anyway ( lot 311 ) */
      final bare = r['annots'] == false;
      /* lot 229: the id names the sidecar file of the payload, it
         rides every render request of the client */
      final id = r['id'];
      if (path is! String || page is! int || scale is! num ||
          id is! int) {
        return {'ok': false, 'error': 'bad args'};
      }
      /* lot 206octier: the crop walks the rect of the visible area
         in display points ( left, top, width, height, the axes
         already swapped by the rotation ), a request without it
         keeps the whole page on the road of the lot 205 */
      var cropPts = const <double>[];
      final rawCrop = r['crop'];
      if (rawCrop is List &&
          rawCrop.length == 4 &&
          rawCrop.every((v) => v is num && v >= 0)) {
        cropPts = [for (final v in rawCrop) (v as num).toDouble()];
      }
      final doc = docs[path];
      if (doc == null) return {'ok': false, 'error': 'not open'};
      /* lot 415: the page of the protocol is 1..pageCount, the list
         of pdfrx is 0..pageCount-1: a caller that slips a 0 used to
         reach "doc.pages[-1]" and answer a stack trace where a
         refusal belongs ( 55 of them in the log of the 15/12 ) */
      if (page < 1 || page > doc.pages.length) {
        return {
          'ok': false,
          'error': 'page $page outside 1..${doc.pages.length}',
        };
      }
      /* Lot 645: every raw crop on Windows and Linux is produced by the
         portable C++ core. The old pdfrx raw road is not a fallback: a
         loader, document, geometry or pixel-contract failure answers here.
         Whole-page raw asks and night inversion are refused explicitly. */
      if (r['raw'] == true) {
        if (invert) {
          return {'ok': false, 'error': 'portable raw render refuses invert'};
        }
        if (rot is! int) {
          return {
            'ok': false,
            'error': 'portable raw render needs an integer rotation',
          };
        }
        if (cropPts.length != 4) {
          return {'ok': false, 'error': 'portable raw render requires a crop'};
        }
        try {
          final outputPath = '${outDir.path}/${payloadFileName(token, id)}';
          final tile = portableRender.renderTile(path, page - 1,
              scale.toDouble(), rot, cropPts, !bare, outputPath);
          return {
            'ok': true,
            'bin': 'raw',
            'w': tile.width,
            'h': tile.height,
            'stride': tile.stride,
            'bytes': tile.bytes,
            'format': 'bgra8888',
            'orientation': 'top-down',
          };
        } catch (e) {
          return {'ok': false, 'error': '$e'};
        }
      }
      try {
        final p = doc.pages[page - 1];
        /* the rotation of the tile bakes into the pixels ( lot
           182 ): an odd number of quarter turns swaps the axes */
        final swap = rot is int && (rot & 1) == 1;
        /* lot 205: the zoom asks its tiles at the scale of the zoom,
           the clamp keeps a giant zoom inside a sane buffer. Lot
           232: the budget of pixels walked BEFORE the buffer, a
           giant page ( a poster of dozens of megapixels ) rendered
           at the scale the budget allowed and never died inside
           the wall of the 8192. Lot 609: the budget walks out, the
           callers own their fit ( overviewScaleOf of the machine
           profile for the whole-page asks, the crop of the window
           for the stage, ADR 0017 ), the wall stays the guard of
           the whole-page road alone ( the lot 616 doubles the
           bound to the 16384 for the 8K screens ). */
        final eff = scale.toDouble();
        final w = ((swap ? p.height : p.width) * eff)
            .round()
            .clamp(1, 16384)
            .toInt();
        final h = ((swap ? p.width : p.height) * eff)
            .round()
            .clamp(1, 16384)
            .toInt();
        /* lot 206vingtseptier: the base road of the tile ( the
           thumbnails, the continuous view, the base of the zoom )
           rides fullWidth/fullHeight: in pdfrx 3.x the pair
           width/height names the SUB-AREA of the page in pixels (
           the corner at the origin, 72 dpi ), the run read a corner
           of the page in every thumbnail. The pair
           fullWidth/fullHeight names the virtual size the whole
           page scales into, the same road the crop rides since the
           lot 205 */
        final annotMode = bare
            ? PdfAnnotationRenderingMode.none
            : PdfAnnotationRenderingMode.annotationAndForms;
        var rendered = cropPts.length == 4
            ? await _renderCrop(p, cropPts, eff, swap,
                annotationRenderingMode: annotMode)
            : await p.render(
                fullWidth: w.toDouble(),
                fullHeight: h.toDouble(),
                annotationRenderingMode: annotMode);
        /* lot 254: a page pdfium refuses whole ( the annotation of
           a foreign producer can break the walk, the file reads in
           the other readers ) answers its pixels WITHOUT them: the
           page without its annotations beats a blank one, the
           trust panel keeps its list of the annotations anyway.
           Lot 329: a bare ask already walked without them, the
           retry stays the road of the annotated asks alone */
        if (!bare) {
          rendered ??= cropPts.length == 4
              ? await _renderCrop(p, cropPts, eff, swap,
                  annotationRenderingMode:
                      PdfAnnotationRenderingMode.none)
              : await p.render(
                  fullWidth: w.toDouble(),
                  fullHeight: h.toDouble(),
                  annotationRenderingMode:
                      PdfAnnotationRenderingMode.none);
        }
        /* pdfrx stays silent on a failed render: the page answers
           its error */
        if (rendered == null) {
          return {'ok': false, 'error': 'render failed'};
        }
        /* Lot 645: this pdfrx road now serves JPEG only. Raw crops
           returned through the portable C++ branch above; they never
           reach this encoder or a silent renderer fallback. */
        /* lot 206: the inversion died with the night mode, the
           plain pixels walk to the encoder without a copy: the
           peak of one boosted tile halves, the worker stays under
           the memory cap of its job */
        final pixels = invert
            ? Uint8List.fromList(rendered.pixels)
            : rendered.pixels;
        /* the night mode of the lot 186 inverts the pixels before
           the encode */
        if (invert) invertBgra(pixels);
        /* lot 206septier: 80 for the tiles of the zoom, the page
           reads sharp and the encode of the worker drops a notch */
        final jpeg = bgraToJpeg(
            (pixels, rendered.width, rendered.height, 80));
        /* lot 206nonier: the PdfImage of pdfrx carries the raw
           buffer, its contract asks a dispose after use: the
           native memory of every tile leaves with the encode done,
           the peak of the worker stays flat ( the encode reads the
           pixels before, the copy of the invert path owns its
           bytes ) */
        rendered.dispose();
        if (jpeg == null) return {'ok': false, 'error': 'render failed'};
        /* lot 229: the jpeg lands raw in its sidecar file, the
           JSON answer names it and carries no byte */
        File('${outDir.path}/${payloadFileName(token, id)}')
            .writeAsBytesSync(jpeg);
        return {'ok': true, 'bin': 'jpeg'};
      } catch (e) {
        return {'ok': false, 'error': '$e'};
      }
    }
    if (cmd == 'search') {
      final path = r['path'];
      final query = r['query'];
      if (path is! String || query is! String) {
        return {'ok': false, 'error': 'bad args'};
      }
      final doc = docs[path];
      if (doc == null) return {'ok': false, 'error': 'not open'};
      try {
        final hits = <Map<String, dynamic>>[];
        for (var pi = 0; pi < doc.pages.length; pi++) {
          final p = doc.pages[pi];
          String? text;
          try {
            text = await p.loadSearchText();
          } catch (_) {
            /* a page without a search text falls back to the raw */
          }
          text ??= (await p.loadText())?.fullText;
          if (text == null || text.isEmpty) continue;
          final found = findHits(text, query);
          if (found.isEmpty) continue;
          final raw = await p.loadText();
          final charRects = raw?.charRects ?? const [];
          for (final h in found) {
            final rects = <List<double>>[];
            final end = h.start + h.length;
            for (var ci = h.start; ci < end && ci < charRects.length; ci++) {
              final cr = charRects[ci];
              /* the rects leave in PDF page coordinates ( y up ),
                 the parent converts them to its display frame */
              rects.add([cr.left, cr.top, cr.right, cr.bottom]);
            }
            hits.add({
              'page': pi + 1,
              'start': h.start,
              'len': h.length,
              'rects': mergeRects(rects),
            });
          }
        }
        return {'ok': true, 'hits': hits};
      } catch (e) {
        return {'ok': false, 'error': '$e'};
      }
    }
    if (cmd == 'text') {
      final path = r['path'];
      final page = r['page'];
      if (path is! String || page is! int) {
        return {'ok': false, 'error': 'bad args'};
      }
      final doc = docs[path];
      if (doc == null) return {'ok': false, 'error': 'not open'};
      try {
        if (page < 1 || page > doc.pages.length) {
          return {'ok': false, 'error': 'page out of range'};
        }
        final raw = await doc.pages[page - 1].loadText();
        if (raw == null) return {'ok': false, 'error': 'no text'};
        final rects = <List<double>>[];
        for (final cr in raw.charRects) {
          /* the rects leave in PDF page coordinates ( y up ), the
             parent converts them to its display frame */
          rects.add([cr.left, cr.top, cr.right, cr.bottom]);
        }
        return {'ok': true, 'text': raw.fullText, 'rects': rects};
      } catch (e) {
        return {'ok': false, 'error': '$e'};
      }
    }
    if (cmd == 'outline') {
      final path = r['path'];
      if (path is! String) return {'ok': false, 'error': 'bad args'};
      final doc = docs[path];
      if (doc == null) return {'ok': false, 'error': 'not open'};
      try {
        final nodes = await doc.loadOutline();
        return {
          'ok': true,
          'outline': [for (final n in nodes) outlineNodeToMap(n)],
        };
      } catch (e) {
        return {'ok': false, 'error': '$e'};
      }
    }
    if (cmd == 'signatures') {
      final path = r['path'];
      final rawTrusted = r['trusted'];
      final trusted = rawTrusted is List
          ? {for (final e in rawTrusted) if (e is String) e}
          : const <String>{};
      if (path is! String) return {'ok': false, 'error': 'bad args'};
      try {
        /* the raw bytes stay in the sandbox: the verifier walks
           the /Sig objects and checks them ( digest of the
           ByteRange, RSA of the CMS, chain, dates ) */
        final bytes = await File(path).readAsBytes();
        var raw = readSignaturesRaw(bytes);
        var digestBytes = bytes;
        /* lot 372: when the sandbox copy was decrypted in place, the
           file on disk is the clear copy but the signature covers
           the ORIGINAL ciphertext: digest the original bytes and
           decrypt only the /Contents strings of the raw list */
        final snap = encState[path];
        if (snap != null) {
          /* lot 405: the ciphertext lives next to the clear copy, it is
             read HERE, at the rare moment a signature check runs */
          try {
            digestBytes = await File(snap.cipherPath).readAsBytes();
            raw = readSignaturesRaw(digestBytes);
            /* lot 411: the key lives in the core when the session of the
               core wrote the copy, so the object key of every /Contents
               stays there too: this handler holds the clear strings and
               never a key */
            /* lot 612: the strings decrypt through the session of the
               core only; a state that kept its key in Dart adopts a
               session, a core that never resolves refuses the check
               instead of digesting strings it cannot read */
            final core = snap.session ??
                (snap.fk != null
                    ? adoptCryptSession(snap.enc, snap.fk!)
                    : null);
            if (core != null) {
              raw = decryptSignatureContents(raw,
                  viaCore: (int objNum, int genNum, Uint8List c) =>
                      core.decryptStream(objNum, genNum, c));
            } else {
              return {
                'ok': false,
                'error':
                    'the signature contents of an encrypted file wait for the crypt session',
              };
            }
          } catch (_) {
            /* the cipher left with the folder: the digest falls back on the
               clear copy, the answer of the lots 367-391 */
            digestBytes = bytes;
            raw = readSignaturesRaw(bytes);
          }
        }
        final infos =
            verifyPdfSignatures(digestBytes, raw, trusted: trusted);
        return {
          'ok': true,
          'signatures': [for (final s in infos) s.toMap()],
        };
      } catch (e) {
        return {'ok': false, 'error': '$e'};
      }
    }
    if (cmd == 'links') {
      final path = r['path'];
      if (path is! String) return {'ok': false, 'error': 'bad args'};
      final doc = docs[path];
      if (doc == null) return {'ok': false, 'error': 'not open'};
      try {
        final links = <Map<String, dynamic>>[];
        for (var pi = 0; pi < doc.pages.length; pi++) {
          final p = doc.pages[pi];
          try {
            final ls = await p.loadLinks(compact: true);
            for (final l in ls) {
              links.add({
                'page': pi + 1,
                'rects': [
                  for (final rc in l.rects)
                    [rc.left, rc.top, rc.right, rc.bottom],
                ],
                'url': l.url?.toString(),
                'dest': l.dest?.pageNumber,
              });
            }
          } catch (_) {
            /* a page without readable annotations answers nothing */
          }
        }
        return {'ok': true, 'links': links};
      } catch (e) {
        return {'ok': false, 'error': '$e'};
      }
    }
    if (cmd == 'docinfo') {
      /* lot 187: the trust panel, the file scanned by the pure
         domain, the page count from pdfium */
      final path = r['path'];
      if (path is! String) return {'ok': false, 'error': 'bad args'};
      try {
        final all = File(path).readAsBytesSync();
        /* lot 250 ( R7 ): the scan walks a bounded window ( the
           head plus the tail of the file ), the trailer keeps the
           /Encrypt detection, a giant file stops flooding the
           memory of the worker */
        final bytes = scanWindow(all);
        /* lot 217 ( R2 ): the scan walks the SKELETON of the file
           ( the structural text without the content of the
           streams, the object streams ride inflated, the
           dictionaries of the modern files live inside them ).
           The inflated content streams of the lots before carried
           the markers of the binary noise ( the trigramtes base64
           of an embedded payload read as /JS ), one file in four
           of the real corpus answered a false alert, the skeleton
           keeps the true dictionary keys alone */
        final doc = docs[path];
        final info = scanDocInfo(
            pdfSkeleton(latin1.decode(bytes), bytes),
            pageCount: doc?.pages.length ?? 0);
        return {'ok': true, 'info': info.toMap()};
      } catch (e) {
        return {'ok': false, 'error': '$e'};
      }
    }
    if (cmd == 'close') {
      final path = r['path'];
      final doc = path is String ? docs.remove(path) : null;
      Object? failure;
      /* Lot 645: pdfrx releases its document before the portable handle
         closes and erases the shared clear bytes. File cleanup comes last,
         after both PDFium users have released the document. */
      try {
        doc?.dispose();
      } catch (e) {
        failure = e;
      }
      if (path is String) {
        try {
          portableRender.close(path);
        } catch (e) {
          failure ??= e;
        }
        /* lot 405: the ciphertext of a decrypted-in-place copy leaves with
           the document ( it is a whole second copy on the disk ) */
        final snap = encState.remove(path);
        if (snap != null) {
          /* lot 411: the key of the core leaves with the document, its
             zeroed bytes and its registry row with it */
          try {
            snap.close();
          } catch (e) {
            failure ??= e;
          }
          try {
            final cipher = File(snap.cipherPath);
            if (cipher.existsSync()) cipher.deleteSync();
          } catch (_) {
            /* the folder is swept with the session anyway */
          }
          /* lot 412: the CLEAR copy leaves with the document as well.
             The parent copies the file again on its next open ( its
             cache of copies answers a path that no longer exists ), so
             a sandbox holds no plaintext of a protected document once
             the tab is closed, and a reload asks its password again
             instead of reading a copy that lost its /Encrypt. */
          try {
            final clear = File(path);
            if (clear.existsSync()) clear.deleteSync();
          } catch (_) {
            /* the folder is swept with the session anyway */
          }
        }
      }
      if (failure != null) return {'ok': false, 'error': '$failure'};
      return {'ok': true};
    }
    return {'ok': false, 'error': 'unknown cmd'};
  }
}


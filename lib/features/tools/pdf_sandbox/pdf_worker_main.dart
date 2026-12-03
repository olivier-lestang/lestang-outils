/* The main of the sandbox worker ( lot 181 ): the same executable
   relaunched with --pdf-worker <workDir> parses and renders the PDF
   files inside the OS sandbox. The main process never runs pdfium on
   an untrusted file itself: a memory corruption in pdfium stays in
   the confined child, it cannot reach the memory, the files or the
   UI of the app. SPDX-License-Identifier: MIT. */
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

import 'package:lestang_outils/features/tools/pdf_pages_model.dart'
    show bgraToJpeg;
import 'pdf_worker_protocol.dart';

/// Reads the requests of the in/ folder, answers in out/, forever.
Future<void> runPdfWorker(List<String> args) async {
  final workDir = args.length > 1 && args.first == '--pdf-worker'
      ? args[1]
      : '';
  if (workDir.isEmpty) {
    stderr.writeln('usage: --pdf-worker <workDir>');
    exit(64);
  }
  await pdfrxFlutterInitialize();
  final docs = <String, PdfDocument>{};
  final inDir = Directory('$workDir/in');
  final outDir = Directory('$workDir/out');
  inDir.createSync(recursive: true);
  outDir.createSync(recursive: true);

  Future<Map<String, dynamic>> handle(Map<String, dynamic> r) async {
    final cmd = r['cmd'];
    if (cmd == 'ping') return {'ok': true, 'pong': true};
    if (cmd == 'open') {
      final path = r['path'];
      if (path is! String) return {'ok': false, 'error': 'no path'};
      try {
        final doc = await PdfDocument.openFile(path);
        docs[path] = doc;
        return {
          'ok': true,
          'doc': WorkerDoc(path, doc.pages.length, [
              for (final p in doc.pages) [p.width, p.height],
            ]).toMap(),
        };
      } catch (e) {
        return {'ok': false, 'error': '$e'};
      }
    }
    if (cmd == 'render') {
      final path = r['path'];
      final page = r['page'];
      final scale = r['scale'];
      final rot = r['rot'];
      if (path is! String || page is! int || scale is! num) {
        return {'ok': false, 'error': 'bad args'};
      }
      final doc = docs[path];
      if (doc == null) return {'ok': false, 'error': 'not open'};
      try {
        final p = doc.pages[page - 1];
        /* the rotation of the tile bakes into the pixels ( lot
           182 ): an odd number of quarter turns swaps the axes */
        final swap = rot is int && (rot & 1) == 1;
        final w = ((swap ? p.height : p.width) * scale).round();
        final h = ((swap ? p.width : p.height) * scale).round();
        final rendered = await p.render(width: w, height: h);
        final pixels = Uint8List.fromList(rendered.pixels);
        final jpeg = bgraToJpeg(
            (pixels, rendered.width, rendered.height, 90));
        if (jpeg == null) return {'ok': false, 'error': 'render failed'};
        return {'ok': true, 'jpeg': base64Encode(jpeg)};
      } catch (e) {
        return {'ok': false, 'error': '$e'};
      }
    }
    if (cmd == 'close') {
      final path = r['path'];
      final doc = path is String ? docs.remove(path) : null;
      doc?.dispose();
      return {'ok': true};
    }
    return {'ok': false, 'error': 'unknown cmd'};
  }

  Future<void> scan() async {
    List<FileSystemEntity> files;
    try {
      files = inDir.listSync().whereType<File>().toList();
    } catch (_) {
      return;
    }
    for (final f in files) {
      try {
        final r = parseResponse(f.readAsStringSync());
        if (r == null) {
          f.deleteSync();
          continue;
        }
        final id = r['id'];
        final res = await handle(r);
        if (id is int) {
          res['id'] = id;
          File('${outDir.path}/${responseFileName(id)}')
              .writeAsStringSync(jsonEncode(res));
        }
        f.deleteSync();
      } catch (_) {
        /* a half written request waits the next pass */
      }
    }
  }

  Timer.periodic(const Duration(milliseconds: 20), (_) => scan());
  /* the worker lives until the parent kills it */
  await Completer<void>().future;
}

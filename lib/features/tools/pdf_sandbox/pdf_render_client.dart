/* The client of the sandbox worker ( lot 181 ): the app spawns the
   same executable as a confined child process ( os_sandbox ) and
   talks to it through the in/ out/ folders of the working
   directory. The lot 186 adds the reading calls: the text search,
   the outline and the links, parsed by the pure domain of
   pdf_reading, and the invert flag of the render ( night mode ).
   SPDX-License-Identifier: MIT. */
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:lestang_outils/core/os_sandbox/os_sandbox.dart';
import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart';

import 'pdf_worker_protocol.dart';

class PdfRenderClient {
  PdfRenderClient._(this.process, this.workDir) {
    Directory('$workDir/in').createSync(recursive: true);
    Directory('$workDir/out').createSync(recursive: true);
  }

  final SandboxedProcess process;
  final String workDir;
  int _id = 0;
  Timer? _timer;
  final Map<int, Completer<Map<String, dynamic>>> _pending = {};

  /// Spawns the worker inside the OS sandbox of the platform.
  static Future<PdfRenderClient> start() async {
    final workDir = await Directory.systemTemp.createTemp('lestang-sandbox-');
    final profile = SandboxProfile.forCurrent(
        workDir: workDir.path, readDirs: [Directory.current.path]);
    final exe = Platform.resolvedExecutable;
    final proc = await SandboxedProcess.start(
        profile, exe, ['--pdf-worker', workDir.path]);
    final client = PdfRenderClient._(proc, workDir.path);
    client._timer =
        Timer.periodic(const Duration(milliseconds: 20), (_) => client._poll());
    return client;
  }

  void _poll() {
    final out = Directory('$workDir/out');
    List<FileSystemEntity> files;
    try {
      files = out.listSync().whereType<File>().toList();
    } catch (_) {
      return;
    }
    for (final f in files) {
      try {
        final r = parseResponse(f.readAsStringSync());
        f.deleteSync();
        if (r == null) continue;
        final id = r['id'];
        if (id is int) {
          final c = _pending.remove(id);
          c?.complete(r);
        }
      } catch (_) {
        /* a half written response waits the next pass */
      }
    }
  }

  Future<Map<String, dynamic>> _send(Map<String, dynamic> r) {
    final id = ++_id;
    r['id'] = id;
    final c = Completer<Map<String, dynamic>>();
    _pending[id] = c;
    File('$workDir/in/${requestFileName(id)}')
        .writeAsStringSync(encodeRequest(r));
    return c.future.timeout(const Duration(seconds: 60));
  }

  /// Opens a PDF inside the sandbox, returns its document.
  Future<WorkerDoc?> open(String path) async {
    try {
      final r = await _send({'cmd': 'open', 'path': path});
      if (r['ok'] != true) return null;
      final doc = r['doc'];
      return doc is Map<String, dynamic> ? WorkerDoc.fromMap(doc) : null;
    } catch (_) {
      return null;
    }
  }

  /// Renders one page to JPEG inside the sandbox, [rotation] is
  /// the number of quarter turns baked into the pixels ( lot 182 ),
  /// [invert] turns the pixels for the night mode ( lot 186 ).
  Future<Uint8List?> renderJpeg(
      String path, int page, double scale,
      {int rotation = 0, bool invert = false}) async {
    try {
      final r = await _send(renderCmd(path, page, scale,
          rot: rotation, invert: invert));
      if (r['ok'] != true) return null;
      final j = r['jpeg'];
      return j is String ? base64Decode(j) : null;
    } catch (_) {
      return null;
    }
  }

  /// Searches [query] in every page of the document ( lot 186 ):
  /// the hits carry their merged character rects in PDF page
  /// coordinates ( y up ).
  Future<List<SearchHit>> search(String path, String query) async {
    try {
      final r = await _send(searchCmd(path, query));
      if (r['ok'] != true) return const [];
      final hits = r['hits'];
      if (hits is! List) return const [];
      final out = <SearchHit>[];
      for (final h in hits) {
        if (h is Map<String, dynamic>) {
          final s = SearchHit.fromMap(h);
          if (s != null) out.add(s);
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  /// The outline of the document ( lot 186 ), empty when it has none.
  Future<List<OutlineNode>> outline(String path) async {
    try {
      final r = await _send(outlineCmd(path));
      if (r['ok'] != true) return const [];
      return outlineFromWorker(r['outline']);
    } catch (_) {
      return const [];
    }
  }

  /// The links of the document ( lot 186 ): rects in PDF page
  /// coordinates ( y up ), either an url or a destination page.
  Future<List<PageLink>> links(String path) async {
    try {
      final r = await _send(linksCmd(path));
      if (r['ok'] != true) return const [];
      return linksFromWorker(r['links']);
    } catch (_) {
      return const [];
    }
  }

  Future<void> closeDoc(String path) async {
    try {
      await _send({'cmd': 'close', 'path': path});
    } catch (_) {}
  }

  Future<void> dispose() async {
    _timer?.cancel();
    for (final c in _pending.values) {
      c.complete({'ok': false, 'error': 'disposed'});
    }
    _pending.clear();
    await process.kill();
    try {
      Directory(workDir).deleteSync(recursive: true);
    } catch (_) {}
  }
}

/* Boot-time evidence for the portable raw-crop route. The parent starts the
   real PdfRenderClient, which spawns the same executable through
   SandboxedProcess, and requires proof of confinement before rendering.
   Environment: PDF_RENDER_PROBE_DOC (required), PDF_RENDER_PROBE_OUT. */
import 'dart:convert' show jsonEncode;
import 'dart:io';

import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:lestang_outils/core/os_sandbox/os_sandbox.dart'
    show checkSpawnedConfined;
import 'package:lestang_outils/render_worker/pdf_render_client.dart';

const String kPortablePdfRenderProbeArg = '--portable-pdf-render-probe';

class PortableRenderProbeCase {
  const PortableRenderProbeCase(
      this.name, this.scale, this.rotation, this.crop,
      this.width, this.height, this.fnv1a);

  final String name;
  final double scale;
  final int rotation;
  final List<double> crop;
  final int width;
  final int height;
  final String fnv1a;
}

/* The scaled-file case is the file half of the native owned-memory parity
   smoke. Its golden therefore also crosses the Dart worker boundary. */
const List<PortableRenderProbeCase> portablePdfRenderProbeCases =
    <PortableRenderProbeCase>[
  PortableRenderProbeCase('rotation-0', 1.0, 0,
      <double>[0.0, 0.0, 200.0, 100.0], 200, 100, '7e351d79983043c5'),
  PortableRenderProbeCase('rotation-1', 1.0, 1,
      <double>[0.0, 0.0, 100.0, 200.0], 100, 200, '06c0b7a4a3ab09c5'),
  PortableRenderProbeCase('rotation-2', 1.0, 2,
      <double>[0.0, 0.0, 200.0, 100.0], 200, 100, '5f02340c7f572bc5'),
  PortableRenderProbeCase('rotation-3', 1.0, 3,
      <double>[0.0, 0.0, 100.0, 200.0], 100, 200, 'f5dd166d604db7c5'),
  PortableRenderProbeCase('fractional', 1.25, 1,
      <double>[10.25, 20.25, 30.5, 20.5], 38, 26, '4ee71b2c9a1b7b6d'),
  PortableRenderProbeCase('scaled-file', 1.25, 0,
      <double>[0.0, 0.0, 200.0, 100.0], 250, 125, '36c26e3e1426b76c'),
];

String portableRenderFnv1aHex(List<int> bytes) {
  final mask = BigInt.parse('ffffffffffffffff', radix: 16);
  final prime = BigInt.from(0x100000001b3);
  var hash = BigInt.parse('cbf29ce484222325', radix: 16);
  for (final byte in bytes) {
    hash = ((hash ^ BigInt.from(byte)) * prime) & mask;
  }
  return hash.toRadixString(16).padLeft(16, '0');
}

bool portableRenderConfinementOk(Map<String, dynamic>? response) {
  if (response == null ||
      response['alive'] != true ||
      response['inJob'] != true) {
    return false;
  }
  final integrity = response['integrity'];
  return response['appContainer'] == true ||
      (integrity is int && integrity >= 0 && integrity <= 0x1000);
}

bool portablePdfRenderProbeWanted(List<String> args) =>
    args.contains(kPortablePdfRenderProbeArg);

class _PortableRenderProbeConfig {
  const _PortableRenderProbeConfig(this.doc, this.out);
  final String doc;
  final String out;
}

String _probeExeDir() {
  try {
    return File(Platform.resolvedExecutable).parent.path;
  } catch (_) {
    return Directory.current.path;
  }
}

_PortableRenderProbeConfig? _probeConfig(Map<String, String> env) {
  final doc = (env['PDF_RENDER_PROBE_DOC'] ?? '').trim();
  if (doc.isEmpty) return null;
  final out = (env['PDF_RENDER_PROBE_OUT'] ?? '').trim();
  return _PortableRenderProbeConfig(
      doc, out.isEmpty ? '${_probeExeDir()}/pdf-render-worker-probe.json' : out);
}

Future<Map<String, dynamic>?> _checkPortableRenderConfinement(
    PdfRenderClient render, List<Map<String, dynamic>> attempts) async {
  int? pid;
  try {
    pid = render.process.pid;
    final response = pid == null
        ? null
        : await checkSpawnedConfined(pid)
            .timeout(const Duration(seconds: 2));
    attempts.add(<String, dynamic>{
      'at': DateTime.now().toIso8601String(),
      'pid': pid,
      'response':
          response == null ? null : Map<String, dynamic>.from(response),
    });
    return response;
  } catch (e) {
    attempts.add(<String, dynamic>{
      'at': DateTime.now().toIso8601String(),
      'pid': pid,
      'error': '$e',
    });
    return null;
  }
}

Future<void> runPortablePdfRenderProbe() async {
  exit(await runPortablePdfRenderProbeOnce());
}

Future<int> runPortablePdfRenderProbeOnce() async {
  final cfg = _probeConfig(Platform.environment);
  if (cfg == null) {
    stderr.writeln('usage: $kPortablePdfRenderProbeArg with '
        'PDF_RENDER_PROBE_DOC=<file.pdf>');
    return 64;
  }
  WidgetsFlutterBinding.ensureInitialized();
  PdfRenderClient? client;
  final caseReports = <Map<String, dynamic>>[];
  final confinementAttempts = <Map<String, dynamic>>[];
  final report = <String, dynamic>{
    'ok': false,
    'route': 'PdfRenderClient.start, confined --pdf-worker, portable C++',
    'doc': cfg.doc,
    'cases': caseReports,
    'confinementAttempts': confinementAttempts,
  };
  var code = 0;
  try {
    final render = await PdfRenderClient.start();
    client = render;
    /* Pool startup and respawn are asynchronous. Never render before the
       front worker proves its confinement, but allow a bounded startup walk
       and keep every native answer, including an exit code or job counters. */
    final deadline =
        DateTime.now().add(const Duration(seconds: 15));
    Map<String, dynamic>? confinement;
    var confined = false;
    while (DateTime.now().isBefore(deadline)) {
      confinement =
          await _checkPortableRenderConfinement(render, confinementAttempts);
      if (portableRenderConfinementOk(confinement)) {
        confined = true;
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    report['sandbox'] = confinement == null
        ? null
        : Map<String, dynamic>.from(confinement);
    if (!confined) {
      report['error'] = 'the render worker was not verifiably confined '
          'within 15 seconds';
      code = 2;
    } else {
      final opened = await render.open(cfg.doc);
      final sizes = opened?.sizes;
      final fixtureOk = opened != null &&
          opened.pageCount == 1 &&
          sizes != null &&
          sizes.length == 1 &&
          sizes[0].length == 2 &&
          sizes[0][0] == 200.0 &&
          sizes[0][1] == 100.0;
      if (!fixtureOk) {
        report['error'] = 'the quadrant fixture did not open with its exact shape';
        code = 2;
      } else {
        var failed = false;
        for (final probeCase in portablePdfRenderProbeCases) {
          final tile = await render.renderRaw(
              cfg.doc, 1, probeCase.scale,
              rotation: probeCase.rotation,
              crop: probeCase.crop,
              annotations: false,
              pri: 0);
          if (tile == null) {
            failed = true;
            caseReports.add(<String, dynamic>{
              'name': probeCase.name,
              'ok': false,
              'expected': <String, dynamic>{
                'width': probeCase.width,
                'height': probeCase.height,
                'fnv1a': probeCase.fnv1a,
              },
              'actual': null,
            });
            continue;
          }
          final actualHash = portableRenderFnv1aHex(tile.pixels);
          final passed = tile.width == probeCase.width &&
              tile.height == probeCase.height &&
              tile.stride == probeCase.width * 4 &&
              tile.pixels.length == probeCase.width * probeCase.height * 4 &&
              actualHash == probeCase.fnv1a;
          failed = failed || !passed;
          caseReports.add(<String, dynamic>{
            'name': probeCase.name,
            'ok': passed,
            'expected': <String, dynamic>{
              'width': probeCase.width,
              'height': probeCase.height,
              'fnv1a': probeCase.fnv1a,
            },
            'actual': <String, dynamic>{
              'width': tile.width,
              'height': tile.height,
              'stride': tile.stride,
              'bytes': tile.pixels.length,
              'fnv1a': actualHash,
            },
          });
        }
        final wholePage = await render.renderRaw(cfg.doc, 1, 1.0,
            annotations: false, pri: 0);
        final wholePageRefused = wholePage == null;
        report['wholePageRawRefused'] = wholePageRefused;
        failed = failed || !wholePageRefused;
        if (failed) code = 1;
      }
    }
  } catch (e) {
    report['error'] = '$e';
    code = 2;
  } finally {
    final started = client;
    if (started != null) {
      try {
        await started.dispose();
      } catch (e) {
        report['disposeError'] = '$e';
        code = 2;
      }
    }
    report['ok'] = code == 0;
    try {
      final out = File(cfg.out);
      out.parent.createSync(recursive: true);
      out.writeAsStringSync(jsonEncode(report), flush: true);
      stdout.writeln('portable PDF render probe: ${cfg.out}');
    } catch (e) {
      stderr.writeln('portable PDF render probe report failed: $e');
      code = 2;
    }
  }
  return code;
}

/* Lot 476: the probe of the OCR, the harness that measures a page
   without a window, a click or a document picked by hand. The boot
   of the app dispatches it before the engine builds ( like the
   worker of the lot 338b ), it renders the pages of a document at
   the scale of the walk, asks the real models of a confined worker,
   reads the text layer of the same page and appends one line of
   JSONL per ( page, cap ) to a file the reader opens next to the
   executable. The report names the family of every word of the
   layer ( ocr_diag.dart ), so a measure never asks Olivier to open
   the app and click the same buttons a fourth time.
   The configuration is the environment of the process alone:
     OCR_PROBE_DOC   the document, absolute ( required )
     OCR_PROBE_PAGES the pages, 1-based, "1,2,7" ( default 1 )
     OCR_PROBE_CAPS  the caps of the detector, "1568,4000"
                     ( default the two: the tiles of the lot 424 and
                     the max_side_limit of the det yml ) a cap spawns
                     its own worker, the two records of a page answer
                     side by side
     OCR_PROBE_OUT   the JSONL ( default ocr-probe.jsonl next to the
                     executable, where design-debug.log lands )
     OCR_PROBE_DPI   the dpi of the render, pinned: without it every
                     page takes the scale of ocr_raster.dart ( the
                     300 dpi of the reference, raised to the 736 of
                     the short side and capped by the 4000 of the
                     long one, lot 479 )
     OCR_PROBE_PACK  the pinned pack of the models ( default the
                     socle of the fifty languages )
   Pure parsing in ocrProbeConfig, the process itself in runOcrProbe.
   */

import 'dart:convert' show jsonEncode;
import 'dart:io';
import 'dart:typed_data' show Uint8List;

import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:lestang_outils/features/pdf_reading/domain/page_text.dart'
    show PageTextRaw;
import 'package:lestang_outils/render_worker/pdf_render_client.dart';
import 'package:lestang_outils/render_worker/pdf_worker_protocol.dart'
    show WorkerDoc;
import 'package:lestang_outils/core/machine_profile.dart'
    show overviewScaleOf;

import 'ocr_client.dart';
import 'ocr_diag.dart';
import 'ocr_raster.dart';
import 'ocr_worker_protocol.dart' show OcrWorkerWord;

/// The argument that runs the probe, the main of the app dispatches
/// it before its window opens. The document itself rides the
/// environment: the probe never reads a file dialog.
const String kOcrProbeArg = '--ocr-probe';

/// The two caps of the default measure: the tiles of our detector and
/// the max_side_limit of the det yml of the pinned models, the value
/// the reference of PaddleOCR never exceeds.
const List<int> kOcrProbeCaps = <int>[1568, 4000];

/// The dpi the walk of the screen starts from ( screen_ocr.dart, the
/// 300 of ocr_raster.dart ), the probe measures the render the button
/// makes. Lot 479: the walk no longer freezes that number, every page
/// takes the scale of `ocrRasterScale` unless the measure pins one.
const double kOcrProbeDpi = 300;

/// Lot 609: the pixel budget of the raster of the OCR probe ( ADR
/// 0017 ): the ceiling of the protocol left with the JPEG road it
/// guarded, the probe owns its fit scale now through
/// `overviewScaleOf`, the same 16 megapixels of air the lot 232
/// gave its whole-page answers.
const int kOcrRasterPixels = 16 * 1024 * 1024;

/// The configuration of one run of the probe.
class OcrProbeConfig {
  const OcrProbeConfig({
    required this.doc,
    required this.pages,
    required this.caps,
    required this.out,
    required this.dpi,
    this.pack,
  });

  final String doc;
  final List<int> pages;
  final List<int> caps;
  final String out;

  /// The dpi of the render, null when the measure walks the policy of
  /// the walk itself ( ocr_raster.dart, lot 479 ): a page then renders
  /// at the scale of its own size, never at a frozen 300.
  final double? dpi;
  final String? pack;

  /// The pixels per point of the raster of a page of [widthPt] by
  /// [heightPt] points: the pinned dpi of the measure when it names
  /// one, the budgets of the reference otherwise.
  double rasterScale(double widthPt, double heightPt) {
    final pinned = dpi;
    if (pinned != null) return pinned / 72.0;
    return ocrRasterScale(widthPt, heightPt);
  }
}

/// Reads the integers of a list, a comma or a space apart, in the
/// order of the text and without a repeat: a page asked twice costs
/// two walks of the models for one record.
List<int> ocrProbeInts(String? raw, List<int> fallback) {
  if (raw == null || raw.trim().isEmpty) return fallback;
  final out = <int>[];
  for (final part in raw.split(RegExp(r'[^0-9]+'))) {
    if (part.isEmpty) continue;
    final v = int.tryParse(part);
    if (v == null) continue;
    if (!out.contains(v)) out.add(v);
  }
  return out.isEmpty ? fallback : out;
}

/// The configuration of the probe, null when the environment never
/// names a document: the app then boots its window as always.
OcrProbeConfig? ocrProbeConfig(Map<String, String> env,
    {String? defaultOut}) {
  final doc = env['OCR_PROBE_DOC'];
  if (doc == null || doc.trim().isEmpty) return null;
  /* lot 479: an ABSENT dpi is not the 300 of before, it is the policy
     of ocr_raster.dart, which reads the size of every page */
  final dpi = double.tryParse(env['OCR_PROBE_DPI'] ?? '');
  final pack = env['OCR_PROBE_PACK'];
  return OcrProbeConfig(
    doc: doc.trim(),
    pages: ocrProbeInts(env['OCR_PROBE_PAGES'], const <int>[1]),
    caps: ocrProbeInts(env['OCR_PROBE_CAPS'], kOcrProbeCaps),
    out: (env['OCR_PROBE_OUT'] ?? '').trim().isNotEmpty
        ? env['OCR_PROBE_OUT']!.trim()
        : (defaultOut ?? 'ocr-probe.jsonl'),
    dpi: (dpi != null && dpi > 0) ? dpi : null,
    pack: pack == null || pack.trim().isEmpty ? null : pack.trim(),
  );
}

/// The default file of the probe: next to the executable, the folder
/// of design-debug.log and of the debug logs of the workers.
String ocrProbeDefaultOut() {
  try {
    return '${File(Platform.resolvedExecutable).parent.path}'
        '/ocr-probe.jsonl';
  } catch (_) {
    return 'ocr-probe.jsonl';
  }
}

/// True when the boot asks the probe: the argument of the mode or a
/// document in the environment.
bool ocrProbeWanted(List<String> args, Map<String, String> env) =>
    args.contains(kOcrProbeArg) ||
    (env['OCR_PROBE_DOC'] ?? '').trim().isNotEmpty;

/// The note of a null recognition answer. Lot 485: the exact channel
/// cause stays visible in the JSONL, and only an absent cause uses the
/// generic refusal of the earlier reports.
String ocrProbeRecognizeNote(String? error) {
  final cause = error?.trim() ?? '';
  return cause.isEmpty ? 'recognize: refused' : 'recognize: $cause';
}

/// Runs the probe and ends the process: one record per ( page, cap ).
Future<void> runOcrProbe() async {
  final code = await runOcrProbeOnce();
  exit(code);
}

/// The body of the probe, the code of the process in its answer: 0 the
/// report is written, 2 the document never opened, 3 the report is not
/// writable, 64 no configuration. The exit is the caller's, so no
/// branch of this walk ever depends on the type of an exit.
Future<int> runOcrProbeOnce() async {
  final cfg = ocrProbeConfig(Platform.environment,
      defaultOut: ocrProbeDefaultOut());
  if (cfg == null) {
    stderr.writeln('usage: $kOcrProbeArg with OCR_PROBE_DOC=<file.pdf>');
    return 64;
  }
  WidgetsFlutterBinding.ensureInitialized();
  final PdfRenderClient client;
  try {
    client = await PdfRenderClient.start();
  } catch (e) {
    stderr.writeln('ocr probe: no render worker for the measure: $e');
    return 2;
  }
  WorkerDoc? opened;
  try {
    opened = await client.open(cfg.doc);
  } catch (e) {
    stderr.writeln('ocr probe: the render worker refused ${cfg.doc}: $e');
  }
  if (opened == null) {
    stderr.writeln('ocr probe: ${cfg.doc} never opened');
    await client.dispose();
    return 2;
  }
  final doc = opened;
  final out = File(cfg.out);
  try {
    /* APPEND, never truncate: the harness measures several documents
       in one run and every document keeps its records ( the first run
       of the lot 476 lost the invoice because the second run reset
       the file ). The harness deletes the report once, before its
       first document. */
    out.writeAsStringSync('', mode: FileMode.append);
  } catch (e) {
    stderr.writeln('ocr probe: the report ${cfg.out} is not writable: $e');
    await client.dispose();
    return 3;
  }
  for (final cap in cfg.caps) {
    /* Lot 484: every started worker dies before the next cap, including
       when rendering, the text layer or the report interrupts the walk. */
    OcrWorkerClient? worker;
    try {
      worker = await OcrWorkerClient.start(pack: cfg.pack, detCap: cap);
      await ocrProbeCap(cfg, doc, client, worker, out, cap);
    } catch (e) {
      stderr.writeln('ocr probe: the cap $cap stopped: $e');
    } finally {
      final started = worker;
      if (started != null) {
        try {
          await started.dispose();
        } catch (e) {
          stderr.writeln('ocr probe: the cap $cap cleanup stopped: $e');
        }
      }
    }
  }
  await client.dispose();
  stdout.writeln('ocr probe: ${cfg.out}');
  return 0;
}

/// The walk of one cap: every page of the list, rendered at the scale
/// of ITS size ( `rasterScale`, lot 479, unless the measure pinned a
/// dpi ), given to the worker of the cap, compared to the text layer
/// of the SAME page, one line of JSONL and one line of stdout per
/// page. A page that renders nothing, a head that answers nothing:
/// the record carries the note and the measure keeps its other pages,
/// so a broken page never costs the report of a good one.
Future<void> ocrProbeCap(
    OcrProbeConfig cfg,
    WorkerDoc doc,
    PdfRenderClient client,
    OcrWorkerClient worker,
    File out,
    int cap) async {
  for (final page in cfg.pages) {
    if (page < 1 || page > doc.pageCount) continue;
    final sizes = doc.sizes[page - 1];
    final width = sizes.isNotEmpty ? sizes[0] : 595.0;
    final height = sizes.length > 1 ? sizes[1] : 842.0;
    /* the scale we ASK of the pool and the scale the raster really
       has: the raster budget of the probe sits between the two. The
       words of the layer and the boxes of the models map through the
       SECOND, otherwise the measure of a pinned 600 dpi compares two
       geometries the pool never rendered.
       Lot 609: the ceiling of the protocol left with the JPEG road
       it guarded ( ADR 0017 ); the probe owns its fit now: an
       adjustment CHOSEN by this caller ( the pixel budget of the
       raster of the OCR, the same air the lot 232 gave ), never a
       ceiling IMPOSED by the worker.
       Lot 610: the profile of the machine lightens nothing anymore,
       the ask and the raster walk the same scale. */
    final asked = overviewScaleOf(
        width, height, cfg.rasterScale(width, height), kOcrRasterPixels);
    final scale = asked;
    final clock = Stopwatch()..start();
    Uint8List? jpeg;
    List<OcrWorkerWord>? words;
    var note = '';
    try {
      /* Mirror the interactive road: the bare raster of the page
         actually rendered, with its physical dimensions. */
      jpeg = await client.renderJpeg(cfg.doc, page, asked, annotations: false);
    } catch (e) {
      note = 'render: $e';
    }
    if (jpeg == null) {
      if (note.isEmpty) note = 'render: no jpeg';
    } else {
      try {
        words = await worker.recognizePage(jpeg, page: page, pageWidthPt: width, pageHeightPt: height);
      } catch (e) {
        note = 'recognize: $e';
      }
      if (words == null && note.isEmpty) {
        /* Lot 485: a dead worker and a timeout are not the same
           measurement. Keep the channel cause in the JSONL note. */
        note = ocrProbeRecognizeNote(worker.lastRecognizeError);
      }
    }
    clock.stop();
    /* the layer is the witness of the measure: a page pdfium refuses
       still answers its words and its boxes, with the note that says
       why the columns of the layer stand empty */
    PageTextRaw? raw;
    try {
      raw = await client.text(cfg.doc, page);
    } catch (e) {
      if (note.isEmpty) note = 'layer: $e';
    }
    final layer = raw == null
        ? const <OcrDiagLayerWord>[]
        : ocrDiagLayerWords(raw, scale, height);
    final record = ocrDiagRecord(
      doc: cfg.doc,
      page: page,
      cap: cap,
      pxPerPt: scale,
      size: <double>[width * scale, height * scale],
      millis: clock.elapsedMilliseconds,
      words: words ?? const <OcrWorkerWord>[],
      layer: layer,
      note: note.isEmpty ? null : note,
    );
    out.writeAsStringSync('${jsonEncode(record)}\n', mode: FileMode.append);
    stdout.writeln('ocr probe: ${cfg.doc} page $page cap $cap -> '
        '${record['boxes']} boxes, ${record['tokens']} words, '
        'layer ${record['layerTokens']}, note $note');
  }
}

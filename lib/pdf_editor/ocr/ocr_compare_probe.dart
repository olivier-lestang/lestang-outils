/* The boot-time harness of the OCR colour/gray comparison. It renders
   one page, sends one JPEG sidecar to the confined worker, and asks the
   worker to run RGB, 140-level gray and threshold-140 through Deskew and
   OCR in memory. The parent maps the words back to the display page and
   writes a new PDF per variant with an invisible text layer. The source
   PDF is never opened for writing.
   Environment: OCR_COMPARE_DOC (required), OCR_COMPARE_PAGES,
   OCR_COMPARE_DPI, OCR_COMPARE_OUT, OCR_COMPARE_PDF_DIR,
   OCR_COMPARE_PACK and OCR_COMPARE_CAP.
    */
import 'dart:convert' show jsonEncode;
import 'dart:io';
import 'dart:typed_data' show Uint8List;

import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:lestang_outils/pdf_editor/ocr/ocr_client.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_compare.dart'
    show ocrCompareContent, ocrCompareWinAnsiUnsupported;
import 'package:lestang_outils/pdf_editor/ocr/ocr_probe.dart'
    show kOcrRasterPixels, ocrProbeInts;
import 'package:lestang_outils/pdf_editor/ocr/ocr_raster.dart'
    show ocrRasterScale;
import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart'
    show PageOcrWord, ocrKeepConfident, ocrWordToPage;
import 'package:lestang_outils/pdf_editor/ocr/ocr_worker_protocol.dart'
    show OcrWorkerWord;
import 'package:lestang_outils/pdf_format/pdf_stamper.dart'
    show PdfStamp, readPageOrigins, readPageRotations, stampPdf;
import 'package:lestang_outils/core/machine_profile.dart'
    show overviewScaleOf;
import 'package:lestang_outils/render_worker/pdf_render_client.dart';

const String kOcrCompareArg = '--ocr-compare';
const List<String> kOcrCompareVariantNames = <String>[
  'rgb',
  'gray140',
  'threshold140',
];

class OcrCompareConfig {
  const OcrCompareConfig({
    required this.doc,
    required this.pages,
    required this.out,
    required this.pdfDir,
    required this.cap,
    this.dpi,
    this.pack,
  });

  final String doc;
  final List<int> pages;
  final String out;
  final String pdfDir;
  final int cap;
  final double? dpi;
  final String? pack;

  double rasterScale(double widthPt, double heightPt) {
    final pinned = dpi;
    if (pinned != null) return pinned / 72.0;
    return ocrRasterScale(widthPt, heightPt);
  }
}

String _ocrCompareExeDir() {
  try {
    return File(Platform.resolvedExecutable).parent.path;
  } catch (_) {
    return Directory.current.path;
  }
}

OcrCompareConfig? ocrCompareConfig(
    Map<String, String> env, {
    String? defaultOut,
    String? defaultPdfDir,
  }) {
  final doc = env['OCR_COMPARE_DOC'];
  if (doc == null || doc.trim().isEmpty) return null;
  final dpi = double.tryParse(env['OCR_COMPARE_DPI'] ?? '');
  final cap = int.tryParse(env['OCR_COMPARE_CAP'] ?? '') ?? 1568;
  final exeDir = _ocrCompareExeDir();
  return OcrCompareConfig(
    doc: doc.trim(),
    pages: ocrProbeInts(env['OCR_COMPARE_PAGES'], const <int>[1]),
    out: (env['OCR_COMPARE_OUT'] ?? '').trim().isNotEmpty
        ? env['OCR_COMPARE_OUT']!.trim()
        : (defaultOut ?? '$exeDir/ocr-compare.jsonl'),
    pdfDir: (env['OCR_COMPARE_PDF_DIR'] ?? '').trim().isNotEmpty
        ? env['OCR_COMPARE_PDF_DIR']!.trim()
        : (defaultPdfDir ?? '$exeDir/ocr-compare-pdf'),
    cap: cap > 0 ? cap : 1568,
    dpi: dpi != null && dpi > 0 ? dpi : null,
    pack: env['OCR_COMPARE_PACK'] == null ||
            env['OCR_COMPARE_PACK']!.trim().isEmpty
        ? null
        : env['OCR_COMPARE_PACK']!.trim(),
  );
}

bool ocrCompareWanted(List<String> args, Map<String, String> env) =>
    args.contains(kOcrCompareArg) ||
    (env['OCR_COMPARE_DOC'] ?? '').trim().isNotEmpty;

Future<void> runOcrCompare() async {
  exit(await runOcrCompareOnce());
}

List<OcrWorkerWord> _compareWords(dynamic raw) {
  if (raw is! List) return const <OcrWorkerWord>[];
  final out = <OcrWorkerWord>[];
  for (final value in raw) {
    if (value is! Map) continue;
    final word = OcrWorkerWord.fromMap(
        Map<String, dynamic>.from(value));
    if (word != null) out.add(word);
  }
  return out;
}

String _compareStem(String path) {
  final name = path.split(RegExp(r'[\\/]')).last;
  final withoutExtension = name.toLowerCase().endsWith('.pdf')
      ? name.substring(0, name.length - 4)
      : name;
  final safe = withoutExtension.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '_');
  return safe.isEmpty ? 'document' : safe;
}

Future<int> runOcrCompareOnce() async {
  final cfg = ocrCompareConfig(Platform.environment);
  if (cfg == null) {
    stderr.writeln('usage: $kOcrCompareArg with OCR_COMPARE_DOC=<file.pdf>');
    return 64;
  }
  WidgetsFlutterBinding.ensureInitialized();
  PdfRenderClient? client;
  OcrWorkerClient? worker;
  try {
    final render = await PdfRenderClient.start();
    client = render;
    final opened = await render.open(cfg.doc);
    if (opened == null) {
      stderr.writeln('ocr compare: ${cfg.doc} never opened');
      return 2;
    }
    final doc = opened;
    final ocrWorker =
        await OcrWorkerClient.start(pack: cfg.pack, detCap: cfg.cap);
    worker = ocrWorker;
    if (!await ocrWorker.startEngine()) {
      stderr.writeln('ocr compare: the OCR engine refused to start');
      return 2;
    }
    final sourceBytes = await File(cfg.doc).readAsBytes();
    final rotations = readPageRotations(sourceBytes);
    final origins = readPageOrigins(sourceBytes);
    final out = File(cfg.out);
    out.parent.createSync(recursive: true);
    out.writeAsStringSync('', mode: FileMode.append);
    final pdfDir = Directory(cfg.pdfDir)..createSync(recursive: true);
    final stamps = <String, List<PdfStamp>>{
      for (final name in kOcrCompareVariantNames) name: <PdfStamp>[],
    };
    final records = <Map<String, dynamic>>[];
    final globalNotes = <String>[];

    for (final pageNumber in cfg.pages) {
      if (pageNumber < 1 || pageNumber > doc.pageCount) continue;
      final sizes = doc.sizes[pageNumber - 1];
      final width = sizes.isNotEmpty ? sizes[0] : 595.0;
      final height = sizes.length > 1 ? sizes[1] : 842.0;
      /* lot 609: the ceiling of the protocol left with the JPEG
         road it guarded ( ADR 0017 ); the probe owns its fit scale
         now, the same pixel budget of the raster of the OCR probe.
         Lot 610: the profile lightens nothing anymore, the ask and
         the raster walk the same scale. */
      final asked = overviewScaleOf(
          width, height, cfg.rasterScale(width, height), kOcrRasterPixels);
      final scale = asked;
      final notes = <String>[];
      Uint8List? jpeg;
      try {
        jpeg = await render.renderJpeg(cfg.doc, pageNumber, asked);
      } catch (e) {
        notes.add('render: $e');
      }
      final record = <String, dynamic>{
        'type': 'page',
        'doc': cfg.doc,
        'page': pageNumber,
        'scale': scale,
        'displaySize': <double>[width, height],
        'rotate': pageNumber - 1 < rotations.length
            ? rotations[pageNumber - 1]
            : 0,
        'origin': pageNumber - 1 < origins.length
            ? origins[pageNumber - 1]
            : <double>[0, 0],
        'notes': notes,
      };
      if (jpeg == null) {
        notes.add('render: no jpeg');
        records.add(record);
        continue;
      }
      record['renderBytes'] = jpeg.length;
      Map<String, dynamic>? compare;
      try {
        compare = await ocrWorker.compare(jpeg,
            pageWidthPt: width, pageHeightPt: height);
      } catch (e) {
        notes.add('compare: $e');
      }
      if (compare == null) {
        notes.add('compare: ${ocrWorker.lastCompareError ?? 'refused'}');
        records.add(record);
        continue;
      }
      record['inputBytes'] = compare['inputBytes'];
      record['inputSidecarDeleted'] = compare['inputSidecarDeleted'];
      record['intermediateSidecarWrites'] =
          compare['intermediateSidecarWrites'];
      record['intermediateSidecarReads'] =
          compare['intermediateSidecarReads'];
      record['decodeMs'] = compare['decodeMs'];
      record['decodeRssBytes'] = compare['decodeRssBytes'];
      record['conversionMs'] = compare['conversionMs'];
      record['conversionRssBytes'] = compare['conversionRssBytes'];
      record['workerRssBytes'] = compare['rssBytes'];
      record['workerPeakRssBytes'] = compare['peakRssBytes'];
      final rawVariants = compare['variants'];
      if (rawVariants is! Map) {
        notes.add('compare: malformed variants');
        records.add(record);
        continue;
      }
      final variantReports = <String, dynamic>{};
      final rotate = pageNumber - 1 < rotations.length
          ? rotations[pageNumber - 1]
          : 0;
      final origin = pageNumber - 1 < origins.length
          ? origins[pageNumber - 1]
          : <double>[0, 0];
      for (final name in kOcrCompareVariantNames) {
        final raw = rawVariants[name];
        if (raw is! Map) {
          variantReports[name] = {
            'ok': false,
            'error': 'missing variant',
          };
          continue;
        }
        final variant = Map<String, dynamic>.from(raw);
        final words = _compareWords(variant['words']);
        final kept = ocrKeepConfident(words);
        final placed = <PageOcrWord>[
          for (final word in kept) ocrWordToPage(word, scale),
        ];
        final stampable = <PageOcrWord>[];
        var unsupportedCharacters = 0;
        for (final word in placed) {
          final unsupported = ocrCompareWinAnsiUnsupported(word.text);
          unsupportedCharacters += unsupported;
          if (unsupported == 0) stampable.add(word);
        }
        final content = ocrCompareContent(stampable,
            displayW: width,
            displayH: height,
            rotate: rotate,
            origin: origin);
        if (content.isNotEmpty) {
          stamps[name]!.add(PdfStamp(pageNumber, content));
        }
        final metrics = variant['metrics'];
        variantReports[name] = <String, dynamic>{
          'ok': variant['ok'] == true,
          if (variant['error'] != null) 'error': variant['error'],
          'text': variant['text'] ?? '',
          'wordCount': words.length,
          'keptWordCount': kept.length,
          'stampedWordCount': stampable.length,
          'skippedWinAnsiWords': placed.length - stampable.length,
          'unsupportedCharacters': unsupportedCharacters,
          'metrics': metrics,
        };
      }
      record['variants'] = variantReports;
      records.add(record);
    }

    final outputs = <String, String>{};
    final stem = _compareStem(cfg.doc);
    for (final name in kOcrCompareVariantNames) {
      final pageStamps = stamps[name]!;
      if (pageStamps.isEmpty) {
        globalNotes.add('$name: no text layer to stamp');
        continue;
      }
      try {
        final stamped = stampPdf(sourceBytes, pageStamps);
        final path = '${pdfDir.path}/$stem.$name.pdf';
        await File(path).writeAsBytes(stamped, flush: true);
        outputs[name] = path;
      } catch (e) {
        globalNotes.add('$name: stamp failed: $e');
      }
    }
    for (final record in records) {
      record['outputs'] = outputs;
      record['globalNotes'] = globalNotes;
      out.writeAsStringSync('${jsonEncode(record)}\n', mode: FileMode.append);
    }
    stdout.writeln('ocr compare: ${cfg.out}');
    for (final entry in outputs.entries) {
      stdout.writeln('ocr compare: ${entry.key}: ${entry.value}');
    }
    return records.isEmpty ? 2 : 0;
  } catch (e) {
    stderr.writeln('ocr compare: $e');
    return 2;
  } finally {
    final startedWorker = worker;
    if (startedWorker != null) {
      try {
        await startedWorker.dispose();
      } catch (_) {}
    }
    final startedClient = client;
    if (startedClient != null) {
      try {
        await startedClient.dispose();
      } catch (_) {}
    }
  }
}

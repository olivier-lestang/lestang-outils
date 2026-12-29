/* Lot 580: the OCR lot suites of the lots walk one file. Every
   original suite keeps its header, its lot group and its pins
   verbatim below; the consolidation never rewrites an
   assertion, it only packs the suites ( a colliding private
   class walks the prefix of its lot ). The ceiling pin of
   the living comment walks here too (1 pins of 311-620).
   SPDX-License-Identifier: MIT. */
import 'dart:async';
import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_reading/domain/page_text.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_deskew_geometry.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_deskew_native.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_diag.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_native.dart' show PdfoWordNative;
import 'package:lestang_outils/pdf_editor/ocr/ocr_pool.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_probe.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_raster.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_plan.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_progress.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_walk.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_rec_trace.dart' show ocrRecFrameByteCount;
import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_worker_protocol.dart';
import 'package:lestang_outils/pdf_editor/ocr/ppocrv6.dart' show ppocrv6Mean, ppocrv6RecScale, ppocrv6Std;
import 'package:lestang_outils/pdf_editor/ui/dialogs/realign_options_dialog.dart';
import 'package:lestang_outils/pdf_editor/ui/viewer/ocr_text_layer.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart';

OcrRealignResult _lot504result() => OcrRealignResult(
      applied: true,
      status: 0,
      angleDeg: 1,
      correctionDeg: -1,
      validZones: 6,
      inlierZones: 6,
      dispersionDeg: 0,
      inlierWeightRatio: 1,
      sourceWidth: 100,
      sourceHeight: 200,
      outputWidth: 100,
      outputHeight: 200,
      sourcePageWidthPt: 100,
      sourcePageHeightPt: 200,
      outputPageWidthPt: 100,
      outputPageHeightPt: 200,
      dpi: 72,
      jpegBytes: Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]),
    );
Future<void> _lot504flush() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

class _FakeDeskewWorker implements OcrPoolWorker, OcrDeskewWorker {
  _FakeDeskewWorker(this.id);

  final int id;
  Completer<OcrRealignResult?>? gate;
  Completer<List<OcrWorkerWord>?>? recognizeGate;
  bool crash = false;
  int activeRecognize = 0;
  int maxActiveRecognize = 0;
  int realignCalls = 0;
  int cancelCount = 0;
  int disposeCount = 0;
  bool completeGateOnCancel = true;

  @override
  bool dead = false;
  @override
  void Function()? onDied;
  @override
  void Function(String message)? onViolation;

  @override
  Future<bool> startEngine() async => true;

  @override
  Future<List<OcrWorkerWord>?> recognize(Uint8List jpeg) async {
    activeRecognize++;
    if (activeRecognize > maxActiveRecognize) {
      maxActiveRecognize = activeRecognize;
    }
    try {
      final pending = recognizeGate;
      if (pending != null) return await pending.future;
      return const [];
    } finally {
      activeRecognize--;
    }
  }

  @override
  Future<OcrRealignResult?> realign(Uint8List jpeg,
      {required double pageWidthPt,
      required double pageHeightPt,
      int quality = kRealignJpegQuality,
      void Function(OcrRealignProgress progress)? onProgress}) async {
    realignCalls++;
    onProgress?.call(OcrRealignProgress(id, 'ocr', 0.45));
    if (crash) {
      dead = true;
      onDied?.call();
      return null;
    }
    final pending = gate;
    if (pending != null) return pending.future;
    return _lot504result();
  }

  @override
  Future<void> cancelRealign() async {
    cancelCount++;
    dead = true;
    final pending = gate;
    if (completeGateOnCancel && pending != null && !pending.isCompleted) {
      pending.complete(null);
    }
    /* Even a late watchdog notification must be ignored after pool removal. */
    onDied?.call();
  }

  @override
  Future<void> dispose() async {
    disposeCount++;
    dead = true;
    final pending = gate;
    if (pending != null && !pending.isCompleted) pending.complete(null);
  }
}

class _Script {
  _Script({this.ceiling = 2, this.configure});

  final int ceiling;
  final void Function(_FakeDeskewWorker worker, int index)? configure;
  final workers = <_FakeDeskewWorker>[];

  OcrWorkerPool build() => OcrWorkerPool(spawn: () async {
        final worker = _FakeDeskewWorker(workers.length + 1);
        configure?.call(worker, workers.length + 1);
        workers.add(worker);
        return worker;
      }, ceiling: ceiling, memoryPressed: () => false);
}

Future<void> _lot509flush() async {
  for (var i = 0; i < 8; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}
OcrRealignResult _lot509result(bool applied) {
  return OcrRealignResult(
    applied: applied,
    status: applied ? 1 : 0,
    angleDeg: 1.25,
    correctionDeg: -1.25,
    validZones: 6,
    inlierZones: 6,
    dispersionDeg: 0.01,
    inlierWeightRatio: 0.95,
    sourceWidth: 100,
    sourceHeight: 200,
    outputWidth: applied ? 101 : 100,
    outputHeight: applied ? 201 : 200,
    sourcePageWidthPt: 100,
    sourcePageHeightPt: 200,
    outputPageWidthPt: applied ? 101 : 100,
    outputPageHeightPt: applied ? 201 : 200,
    dpi: 72,
    jpegBytes: applied
        ? Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9])
        : null,
  );
}

class _Harness {
  _Harness(List<int> pages) {
    tracker = OcrRealignProgressTracker(pages.length);
    walk = OcrRealignWalk(
      pages: pages,
      pageSizeOf: (_) => <double>[100, 200],
      renderScaleFactor: 0.5,
      render: (page, asked) {
        events.add('render:$page');
        askedScales[page] = asked;
        final gate = Completer<Uint8List?>();
        renders[page] = gate;
        return gate.future;
      },
      submit: (page, jpeg, widthPt, heightPt, onProgress) {
        events.add('submit:$page');
        submitted[page] = jpeg;
        pageSizes[page] = <double>[widthPt, heightPt];
        progress[page] = onProgress;
        final gate = Completer<OcrRealignResult?>();
        answers[page] = gate;
        return gate.future;
      },
      apply: (page, result) {
        events.add('apply:$page');
        results[page] = result;
        if (result.applied) applied.add(page);
      },
      cancelPool: () {
        cancelCalls++;
        return cancelGate?.future ?? Future<void>.value();
      },
      tracker: tracker,
      publish: () => publishes++,
      isCurrent: () => current,
      log: logs.add,
    );
  }

  late final OcrRealignProgressTracker tracker;
  late final OcrRealignWalk walk;
  final List<String> events = <String>[];
  final List<String> logs = <String>[];
  final List<int> applied = <int>[];
  final Map<int, double> askedScales = <int, double>{};
  final Map<int, List<double>> pageSizes = <int, List<double>>{};
  final Map<int, Uint8List> submitted = <int, Uint8List>{};
  final Map<int, Completer<Uint8List?>> renders =
      <int, Completer<Uint8List?>>{};
  final Map<int, Completer<OcrRealignResult?>> answers =
      <int, Completer<OcrRealignResult?>>{};
  final Map<int, void Function(OcrRealignPoolProgress)> progress =
      <int, void Function(OcrRealignPoolProgress)>{};
  final Map<int, OcrRealignResult> results = <int, OcrRealignResult>{};
  Completer<void>? cancelGate;
  int cancelCalls = 0;
  int publishes = 0;
  bool current = true;
}

/// A minimal JPEG marker sequence with a SOF0 header; the component
/// count of the frame answers the [components] argument.
Uint8List _jpeg(int width, int height, {int components = 3}) =>
    Uint8List.fromList(<int>[
      0xff, 0xd8,
      0xff, 0xc0, 0x00, 0x11, 0x08,
      (height >> 8) & 0xff, height & 0xff,
      (width >> 8) & 0xff, width & 0xff,
      components,
      0x01, 0x11, 0x00,
      0x02, 0x11, 0x00,
      0x03, 0x11, 0x00,
      0xff, 0xd9,
    ]);
/// One scanned page whose single full-page image may carry an array
/// filter; the optional orphan and info objects answer the rewrite
/// tests.
Uint8List _scanPdf(
    {bool arrayFilter = false, bool orphan = false, bool info = false}) {
  final jpeg = _jpeg(4, 2);
  final filter = arrayFilter ? '/Filter [/DCTDecode]' : '/Filter /DCTDecode';
  final out = BytesBuilder();
  void ascii(String value) => out.add(latin1.encode(value));
  final offsets = <int, int>{};
  void object(int number, String dictionary, [Uint8List? data]) {
    offsets[number] = out.length;
    ascii('$number 0 obj\n');
    if (data == null) {
      ascii('$dictionary\nendobj\n');
    } else {
      ascii('$dictionary\nstream\n');
      out.add(data);
      ascii('\nendstream\nendobj\n');
    }
  }
  ascii('%PDF-1.4\n');
  object(1, '<< /Type /Catalog /Pages 2 0 R >>');
  object(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 >>');
  object(3, '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] '
      '/Resources << /XObject << /Im1 5 0 R >> >> /Contents 4 0 R >>');
  const content = 'q\n200 0 0 100 0 0 cm\n/Im1 Do\nQ\n';
  object(4, '<< /Length ${latin1.encode(content).length} >>',
      Uint8List.fromList(latin1.encode(content)));
  object(5, '<< /Type /XObject /Subtype /Image /Width 4 /Height 2 '
      '/ColorSpace /DeviceRGB /BitsPerComponent 8 $filter '
      '/Length ${jpeg.length} >>', jpeg);
  if (orphan) {
    object(6, '<< /Type /XObject /Subtype /Image /Width 4 /Height 2 '
        '/OrphanMarker (ORPHANSCAN) /ColorSpace /DeviceRGB '
        '/BitsPerComponent 8 $filter /Length ${jpeg.length} >>', jpeg);
  }
  if (info) {
    object(7, '<< /Producer (KeepMeProducer) >>');
  }
  /* the xref rows cover every seat up to the highest number written
     ( a gap answers a free row, the walk of the rewrite never
     guesses ); the no-root test writes the orphan without the info
     object, the seat 7 stays free */
  final top = info ? 8 : (orphan ? 7 : 6);
  final xrefAt = out.length;
  ascii('xref\n0 $top\n0000000000 65535 f \n');
  for (var number = 1; number < top; number++) {
    final at = offsets[number];
    ascii(at == null
        ? '0000000000 65535 f \n'
        : '${at.toString().padLeft(10, '0')} 00000 n \n');
  }
  final trailerDict = info
      ? '<< /Size $top /Root 1 0 R /Info 7 0 R >>'
      : '<< /Size $top /Root 1 0 R >>';
  ascii('trailer\n$trailerDict\n');
  ascii('startxref\n$xrefAt\n%%EOF\n');
  return out.toBytes();
}

/// The echo translator of the widget test: every key answers itself.
class _Echo {
  static String t(String key) => key;
}

String _renderClientSource() => [
      'pdf_render_client.dart',
      'pdf_render_shard.dart',
      'pdf_render_facade.dart',
      'pdf_render_reads.dart',
      'pdf_render_tile_queue.dart',
    ]
        .map((name) => File('lib/render_worker/$name').readAsStringSync())
        .join();

String _osSandboxSource() {
  var source = File('windows/runner/os_sandbox.cpp').readAsStringSync();
  const fragments = ['core', 'spawn'];
  for (final fragment in fragments) {
    source = source.replaceFirstMapped(
      '#include "os_sandbox/$fragment.inc"\n',
      (_) => File('windows/runner/os_sandbox/$fragment.inc').readAsStringSync(),
    );
  }
  return source;
}

String _pdfOcrNativeSource() {
  var source = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  const fragments = [
    'foundation',
    'legacy_exports',
    'detection',
    'coverage',
    'recognition',
  ];
  for (final fragment in fragments) {
    source = source.replaceFirstMapped(
      '#include "pdf_ocr_native/$fragment.inc"\n',
      (_) => File('native/pdf_ocr/pdf_ocr_native/$fragment.inc')
          .readAsStringSync(),
    );
  }
  return source;
}

/// Reads the editor state across its textual `part` modules so the
/// original source contracts keep seeing every moved declaration.
String _screenSource() => [
      'screen.dart',
      'screen_actions.dart',
      'screen_view.dart',
      'screen_impl.dart',
    ]
        .map((name) => File('lib/pdf_editor/$name').readAsStringSync())
        .join();

String _ocrWorkerMainSource() {
  final source =
      File('lib/pdf_editor/ocr/ocr_worker_main.dart').readAsStringSync();
  return source.replaceFirstMapped(
    "part 'ocr_worker_operations.dart';\n",
    (_) => File('lib/pdf_editor/ocr/ocr_worker_operations.dart')
        .readAsStringSync(),
  );
}

void main() {
  group('Lot 421', () {
    // original file: pdf_ocr_lot421_test.dart
    /* Lot 421: the exports of the OCR core, PROVEN by the source itself.
       The runner links native/pdf_ocr/pdf_ocr_native.cpp into its own
       executable, where DynamicLibrary.process() reads the EXPORT TABLE
       of the image. A symbol the linker keeps internal answers null, the
       worker refuses its engine and the whole recognition dies on the
       first click: that is exactly what happened between the lot 403 and
       the 15/12, three design logs said 'the native OCR core never
       resolved' while the export library of the built runner carried 81
       pdfc_* names and not one pdfo_*. The crypt core has walked the same
       road ( native/pdf_crypt/pdf_crypt_native.h, lot 410 ): its header
       spells PDFC_EXPORT on every export, the OCR header spelled nothing
       but extern "C", which gives the linkage and never the export.
       This file pins the pair with no compiler and no shared library: the
       header publishes PDFO_EXPORT for both platforms, the declarations
       carry it, the definitions of the .cpp carry it too, and the
       names of the C API never drift. SPDX-License-Identifier: MIT. */

    /// The C API of the core, the list the Dart binding and the smoke pin.
    const List<String> _exports = <String>[
      'pdfo_dict_size',
      'pdfo_dict_entry',
      'pdfo_ctc_decode',
      'pdfo_step_confidence',
      'pdfo_boxes_from_map',
      'pdfo_split_band',
      'pdfo_prep_det',
      'pdfo_prep_rec',
      'pdfo_recognize_rgb',
      'pdfo_set_rec_max_width',
      'pdfo_rec_max_width',
      'pdfo_set_det_cap',
      'pdfo_det_cap',
      'pdfo_line_confidence',
      'pdfo_last_error',
      'pdfo_dict_size_ex', // lot 497
      'pdfo_dict_entry_ex', // lot 497
      'pdfo_ctc_decode_ex', // lot 497
      'pdfo_step_confidence_ex', // lot 497
      'pdfo_line_confidence_ex', // lot 497
      'pdfo_boxes_from_map_ex', // lot 497
      'pdfo_split_band_ex', // lot 497
      'pdfo_prep_det_ex', // lot 497
      'pdfo_prep_rec_ex', // lot 497
      'pdfo_recognize_rgb_ex', // lot 497
      'pdfo_set_page_timing_enabled', // lot 621: interactive page diagnostics
      'pdfo_last_page_timing', // lot 621: interactive page diagnostics
      'pdfo_set_page_geometry', // lot 622: processed page geometry
      'pdfo_small_page_single_band', // lot 622: small-page band rule
      'pdfo_plan_coverage_ex', // lot 622: uncovered-area planner
      'pdfo_set_layout_boxes', // lot 623: PP-Layout coverage input
    ];
    /// The names prefixed by the export macro of [src]: the regex walks
    /// the macro, skips what separates it from the name ( a return type,
    /// spaces, a newline ) and stops at the parenthesis of the arguments.
    Set<String> _exportedIn(String src) => RegExp(
            r'PDFO_EXPORT[^(]*\b(pdfo_\w+)\s*\(')
        .allMatches(src)
        .map((RegExpMatch m) => m.group(1)!)
        .toSet();

      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
      final core =
          (_pdfOcrNativeSource() +
          File('native/pdf_ocr/pdf_ocr_ex.cpp').readAsStringSync());

      test('the header spells the export macro of both platforms ( lot 421 )',
          () {
        /* the Windows half is the one that failed: extern "C" alone
           leaves the symbol inside the image and GetProcAddress on the
           main module answers null. The Linux half is the visibility
           clause the ENABLE_EXPORTS of the runner honours. */
        expect(header, contains('__declspec(dllexport)'),
            reason: 'the Windows half of PDFO_EXPORT is gone: the runner '
                'exports nothing and DynamicLibrary.process() answers null');
        expect(header, contains('__attribute__((visibility("default")))'),
            reason: 'the Linux half of PDFO_EXPORT is gone: the runner '
                'exports nothing and DynamicLibrary.process() answers null');
        expect(header, contains('#define PDFO_EXPORT'),
            reason: 'the macro itself is gone, the declarations below read it');
      });

      test('the header publishes every export of the C API ( lot 421 )', () {
        expect(_exportedIn(header).toList()..sort(), _exports.toList()..sort(),
            reason: 'an export the header publishes without PDFO_EXPORT is a '
                'symbol the runner never exports');
      });

      test('the core defines every export under the same macro ( lot 421 )',
          () {
        /* the declaration carries the attribute to the definition on
           MSVC, but the pair stays readable, auditable and symmetric */
        expect(_exportedIn(core).toList()..sort(), _exports.toList()..sort(),
            reason: 'the definition of an export lost its PDFO_EXPORT');
        final bare = RegExp(r'^(?:int|double)\s+pdfo_', multiLine: true)
            .allMatches(core)
            .map((RegExpMatch m) => m.group(0)!)
            .toList();
        expect(bare, isEmpty,
            reason: 'a definition without the macro keeps the symbol '
                'internal, the runner then exports $bare for nothing');
      });

      test('the C API keeps its thirty-one names ( lots 421 to 623 )', () {
        /* every name is a contract: the Dart binding looks up
           pdfo_recognize_rgb, the smoke calls the other thirteen. A rename
           without its callers is a dead lot, the count is the alarm. */
        expect(_exports.length, 31); // lot 497, lot 621, lot 622 and lot 623 exports
        expect(_exportedIn(header).length, _exports.length);
      });
  });

  group('Lot 423', () {
    // original file: pdf_ocr_lot423_test.dart
    /* Lot 423: the text layer of the OCR carries its own separators,
       and the recognition frame walks the scale of its own yml. Two
       contracts, both pure: a sweep of the reader must answer the
       spaces and the lines of the print ( the layer used to glue
       "L'ensemble sera" into "L'ensemblesera" and the lines into
       one ), and the rec frame must never wear the ImageNet
       statistics of the detector. SPDX-License-Identifier: MIT. */

    /// One placed word, the shapes the layer builds.
    OcrLayerWord word(String text, double left, double top,
            [double width = 40, double height = 12]) =>
        OcrLayerWord(
            PageOcrWord(text, left, top, width, height), left, top, width,
            height, height * 0.72);

      group('the separators of the text layer', () {
        test('a space between two words of the same line', () {
          final texts = ocrLayerStrings([
            word("L'ensemble", 0, 0),
            word('sera', 60, 0),
          ]);
          expect(texts, ["L'ensemble ", 'sera\n']);
        });

        test('one paragraph joins its lines without gluing words', () {
          final texts = ocrLayerStrings([
            word('premiere', 0, 0),
            word('ligne', 80, 0),
            word('seconde', 0, 20),
            word('ligne', 80, 20),
          ]);
          expect(texts, ['premiere ', 'ligne ', 'seconde ', 'ligne\n']);
          expect(texts.join(), 'premiere ligne seconde ligne\n');
        });

        test('a real paragraph break keeps a space before its newline', () {
          final texts = ocrLayerStrings([
            word('premiere', 0, 0),
            word('ligne', 80, 0),
            word('nouveau', 0, 60),
            word('paragraphe', 80, 60),
          ]);
          expect(texts, ['premiere ', 'ligne \n', 'nouveau ', 'paragraphe\n']);
          expect(texts.join().replaceAll('\n', ''),
              'premiere ligne nouveau paragraphe');
        });

        test('a space the recognition emitted never doubles', () {
          final texts = ocrLayerStrings([
            word('géré ', 0, 0),
            word(' par', 60, 0),
          ]);
          expect(texts, ['géré ', 'par\n']);
          expect(texts.join(), 'géré par\n');
        });

        test('a single word closes its line', () {
          expect(ocrLayerStrings([word('seul', 0, 0)]), ['seul\n']);
        });

        test('an empty word carries no separator', () {
          expect(ocrLayerStrings([word('', 0, 0), word('mot', 40, 0)]),
              ['', 'mot\n']);
        });

        test('the layer positions still land every word in its box', () {
          final placed = ocrLayerPositions(
              [const PageOcrWord('mot', 10, 20, 30, 12)], 100, 200, 50, 100);
          expect(placed.length, 1);
          expect(placed.first.left, 20);
          expect(placed.first.top, 40);
          expect(placed.first.width, 60);
          expect(ocrLayerStrings(placed), ['mot\n']);
        });
      });

      group('the scale of the recognition frame', () {
        test('the rec frame walks v / 127.5 - 1, not the ImageNet', () {
          expect(ppocrv6RecScale, 127.5);
          /* the two ends of the ramp: black answers -1, white +1, the
             padded pixels of the frame stay black */
          double scale(int v) => v / ppocrv6RecScale - 1;
          expect(scale(0), -1.0);
          expect(scale(255), 1.0);
          /* the ImageNet statistics answer 2.12 and 2.25 there: the
             doubled contrast the head read every glyph through */
          final blackImagenet = (0 / 255 - ppocrv6Mean[0]) / ppocrv6Std[0];
          expect(blackImagenet, lessThan(-2.0));
        });
      });
  });

  group('Lot 424', () {
    // original file: pdf_ocr_lot424_test.dart
    /* Lot 424: the detector reads the page in tiles, PROVEN by the source
       itself. A 300 dpi A4 scan lands on the core as 2480 by 3507 pixels,
       and pdfo_prep_det shrinks the longer side under gDetCap ( 1568, the
       kDetCapDefault of the lot 476 ):
       the model then reads the page at 134 dpi, where the eight point lines
       of the general conditions stand ten pixels high and never answer a
       box. The measurement of the 15/12 says the same thing twice: NAPS2 (
       Tesseract ) reads 364 words on the first page of the Lapeyre invoice,
       the core read 99, and every word it kept scored 0.96. The filter was
       never the problem, the detector never saw the rest of the page.
       This file pins the detector with no compiler and no model: the
       constants, the rectangle preparation of the detector, the grid of the
       seams, and the fact that the whole page call still answers what it
       always did. Which piece OWNS a word is the lot 425, its own file.
       Lot 478 replaced the square tiles with full-width bands and renamed
       the axis helpers; the assertions below pin that current contract.
       SPDX-License-Identifier: MIT. */

      final core = _pdfOcrNativeSource();
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();

      test('the detector prepares one rectangle of the page ( lot 424 )', () {
        expect(core, contains('static int prepDetRect('),
            reason: 'the preparation of a rectangle of the page is gone, the '
                'tiles have no way to read their own pixels');
        expect(core, contains('rx + (x + 0.5) * (double)tw / rw - 0.5'),
            reason: 'the sampling forgot the origin of the tile, every tile '
                'would read the top left corner of the page');
        expect(
            core,
            contains('prepDetRect(rgb, w, h, 0, 0, w, h, gDetCap, out, cap,'),
            reason: 'the whole page call of pdfo_prep_det no longer walks the '
                'full rectangle with the cap, the smoke and the Dart contract '
                'of the lot 421 read other bytes');
      });

      test('the page is cut in bands that fit under the cap ( lot 424 )', () {
        expect(core, contains('const int kTileOverlap = 96;'),
            reason: 'the seam of two bands is gone, a word sitting on a border '
                'would be cut in two halves neither band reads');
        expect(core, contains('int axisCount(int size, int extent) {'),
            reason: 'the number of bands of an axis is gone');
        expect(
            core, contains('int axisStart(int i, int n, int size, int extent) {'),
            reason: 'the origin of a band is gone');
        expect(core, contains('if (size <= extent) return 1;'),
            reason: 'a page under the extent must stay one single band, the path '
                'of the small images and of the smoke never moves');
      });

      test('the pipeline detects tile by tile and reads the page boxes', () {
        expect(core, contains('detectPage(rgb, w, h, det, detCtx, &boxes)'),
            reason: 'pdfo_recognize_rgb no longer calls the tiled detection, '
                'the whole page lands on the model at 134 dpi again');
        expect(core, contains('const int cx = clampInt(b.x, 0, w - 1);'),
            reason: 'the boxes already walk the pixels of the page, dividing '
                'them by a ratio would slide every word of a tile');
        expect(core, isNot(contains('const int ox = dartRound(b.x / ratio);')),
            reason: 'the old single tile mapping is back');
      });

      test('the header names the bands of the detection ( lot 424 )', () {
        expect(header,
            contains('in BANDS of its full width, seamed by 96 pixels'),
            reason: 'the C API of the core no longer says how the detection '
                'walks a page taller than the cap');
      });
  });

  group('Lot 425', () {
    // original file: pdf_ocr_lot425_test.dart
    /* Lot 425: every word has ONE owner, PROVEN by the source itself. The
       lot 424 cut a page taller than the 1568 pixels of the detector in
       tiles that overlap, and folded the twins of a seam by their centre
       and their size within ten pixels. Two tiles never agree that well on
       a wide line: they disagree by tens of pixels on its ends while
       covering 95 % of the same ink, so nothing was folded and the words
       of every seam came back twice ( the dialog of the 15/12 at 20h31
       reads "RUE RUE ARMAND ARMA NUMES", 190 boxes on the invoice against
       139 before the tiling, 348 on the contract against 228 ).
       The fix is arithmetical: every axis splits the page at the middle of
       its seams, one cell per tile, the cells partition the page, and a
       box belongs to the tile whose cell holds its centre. A second guard
       catches the two boxes of one seam that straddle the boundary with
       shifted centres: half of the union, or the bigger box swallowing the
       smaller one at the same height, is the same ink.
       This file pins that ownership, that guard, the reading order and the
       log line that counts boxes and words apart ( a box carries a CHUNK
       of the line, never a single word ). Lot 478 renamed the axis helpers
       for full-width bands; it did not change the ownership rule pinned below.
       SPDX-License-Identifier: MIT. */

      final core = _pdfOcrNativeSource();
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
      final screen =
          File('lib/pdf_editor/screen_ocr.dart').readAsStringSync();

      test('every axis splits the page in one cell per band ( lot 425 )', () {
        expect(
            core, contains('int axisCellStart(int i, int n, int size, int extent) {'),
            reason: 'the cell of a band is gone, a word of a seam answers in '
                'two bands again');
        expect(
            core, contains('int axisCellEnd(int i, int n, int size, int extent) {'),
            reason: 'the end of the cell of a band is gone');
        expect(core, contains('axisStart(i - 1, n, size, extent) + extent +'),
            reason: 'the first boundary of a cell is no longer the middle of '
                'the seam its two bands share');
        expect(core, contains('return seam / 2;'),
            reason: 'the boundary must sit in the middle of the seam, not on '
                'one of its edges');
        expect(core, contains('if (i >= n - 1) return size;'),
            reason: 'the last band must own up to the edge of the page, or '
                'the right strip and the bottom strip have no owner');
      });

      test('a box belongs to the cell of its centre ( lot 425 )', () {
        expect(
            core,
            contains('const int cellX0 = axisCellStart(tx, cols, w, grid.ex);'),
            reason: 'the detection no longer asks for the cell of its band');
        expect(core, contains('const int cx = page.x + page.w / 2;'),
            reason: 'the centre of the box left the page space');
        expect(
            core,
            contains('if (cx < cellX0 || cx >= cellX1 || cy < cellY0 || '
                'cy >= cellY1) {'),
            reason: 'the ownership test is gone, a seam answers twice');
      });

      test('two boxes of the same ink answer once ( lot 425 )', () {
        expect(core, contains('long boxIntersection(const PdfoBox& a, '
            'const PdfoBox& b) {'),
            reason: 'the shared area of two boxes is gone');
        expect(core, contains('bool sameInk(const PdfoBox& a, '
            'const PdfoBox& b) {'),
            reason: 'the second guard of the seams is gone');
        expect(core, contains('const double kTileSameIou = 0.50;'),
            reason: 'two boxes covering half of each other are not folded');
        expect(core, contains('const double kTileSwallow = 0.75;'),
            reason: 'a line no longer swallows the word boxes it covers');
        expect(core, contains('ratio <= kTileSameHeight'),
            reason: 'a box merged over two lines could swallow them both');
        expect(core, contains('if (!twin) boxes->push_back(page);'),
            reason: 'both answers of a seam reach the text layer');
        expect(core, contains('if (page.score > kept.score) kept = page;'),
            reason: 'the softer of two answers of a seam is kept');
        expect(core, isNot(contains('kTileSamePx')),
            reason: 'the ten pixel tolerance is back: it never matched a '
                'wide line and doubled the page');
        expect(
            core,
            isNot(contains(
                'bool sameBox(const PdfoBox& a, const PdfoBox& b) {')),
            reason: 'the pixel dedupe of the lot 424 is back');
      });

      test('the boxes of every tile read in the order of the page ( lot 425 )',
          () {
        expect(core, contains('sortReadingOrder(*boxes);'),
            reason: 'the boxes stay in the order of the tiles, the layer then '
                'reads the right column before the left one');
      });

      test('the log counts the boxes and the words apart ( lot 425 )', () {
        expect(screen, contains('boxes, '),
            reason: 'the log still calls a box a word, and a box carries a '
                'whole chunk of the line');
        expect(screen, contains('words, score '),
            reason: 'the log no longer counts the words of the text, the '
                'compare with NAPS2 has no number');
      });

      test('the header says the box has one owner ( lot 425 )', () {
        expect(header, contains('one single owner, the cell of its centre'),
            reason: 'the C API of the core no longer says who owns a box');
      });
  });

  group('Lot 426', () {
    // original file: pdf_ocr_lot426_test.dart
    /* Lot 426: two partial answers of one printed line become their union,
       PROVEN by the source itself. After the lot 425 every box has one
       owner, but a tile that cuts a line at its own place answers a box
       covering the first words while its neighbour answers one covering
       the last ones: two centres, two cells, and each half covers about a
       third of the other, so neither the cell nor the half of the union
       of the lot 425 folds them. The dialog of the 15/12 at 21h10 still
       reads "un un ensemble immobilier immobilier" and "a a ete depose
       depose le le" on the contract: 331 boxes survived where the page
       carries about a hundred lines.
       This file pins the band both boxes must share, the union that
       replaces them, and the sweep that restarts after every merge.
       SPDX-License-Identifier: MIT. */

      final core = _pdfOcrNativeSource();
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();

      test('two boxes share the band of a printed line ( lot 426 )', () {
        expect(core, contains('const double kTileBandShare = 0.70;'),
            reason: 'the share of the height that makes two boxes one line '
                'is gone');
        expect(core, contains('bool sameBand(const PdfoBox& a, '
            'const PdfoBox& b) {'),
            reason: 'the band test is gone, a line cut by two tiles answers '
                'twice');
        expect(core, contains('return (double)common / small >= kTileBandShare;'),
            reason: 'the band no longer compares the common height to the '
                'smaller one');
        expect(core, contains('if (ratio > kTileSameHeight) return false;'),
            reason: 'a box merged over two lines could join a single line');
      });

      test('the union replaces the two partial answers ( lot 426 )', () {
        expect(core, contains('PdfoBox unionBox(const PdfoBox& a, '
            'const PdfoBox& b) {'),
            reason: 'the union of two boxes of a line is gone');
        expect(core, contains('out.score = a.score > b.score ? a.score : '
            'b.score;'),
            reason: 'the union forgets the sharper of the two answers');
        expect(core, contains('if (!sameBand(*i, *j)) continue;'),
            reason: 'the sweep merges boxes of two different lines');
        expect(core, contains('if (boxIntersection(*i, *j) <= 0) continue;'),
            reason: 'the sweep merges two words of a line side by side, they '
                'never overlap');
        expect(core, contains('*i = unionBox(*i, *j);'),
            reason: 'the union of a line never reaches the list');
        expect(core, contains('boxes->erase(j);'),
            reason: 'the second half of the line stays and prints twice');
        expect(core, contains('while (again) {'),
            reason: 'one pass only: a union never catches the box the first '
                'pass left behind');
      });

      test('the header names the union of a line ( lot 426 )', () {
        expect(header,
            contains('partial answers of one printed line become their union'),
            reason: 'the C API of the core no longer says how a line cut by '
                'two tiles answers once');
        expect(header, contains('one printed line become their union'),
            reason: 'the comment of pdfo_recognize_rgb lost the lot 426');
      });
  });

  group('Lot 427', () {
    // original file: pdf_ocr_lot427_test.dart
    /* Lot 427: a crop the detector merged over two printed lines answers
       one chunk per line, PROVEN by the source itself. The lot 426 gave
       a printed line one box, but the detector sometimes answers ONE box
       over two of them ( a label and its value on two rows, a small
       block of a header ) and the head then read a single frame carrying
       both: the columns of the two lines are the same columns, so the
       runs cut across them and the chunks alternate. The dialog of the
       15/12 at 21h39 read "votre vendeur Votre vendeur conseil est
       service EST CHRISTELLE C." where the page prints one label per
       row.
       This file pins the rows of ink that cut the lines, the fold that
       keeps the dot of an i inside its line, the rows every line owns,
       and the frame of a single line, that never moves.
       SPDX-License-Identifier: MIT. */

      final core = _pdfOcrNativeSource();
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();

      test('the rows of ink cut the crop into its lines ( lot 427 )', () {
        expect(core, contains('std::vector<char> rowInk((size_t)h0, 0);'),
            reason: 'the rows of ink of the crop are gone, the column profile '
                'mixes the words of two printed lines again');
        expect(core, contains('if (bands.empty()) return 0;'),
            reason: 'a white crop no longer answers no segment');
        expect(core,
            contains('(i == 0) ? 0 : (bands[i - 1].second + 1 + '
                'bands[i].first) / 2;'),
            reason: 'the first line no longer starts on the top of the crop');
        expect(core,
            contains(': (bands[i - 1].second + 1 + bands[i].first) / 2;'),
            reason: 'the two lines no longer share the middle of their gap');
        expect(core, contains(': (bands[i].second + 1 + bands[i + 1].first) / 2;'),
            reason: 'the last line no longer reaches the bottom of the crop');
      });

      test('every line answers its own rows ( lot 427 )', () {
        expect(core, contains('seg.y = y0 + top;'),
            reason: 'the chunk lost the top of its own line');
        expect(core, contains('seg.h = bottom - top;'),
            reason: 'the chunk lost the rows of its own line');
        expect(core, isNot(contains('segs[i].y = y0;')),
            reason: 'a chunk rides the full height of the crop again, the head '
                'reads two lines in one frame');
      });

      test('the dot of an i never cuts a line in two ( lot 427 )', () {
        expect(core, contains('const bool near = gapRows < tall;'),
            reason: 'a band further than a line is folded into its neighbour');
        expect(core, contains('const bool piece = 2 * thin < tall;'),
            reason: 'the dot of an i stands twice thinner than its line');
        expect(core, contains('const bool thinGap = 4 * gapRows < tall;'),
            reason: 'a gap under a quarter of the band no longer folds');
        expect(core, contains('if (near && (piece || thinGap)) {'),
            reason: 'the fold of the diacritics is gone');
      });

      test('the chunks follow the height of their own line ( lot 427 )', () {
        expect(core, contains('int gap = (int)std::ceil(bandH * kRecGapRatio);'),
            reason: 'the gap of the words reads the height of the whole crop');
        expect(core,
            contains('(int)std::floor((double)gRecMaxWidth * bandH / '
                'kRecHeight);'),
            reason: 'the aspect of a chunk reads the height of the whole crop');
      });

      test('the header names the lines of a crop ( lot 427 )', () {
        expect(header, contains('Splits a crop into the printed lines it carries'),
            reason: 'the C API of the splitter no longer says it cuts lines');
        expect(header,
            contains('the dot of an i or the accent of a capital sits a few'),
            reason: 'the header lost the fold of the diacritics');
        expect(header, contains('cuts a line in two,'),
            reason: 'the header lost the reason of the fold');
        expect(header, contains('the rows of their own line for a'),
            reason: 'the header still promises the full height of the crop');
        expect(header, contains('two printed lines answers them one after'),
            reason: 'the comment of pdfo_recognize_rgb lost the lot 427');
      });
  });

  group('Lot 428', () {
    // original file: pdf_ocr_lot428_test.dart
    /* Lot 428: a gap twice the height of the line separates two COLUMNS,
       PROVEN by the source itself. The lot 427 cut a crop in its printed
       lines, but the chunks still packed every run of a line until the
       frame reached its aspect: a table row of the invoice ( code,
       designation, quantity, unit, three amounts ) landed in three or
       four frames, each carrying pieces of neighbouring cells, and the
       dialog read "901710 DERBOURSABLE LA OSE HT EUR". A cell sits a
       hundred pixels from its neighbour where the line stands twenty
       five high; a word space stays under half of the height. The frame
       now breaks on the COLUMN, so every cell answers its own segment.
       SPDX-License-Identifier: MIT. */

      final core = _pdfOcrNativeSource();
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();

      test('the gap of a column is twice the height of the line ( lot 428 )', () {
        expect(core, contains('const double kRecColGapRatio = 2.0;'),
            reason: 'the gap of a column is gone, a table row packs in one '
                'frame again');
        expect(core,
            contains('const int columnGap = (int)std::ceil(bandH * '
                'kRecColGapRatio);'),
            reason: 'the column gap no longer follows the height of the line');
      });

      test('a run leaves its chunk on the column, not only on the aspect '
          '( lot 428 )', () {
        expect(core, contains('const int gapBefore = runStart[(size_t)r] - '
            'runEnd[(size_t)r - 1];'),
            reason: 'the walk no longer reads the gap before a run');
        expect(core, contains('if (!wide && gapBefore <= columnGap) continue;'),
            reason: 'a run joins its chunk whatever the gap before it');
        expect(core, contains('pushChunk(chunkFirst, r - 1);'),
            reason: 'the cell of the two columns before the gap never closes');
        expect(core, contains('pushChunk(chunkFirst, (int)runStart.size() - 1);'),
            reason: 'the last cell of the line never answers');
        expect(core, contains('const auto pushChunk = [&](int from, int to) {'),
            reason: 'the segment of a cell is built in one place only');
        expect(core, contains('seg.w = runEnd[(size_t)to] - '
            'runStart[(size_t)from] + 1;'),
            reason: 'a segment no longer covers the runs of its own cell');
      });

      test('the header names the column of a table row ( lot 428 )', () {
        expect(header, contains('separates two COLUMNS'),
            reason: 'the C API of the splitter no longer says it cuts columns');
        expect(header, contains('every cell of a table row answers its own'),
            reason: 'the header lost the reason of the column gap');
      });
  });

  group('Lot 442', () {
    // original file: pdf_ocr_lot442_test.dart
    /* Lot 442: the frame of the recognition takes the natural width of
       the printed line, PROVEN by the source itself. The lot 402 pinned
       the 320 of its training and packed the words of a line into chunks
       of bounded aspect, so the head read a full line of an invoice
       through a frame three times too narrow and a table cell through a
       frame that carried pieces of its neighbours. resize_norm_img of
       Paddle builds the frame the other way: the height 48, the width
       the ratio of the line asks for, the line never cut. The crop of a
       box is now the box itself, the unclip already carries the margin
       of the polygon, and a head that refuses a wide frame drops the
       whole process on the 320 of the lot 402 instead of answering -4.
       SPDX-License-Identifier: MIT. */

      final core = _pdfOcrNativeSource();
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
      final smoke =
          File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();

      test('the frame of the head takes the natural width of the line '
          '( lot 442 )', () {
        expect(
            core,
            contains(
                'const int kRecFrameCap = 16384;'),
            reason: 'the cap of the frame of the head is gone');
        expect(
            core,
            contains(
                'pdfoTensorLength(3, rec, kRecHeight, &frameLength)'),
            reason: 'the frame pads a fixed width again');
        expect(
            core,
            contains(
                'if (recFrame.size() < (size_t)frameNeed) {'),
            reason: 'the frame of the line never grows to its width');
        expect(
            core,
            contains(
                'const size_t plane = frameLength / 3;'),
            reason: 'the plane of the frame is not the frame');
        expect(
            core,
            contains(
                'refused = true;'),
            reason: 'a refusal of the head no longer leaves the segment');
        expect(
            core,
            contains('pdfoTensorLength(steps, classes, 1, &logitsNeeded)'),
            reason: 'the reader still guesses the steps of a wide frame '
                'instead of reading the real shape of the runtime');
        expect(
            core,
            isNot(contains(
                'const int padY = dartRound(oh * 0.4);')),
            reason: 'the crop grows a SECOND time over the unclip');
        expect(
            core,
            isNot(contains(
                'kRecChunkRatio')),
            reason: 'the aspect of the lot 399 still cuts the line');
      });

      test('a head that refuses the width falls back on the 320 '
          '( lot 442 )', () {
        expect(
            core,
            contains(
                'int gRecMaxWidth = kRecFrameCap;'),
            reason: 'the knob of the frame is gone');
        expect(
            core,
            contains(
                'setRecFrameCap(kRecMaxWidth);'),
            reason: 'a refusal never drops the process on the old frame');
        expect(
            core,
            contains(
                'if (attempt == 0 && gRecMaxWidth > kRecMaxWidth) {'),
            reason: 'the fallback does not retry the box');
        expect(
            core,
            contains(
                'outWords.resize(wordsMark);'),
            reason: 'the wide attempt keeps the words it wrote');
        expect(
            core,
            contains(
                '(double)gRecMaxWidth * bandH / kRecHeight'),
            reason: 'the splitter ignores the width of the frame');
        expect(
            core,
            contains(
                'PDFO_EXPORT void pdfo_set_rec_max_width(int w) {'),
            reason: 'the setter of the frame is not exported');
        expect(
            core,
            contains(
                'PDFO_EXPORT int pdfo_rec_max_width(void) {'),
            reason: 'the getter of the frame is not exported');
        expect(
            smoke,
            contains(
                'if (c && c->maxW > 0 && w > c->maxW) return 4;'),
            reason: 'the smoke cannot refuse a wide frame');
        expect(
            smoke,
            contains(
                'PDFO_CHECK(recW == 8000);'),
            reason: 'the smoke never checks the cap of the frame');
      });

      test('the header names the frame of the line ( lot 442 )', () {
        expect(
            header,
            contains(
                'the frame IS the line'),
            reason: 'the C API of the frame does not say it is the line');
        expect(
            header,
            contains(
                'PDFO_EXPORT void pdfo_set_rec_max_width(int w);'),
            reason: 'the C API hides the knob of the frame');
        expect(
            header,
            contains(
                'costs its words, never the page'),
            reason: 'the header still promises -4 for a refused crop');
      });
  });

  group('Lot 443', () {
    // original file: pdf_ocr_lot443_test.dart
    /* Lot 443: the score of a line reads the characters the CTC kept,
       PROVEN by the source itself. The lot 397 averaged pdfo_step_confidence
       over EVERY step of the head: the blanks between two glyphs and the
       repeated steps of the greedy path carry the highest probabilities of
       their row, so a line the head had read wrong answered 0.98 and the
       filter of the Dart side at 0.5 never dropped a word. The rule of
       rec_postprocess reads the other way: the mean of the max of the steps
       the decode KEEPS, the repeats collapsed and the blank out. That score
       falls where the head hesitates, and the 0.5 of kOcrMinScore keeps its
       meaning.
       SPDX-License-Identifier: MIT. */

      final core = (_pdfOcrNativeSource() +
          File('native/pdf_ocr/pdf_ocr_ex.cpp').readAsStringSync());
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
      final smoke =
          File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();

      test('the score of a line reads the kept steps ( lot 443 )', () {
        expect(
            core,
            contains(
                'PDFO_EXPORT double pdfo_line_confidence(const int* idx, int n,'),
            reason: 'the mean of the kept steps is not exported');
        expect(
            core,
            contains(
                'pdfo_line_confidence_ex('),
            reason: 'the word keeps the mean over every step');
        expect(
            core,
            isNot(contains(
                'sum += pdfo_step_confidence(&logits[(size_t)st * classes], '
                'classes);')),
            reason: 'the loop still sums every step of the row');
        expect(
            core,
            contains(
                'if (kept <= 0) return 0.0;'),
            reason: 'a line nothing keeps answers a score');
        expect(
            core,
            contains(
                'sum += pdfo_step_confidence(&logits[(size_t)s * classes], classes);'),
            reason: 'the kept step no longer carries its max');
        expect(
            header,
            contains(
                'PDFO_EXPORT double pdfo_line_confidence(const int* idx, int n,'),
            reason: 'the C API hides the score of a line');
        expect(
            header,
            contains(
                'the mean of the max probability of the'),
            reason: 'the C API does not say which steps it reads');
        expect(
            smoke,
            contains(
                'words[0].score, 0.85'),
            reason: 'the smoke walks the old mean of the four steps');
        expect(
            smoke,
            contains(
                'pdfo_line_confidence(kept, 4, &line[0][0], 3)'),
            reason: 'the smoke never checks the rule on its own');
      });
  });

  group('Lot 444', () {
    // original file: pdf_ocr_lot444_test.dart
    /* Lot 444: the boxes of the detector follow the reference, PROVEN by
       the source itself. db_postprocess of PaddleOCR walks the contours of
       OpenCV, which are EIGHT connected, scores a contour with
       box_score_fast ( the mean of the map over the polygon of its
       minAreaRect, never over the pixels it covers ), keeps the first
       max_candidates of the yml and grows the survivor by the unclip
       distance ON EACH SIDE. This core walked four neighbours, scored the
       pixels of the component and grew the box by half of the distance.
       SPDX-License-Identifier: MIT. */

      final core = _pdfOcrNativeSource();
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
      final smoke =
          File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();

      test('the boxes follow the reference ( lot 444 )', () {
        expect(
            core,
            contains(
                'const int kDetMaxCandidates = 3000;'),
            reason: 'the ceiling of the components of a map is gone');
        expect(
            core,
            contains(
                'for (int dy = -1; dy <= 1; dy++) {'),
            reason: 'the flood fill walks four neighbours again');
        expect(
            core,
            contains(
                'if (dx == 0 && dy == 0) continue;'),
            reason: 'the flood fill reads the pixel itself');
        expect(
            core,
            contains(
                'const double score = boxSum / ((double)bw * (double)bh);'),
            reason: 'the score reads the pixels of the component');
        expect(
            core,
            isNot(contains(
                'double count = 0.0;')),
            reason: 'the mean over the pixels of the component is back');
        expect(
            core,
            contains(
                'const int x = clampInt((int)std::floor(b.x - d), 0, mapW - 1);'),
            reason: 'the unclip grows by half of the distance');
        expect(
            core,
            isNot(contains(
                'const int x = clampInt((int)std::floor(b.x - d / 2), 0, mapW - 1);')),
            reason: 'the unclip of the lot 402 rides again');
        expect(
            smoke,
            contains(
                'pdfo_boxes_from_map(diag.data(), 32, 32, nullptr, 0) == 1'),
            reason: 'the smoke never joins two blocks on a corner');
        expect(
            smoke,
            contains(
                'pdfo_check_near(__LINE__, boxes[0].score, 0.5, "rectangle score");'),
            reason: 'the smoke never reads the rectangle score');
        expect(
            smoke,
            contains(
                'speckle.data(), 400, 400, nullptr, 0) =='),
            reason: 'the smoke never checks max_candidates');
        expect(
            smoke,
            contains(
                'boxes[0].x == 3 && boxes[0].y == 8 && boxes[0].w == 14 &&'),
            reason: 'the smoke walks the box of the half distance');
        expect(
            header,
            contains(
                'box_score_fast'),
            reason: 'the C API does not name the score of the reference');
        expect(
            header,
            contains(
                'max_candidates'),
            reason: 'the C API lost the ceiling of the components');
      });
  });

  group('Lot 445', () {
    // original file: pdf_ocr_lot445_test.dart
    /* Lot 445: the detection grows a small page, PROVEN by the source
       itself. DetResizeForTest of the reference carries limit_side_len 736
       with limit_type min and max_side_limit 4000: the SHORTER side of a
       page never stands under 736 pixels, the longer never passes 4000. The
       lot 398 only SHRANK a page that passed the cap and never grew one, so
       a photo of a page, a scan at 100 dpi and a capture of a window landed
       on the detector at ten pixels of glyph height and answered no box at
       all. The page that passes the 1568 of the cap keeps its tiles: the
       reference would shrink it, the tiles of the lot 424 read more.
       SPDX-License-Identifier: MIT. */

      final core = _pdfOcrNativeSource();
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
      final smoke =
          File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();

      test('the small page grows to the 736 of the reference ( lot 445 )', () {
        expect(
            core,
            contains(
                'const int kDetMinSideLen = 736;'),
            reason: 'the shorter side of the reference is gone');
        expect(
            core,
            contains(
                'const int kDetLongLimit = 4000;'),
            reason: 'the longer side of the reference is gone');
        expect(
            core,
            contains(
                'double grow = (double)kDetMinSideLen / shortSide;'),
            reason: 'the prep of the detector never grows a page');
        expect(
            core,
            contains(
                'if (tw == w && th == h) {'),
            reason: 'the growth walks the tiles of a big page');
        expect(
            core,
            contains(
                'const int sideCap = r > 1.0 ? kDetLongLimit : sideLimit;'),
            reason: 'the grown page is clamped to the cap of the tiles');
        expect(
            smoke,
            contains(
                'PDFO_CHECK(pW == 1856 && pH == 736);'),
            reason: 'the smoke never checks the map of a grown page');
        expect(
            smoke,
            contains(
                'pdfo_check_near(__LINE__, ratio, 18.4, "detection ratio");'),
            reason: 'the smoke never checks the ratio of the growth');
        expect(
            header,
            contains(
                'limit_side_len of the det yml'),
            reason: 'the C API does not name the rule of the reference');
      });
  });

  group('Lot 446', () {
    // original file: pdf_ocr_lot446_test.dart
    /* Lot 446: the fallback of a frame stays inside ONE page, PROVEN
       by the source itself. The lot 442 dropped the width of the
       process to the 320 of the lot 402 when a head refused a wider
       frame, and the drop outlived the page: one wide table of a scan
       read every page after it through a frame three times too
       narrow. The guard of the frame hands the width back when
       pdfo_recognize_rgb returns, whatever it returns.
       SPDX-License-Identifier: MIT. */

      final core = _pdfOcrNativeSource();
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
      final smoke =
          File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();

      test('the fallback of the frame never outlives the page ( lot 446 )', () {
        expect(
            core,
            contains(
                'struct RecCapGuard {'),
            reason: 'the guard of the frame is gone');
        expect(
            core,
            contains(
                '~RecCapGuard() { gRecMaxWidth = saved; }'),
            reason: 'the guard never hands the width back');
        expect(
            core,
            contains(
                'const RecCapGuard recCapGuard;'),
            reason: 'the pipeline never raises the guard');
        expect(
            core,
            contains(
                '(void)recCapGuard;'),
            reason: 'the guard reads as an unused variable');
        expect(
            core,
            contains(
                'setRecFrameCap(kRecMaxWidth);'),
            reason: 'the page that a head refuses no longer falls back');
        expect(
            smoke,
            isNot(contains(
                'PDFO_CHECK(pdfo_rec_max_width() == 320);')),
            reason: 'the smoke still promises the sticky drop');
        expect(
            smoke,
            contains(
                'PDFO_CHECK(recapW == 320);'),
            reason: 'the smoke never reads the width of the next page');
        expect(
            header,
            contains(
                'hands the width of the process back'),
            reason: 'the C API still promises a sticky drop');
      });
  });

  group('Lot 467', () {
    // original file: pdf_ocr_lot467_test.dart
    /* Lot 467: the frame of the recognition follows resize_norm_img of
       Paddle to the letter, PROVEN by the source itself. The lot 442
       gave the frame the natural width of the line, which was right on
       a long one and short on a word: the reference never goes under
       the 320 / 48 of the training, because max_wh_ratio of
       TextRecognizer starts at rec_image_shape[2] / rec_image_shape[1]
       and only grows. imgW = int( imgH * max_wh_ratio ), resized_w =
       ceil( imgH * w / h ) bounds the columns the crop fills, and the
       np.zeros of resize_norm_img pads the rest: a 0.0 in the -1..1
       scale of the head, never the -1 of the ink. The cap of
       pdfo_set_rec_max_width keeps bounding the memory of one frame.
       SPDX-License-Identifier: MIT. */

      final core = _pdfOcrNativeSource();
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
      final smoke =
          File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();

      test('the frame never falls under the 320 of the training ( lot 467 )',
          () {
        expect(
            core,
            contains(
                'const double ratio = (double)w0 / (double)h0;'),
            reason: 'the frame no longer reads the ratio of the crop once');
        expect(
            core,
            contains(
                'if (rec < kRecMaxWidth) rec = kRecMaxWidth;'),
            reason: 'the floor of 320 of resize_norm_img is gone again');
        expect(
            core,
            contains(
                'rec = clampInt(rec, 1, gRecMaxWidth);'),
            reason: 'the cap of the frame no longer bounds the width');
        expect(
            core,
            contains(
                'const int used = usedNatural >= (double)rec'),
            reason: 'the columns the crop fills are not the ceil of the ratio');
        expect(
            core,
            contains(
                '(double)w0 / used - 0.5'),
            reason: 'the sampling still spreads the crop over the whole frame');
        expect(
            core,
            isNot(contains(
                'dartRound((double)w0 * kRecHeight / h0)')),
            reason: 'the frame of the lot 442 rounds its own width again');
      });

      test('the pad of the frame is a zero, never the ink ( lot 467 )', () {
        expect(
            core,
            contains(
                'out[i] = 0.0f;'),
            reason: 'the pad of the frame is not the zero of np.zeros');
        expect(
            core,
            contains(
                'if (x >= used) {'),
            reason: 'nothing separates the line from the pad');
        expect(
            smoke,
            contains(
                'pdfo_check_near(__LINE__, frame[192], 0.0, "pad blue channel");'),
            reason: 'the smoke never reads the pad of the frame');
        expect(
            smoke,
            contains(
                'PDFO_CHECK(recW == 320);'),
            reason: 'the smoke never checks the floor of 320');
        expect(
            smoke,
            contains(
                'PDFO_CHECK(recW == 8000);'),
            reason: 'the smoke lost the cap of the frame');
      });

      test('the header names the floor of the frame ( lot 467 )', () {
        expect(
            header,
            contains(
                'never falls under 320'),
            reason: 'the C API does not say the frame has a floor');
        expect(
            header,
            contains(
                'the frame IS the line'),
            reason: 'the C API lost the sentence of the lot 442');
      });
  });

  group('Lot 476', () {
    // original file: pdf_ocr_lot476_test.dart
    /* Lot 476: the tests of the diagnostic of a page of OCR, of the
       probe that feeds it and of the doctrine the detector follows.
       The measure of the 18/12 read 329 words on the first page of the
       invoice where the layer carries 397, and the lots 467 to 475 could
       not say WHERE the 68 went: the diagnostic names the family of every
       word ( missed, empty, merged, misread, read, spurious ) so the next
       lot fixes the cause and never a guess. Pure code, no inference, no
       file channel: the CI walks it in milliseconds. The last cases pin
       the numbers of the det yml of the pinned models, the reference of
       PaddleOCR the core copies: a constant edited on a hunch breaks
       them, and that is the point.
       SPDX-License-Identifier: MIT. */

    /// One word of the answer of the models, in the pixels of the render.
    OcrWorkerWord word(String text, double score, int x, int y, int w, int h) =>
        OcrWorkerWord(text, score, x, y, w, h);
    /// One word of the text layer, in the pixels of the render.
    OcrDiagLayerWord layerWord(String text, double x, double y, double w,
            double h, [int line = 0]) =>
        OcrDiagLayerWord(text, x, y, w, h, line);

      test('the layer words land in the pixels of the render', () {
        /* a page of 842 points, a word of two characters at 10 points from
           the left and 42 from the top, ten points high, at 2 px per pt */
        const raw = PageTextRaw('ab', <List<double>>[
          <double>[10, 800, 20, 790],
          <double>[20, 800, 30, 790],
        ]);
        final words = ocrDiagLayerWords(raw, 2.0, 842.0);
        expect(words.length, 1);
        expect(words.first.text, 'ab');
        expect(words.first.x, closeTo(20, 1e-9));
        expect(words.first.y, closeTo(84, 1e-9));
        expect(words.first.w, closeTo(40, 1e-9));
        expect(words.first.h, closeTo(20, 1e-9));
      });

      test('the comparison folds the accents, the case and the punctuation',
          () {
        expect(ocrDiagFlat('Rue'), ocrDiagFlat('RUE'));
        expect(ocrDiagFlat('Rue,'), ocrDiagFlat('rue'));
        expect(ocrDiagFlat('Numéro'), ocrDiagFlat('numero'));
        expect(ocrDiagFlat('Élève'), ocrDiagFlat('eleve'));
        expect(ocrDiagFlat('12,33'), '1233');
        expect(ocrDiagFlat('  '), '');
      });

      test('the marks of a word fold the dashes and the quotes', () {
        /* the first measure of the 18/12 ( contract, cap 1568 ) counted 21
           misreads, and 17 of them were punctuation: a lone euro sign, a
           dash or a quote flattened to nothing, so the comparison answered
           `misread` against a head that read it perfectly. The marks decide
           now, and the spelling of a dash answers the same mark. */
        expect(ocrDiagMarks('\u2014'), '-');
        expect(ocrDiagMarks('\u2013'), '-');
        expect(ocrDiagMarks('\u00AB'), '"');
        expect(ocrDiagMarks('\u00BB'), '"');
        expect(ocrDiagMarks('\u20AC'), '\u20AC');
        expect(ocrDiagMarks(' a b '), 'ab');
        expect(ocrDiagMarks('%.'), '%.');
      });

      test('a word without a letter answers on its mark, never misread', () {
        /* the pairs the measure of the contract answered that day */
        final pairs = <List<String>>[
          <String>['\u20AC', '33 380 \u20AC /an', 'read'],
          <String>['\u2014', "1 - CONSISTANCE DE L'ENSEMBLE", 'read'],
          <String>['\u00AB', 'prioritaire \u00AB Gennevilliers', 'read'],
          <String>['\u00BB.', '\u00BB. Le prix', 'read'],
          <String>['%.', 'en vigueur de 5,5 %.', 'read'],
          <String>[':', 'pres\u00E9ntes, \u00E0 savoir :', 'read'],
          /* the noise of the layer stays noise */
          <String>['|,', 'article 278 sexies, I, 11bis, du CGl,', 'misread'],
          <String>['\u00DCL', 'CL', 'misread'],
        ];
        for (final p in pairs) {
          final hits = ocrDiagHits(
              <OcrWorkerWord>[word(p[1], 0.98, 0, 0, 100, 20)],
              <OcrDiagLayerWord>[layerWord(p[0], 10, 10, 20, 10)]);
          expect(hits.first.family.name, p[2], reason: '${p[0]} over ${p[1]}');
        }
      });

      test('a box over the word with its text reads it', () {
        final words = <OcrWorkerWord>[word('Rue', 0.97, 8, 8, 44, 22)];
        final layer = <OcrDiagLayerWord>[layerWord('Rue', 10, 10, 40, 20)];
        final hits = ocrDiagHits(words, layer);
        expect(hits.length, 1);
        expect(hits.first.family, OcrDiagFamily.read);
        expect(hits.first.score, 0.97);
      });

      test('a word no box covers is missed, the detection never saw it', () {
        final words = <OcrWorkerWord>[word('Rue', 0.97, 8, 8, 44, 22)];
        final layer = <OcrDiagLayerWord>[
          layerWord('Rue', 10, 10, 40, 20),
          layerWord('Armaud', 200, 400, 60, 20),
        ];
        final hits = ocrDiagHits(words, layer);
        expect(hits[1].family, OcrDiagFamily.missed);
        expect(hits[1].answer, '');
      });

      test('a box whose head answered nothing is empty', () {
        final words = <OcrWorkerWord>[word('', 0.0, 8, 8, 44, 22)];
        final layer = <OcrDiagLayerWord>[layerWord('Rue', 10, 10, 40, 20)];
        expect(ocrDiagHits(words, layer).first.family, OcrDiagFamily.empty);
      });

      test('a word under the confidence floor is empty, whatever it read', () {
        final words = <OcrWorkerWord>[word('Rue', 0.31, 8, 8, 44, 22)];
        final layer = <OcrDiagLayerWord>[layerWord('Rue', 10, 10, 40, 20)];
        final hits = ocrDiagHits(words, layer);
        expect(hits.first.family, OcrDiagFamily.empty);
        expect(hits.first.score, 0.31);
      });

      test('one box that read two words in one string is merged', () {
        final words = <OcrWorkerWord>[word('RueArmand', 0.91, 5, 5, 55, 20)];
        final layer = <OcrDiagLayerWord>[
          layerWord('Rue', 10, 10, 20, 10),
          layerWord('Armand', 35, 10, 20, 10),
        ];
        final hits = ocrDiagHits(words, layer);
        expect(hits.map((h) => h.family),
            <OcrDiagFamily>[OcrDiagFamily.merged, OcrDiagFamily.merged]);
      });

      test('two words of the layer in one box keep their own verdict', () {
        /* the box carries both words WITH their space: the splitter lost
           no gap, the words are read, never merged */
        final words = <OcrWorkerWord>[word('Rue Armand', 0.94, 5, 5, 55, 20)];
        final layer = <OcrDiagLayerWord>[
          layerWord('Rue', 10, 10, 20, 10),
          layerWord('Armand', 35, 10, 20, 10),
        ];
        final hits = ocrDiagHits(words, layer);
        expect(hits.map((h) => h.family),
            <OcrDiagFamily>[OcrDiagFamily.read, OcrDiagFamily.read]);
      });

      test('a box that answers another word is misread', () {
        final words = <OcrWorkerWord>[word('Ruc', 0.88, 8, 8, 44, 22)];
        final layer = <OcrDiagLayerWord>[layerWord('Rue', 10, 10, 40, 20)];
        expect(ocrDiagHits(words, layer).first.family, OcrDiagFamily.misread);
      });

      test('a box the layer never carries is spurious', () {
        final words = <OcrWorkerWord>[
          word('Rue', 0.97, 8, 8, 44, 22),
          word('|', 0.55, 900, 900, 10, 10),
        ];
        final layer = <OcrDiagLayerWord>[layerWord('Rue', 10, 10, 40, 20)];
        final spurious = ocrDiagSpurious(words, layer);
        expect(spurious.length, 1);
        expect(spurious.first.text, '|');
      });

      test('the counts name every family, even the absent ones', () {
        final counts = ocrDiagCounts(<OcrDiagHit>[
          const OcrDiagHit('a', OcrDiagFamily.read, 0, 0, 1, 1, 'a', 1),
          const OcrDiagHit('b', OcrDiagFamily.missed, 0, 0, 1, 1, '', 0),
        ]);
        for (final f in OcrDiagFamily.values) {
          expect(counts.containsKey(f.name), isTrue, reason: '${f.name} absent');
        }
        expect(counts['read'], 1);
        expect(counts['missed'], 1);
        expect(counts['empty'], 0);
      });

      test('a record carries the raw answer, the layer and the verdict', () {
        final rec = ocrDiagRecord(
          doc: 'C:/docs/invoice.pdf',
          page: 1,
          cap: 4000,
          pxPerPt: 300 / 72,
          size: <double>[2480, 3508],
          millis: 2400,
          words: <OcrWorkerWord>[
            word('Rue', 0.97, 8, 8, 44, 22),
            word('|', 0.55, 900, 900, 10, 10),
          ],
          layer: <OcrDiagLayerWord>[
            layerWord('Rue', 10, 10, 40, 20),
            layerWord('Armaud', 200, 400, 60, 20),
          ],
        );
        expect(rec['page'], 1);
        expect(rec['cap'], 4000);
        expect(rec['boxes'], 2);
        expect(rec['tokens'], 2);
        expect(rec['layerTokens'], 2);
        expect(rec['spurious'], 1);
        expect((rec['hits'] as List).length, 2);
        expect((rec['words'] as List).first.length, 6);
        expect((rec['layer'] as List).first.length, 6);
        expect((rec['counts'] as Map)['read'], 1);
        expect((rec['counts'] as Map)['missed'], 1);
        expect(rec['note'], isNull);
        expect(rec['floor'], 0.5);
        expect(rec['below'], 0);
      });

      test('the record counts the boxes our floor drops, never Paddle', () {
        /* Paddle hands every crop to the dictionary ( text_rec_score_thresh
           0.0 ), we drop the heads that doubt at 0.5: the key says how
           many words that rule cost, so the floor argues on a number */
        final rec = ocrDiagRecord(
          doc: 'C:/docs/invoice.pdf',
          page: 1,
          cap: 1568,
          pxPerPt: 1,
          size: <double>[595, 842],
          millis: 10,
          words: <OcrWorkerWord>[
            word('Rue', 0.97, 8, 8, 44, 22),
            word('Armaud', 0.31, 200, 400, 60, 20),
          ],
          layer: <OcrDiagLayerWord>[
            layerWord('Rue', 10, 10, 40, 20),
            layerWord('Armaud', 200, 400, 60, 20),
          ],
        );
        expect(rec['floor'], 0.5);
        expect(rec['below'], 1);
        expect((rec['counts'] as Map)['read'], 1);
        expect((rec['counts'] as Map)['empty'], 1);
      });

      test('the probe reads its environment and never invents a measure', () {
        expect(ocrProbeConfig(const <String, String>{}), isNull);
        final cfg = ocrProbeConfig(const <String, String>{
          'OCR_PROBE_DOC': ' C:/docs/invoice.pdf ',
        })!;
        expect(cfg.doc, 'C:/docs/invoice.pdf');
        expect(cfg.pages, <int>[1]);
        expect(cfg.caps, <int>[1568, 4000]);
        /* lot 479: an environment without a dpi is not the frozen 300 of
           the lot 400, it is the policy of ocr_raster.dart, and an A4
           page still answers the 300 dpi the measure always walked */
        expect(cfg.dpi, isNull);
        expect(cfg.rasterScale(595.2, 841.8), closeTo(300 / 72, 1e-9));
        expect(cfg.pack, isNull);
        expect(cfg.out, 'ocr-probe.jsonl');

        final full = ocrProbeConfig(
            const <String, String>{
              'OCR_PROBE_DOC': 'C:/a.pdf',
              'OCR_PROBE_PAGES': '1, 3,3,7',
              'OCR_PROBE_CAPS': '1568',
              'OCR_PROBE_OUT': 'C:/out.jsonl',
              'OCR_PROBE_DPI': '216',
              'OCR_PROBE_PACK': 'latin',
            },
            defaultOut: 'C:/default.jsonl')!;
        expect(full.pages, <int>[1, 3, 7]);
        expect(full.caps, <int>[1568]);
        expect(full.out, 'C:/out.jsonl');
        expect(full.dpi, 216);
        expect(full.pack, 'latin');
        /* a pinned dpi wins over the policy, whatever the page */
        expect(full.rasterScale(1200, 500), closeTo(3, 1e-9));
      });

      test('the default report lands next to the executable', () {
        expect(ocrProbeDefaultOut(), endsWith('ocr-probe.jsonl'));
        expect(ocrProbeWanted(const <String>[], const <String, String>{}),
            isFalse);
        expect(
            ocrProbeWanted(const <String>[],
                const <String, String>{'OCR_PROBE_DOC': 'C:/a.pdf'}),
            isTrue);
      });

      test('the cap of the worker rides its argv and leaves the positions', () {
        final argv = <String>[
          kOcrWorkerArg,
          'C:/tmp/w',
          'tok',
          '--det-cap=4000',
        ];
        expect(ocrDetCapArg(argv), 4000);
        final rest = ocrArgsSansDetCap(argv);
        expect(rest, <String>[kOcrWorkerArg, 'C:/tmp/w', 'tok']);
        /* the pack keeps its position when the probe pins a cap too */
        final packed = <String>[
          kOcrWorkerArg,
          'C:/tmp/w',
          'tok',
          'latin',
          '--det-cap=1568',
        ];
        expect(ocrDetCapArg(packed), 1568);
        expect(ocrArgsSansDetCap(packed)[3], 'latin');
        expect(ocrDetCapArg(const <String>[kOcrWorkerArg, 'w']), 0);
      });

      test('the detector of the core follows the det yml of the models', () {
        /* the pinned PP-OCRv6 small det yml is the reference of PaddleOCR:
           box_thresh 0.45, thresh 0.2, unclip_ratio 1.4, max_candidates
           3000 ( the PostProcess of the shipped inference config ), and
           the dynamic shapes of the runtime read the 736 of the
           limit_side_len and the 4000 of the max_side_limit. */
        final yml = File('assets/ocr/ppocrv6_small_det.yml').readAsStringSync();
        expect(yml, contains('box_thresh: 0.45'));
        expect(yml, contains('thresh: 0.2'));
        expect(yml, contains('unclip_ratio: 1.4'));
        expect(yml, contains('max_candidates: 3000'));
        expect(yml, contains('- 736'));

        final core =
            _pdfOcrNativeSource();
        expect(core, contains('const double kDetThreshold = 0.2;'));
        expect(core, contains('const double kDetBoxThreshold = 0.45;'));
        expect(core, contains('const double kDetUnclipRatio = 1.4;'));
        expect(core, contains('const int kDetMaxCandidates = 3000;'));
        expect(core, contains('const int kDetMinSideLen = 736;'));
        expect(core, contains('const int kDetLongLimit = 4000;'));
        expect(core, contains('const int kDetCapDefault = 1568;'));
      });

      test('the core exposes the cap of its detector and the smoke pins it', () {
        final header =
            File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
        expect(header, contains('PDFO_EXPORT void pdfo_set_det_cap(int cap);'));
        expect(header, contains('PDFO_EXPORT int pdfo_det_cap(void);'));
        final smoke =
            File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();
        expect(smoke, contains('PDFO_CHECK(pdfo_det_cap() == 1568);'));
        expect(smoke, contains('PDFO_CHECK(pdfo_det_cap() == 4000);'));
        final core =
            _pdfOcrNativeSource();
        /* lot 492: the body wraps in try / catch, the one line is gone */
        expect(core, contains('PDFO_EXPORT void pdfo_set_det_cap(int cap) {'));
        expect(core, contains('    setDetCap(cap);'));
      });

      test('the harness keeps every document of a run', () {
        /* the first measure of the 18/12 lost the invoice: the second run
           reset the report of the first, and 248 Kio of records left with
           it. The harness measures a LIST of documents in one run, and the
           probe appends, so no document erases another. */
        final ps1 = File('tools/ocr_diag/run.ps1').readAsStringSync();
        expect(ps1, contains(r'[string[]]$Doc'));
        expect(ps1, contains(r'foreach ($d in $docs)'));
        expect(ps1, contains('OCR_PROBE_OUT'));
        final probe =
            File('lib/pdf_editor/ocr/ocr_probe.dart').readAsStringSync();
        expect(probe,
            contains("out.writeAsStringSync('', mode: FileMode.append);"),
            reason: 'a truncating probe erases the document measured before');
        expect(probe, isNot(contains("out.writeAsStringSync('');")));
      });

      test('a refusal of a callback carries its reason, never a bare -3', () {
        /* the cap 4000 answered -3 on both documents of the first measure
           and nothing said why: the trampoline swallowed the exception.
           The reason now lands in the design log and inside the StateError
           the caller reports, so the next run of the probe names it. */
        final native =
            File('lib/pdf_editor/ocr/ocr_native.dart').readAsStringSync();
        expect(native, contains('_lastInferError'));
        expect(native, contains('designDebugLog'));
        expect(native, contains(r"the native OCR core answered $rc"));
        expect(native,
            contains(r"_lastInferError == null ? '' : ': $_lastInferError'"));
      });
  });

  group('Lot 477', () {
    // original file: pdf_ocr_lot477_test.dart
    /* Lot 477: the copy the cell refuses rejoins its line, PROVEN by the
       source itself. The lot 425 gave every box one owner, the cell of its
       centre, because two tiles never agree on the ends of a wide line. The
       first measure of the lot 476 found what that rule costs: on the
       invoice of the 12/01/19 ( 2480 by 3503 pixels at 300 dpi, cap 1568 )
       two lines of about 1700 pixels run wider than the 1568 of a tile, so
       the tile of the column 0 answers their beginning while the tile of
       the column 1 answers their end. Both copies carry their centre inside
       the cell of the column 1, the cell kept the end of the line, and the
       beginning left the page: the dialog read "e metre le 28/01/19 entre
       09:00 et 11:00" and "lation effectuee par nos soins", seven words of
       the layer lost and one word mutilated, 311 of the 350 words of the
       layer read.
       This file pins the buffer of the refused copies, the pass that merges
       one into the box of its line, the band and the ink that pass asks
       for, its order before the sweep of the lot 426, the silence of a copy
       that finds no partner, and the two list parameters of the harness,
       which refused the natural `-Caps 1568,2496` of PowerShell.
       SPDX-License-Identifier: MIT. */

      final core = _pdfOcrNativeSource();

      test('the cell keeps aside the copy it refuses ( lot 477 )', () {
        expect(core, contains('std::vector<PdfoBox> deferred;'),
            reason: 'the refused copies have nowhere to wait, the beginning '
                'of a line wider than a tile leaves the page');
        expect(core, contains('deferred.push_back(page);'),
            reason: 'the cell throws the copy away again instead of setting '
                'it aside');
        expect(
            core,
            contains('if (cx < cellX0 || cx >= cellX1 || cy < cellY0 || '
                'cy >= cellY1) {'),
            reason: 'the ownership of the lot 425 is gone, a seam answers '
                'twice again');
      });

      test('a refused copy rejoins the line it belongs to ( lot 477 )', () {
        expect(core, contains('for (const PdfoBox& lost : deferred) {'),
            reason: 'nothing reads the copies set aside');
        expect(core, contains('if (!sameBand(kept, lost)) continue;'),
            reason: 'a copy of one line could join the box of another line');
        expect(core, contains('if (boxIntersection(kept, lost) <= 0) continue;'),
            reason: 'two words side by side, which never overlap, become one '
                'box');
        expect(core, contains('kept = unionBox(kept, lost);'),
            reason: 'the beginning of the line never reaches the box of its '
                'line');
      });

      test('the pass reads the refused copies before the sweep ( lot 477 )', () {
        final pass = core.indexOf('for (const PdfoBox& lost : deferred) {');
        final comment = core.indexOf('/* lot 426: the same printed line');
        final sweep = core.indexOf('while (again) {');
        expect(pass >= 0 && comment > 0 && sweep > 0, isTrue,
            reason: 'the pass, the comment of the lot 426 or its sweep is '
                'gone from the detection');
        expect(pass < comment, isTrue,
            reason: 'the sweep of the lot 426 runs first, a union it makes '
                'never catches the copy set aside');
        expect(pass < sweep, isTrue,
            reason: 'the union of a line of the lot 426 sees a list the pass '
                'has not widened yet');
      });

      test('a refused copy without a partner leaves as it always did ( lot 477 )',
          () {
        final start = core.indexOf('for (const PdfoBox& lost : deferred) {');
        final end = core.indexOf('/* lot 426: the same printed line', start);
        expect(start >= 0 && end > start, isTrue,
            reason: 'the pass of the lot 477 has no end to read');
        final body = core.substring(start, end);
        expect(body.contains('push_back'), isFalse,
            reason: 'a copy with no partner enters the list and the page '
                'carries the ink twice');
      });

      test('the harness takes a comma list without quotes ( lot 477 )', () {
        /* PowerShell reads -Caps 1568,2496 as an array of two strings, so a
           plain [string] parameter answers "Impossible de convertir la
           valeur en type System.String" before the build even starts: the
           run of the 18/12 at 21h10 stopped there. Both lists are [string[]]
           now, and the script joins them back into the one comma list the
           probe parses itself. */
        final ps1 = File('tools/ocr_diag/run.ps1').readAsStringSync();
        expect(ps1, contains(r'[string[]]$Caps'),
            reason: 'only a quoted cap list binds, the natural one throws');
        expect(ps1, contains(r'[string[]]$Pages'),
            reason: 'Pages 1,2 fails the same way as Caps 1568,2496');
        expect(ps1, contains(r'$env:OCR_PROBE_CAPS = $capsText'),
            reason: 'the joined cap list never reaches the probe');
        expect(ps1, contains(r'$env:OCR_PROBE_PAGES = $pagesText'),
            reason: 'the joined page list never reaches the probe');
      });
  });

  group('Lot 478', () {
    // original file: pdf_ocr_lot478_test.dart
    /* Lot 478: the detector reads the page in BANDS of its full width, under
       an AREA of one inference, PROVEN by the source itself.
       The probe of the lot 476 measured two things at once: the memory of
       the runtime walks the AREA of its input ( a 2496 by 2496 input, 6.23
       megapixels, refused by the machine where the 2.46 of the 1568 tiles
       went through ), and the shape of the pieces was wrong, not their
       size: a printed line is wide and flat, so cutting the page in square
       tiles cut every line wider than a tile ( the 1713 pixels of the
       invoice against the 1568 of a tile ), while cutting it in BANDS of
       the full width never cuts a line under the 96 pixels of the seam.
       This file pins the cap read as an area, the grid that derives the two
       extents of a page from it, the preparation that obeys the rectangle
       the grid hands it instead of shrinking it again, the cells that read
       the same extents, and the one input the whole page walks with.
       SPDX-License-Identifier: MIT. */

      final core = _pdfOcrNativeSource();
      final head = File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
      final smoke = File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();

      test('the cap of one inference is an area ( lot 478 )', () {
        expect(core, contains('const long budget = (long)gDetCap * (long)gDetCap;'),
            reason: 'the cap still bounds a SIDE, so a band of the full width '
                'of a page would be shrunk by a cap that never measured it');
        expect(core, contains('g.ex = axisExtent(w);'),
            reason: 'the width of a band no longer takes the room the reference '
                'gives it ( its max_side_limit ), and a wide page falls back on '
                'columns that cut every line');
        expect(core, contains('if (size <= kDetLongLimit) return size;'),
            reason: 'axisExtent no longer keeps a page under the max_side_limit');
      });

      test('the height of a band is what the area leaves of its width', () {
        expect(core, contains('long band = budget / (long)g.ex;'),
            reason: 'the height of a band is not derived from the area left by '
                'its width');
        expect(core, contains('band = (band / kDetMultiple) * kDetMultiple;'),
            reason: 'a band whose height is not a multiple of 32 makes the '
                'detector read a strip of black padding of its own height');
        expect(core, contains('if (band < kDetMinBand) band = kDetMinBand;'),
            reason: 'a page of extreme proportions asks bands of a few pixels, '
                'which the detector reads as nothing');
      });

      test('the preparation obeys the rectangle the grid hands it', () {
        expect(
            core,
            contains('double r = (tw >= th) ? (double)sideLimit / tw : '
                '(double)sideLimit / th;'),
            reason: 'the shrink still reads the cap of the area, so a band of '
                '2480 by 960 is shrunk to 63 % before it reaches the model');
        expect(core, contains('const int sideCap = r > 1.0 ? kDetLongLimit : sideLimit;'),
            reason: 'the clamp of the prepared size disagrees with the ratio '
                'that prepared it');
        expect(core, contains('prepDetRect(rgb, w, h, 0, 0, w, h, gDetCap, out, cap,'),
            reason: 'the whole page call of pdfo_prep_det no longer passes the '
                'cap, its contract of the lot 421 moves');
      });

      test('the grid walks the page, the cells read the same extents', () {
        expect(core, contains('const DetGrid grid = detGrid(w, h);'),
            reason: 'the page is not read through the grid');
        expect(core, contains('const int x0 = axisStart(tx, cols, w, grid.ex);'),
            reason: 'the bands start on an extent of their own, the ownership '
                'of the lot 425 would follow another rectangle than the ink');
        expect(core, contains('const int cellX0 = axisCellStart(tx, cols, w, grid.ex);'),
            reason: 'the cell of a box is computed on an extent the bands never '
                'used');
        expect(core, contains('axisCellStart(ty, rows, h, grid.ey)'),
            reason: 'the vertical ownership of the boxes ignores the band extent');
        for (final gone in <String>[
          'tileCount(',
          'tileStart(',
          'tileLen(',
          'tileCellStart(',
          'tileCellEnd(',
        ]) {
          expect(core.contains(gone), isFalse,
              reason: 'the old extent of the lot 424 still answers $gone, so one '
                  'of the two geometries reads gDetCap behind the back of the grid');
        }
      });

      test('one input, one map, one box list for the whole page', () {
        final input = core.indexOf('std::vector<float> detIn;');
        final loop = core.indexOf('for (int ty = 0; ty < rows; ty++) {');
        expect(input >= 0 && loop > input, isTrue,
            reason: 'the input of the detector is allocated inside the loop of '
                'the bands, so a 600 dpi page churns an allocation of thirty '
                'megabytes for every one of its eighteen bands');
        expect(core, contains('detIn.resize((size_t)detNeed);'),
            reason: 'the input of a band is rebuilt instead of being resized in '
                'the buffer the page owns');
        expect(core.contains('detIn.shrink_to_fit();'), isFalse,
            reason: 'the input is freed between two bands, which lowers no peak '
                '( the map is allocated before the runtime is asked ) and puts a '
                'malloc of the whole band back into the loop');
      });

      test('the probe of the bands answers the shapes of the measure', () {
        expect(smoke, contains('PDFO_CHECK(bandDet.calls == 4);'),
            reason: 'nothing proves that an A4 at 300 dpi answers four bands and '
                'not six square tiles');
        expect(smoke, contains('PDFO_CHECK(bandDet.lastW == 2496 && '
            'bandDet.lastH == 960);'),
            reason: 'a band does not reach the model at the resolution of the '
                'page');
        expect(smoke, contains('pdfo_set_det_cap(4000);'),
            reason: 'the area of the reference ( its max_side_limit squared ) is '
                'never walked over the same page');
      });

      test('the header says the cap is an area ( lot 478 )', () {
        expect(head, contains('lot 478: the cap is an AREA, the square of its side'),
            reason: 'the exported contract still promises a side, the app or the '
                'probe cannot know what pdfo_set_det_cap bounds');
        expect(head, contains('the copy the cell refuses rejoins its line'),
            reason: 'the doc of pdfo_recognize_rgb lost the lot 477');
      });
  });

  group('Lot 479', () {
    // original file: pdf_ocr_lot479_test.dart
    /* Lot 479: the raster of an OCR walk obeys the budgets of the
       reference, the input of the runtime copies nothing, PROVEN by the
       pure function and by the source itself. Lot 481 lends the output
       too, so both directions avoid the copy.
       The demande of Olivier ( "il faut accepter tout type de DPI, que ce
       soit DPI 150 ou DPI 600" ) has one honest answer: a PDF page has no
       dpi, only a size in points, and the reference never reads the dpi of
       a file either. It renders a page at a chosen dpi and CONSTRAINS the
       dimensions of the network input ( text_det_limit_side_len 736 of the
       limit_type min, text_det_max_side_limit 4000 ). The three constants
       of ocr_raster.dart apply that rule to the raster, where the dpi
       lives: a 150 dpi scan, a 600 dpi scan, an A6 label and an A0 poster
       all land inside the window of the detector, and an A4 keeps exactly
       the 300 dpi the measure of the lots 476 to 478 reads.
       The second half pins the memory: the input tensor points at the
       buffer of the core and the output stays borrowed from the runtime,
       so a band, a whole A4 page and their logits pay no copy of lot 338.
       SPDX-License-Identifier: MIT. */

      test('an A4 keeps the 300 dpi of the reference', () {
        /* 595 by 842 points, the page of the two measured documents: the
           short side stands far above the 736, the long side under the
           4000, so the policy answers the base and the measure of the lots
           476 to 478 stays comparable */
        expect(ocrRasterScale(595.2, 841.8), closeTo(300 / 72, 1e-9),
            reason: 'an A4 no longer renders at the 300 dpi the reference '
                'recommends for a PDF, so the numbers of the probe move for a '
                'reason that has nothing to do with the models');
      });

      test('the dpi of the FILE never enters the walk', () {
        /* a scan at 150 dpi and a scan at 600 dpi carry the SAME page, in
           points: no branch of the policy reads a resolution, so both
           answer the same scale. The 600 dpi scan keeps what the reference
           would keep of it ( its max_side_limit bounds the long side ) and
           the 150 dpi one is never blown up past the 300 of the base */
        final a = ocrRasterScale(595.2, 841.8);
        final b = ocrRasterScale(595.2, 841.8);
        expect(a, b);
        expect(a * 841.8, closeTo(3507.5, 0.5),
            reason: 'the long side of an A4 at 300 dpi answers 3508 pixels, '
                'the raster of the reference under its 4000 limit');
      });

      test('a giant page is shrunk to the max_side_limit', () {
        /* an A0 at 300 dpi would weigh 9933 by 14042 pixels, 418 mo of RGB
           and 69 bands: the reference shrinks it to its 4000 and so do we */
        final scale = ocrRasterScale(2383.9, 3370.4);
        expect(scale * 3370.4, closeTo(4000, 1e-6),
            reason: 'the long side of an A0 passes the 4000 of the '
                'max_side_limit, and the walk asks a raster the machine holds');
        expect(scale * 2383.9, greaterThan(kOcrRasterMinSide.toDouble()),
            reason: 'the short side of the shrunk A0 falls under the 736 of the '
                'reference, the glyphs of the page would be unreadable');
      });

      test('a small label is grown to the limit_side_len', () {
        /* a 72 by 36 point label at 300 dpi answers 300 by 150 pixels, its
           short side stands under the 736 of the limit_type min: the
           reference grows it, and the 736 is a FLOOR, never a ceiling */
        final scale = ocrRasterScale(72, 36);
        expect(scale * 36, closeTo(kOcrRasterMinSide.toDouble(), 1e-6),
            reason: 'a label under the 736 of the reference reaches the '
                'detector with glyphs ten pixels high');
        expect(scale * 72, lessThanOrEqualTo(kOcrRasterMaxSide.toDouble()),
            reason: 'the grow of the short side pushes the long side past the '
                '4000 of the max_side_limit');
      });

      test('a page of extreme proportions stays bounded', () {
        /* a 100 by 5000 points strip: the grow of the short side would push
           the long side to 36800 pixels, the max_side_limit wins and the
           short side gives way ( the guard of the reference ) */
        expect(ocrRasterScale(100, 5000), closeTo(4000 / 5000, 1e-9),
            reason: 'the two budgets are not applied in the order of the '
                'DetResizeForTest: the grow wins over the max_side_limit');
        expect(ocrRasterScale(0, 100), closeTo(300 / 72, 1e-9),
            reason: 'a degenerate size divides by zero instead of answering the '
                'base of the reference');
      });

      test('the policy never passes the budget of the worker', () {
        /* lot 609: the ceiling of the lot 232 left the protocol ( ADR
           0017 ), the probe owns its fit now ( kOcrRasterPixels, the
           same 16 777 216 pixels of air ): the long side of the policy
           is capped at 4000 and the short side never passes the long
           one, so the widest raster the policy asks is 4000 by 4000,
           16,0 Mpx. The raster we ask is therefore always the raster
           we get, and a measure never maps boxes through a size the
           fit refused */
        const budget = 16777216;
        for (final page in <List<double>>[
          <double>[4000, 4000],
          <double>[2383.9, 3370.4],
          <double>[595.2, 841.8],
          <double>[72, 36],
        ]) {
          final s = ocrRasterScale(page[0], page[1]);
          final pixels = (page[0] * s) * (page[1] * s);
          expect(pixels, lessThanOrEqualTo(budget.toDouble()),
              reason: 'the raster of ${page[0]} x ${page[1]} points asks '
                  '$pixels pixels, past the budget the worker clamps at');
        }
      });

      test('the walk of the screen reads the scale of every page', () {
        final screen = File('lib/pdf_editor/screen_ocr.dart').readAsStringSync();
        expect(screen, contains('final asked = ocrRasterScale(size[0], size[1]);'),
            reason: 'the walk still renders every page at one frozen scale');
        expect(screen, contains('scales[p] = asked;'),
            reason: 'lot 610: the boxes of a page map back through the scale we '
                'ASKED, the pool renders it as it is ( ADR 0018 )');
        expect(screen.contains('lighten'), isFalse,
            reason: 'lot 610: the dpiScale of the profile left with the energy '
                'saver, no factor enters the mapping of the OCR words');
        expect(screen, contains('scales[answers[i].key]'),
            reason: 'the boxes of a page map back through the scale of ANOTHER '
                'page, so every word of a mixed document lands in the wrong place');
        expect(screen.contains('const pxPerPt = 300 / 72;'), isFalse,
            reason: 'the frozen 300 dpi of the lot 400 still decides the raster '
                'of every file');
        final head = _screenSource();
        expect(head, contains('show kOcrRasterDpi, ocrRasterScale;'),
            reason: 'the part file cannot read the policy of ocr_raster.dart');
      });

      test('the probe walks the policy unless the measure pins a dpi', () {
        final probe = File('lib/pdf_editor/ocr/ocr_probe.dart').readAsStringSync();
        expect(probe, contains('final asked = overviewScaleOf('),
            reason: 'lot 609: the ceiling left the protocol ( ADR 0017 ), the '
                'probe owns its fit scale now, so a measure of the policy '
                'compares the geometries the pool really rendered');
        expect(probe, contains('final scale = asked;'),
            reason: 'lot 610: the measure maps its layer and its boxes through '
                'the asked scale, the pool renders it as it is ( ADR 0018 )');
        expect(probe, contains('client.renderJpeg(cfg.doc, page, asked, annotations: false);'),
            reason: 'lot 610: the probe asks the pool the scale it measures, '
                'nothing lightens the ask on the road anymore');
        final pool =
            _renderClientSource();
        expect(pool.contains('renderScaleFactor'), isFalse,
            reason: 'lot 610: the pool renders the scale it is asked, no hidden '
                'factor walks behind the ask anymore ( ADR 0018 )');
        expect(probe, contains('if (pinned != null) return pinned / 72.0;'),
            reason: 'a pinned dpi of the environment no longer wins over the '
                'policy, so the four dpi of a measure are not comparable');
        expect(probe.contains('cfg.pxPerPt'), isFalse,
            reason: 'the probe still reads one scale for the whole document');
        expect(probe, contains('dpi: (dpi != null && dpi > 0) ? dpi : null,'),
            reason: 'an absent OCR_PROBE_DPI still answers the frozen 300 of the '
                'lot 476 instead of the policy');
      });

      test('the runtime points at native buffers in both directions', () {
        final ort = File('lib/pdf_editor/ocr/ocr_ort.dart').readAsStringSync();
        final at = ort.indexOf('List<OrtTensor> runPointer(');
        expect(at > 0, isTrue,
            reason: 'the runner of the OCR has no entry that takes the floats of '
                'the caller');
        final body = ort.substring(at);
        expect(body.contains('setAll('), isFalse,
            reason: 'the pointer entries copy a buffer again, so a band of '
                '2,46 Mpx still pays thirty megabytes for nothing');
        expect(body.contains('malloc.free(native)'), isFalse,
            reason: 'the runner frees a buffer it never owned');
        expect(ort, contains('length * 4'),
            reason: 'the size of the input tensor no longer follows the floats '
                'of the caller');
        final borrowedAt = ort.indexOf('OrtTensorPointer runPointerBorrowed(');
        expect(borrowedAt > 0, isTrue,
            reason: 'the runner has no entry that lends the output tensor');
        final borrowed = ort.substring(borrowedAt);
        expect(borrowed.contains('Float32List.fromList'), isFalse,
            reason: 'the borrowed output is copied into a Dart list');
        expect(borrowed.contains('asTypedList'), isFalse,
            reason: 'the borrowed output is copied through a Dart view');
        expect(ort, contains('void releaseBorrowed()'),
            reason: 'the session never releases the tensor it lends');
        final onnx = File('lib/pdf_editor/ocr/ocr_onnx.dart').readAsStringSync();
        expect(
            onnx,
            contains(
                'chw, inputLength, [1, 3, h, w], _detHead)'),
            reason: 'the detector of the worker still walks the copying entry');
        expect(
            onnx,
            contains(
                'chw, inputLength, [1, 3, h, w], _recHead)'),
            reason: 'the reader of the worker still walks the copying entry');
        final native = File('lib/pdf_editor/ocr/ocr_native.dart').readAsStringSync();
        expect(native, contains('infer.detSync(chw, w, h);'),
            reason: 'the trampoline builds a Dart view of the input before the run');
        expect(native, contains('infer.recSync(chw, w, h);'),
            reason: 'the reader of the trampoline still walks a view');
        expect(native, contains('out.value = prob.data;'),
            reason: 'the detector output does not leave as a borrowed pointer');
        expect(native, contains('outLength.value = r.length;'),
            reason: 'the reader output does not carry its real length');
        expect(native, contains('infer.releaseOutputs();'),
            reason: 'the closure never releases the borrowed tensors');
        expect(native.contains('chw.asTypedList(3 * w * h)'), isFalse,
            reason: 'a view of the whole input still crosses the callback');
        expect(native.contains('.setAll(0, prob)'), isFalse,
            reason: 'the detector output is still copied into the core');
        expect(native.contains('.setAll(0, r.data)'), isFalse,
            reason: 'the reader output is still copied into the core');
      });

      test('the harness renders the policy by default', () {
        final ps = File('tools/ocr_diag/run.ps1').readAsStringSync();
        expect(ps, contains('[int]\$Dpi = 0,'),
            reason: 'the harness pins the 300 dpi of the lot 400 by default, so a '
                'measure of the policy never runs');
        expect(ps, contains('if (\$Dpi -gt 0) { \$env:OCR_PROBE_DPI = "\$Dpi" }'),
            reason: 'an absent dpi no longer leaves the environment clean, the '
                'probe cannot tell a pinned 300 from the policy');
      });
  });

  group('Lot 480', () {
    // original file: pdf_ocr_lot480_test.dart
    /* Lot 480: the ceilings of the reader, lifted. Lot 481: the output
       ceilings removed altogether.
       The ordre of Olivier ( "s'il faut relever des plafonds voire les
       supprimer, fais-le ou augmente-les enormement" ) met the frame cap
       of 2048, which cut a printed line, and the output caps of 512 steps
       and 20000 classes, which sized a buffer the runtime could size
       itself. The frame stays at 16384 as the guard of a degenerate crop.
       The runtime now owns the output tensor and the core borrows its
       pointer, its length and its real shape: no steps cap, no classes
       cap, no dictionary sized retry and no output copy.
       These tests walk the SOURCE of the core and of its smoke, the way
       the lots 442 to 479 do: the C++ cannot run here, the contracts are
       the strings of the code. SPDX-License-Identifier: MIT. */

      final core =
          _pdfOcrNativeSource();
      final smoke = File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();

      test('the frame of the reader no longer cuts a printed line', () {
        expect(core, contains('const int kRecFrameCap = 16384;'),
            reason: 'the frame of the reader still stops at the 2048 of the '
                'lot 442, so a line of 2480 pixels is cut into three frames '
                'before it is read');
        expect(core.contains('const int kRecFrameCap = 2048;'), isFalse,
            reason: 'the old cap stays in the source of the core');
        expect(core, contains('Paddle has no such cap'),
            reason: 'the core does not say why the cap is that high');
      });

      test('the steps and classes caps are gone', () {
        expect(core, contains('const float* logits = nullptr;'),
            reason: 'the reader still allocates its own logits buffer');
        expect(core, contains('pdfoTensorLength(steps, classes, 1, &logitsNeeded)'),
            reason: 'the reader does not validate the real shape it borrowed');
        for (final gone in <String>[
          'kRecStepsCap',
          'kRecClassesCap',
          'gRecClassesSeen',
          'stepCap',
          'classCap',
          'capTry',
        ]) {
          expect(core.contains(gone), isFalse,
              reason: 'the old output cap $gone is still in the core');
        }
      });

      test('the core borrows both outputs instead of copying them', () {
        expect(core, contains('const float* prob = nullptr;'),
            reason: 'the detector still owns a probability map vector');
        expect(
            core,
            contains('&logits, &logitsLength, &steps, &classes, &trace);'),
            reason: 'the reader callback does not lend its pointer, shape '
                'and lot 483 trace metadata');
        expect(
            core,
            contains(
                'idx.data(), steps, steps, logits, classes, logitsLength);'),
            reason: 'the score still reads a copied logits vector');
        for (final gone in <String>[
          'std::vector<float> prob;',
          'std::vector<float> logits;',
          'prob.resize',
          'logits.resize',
          'prob.data()',
          'logits.data()',
        ]) {
          expect(core.contains(gone), isFalse,
              reason: 'the native output copy $gone is still in the core');
        }
      });

      test('the smoke proves a line of 4000 pixels in ONE segment', () {
        expect(smoke, contains('PDFO_CHECK(recW == 8000);'),
            reason: 'the smoke never checks that the frame of a line of 4000 '
                'pixels is the natural one, 48 * 4000 / 24');
        expect(smoke.contains('PDFO_CHECK(recW == 2048);'), isFalse,
            reason: 'the smoke still expects the frame to be cut at 2048');
        expect(
            smoke,
            contains('PDFO_CHECK(segs[0].x == 0 && segs[0].w == 4000 && '
                'segs[0].y == 0 &&'),
            reason: 'the smoke never checks that the splitter hands the whole '
                'line of 4000 pixels as one segment');
        expect(smoke, contains('std::vector<unsigned char> longStrip'),
            reason: 'the strip of the whole width is gone from the smoke');
      });

      test('the smoke proves a head of forty classes in ONE call', () {
        expect(smoke, contains('forty.classes = 40;'),
            reason: 'no fake head answers more classes than the dictionary of '
                'its yml, so the borrowed shape is never walked');
        expect(smoke, contains('out[s * n + k] = k < 8 ? rows[s][k] : 0.0f;'),
            reason: 'the fake head writes its rows at a stride of eight, so a '
                'head of forty classes writes outside its row');
        expect(smoke, contains('int classes = 8;'),
            reason: 'the fake head has no class count of its own');
        expect(smoke, contains('PDFO_CHECK(forty.calls == 1);'),
            reason: 'the smoke never proves that the wide head runs only once');
        expect(smoke, contains('pdfo_set_rec_max_width(20000);'),
            reason: 'the smoke never checks that the setter clamps the frame '
                'to its cap');
        expect(smoke, contains('PDFO_CHECK(pdfo_rec_max_width() == 16384);'),
            reason: 'the smoke never reads the new default of the frame');
        expect(smoke.contains('outCap'), isFalse,
            reason: 'the smoke still refuses an output because a cap is short');
      });

      test('the numbers of the lot, recomputed', () {
        /* the frame of a line: 48 pixels of height times its aspect, never
           under 320, never over the cap */
        int frameOf(int w, int h) {
          final natural = (48 * w / h).floor();
          return natural < 320 ? 320 : (natural > 16384 ? 16384 : natural);
        }

        /* the chunk of a line in the splitter: the cap times the height of
           the line over 48 */
        int chunkOf(int height) => 16384 * height ~/ 48;

        expect(frameOf(2480, 25), 4761,
            reason: 'a printed line of an A4 at 300 dpi fits in one frame of '
                '4761 columns now, where the 2048 of the lot 442 cut it');
        expect(frameOf(4000, 24), 8000,
            reason: 'the frame of the widest raster of the application is not '
                'the natural one');
        expect(frameOf(81, 21), 320,
            reason: 'the 320 of the lot 467 stops being the floor');
        expect(chunkOf(25), greaterThanOrEqualTo(2480),
            reason: 'a line of 2480 pixels is cut again');
        expect(chunkOf(12), greaterThanOrEqualTo(4000),
            reason: 'the frame cap no longer covers a raster of 4000 pixels '
                'down to a glyph of 12 pixels');
        expect(frameOf(4000, 1), 16384,
            reason: 'the cap no longer guards a degenerate crop of one pixel '
                'of height, which would ask 192000 columns');
      });
  });

  group('Lot 481', () {
    // original file: pdf_ocr_lot481_test.dart
    /* Lot 481: the output tensor of the runtime is borrowed, never copied.
       The recognition head has a dynamic shape, so its steps and classes
       are known only after Run. Preallocating them would guess the shape
       or run the model twice. The callback now lends pointer + length +
       dims, the C++ core reads that tensor directly, and Dart builds no
       Float32List and no native output buffer. The session releases the
       OrtValue before the next inference, in the finally of the closure
       and on close. SPDX-License-Identifier: MIT. */

      final ort = File('lib/pdf_editor/ocr/ocr_ort.dart').readAsStringSync();
      final onnx = File('lib/pdf_editor/ocr/ocr_onnx.dart').readAsStringSync();
      final native = File('lib/pdf_editor/ocr/ocr_native.dart').readAsStringSync();
      final core =
          (_pdfOcrNativeSource() +
          File('native/pdf_ocr/pdf_ocr_ex.cpp').readAsStringSync());
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
      final smoke = File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();

      test('the runtime lends the output instead of copying it', () {
        expect(ort, contains('class OrtTensorPointer'),
            reason: 'the runtime has no borrowed tensor view');
        expect(ort, contains('final borrowed = _readTensorPointer(value);'),
            reason: 'the compatibility reader does not share the shape walk');
        final readAt = ort.indexOf('OrtTensorPointer _readTensorPointer(');
        final readEnd =
            readAt > 0 ? ort.indexOf('/* the scratch slots', readAt) : -1;
        expect(readAt > 0 && readEnd > readAt, isTrue,
            reason: 'the runtime has no pointer shape reader');
        final readBody = ort.substring(readAt, readEnd);
        expect(readBody.contains('_getTensorMutableData(value, data)'), isTrue,
            reason: 'the shape reader does not ask the runtime data pointer');
        expect(readBody.contains('return OrtTensorPointer(pointer, n, shape);'),
            isTrue,
            reason: 'the shape reader does not lend pointer, length and dims');
        expect(readBody.contains('Float32List.fromList'), isFalse,
            reason: 'the pointer shape reader hides a Dart copy');
        expect(readBody.contains('asTypedList'), isFalse,
            reason: 'the pointer shape reader hides a Dart typed view');
        final at = ort.indexOf('OrtTensorPointer runPointerBorrowed(');
        expect(at > 0, isTrue,
            reason: 'the session has no borrowed output entry');
        final body = ort.substring(at);
        expect(body.contains('Float32List.fromList'), isFalse,
            reason: 'the borrowed output still pays a Dart copy');
        expect(body.contains('asTypedList'), isFalse,
            reason: 'the borrowed output still pays a Dart typed view');
        expect(body.contains('setAll('), isFalse,
            reason: 'the borrowed path still copies floats with setAll');
        expect(ort, contains('_borrowedOutput = value;'),
            reason: 'the session does not retain the OrtValue it lends');
      });

      test('the output lives until reuse, the finally and close', () {
        expect(onnx.split('releaseOutputs();').length - 1, 3,
            reason: 'the runner must release before det, before rec and on close');
        expect(ort.split('releaseBorrowed();').length - 1,
            greaterThanOrEqualTo(2),
            reason: 'the session must release before reuse and on close');
        final at = native.lastIndexOf('      } finally {');
        expect(at > 0, isTrue,
            reason: 'the native closure has no finally');
        expect(native.substring(at), contains('infer.releaseOutputs();'),
            reason: 'the native closure leaks the last borrowed output');
        expect(onnx, contains('void releaseOutputs()'),
            reason: 'the two sessions have no common release entry');
      });

      test('the FFI callbacks carry a pointer and a length', () {
        expect(native, contains('ffi.Pointer<ffi.Pointer<ffi.Float>>'),
            reason: 'the callback still receives a buffer instead of a pointer');
        expect(native, contains('out.value = prob.data;'),
            reason: 'the detector pointer is not returned to the core');
        expect(native, contains('outLength.value = prob.length;'),
            reason: 'the detector length is not returned to the core');
        expect(native, contains('out.value = r.data;'),
            reason: 'the reader pointer is not returned to the core');
        expect(native, contains('outLength.value = r.length;'),
            reason: 'the reader length is not returned to the core');
        expect(header, contains('const float** out, int* outLength,'),
            reason: 'the C API still describes an output buffer and its cap');
        for (final gone in <String>[
          'outCap',
          '.setAll(0, prob)',
          '.setAll(0, r.data)',
        ]) {
          expect(native.contains(gone), isFalse,
              reason: 'the old output copy $gone remains in the bridge');
        }
        for (final signature in <String>[
          'pdfo_recognize_rgb(',
          'pdfo_recognize_rgb_ex(',
        ]) {
          final at = header.indexOf(signature);
          final end = header.indexOf(');', at);
          expect(at >= 0 && end > at, isTrue,
              reason: 'the recognition export $signature is missing');
          expect(header.substring(at, end).contains('outCap'), isFalse,
              reason: 'the recognition API still carries an output cap');
        }
      });

      test('the core reads the borrowed maps and logits directly', () {
        expect(core, contains('const float* prob = nullptr;'),
            reason: 'the detector has no borrowed map pointer');
        expect(core, contains('(size_t)probLength != probNeeded'),
            reason: 'the detector does not validate the borrowed length');
        expect(core, contains('pdfo_boxes_from_map_ex(prob, pW, pH'),
            reason: 'the box postprocess still reads a copied map');
        expect(core, contains('const float* logits = nullptr;'),
            reason: 'the reader has no borrowed logits pointer');
        expect(core, contains('pdfoTensorLength(steps, classes, 1, &logitsNeeded)'),
            reason: 'the reader does not validate steps times classes');
        for (final gone in <String>[
          'std::vector<float> prob;',
          'std::vector<float> logits;',
          'kRecStepsCap',
          'kRecClassesCap',
          'gRecClassesSeen',
        ]) {
          expect(core.contains(gone), isFalse,
              reason: 'the old native output storage $gone remains');
        }
      });

      test('the smoke lends its tensors and calls forty classes once', () {
        expect(smoke, contains('std::vector<float> out;'),
            reason: 'the fake has no tensor it can lend');
        expect(smoke, contains('if (out) *out = c->out.data();'),
            reason: 'the fake does not lend the pointer of its tensor');
        expect(
            smoke,
            contains('if (outLength) *outLength = (int)c->out.size();'),
            reason: 'the fake does not lend the length of its tensor');
        expect(smoke, contains('static FakeRec fallback;'),
            reason: 'a null recognition context has no static output owner');
        expect(smoke, contains('PDFO_CHECK(forty.calls == 1);'),
            reason: 'the forty class head is not proven to run only once');
        expect(smoke.contains('outCap'), isFalse,
            reason: 'the smoke still sizes the output with a cap');
        expect(smoke.contains('return 100;'), isFalse,
            reason: 'the smoke still refuses a short output buffer');
      });

      test('the copying entries remain only for old callers', () {
        expect(ort, contains('List<OrtTensor> run('),
            reason: 'the Float32List compatibility entry is gone');
        expect(ort, contains('List<OrtTensor> runPointer('),
            reason: 'the copying pointer compatibility entry is gone');
        expect(onnx.contains('.runPointer('), isFalse,
            reason: 'the OCR still walks the copying pointer entry');
        expect(onnx, contains('import \'dart:typed_data\' show Uint8List;'),
            reason: 'the OCR runner still imports Float32List for a copy');
      });
  });

  group('Lot 482', () {
    // original file: pdf_ocr_lot482_test.dart
    /* Lot 482: a recognition error is not a narrow model. Only the
       explicit width refusal of code 4 may lower the frame to 320. A
       runtime error crosses the API and a malformed successful output
       answers -6, so the page never hides missing words behind success.
       Source contracts, the native smoke walks the behavior.
       SPDX-License-Identifier: MIT. */

      final core = _pdfOcrNativeSource();
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
      final smoke =
          File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();
      final binding =
          File('lib/pdf_editor/ocr/ocr_native.dart').readAsStringSync();

      test('only an explicit width refusal takes the 320 fallback', () {
        expect(
            core,
            contains(
                'if (code != 4) return code < 0 && code != -1 ? code : -6;'),
            reason: 'a runtime error can still lower the frame');
        expect(
            RegExp(r'if \(!lineRead\) \{\s*refused = true;').hasMatch(core),
            isFalse,
            reason: 'every invalid output still answers a refused crop');
        expect(
            core,
            contains('if (attempt == 0 && gRecMaxWidth > kRecMaxWidth) {'),
            reason: 'the explicit width refusal no longer retries');
        expect(
            header,
            contains('except -1, reserved for short'),
            reason: 'the C API still lets a callback trigger a buffer retry');
        expect(
            header,
            contains('a partial text never answers success.'),
            reason: 'the C API still promises silent partial text');
      });

      test('the smoke proves one call and no cap drop on an error', () {
        expect(smoke, contains('broken.error = -3;'),
            reason: 'the smoke cannot inject a runtime error');
        expect(smoke, contains('PDFO_CHECK(brokenGot == -3);'),
            reason: 'the runtime error does not cross the API');
        expect(smoke, contains('PDFO_CHECK(broken.calls == 1);'),
            reason: 'the runtime error still retries at 320');
        expect(smoke, contains('malformed.badOutput = 1;'),
            reason: 'the smoke cannot inject a malformed output');
        expect(smoke, contains('PDFO_CHECK(malformedGot == -6);'),
            reason: 'a malformed output has no explicit error');
        expect(smoke, contains('PDFO_CHECK(malformed.calls == 1);'),
            reason: 'a malformed output still retries at 320');
      });

      test('a callback error cannot trigger the Dart buffer retry', () {
        final rec = binding
            .split('int _recTrampoline(')[1]
            .split('NativeRecognizeFn?')[0];
        expect(rec.contains('return -1;'), isFalse,
            reason: 'the recognition callback still answers the reserved -1');
        expect(rec, contains('malformed output'),
            reason: 'a malformed tensor has no diagnostic');
        expect(rec, contains('return -6;'),
            reason: 'a malformed tensor does not have its own error');
        expect(binding, contains('callback -1 to -6'),
            reason: 'the buffer retry contract is not documented');
        expect(smoke, contains('reserved.error = -1;'),
            reason: 'the smoke cannot inject the reserved code');
        expect(smoke, contains('PDFO_CHECK(reservedGot == -6);'),
            reason: 'the reserved code can still trigger a buffer retry');
        expect(smoke, contains('PDFO_CHECK(reserved.calls == 1);'),
            reason: 'the reserved code still retries the inference');
      });

      test('the real fixed width model keeps its compatibility path', () {
        expect(
            smoke,
            contains('if (c && c->maxW > 0 && w > c->maxW) return 4;'),
            reason: 'the fake cannot explicitly refuse a wide frame');
        expect(smoke, contains('narrow.maxW = 320;'),
            reason: 'the fixed 320 head is no longer walked');
        expect(smoke, contains('PDFO_CHECK(wideGot == 1);'),
            reason: 'the fixed 320 head no longer reads its line');
        expect(smoke, contains('dead.maxW = 1;'),
            reason: 'the head that refuses every frame is no longer walked');
      });
  });

  group('Lot 483', () {
    // original file: pdf_ocr_lot483_test.dart
    /* Lot 483: measure the recognition state before changing geometry.
       The native callback carries the crop, attempt and fallback metadata.
       The opt-in Dart trace hashes the exact normalized CHW bytes and logs
       the real output shape and error code. Source contracts, the native
       smoke walks the behavior. SPDX-License-Identifier: MIT. */

      final core = _pdfOcrNativeSource();
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
      final smoke =
          File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();
      final binding =
          File('lib/pdf_editor/ocr/ocr_native.dart').readAsStringSync();
      final trace = File('lib/pdf_editor/ocr/ocr_rec_trace.dart')
          .readAsStringSync();
      final worker = _ocrWorkerMainSource();
      final ps1 = File('tools/ocr_diag/run.ps1').readAsStringSync();

      test('the callback carries the crop and the fallback state', () {
        expect(header, contains('typedef struct PdfoRecTrace {'));
        expect(header, contains('const PdfoRecTrace* trace);'));
        for (final pin in <String>[
          'trace.x = seg.x;',
          'trace.y = seg.y;',
          'trace.w = seg.w;',
          'trace.h = seg.h;',
          'trace.attempt = attempt;',
          'trace.fallback = (gRecMaxWidth == kRecMaxWidth) ? 1 : 0;',
          '&logits, &logitsLength, &steps, &classes, &trace);',
        ]) {
          expect(core, contains(pin));
        }
      });

      test('the smoke proves the initial attempt and the 320 retry', () {
        for (final pin in <String>[
          'PDFO_CHECK(forty.traceCalls == 1);',
          'PDFO_CHECK(forty.firstTrace.x == words[0].x);',
          'PDFO_CHECK(forty.firstTrace.y == words[0].y);',
          'PDFO_CHECK(forty.firstTrace.w == words[0].w);',
          'PDFO_CHECK(forty.firstTrace.h == words[0].h);',
          'PDFO_CHECK(narrow.traceCalls >= 2);',
          'PDFO_CHECK(narrow.firstTrace.attempt == 0);',
          'PDFO_CHECK(narrow.firstTrace.fallback == 0);',
          'PDFO_CHECK(narrow.secondTrace.attempt == 1);',
          'PDFO_CHECK(narrow.secondTrace.fallback == 1);',
          'PDFO_CHECK(broken.traceCalls == 1);',
        ]) {
          expect(smoke, contains(pin));
        }
      });

      test('the Dart hash is opt in and cannot break inference', () {
        expect(trace, contains('bool _ocrRecTraceEnabled = false;'));
        expect(trace, contains('if (!_ocrRecTraceEnabled) return;'));
        expect(trace, contains('nativeProduct([3, recW, recH, 4]'));
        expect(trace, contains('nativeView(chw.cast<ffi.Uint8>(), count, count)'));
        expect(trace, contains('sha256.convert(bytes)'));
        expect(trace, contains('ocr rec trace: box='));
        expect(trace, contains(r'recW=$recW recH=$recH code=$code steps=$steps'));
        expect(trace, contains(r'attempt=${t.attempt}'));
        expect(trace, contains(r'fallback=${t.fallback} hash=$hash'));
        expect(trace, contains('catch (e)'));
        expect(trace, contains('diagnostics never cross the callback'));
        expect(binding.split('traceOcrRec(').length - 1, 4,
            reason: 'success, missing context, runtime error and malformed '
                'output must all carry the trace');
        expect(
            binding, contains('traceOcrRec(trace, chw, w, h, -2, 0, 0, 0);'));
        expect(
            binding, contains('traceOcrRec(trace, chw, w, h, -3, 0, 0, 0);'));
        expect(
            binding,
            contains(
                'trace, chw, w, h, -6, r.steps, r.classes, r.length);'));
        expect(binding.contains('chw.asTypedList'), isFalse,
            reason: 'the optional hash stays out of the zero-copy binding');
      });

      test('the harness enables the trace explicitly and cleans it up', () {
        expect(
            worker, contains("Platform.environment['OCR_TRACE_REC'] == '1'"));
        expect(worker, contains('setOcrRecTraceEnabled(recTrace);'));
        expect(ps1, contains(r'[switch]$TraceRec'));
        expect(ps1, contains(r'$env:OCR_TRACE_REC = "1"'));
        expect(ps1, contains('  } finally {'));
        expect(
            ps1,
            contains(
                '    Remove-Item Env:OCR_TRACE_REC -ErrorAction SilentlyContinue'));
        final cleanAt = ps1.indexOf('Remove-Item Env:OCR_TRACE_REC');
        final buildAt = ps1.indexOf('& flutter build windows --debug');
        final traceAt = ps1.indexOf(r'$env:OCR_TRACE_REC = "1"');
        expect(cleanAt >= 0 && cleanAt < buildAt, isTrue,
            reason: 'a stale trace variable must be cleared before the build');
        expect(buildAt >= 0 && traceAt > buildAt, isTrue,
            reason: 'the trace environment must not survive a failed build');
      });

      test('the trace leaves geometry and error contracts unchanged', () {
        expect(core, contains('const int kRecFrameCap = 16384;'));
        expect(core, contains('const double ratio = (double)w0 / (double)h0;'));
        expect(core, contains('const double usedNatural = std::ceil(natural);'));
        expect(
            core, contains('normalizeRecPixel(rr, gg, bb, out, plane, i);'));
        expect(
            core,
            contains(
                'if (code != 4) return code < 0 && code != -1 ? code : -6;'));
      });
  });

  group('Lot 484', () {
    // original file: pdf_ocr_lot484_test.dart
    /* Lot 484: localize the contract 2048 timeout before changing geometry.
       The first measured trace was enabled but wrote no crop line. These
       source contracts pin cheap begin/end markers around RGB conversion,
       the native page call, detection and recognition, plus worker cleanup.
       SPDX-License-Identifier: MIT. */

      final binding =
          File('lib/pdf_editor/ocr/ocr_native.dart').readAsStringSync();
      final trace = File('lib/pdf_editor/ocr/ocr_rec_trace.dart')
          .readAsStringSync();
      final engine =
          File('lib/pdf_editor/ocr/ocr_engine.dart').readAsStringSync();
      final probe =
          File('lib/pdf_editor/ocr/ocr_probe.dart').readAsStringSync();
      final core = _pdfOcrNativeSource();
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();

      test('the stage markers are opt in and the rec begin stays cheap', () {
        expect(trace, contains('bool _ocrRecTraceEnabled = false;'));
        expect(trace, contains('void traceOcrStage('));
        expect(trace, contains('void traceOcrRecBegin('));
        expect(trace.split('if (!_ocrRecTraceEnabled) return;').length - 1, 3);
        expect(trace, contains(r'ocr stage trace: stage=$stage phase=$phase'));
        expect(trace, contains('ocr rec begin: box='));
        final beginAt = trace.indexOf('void traceOcrRecBegin(');
        final endAt = trace.indexOf('void traceOcrRec(', beginAt);
        expect(beginAt >= 0 && endAt > beginAt, isTrue);
        final begin = trace.substring(beginAt, endAt);
        expect(begin.contains('sha256'), isFalse,
            reason: 'the begin marker must not pay for a hash');
        expect(begin.contains('asTypedList'), isFalse,
            reason: 'the begin marker must not walk the CHW bytes');
        expect(trace.contains('sha256.convert(bytes)'), isTrue,
            reason: 'the end marker keeps the exact frame hash of lot 483');
      });

      test('the markers surround the work they localize', () {
        final rgbBegin =
            engine.indexOf("traceOcrStage('rgb', 'begin', w, h, 0);");
        final pixel = engine.indexOf('final p = page.getPixel(x, y);');
        final rgbEnd = engine.indexOf("traceOcrStage('rgb', 'end', w, h, 0);");
        final nativeCall =
            engine.indexOf('final words = native(rgb, w, h, yml, infer);');
        expect(rgbBegin >= 0 && rgbBegin < pixel, isTrue);
        expect(pixel < rgbEnd && rgbEnd < nativeCall, isTrue);

        final detBegin =
            binding.indexOf("traceOcrStage('det', 'begin', w, h, 0);");
        final det = binding.indexOf('infer.detSync(chw, w, h);');
        final detEnd =
            binding.indexOf("traceOcrStage('det', 'end', w, h, 0);");
        expect(detBegin >= 0 && detBegin < det, isTrue);
        expect(det < detEnd, isTrue);

        final recBegin = binding.indexOf('traceOcrRecBegin(trace, w, h);');
        final rec = binding.indexOf('infer.recSync(chw, w, h);');
        final recReturn =
            binding.indexOf("traceOcrStage('rec', 'return', w, h, 0);");
        final recEnd = binding.indexOf(
            'traceOcrRec(trace, chw, w, h, 0, r.steps, r.classes, r.length);');
        expect(recBegin >= 0 && recBegin < rec, isTrue);
        expect(rec < recReturn && recReturn < recEnd, isTrue,
            reason: 'the return marker separates inference from the final hash');

        final pageBegin = binding
            .indexOf("traceOcrStage('page', 'begin', width, height, 0);");
        final pageCall = binding.indexOf('var rc = call(rgbP, width, height');
        final pageReturn = binding
            .indexOf("traceOcrStage('page', 'return', width, height, rc);");
        expect(pageBegin >= 0 && pageBegin < pageCall, isTrue);
        expect(pageCall < pageReturn, isTrue);
        expect(binding, contains("traceOcrStage('page', 'retry'"));
      });

      test('every started probe worker is disposed in a finally', () {
        final loopAt = probe.indexOf('for (final cap in cfg.caps) {');
        expect(loopAt >= 0, isTrue);
        final loop = probe.substring(loopAt);
        final startAt = loop.indexOf(
            'worker = await OcrWorkerClient.start(pack: cfg.pack, detCap: cap);');
        final walkAt = loop.indexOf(
            'await ocrProbeCap(cfg, doc, client, worker, out, cap);');
        final finallyAt = loop.indexOf('} finally {');
        final disposeAt = loop.indexOf('await started.dispose();');
        expect(loop, contains('OcrWorkerClient? worker;'));
        expect(startAt >= 0 && startAt < walkAt, isTrue);
        expect(walkAt < finallyAt && finallyAt < disposeAt, isTrue);
        expect(loop.contains('await worker.dispose();'), isFalse,
            reason: 'dispose only in the try leaks a worker on an exception');
        expect(loop, contains('final started = worker;'));
        expect(loop, contains('if (started != null)'));
      });

      test('the diagnostic leaves geometry and the lot 483 ABI unchanged', () {
        for (final pin in <String>[
          'const int kRecFrameCap = 16384;',
          'const int kDetCapDefault = 1568;',
          'const double ratio = (double)w0 / (double)h0;',
          'const double usedNatural = std::ceil(natural);',
          'normalizeRecPixel(rr, gg, bb, out, plane, i);',
          'trace.fallback = (gRecMaxWidth == kRecMaxWidth) ? 1 : 0;',
          'if (code != 4) return code < 0 && code != -1 ? code : -6;',
        ]) {
          expect(core, contains(pin));
        }
        expect(header, contains('typedef struct PdfoRecTrace {'));
        expect(header, contains('const PdfoRecTrace* trace);'));
        expect(RegExp(r'PDFO_EXPORT[^\n]*Trace').hasMatch(header), isFalse);
        expect(binding.contains('chw.asTypedList'), isFalse);
        expect(binding.split('traceOcrRec(').length - 1, 4,
            reason: 'lot 483 keeps its four result traces');
      });
  });

  group('Lot 485', () {
    // original file: pdf_ocr_lot485_test.dart
    /* Lot 485: the lot 484 run died with exit 3221226505, but its JSONL
       said only "recognize: refused". These contracts keep the channel
       cause in the client and in the report, without changing the pool
       policy, the timeout, the native ABI or any geometry.
       SPDX-License-Identifier: MIT. */

      test('the report note keeps the exact crash or timeout cause', () {
        expect(
            ocrProbeRecognizeNote('worker died, exit 3221226505'),
            'recognize: worker died, exit 3221226505');
        expect(
            ocrProbeRecognizeNote('TimeoutException after 0:02:00'),
            'recognize: TimeoutException after 0:02:00');
        expect(ocrProbeRecognizeNote(null), 'recognize: refused');
        expect(ocrProbeRecognizeNote('  '), 'recognize: refused');
      });

      test('the client stores every null answer cause', () {
        final client =
            File('lib/pdf_editor/ocr/ocr_client.dart').readAsStringSync();
        expect(
            client,
            contains(
                'String? get lastRecognizeError => _lastRecognizeError;'));
        expect(
            client,
            contains(
                'const Duration kOcrCallTimeout = Duration(seconds: 120);'));
        final start = client.indexOf(
            'Future<List<OcrWorkerWord>?> recognize(Uint8List jpeg) async {');
        final end = client.indexOf('Future<void> dispose()', start);
        expect(start >= 0 && end > start, isTrue);
        final body = client.substring(start, end);
        expect(body.contains('_lastRecognizeError = null;'), isTrue);
        expect(body.contains("final rawError = res['error'];"), isTrue);
        expect(body.contains('_lastRecognizeError = error;'), isTrue);
        expect(
            body.contains("_lastRecognizeError = 'malformed response';"),
            isTrue);
        expect(body.contains(r"_lastRecognizeError = '$e';"), isTrue);
        expect(
            body.contains(
                r"designDebugLog('ocr worker: recognize refused: $error');"),
            isTrue);
      });

      test('the channel error is stored before the null return', () {
        final client =
            File('lib/pdf_editor/ocr/ocr_client.dart').readAsStringSync();
        final refusedAt = client.indexOf("if (res['ok'] != true) {");
        final rawAt = client.indexOf("final rawError = res['error'];", refusedAt);
        final storedAt =
            client.indexOf('_lastRecognizeError = error;', rawAt);
        final returnAt = client.indexOf('return null;', storedAt);
        expect(refusedAt >= 0, isTrue);
        expect(rawAt > refusedAt, isTrue);
        expect(storedAt > rawAt, isTrue);
        expect(returnAt > storedAt, isTrue);
      });

      test('the probe writes the client cause into the JSONL note', () {
        final probe =
            File('lib/pdf_editor/ocr/ocr_probe.dart').readAsStringSync();
        final callAt = probe.indexOf('words = await worker.recognizePage(jpeg, page: page, pageWidthPt: width, pageHeightPt: height);');
        final noteAt = probe.indexOf(
            'note = ocrProbeRecognizeNote(worker.lastRecognizeError);');
        expect(callAt >= 0, isTrue);
        expect(noteAt > callAt, isTrue);
        expect(
            probe.contains(
                "return cause.isEmpty ? 'recognize: refused' : 'recognize: \$cause';"),
            isTrue);
      });
  });

  group('Lot 486', () {
    // original file: pdf_ocr_lot486_test.dart
    /* Lot 486: the measured lot 484 VM died in TypedListBase.setRange after
       the ORT bad allocation. The crypto chunk copy uses that method. Keep
       the cheap stage markers without implying the frame hash, and make that
       hash a second explicit opt-in. Source contracts only; no geometry or ABI
       change. SPDX-License-Identifier: MIT. */

      final trace = File('lib/pdf_editor/ocr/ocr_rec_trace.dart')
          .readAsStringSync();
      final worker = _ocrWorkerMainSource();
      final ps1 = File('tools/ocr_diag/run.ps1').readAsStringSync();
      final binding =
          File('lib/pdf_editor/ocr/ocr_native.dart').readAsStringSync();
      final core = _pdfOcrNativeSource();
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();

      test('the markers stay cheap unless the frame hash is enabled', () {
        expect(trace, contains('bool _ocrRecTraceHashEnabled = false;'));
        expect(
            trace,
            contains(
                'if (!enabled) _ocrRecTraceHashEnabled = false;'));
        expect(
            trace,
            contains(
                '_ocrRecTraceHashEnabled = enabled && _ocrRecTraceEnabled;'));
        expect(trace, contains('? _hashOcrRecFrame(chw, recW, recH)'));
        expect(trace, contains(": 'off';"));

        final beginAt = trace.indexOf('void traceOcrRecBegin(');
        final endAt = trace.indexOf('void traceOcrRec(', beginAt);
        final helperAt = trace.indexOf('String _hashOcrRecFrame(');
        expect(beginAt >= 0 && endAt > beginAt && helperAt > endAt, isTrue);
        final begin = trace.substring(beginAt, endAt);
        expect(begin.contains('asTypedList'), isFalse);
        expect(begin.contains('sha256'), isFalse);
        final result = trace.substring(endAt, helperAt);
        final guardAt = result.indexOf('_ocrRecTraceHashEnabled');
        final hashCallAt = result.indexOf('_hashOcrRecFrame');
        expect(guardAt >= 0 && guardAt < hashCallAt, isTrue);
        final helper = trace.substring(helperAt);
        expect(helper, contains('ocrRecFrameByteCount(recW, recH)'));
        expect(helper, contains('nativeView(chw.cast<ffi.Uint8>(), count, count)'));
        expect(helper, contains('sha256.convert(bytes)'));
      });

      test('the worker enables the hash after the markers', () {
        expect(
            worker,
            contains(
                "Platform.environment['OCR_TRACE_REC_HASH'] == '1'"));
        expect(worker, contains('final recTraceHash = recTrace &&'));
        expect(worker, contains('setOcrRecTraceHashEnabled(recTraceHash);'));
        expect(worker, contains("'recognition trace enabled, markers only'"));
        final markersAt = worker.indexOf('setOcrRecTraceEnabled(recTrace);');
        final hashAt =
            worker.indexOf('setOcrRecTraceHashEnabled(recTraceHash);');
        expect(markersAt >= 0 && hashAt > markersAt, isTrue,
            reason: 'the hash setter also requires the marker switch');
      });

      test('the harness separates markers from the implied hash opt-in', () {
        expect(ps1, contains(r'[switch]$TraceRecHash'));
        expect(ps1, contains('if (\$TraceRec -or \$TraceRecHash)'));
        expect(ps1, contains(r'$env:OCR_TRACE_REC_HASH = "1"'));
        expect(
            ps1,
            contains(
                'Remove-Item Env:OCR_TRACE_REC, Env:OCR_TRACE_REC_HASH'));
        final buildAt = ps1.indexOf('& flutter build windows --debug');
        final cleanHashAt =
            ps1.indexOf('Remove-Item Env:OCR_TRACE_REC_HASH');
        final traceAt = ps1.indexOf(r'$env:OCR_TRACE_REC = "1"');
        final hashAt = ps1.indexOf(r'$env:OCR_TRACE_REC_HASH = "1"');
        expect(cleanHashAt >= 0 && cleanHashAt < buildAt, isTrue);
        expect(traceAt > buildAt && hashAt > traceAt, isTrue);
      });

      test('the diagnostic leaves geometry and the ABI unchanged', () {
        for (final pin in <String>[
          'const int kRecFrameCap = 16384;',
          'const int kDetCapDefault = 1568;',
          'const double ratio = (double)w0 / (double)h0;',
          'const double usedNatural = std::ceil(natural);',
          'normalizeRecPixel(rr, gg, bb, out, plane, i);',
          'trace.fallback = (gRecMaxWidth == kRecMaxWidth) ? 1 : 0;',
          'if (code != 4) return code < 0 && code != -1 ? code : -6;',
        ]) {
          expect(core, contains(pin));
        }
        expect(header, contains('typedef struct PdfoRecTrace {'));
        expect(header, contains('const PdfoRecTrace* trace);'));
        expect(RegExp(r'PDFO_EXPORT[^\n]*Trace').hasMatch(header), isFalse);
        expect(binding.contains('chw.asTypedList'), isFalse);
        expect(binding.split('traceOcrRec(').length - 1, 4);
      });
  });

  group('Lot 487', () {
    // original file: pdf_ocr_lot487_test.dart
    /* Lot 487: the first hot dump captured a headless render or network worker,
       not the OCR worker. Require --ocr-worker in both selection modes and keep
       raw command lines out of the report. Source contracts only.
       SPDX-License-Identifier: MIT. */

      final capture =
          File('tools/ocr_diag/capture_hang.ps1').readAsStringSync();
      final client =
          File('lib/pdf_editor/ocr/ocr_client.dart').readAsStringSync();

      test('both selection modes require the OCR worker argument', () {
        expect(capture, contains('function Test-OcrWorkerCommandLine'));
        expect(
            capture,
            contains(r'(^|[\s"])--ocr-worker(?=$|[\s"])'));

        final explicitAt = capture.indexOf(r'if ($TargetProcessId -gt 0) {');
        final automaticAt = capture.indexOf('} else {', explicitAt);
        final targetEnd =
            capture.indexOf(r'if ($null -eq $target) {', automaticAt);
        expect(explicitAt >= 0 && automaticAt > explicitAt, isTrue);
        expect(targetEnd > automaticAt, isTrue);

        final explicit = capture.substring(explicitAt, automaticAt);
        final automatic = capture.substring(automaticAt, targetEnd);
        expect(
            explicit,
            contains(
                r'Test-OcrWorkerCommandLine ([string]$process.CommandLine)'));
        expect(
            automatic,
            contains(
                r'Test-OcrWorkerCommandLine ([string]$_.CommandLine)'));
        expect(explicit, contains('not an OCR worker'));
      });

      test('the report names the role without a raw command line', () {
        final reportAt = capture.indexOf(r'$lines = @()');
        expect(reportAt >= 0, isTrue);
        final report = capture.substring(reportAt);
        expect(report, contains('Role: OCR worker (--ocr-worker)'));
        expect(report, contains(r'Selection: $selectionMode'));
        expect(report.contains('CommandLine'), isFalse);
        expect(report, contains('Protect-Line'));
      });

      test('the OCR client supplies the argument required by the collector', () {
        expect(
            client,
            contains('final argv = [kOcrWorkerArg, workDir.path, token];'));
        expect(
            client,
            contains(
                'Platform.resolvedExecutable, argv, memoryMb: memoryMb);'));
      });
  });

  group('Lot 488', () {
    // original file: pdf_ocr_lot488_test.dart
    /* Lot 488: private bytes near 2 GiB did not prove which commit counter
       refused a normal native allocation. Measure the job and system commit
       before changing any limit. Source contracts only; the native OCR ABI,
       the error contract and every geometry pin stay unchanged. Lot 489
       intentionally changes only the OCR Debug job ceiling.
       SPDX-License-Identifier: MIT. */

      final native =
          _osSandboxSource();
      final client =
          File('lib/pdf_editor/ocr/ocr_client.dart').readAsStringSync();
      final core =
          _pdfOcrNativeSource();
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
      final ocrText =
          File('lib/pdf_editor/ocr/ocr_text.dart').readAsStringSync();

      final checkAt =
          native.indexOf('flutter::EncodableMap CheckChild(DWORD pid) {');
      final checkEnd = native.indexOf('// The SHA-256 of a file', checkAt);
      final check = checkAt >= 0 && checkEnd > checkAt
          ? native.substring(checkAt, checkEnd)
          : '';
      final makeAt = native.indexOf('HANDLE MakeJob(bool ocr, uint32_t requestedMb) {');
      final makeEnd = native.indexOf('// Reads the display name', makeAt);
      final makeJob = makeAt >= 0 && makeEnd > makeAt
          ? native.substring(makeAt, makeEnd)
          : '';
      final watchAt = client.indexOf('Future<void> _checkConfined() async {');
      final watchEnd =
          client.indexOf('Future<void> _die(String error) async {', watchAt);
      final watch = watchAt >= 0 && watchEnd > watchAt
          ? client.substring(watchAt, watchEnd)
          : '';

      test('the job counters are read before the death path closes handles', () {
        expect(checkAt >= 0 && checkEnd > checkAt, isTrue);
        final queryAt = check.indexOf('QueryInformationJobObject');
        final waitAt = check.indexOf('WaitForSingleObject');
        final closeAt = check.indexOf('CloseHandle(it->second.job)');
        expect(queryAt >= 0, isTrue);
        expect(waitAt > queryAt, isTrue);
        expect(closeAt > waitAt, isTrue);
        for (final pin in <String>[
          'JobObjectExtendedLimitInformation',
          'jobInfo.JobMemoryLimit',
          'jobInfo.PeakJobMemoryUsed',
          '"jobMemoryLimitMb"',
          '"jobPeakMemoryMb"',
        ]) {
          expect(check, contains(pin));
        }
      });

      test('the system commit uses the real page size before the wait', () {
        final perfAt =
            check.indexOf('GetPerformanceInfo(&perf, sizeof(perf))');
        final waitAt = check.indexOf('WaitForSingleObject');
        expect(perfAt > 0 && perfAt < waitAt, isTrue);
        for (final pin in <String>[
          'perf.cb = sizeof(perf);',
          'perf.PageSize > 0',
          'perf.CommitTotal',
          'perf.CommitLimit',
          'perf.CommitPeak',
          'static_cast<ULONGLONG>(perf.CommitTotal) * pageSize',
          'static_cast<ULONGLONG>(perf.CommitLimit) * pageSize',
          'static_cast<ULONGLONG>(perf.CommitPeak) * pageSize',
          '"systemCommitMb"',
          '"systemCommitLimitMb"',
          '"systemCommitPeakMb"',
        ]) {
          expect(check, contains(pin));
        }
      });

      test('the sandbox flags and non-OCR limits stay pinned', () {
        expect(makeAt >= 0 && makeEnd > makeAt, isTrue);
        for (final pin in <String>[
          'JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE',
          'JOB_OBJECT_LIMIT_JOB_MEMORY',
          'eighth < 256ull ? 256ull',
          'eighth > 1024ull ? 1024ull : eighth',
          'eighth < 1024ull ? 1024ull',
          'eighth > 2048ull ? 2048ull : eighth',
          'capMb = 1024ull;',
          'ext.JobMemoryLimit = capMb * 1024 * 1024;',
        ]) {
          expect(makeJob, contains(pin));
        }
        expect(native.contains('HANDLE job = MakeJob(ocr, memoryMb);'), isTrue);
        expect(makeJob.contains('--ocr-worker'), isFalse);
        expect(makeJob.contains('3974'), isFalse);
      });

      test('the OCR watchdog logs memory before either early return', () {
        expect(watchAt >= 0 && watchEnd > watchAt, isTrue);
        final guardAt =
            watch.indexOf('if (_pending.isNotEmpty || !alive) {');
        final logAt = watch.indexOf("designDebugLog('ocr worker memory:");
        final deathAt = watch.indexOf('if (!alive) {');
        final confinedAt = watch.indexOf('if (inJob &&');
        expect(guardAt >= 0, isTrue);
        expect(logAt > guardAt, isTrue);
        expect(deathAt > logAt, isTrue);
        expect(confinedAt > deathAt, isTrue);
        for (final pin in <String>[
          r'commitMb=$commitMb',
          r'jobMemoryLimitMb=$jobMemoryLimitMb',
          r'jobPeakMemoryMb=$jobPeakMemoryMb',
          r'systemCommitMb=$systemCommitMb',
          r'systemCommitLimitMb=$systemCommitLimitMb',
          r'systemCommitPeakMb=$systemCommitPeakMb',
          r'alive=$alive',
        ]) {
          expect(watch, contains(pin));
        }
        expect(watch.contains('CommandLine'), isFalse);
        expect(
            client,
            contains(
                'const Duration kOcrCallTimeout = Duration(seconds: 120);'));
      });

      test('the native geometry, ABI and error contracts stay pinned', () {
        for (final pin in <String>[
          'const int kDetCapDefault = 1568;',
          'const int kRecMaxWidth = 320;',
          'const int kRecFrameCap = 16384;',
          'const double ratio = (double)w0 / (double)h0;',
          'const double usedNatural = std::ceil(natural);',
          'if (code != 4) return code < 0 && code != -1 ? code : -6;',
          'if (attempt == 0 && gRecMaxWidth > kRecMaxWidth) {',
          'setRecFrameCap(kRecMaxWidth);',
          'trace.fallback = (gRecMaxWidth == kRecMaxWidth) ? 1 : 0;',
        ]) {
          expect(core, contains(pin));
        }
        expect(ocrText, contains('const double kOcrMinScore = 0.5;'));
        for (final pin in <String>[
          'typedef struct PdfoRecTrace {',
          'typedef int (*PdfoRecFn)(void* ctx, const float* chw, int w, int h,',
          'const PdfoRecTrace* trace);',
          'PDFO_EXPORT int pdfo_boxes_from_map(const float* map, int mw, int mh,',
          'PDFO_EXPORT void pdfo_set_rec_max_width(int w);',
          'PDFO_EXPORT void pdfo_set_det_cap(int cap);',
          'PDFO_EXPORT int pdfo_recognize_rgb(const unsigned char* rgb, int w, int h,',
          'PdfoWord* words, int wordsCap,',
          'int* wordsNeeded, int* textNeeded);',
        ]) {
          expect(header, contains(pin));
        }
      });
  });

  group('Lot 489', () {
    // original file: pdf_ocr_lot489_test.dart
    /* Lot 489: the measured job ceiling left 3 MiB before a normal 4 MiB
       allocation. Only the OCR Debug worker keeps the machine-scaled eighth
       above the old ceiling. Source contracts only; every other policy, the
       sandbox, the native ABI, the error contract and geometry stay pinned.
       SPDX-License-Identifier: MIT. */

      final native =
          _osSandboxSource();
      final client =
          File('lib/pdf_editor/ocr/ocr_client.dart').readAsStringSync();
      final core =
          _pdfOcrNativeSource();
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
      final ocrText =
          File('lib/pdf_editor/ocr/ocr_text.dart').readAsStringSync();

      final makeAt = native.indexOf('HANDLE MakeJob(bool ocr, uint32_t requestedMb) {');
      final makeEnd = makeAt >= 0
          ? native.indexOf('// Reads the display name', makeAt)
          : -1;
      final makeJob = makeAt >= 0 && makeEnd > makeAt
          ? native.substring(makeAt, makeEnd)
          : '';
      final spawnAt = native.indexOf('DWORD Spawn(');
      final spawnEnd = spawnAt >= 0
          ? native.indexOf('// Locks a directory', spawnAt)
          : -1;
      final spawn = spawnAt >= 0 && spawnEnd > spawnAt
          ? native.substring(spawnAt, spawnEnd)
          : '';
      final roleAt = spawn.indexOf('/* lot 489: the exact role argument');
      final roleEnd = roleAt >= 0
          ? spawn.indexOf('if (job == nullptr)', roleAt)
          : -1;
      final role = roleAt >= 0 && roleEnd > roleAt
          ? spawn.substring(roleAt, roleEnd)
          : '';

      test('only the exact OCR argument selects the role', () {
        expect(spawnAt >= 0 && spawnEnd > spawnAt, isTrue);
        expect(roleAt >= 0 && roleEnd > roleAt, isTrue);
        final loopAt = role.indexOf('for (const auto &a : args) {');
        final argAt = role.indexOf('if (a == "--ocr-worker") {');
        final callAt = role.indexOf('HANDLE job = MakeJob(ocr, memoryMb);');
        expect(loopAt >= 0, isTrue);
        expect(argAt > loopAt, isTrue);
        expect(callAt > argAt, isTrue);
        expect(role, contains('ocr = true;'));
        expect(role, contains('break;'));
        expect(role.contains('AppendDebugLog'), isFalse);
        expect(role.contains('CommandLine'), isFalse);
      });

      test('OCR Debug alone loses only the old ceiling', () {
        expect(makeAt >= 0 && makeEnd > makeAt, isTrue);
        for (final pin in <String>[
          '#ifdef NDEBUG',
          '(void)ocr;',
          'ULONGLONG capMb = 512ull;',
          'eighth < 256ull ? 256ull',
          'eighth > 1024ull ? 1024ull : eighth',
          'eighth < 1024ull ? 1024ull',
          'eighth > 2048ull ? 2048ull : eighth',
          'if (ocr && eighth > 2048ull) capMb = eighth;',
          'capMb = 1024ull;',
          'ext.JobMemoryLimit = capMb * 1024 * 1024;',
        ]) {
          expect(makeJob, contains(pin));
        }
        final overrideAt =
            makeJob.indexOf('if (ocr && eighth > 2048ull) capMb = eighth;');
        final assignAt = overrideAt >= 0
            ? makeJob.indexOf('ext.JobMemoryLimit =', overrideAt)
            : -1;
        expect(overrideAt >= 0, isTrue);
        expect(assignAt > overrideAt, isTrue);
        expect(makeJob.contains('3974'), isFalse);
      });

      test('the sandbox and the measured diagnostics stay armed', () {
        for (final pin in <String>[
          'JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE',
          'JOB_OBJECT_LIMIT_JOB_MEMORY',
          'QueryInformationJobObject',
          '"jobMemoryLimitMb"',
          '"jobPeakMemoryMb"',
          '"systemCommitMb"',
          '"systemCommitLimitMb"',
        ]) {
          expect(native, contains(pin));
        }
        for (final pin in <String>[
          'PROC_THREAD_ATTRIBUTE_SECURITY_CAPABILITIES',
          'AssignProcessToJobObject(job, pi.hProcess)',
        ]) {
          expect(spawn, contains(pin));
        }
      });

      test('the OCR timeout, score floor and geometry stay pinned', () {
        expect(
            client,
            contains(
                'const Duration kOcrCallTimeout = Duration(seconds: 120);'));
        expect(ocrText, contains('const double kOcrMinScore = 0.5;'));
        for (final pin in <String>[
          'const int kDetCapDefault = 1568;',
          'const int kRecMaxWidth = 320;',
          'const int kRecFrameCap = 16384;',
          'const double ratio = (double)w0 / (double)h0;',
          'const double usedNatural = std::ceil(natural);',
          'if (attempt == 0 && gRecMaxWidth > kRecMaxWidth) {',
          'setRecFrameCap(kRecMaxWidth);',
          'trace.fallback = (gRecMaxWidth == kRecMaxWidth) ? 1 : 0;',
        ]) {
          expect(core, contains(pin));
        }
      });

      test('the native ABI and error contract stay pinned', () {
        expect(
            core,
            contains(
                'if (code != 4) return code < 0 && code != -1 ? code : -6;'));
        for (final pin in <String>[
          'typedef struct PdfoRecTrace {',
          'typedef int (*PdfoRecFn)(void* ctx, const float* chw, int w, int h,',
          'const PdfoRecTrace* trace);',
          'PDFO_EXPORT int pdfo_boxes_from_map(const float* map, int mw, int mh,',
          'PDFO_EXPORT void pdfo_set_rec_max_width(int w);',
          'PDFO_EXPORT void pdfo_set_det_cap(int cap);',
          'PDFO_EXPORT int pdfo_recognize_rgb(const unsigned char* rgb, int w, int h,',
          'PdfoWord* words, int wordsCap,',
          'int* wordsNeeded, int* textNeeded);',
        ]) {
          expect(header, contains(pin));
        }
      });
  });

  group('OCR non-Debug memory ceiling', () {
    final native = _osSandboxSource();
    final policy =
        File('native/common/resource_limits.h').readAsStringSync();
    final smoke =
        File('native/common/resource_limits_smoke.cpp').readAsStringSync();
    final macos =
        File('macos/XPCCommon/XPCWorkerService.swift').readAsStringSync();

    test('OCR Release and Profile get the 2734 MiB ceiling on Windows', () {
      final makeAt =
          native.indexOf('HANDLE MakeJob(bool ocr, uint32_t requestedMb) {');
      final makeEnd = native.indexOf('// Reads the display name', makeAt);
      final makeJob = makeAt >= 0 && makeEnd > makeAt
          ? native.substring(makeAt, makeEnd)
          : '';
      expect(makeJob, contains('if (ocr) capMb = 2734ull;'));
      expect(makeJob,
          contains('#ifdef NDEBUG\n  /* OCR in Release and Profile'));
      expect(makeJob, isNot(contains('LESTANG_WINDOWS_RELEASE')));
      expect(makeJob, isNot(contains('eighth < 2734ull')));
      expect(makeJob, contains('if (requestedMb != 0) capMb = requestedMb;'));
    });

    test('Linux keeps its address-space headroom around the same budget', () {
      expect(policy, contains('kOcrNonDebugMemoryCeilingMiB = 2734'));
      expect(policy,
          contains('mode == BuildMode::kProfile || mode == BuildMode::kRelease'));
      expect(smoke, contains('Linux OCR release fixed budget'));
      expect(smoke, contains('address_space_mib == 6492'));
      expect(smoke, contains('Linux OCR debug keeps existing budget'));
      expect(smoke, contains('address_space_mib == 9216'));
    });

    test('macOS applies the same default only to OCR Release and Profile', () {
      expect(macos, contains('let ocrNonDebug = roleName == "ocr"'));
      expect(
          macos, contains('buildMode == "release" || buildMode == "profile"'));
      expect(macos, contains('(ocrNonDebug ? 2734 : 1024)'));
    });
  });

  group('Lot 492', () {
    // original file: pdf_ocr_lot492_test.dart
    /* Lot 492: the contract of the OCR boundary, read on the sources, on
       the model of the ribbon test of the lot 473. The CI runner carries
       no native OCR, so the wrapping, the caps and the guards are checked
       here rather than by a call.
       SPDX-License-Identifier: MIT. */

    String _read(String path) => File(path).readAsStringSync();

      final cpp = _pdfOcrNativeSource() +
          _read('native/pdf_ocr/pdf_ocr_ex.cpp');
      final head = _read('native/pdf_ocr/pdf_ocr_native.h');
      final dart = _read('lib/pdf_editor/ocr/ocr_native.dart');
      final ci = _read('.github/workflows/ci.yml');

      test('every export wraps its body in try / catch', () {
        final chunks = cpp.split(RegExp(r'^PDFO_EXPORT', multiLine: true));
        final exports = chunks.skip(1).toList();
        expect(exports.length, 31);
        for (final c in exports) {
          if (c.contains('pdfo_last_error(void)')) continue;
          expect(c, contains('pdfoClearError();'));
          expect(c, contains('try {'));
          expect(c, contains('catch (const std::exception& e)'));
          expect(c, contains('catch (...)'));
        }
      });

      test('the header and the CI list the error accessor', () {
        expect(head, contains('PDFO_EXPORT const char* pdfo_last_error(void);'));
        expect(ci, contains('pdfo_recognize_rgb pdfo_last_error'));
        expect(ci, contains('pdfo_last_error pdfo_set_page_geometry'));
        expect(ci, contains('pdfo_plan_coverage_ex) do @findstr'));
      });

      test('the core refuses a short buffer before any copy', () {
        final body = cpp.substring(cpp.indexOf('pdfo_recognize_rgb'));
        final open = body.indexOf('{');
        final copy = body.indexOf('std::memcpy(words');
        expect(copy, greaterThan(open));
        final beforeCopy = body.substring(open, copy);
        expect(beforeCopy, contains('return -1;'));
        expect(beforeCopy, contains('wordsCap'));
        expect(beforeCopy, contains('textCap'));
      });

      test('Dart checks every native count against its capacity', () {
        expect(dart, contains('nativeCount(rc, capWords)'));
        expect(dart, contains('nativeView(textP, off + len, capText)'));
        expect(dart, contains('pdfo_last_error'));
        expect(dart, contains('wordsP.elementAt(i).ref'));
      });

      test('every bare asTypedList of the binding is whitelisted', () {
        /* length and capacity are the same Dart constant: no native count
           feeds these two views, so they stay bare on purpose. */
        const whitelisted = <String>[
          'rgbP.asTypedList(rgb.length)',
          'ymlP.asTypedList(ymlBytes.length + 1)',
        ];
        final lines = dart.split('\n').where((l) => l.contains('asTypedList('));
        expect(lines.length, 2);
        for (final l in lines) {
          expect(whitelisted.any((w) => l.contains(w)), true,
              reason: 'unguarded asTypedList: $l');
        }
      });
  });

  group('Lot 495', () {
    // original file: pdf_ocr_lot495_test.dart
    /* Lot 495: dynamic buffer proofs live in native_buffer_test.dart.
       These contracts keep the OCR and ORT call sites on that scope. */

      test('the optional rec hash checks its frame byte product', () {
        expect(ocrRecFrameByteCount(320, 48), 3 * 320 * 48 * 4);
        expect(ocrRecFrameByteCount(16384, 48), 3 * 16384 * 48 * 4);
        expect(() => ocrRecFrameByteCount(-1, 48), throwsStateError);
        expect(() => ocrRecFrameByteCount(1 << 30, 1 << 30),
            throwsStateError);
      });

      test('the OCR retry uses the owning scope and bounded counts', () {
        final s = File('lib/pdf_editor/ocr/ocr_native.dart').readAsStringSync();
        expect(s, contains('final scope = NativeBufferScope();'));
        expect(s, contains('wordsP = scope.replace(wordsP, nativeAllocationBytes('));
        expect(s, contains('textP = scope.replace(textP, capText);'));
        expect(s, contains('nativeCapacity('));
        expect(s, contains('scope.close();'));
        expect(s, isNot(contains('malloc.free(wordsP);')));
        expect(s, isNot(contains('malloc.free(textP);')));
      });

      test('ORT checks shapes, bounds strings and releases status', () {
        final s = File('lib/pdf_editor/ocr/ocr_ort.dart').readAsStringSync();
        expect(s, contains('while (n < capacity && p[n] != 0)'));
        expect(s, contains('nativeProduct(shape, kOrtMaxTensorBytes ~/ 4)'));
        expect(s, contains('final expected = nativeProduct(b.shape, kOrtMaxTensorBytes ~/ 4);'));
        expect(s, contains('if (expected != b.length)'));
        expect(s, contains('nativeProduct([b.length, 4], kOrtMaxTensorBytes);'));
        expect(s, contains('_releaseStatus(status);'));
        expect(s, contains('if (_closed) return;'));
      });

      test('the runner close is idempotent and input products are checked', () {
        final s = File('lib/pdf_editor/ocr/ocr_onnx.dart').readAsStringSync();
        expect(s, contains('bool _closed = false;'));
        expect(s, contains('if (_closed) return;'));
        expect(s, contains('nativeProduct([3, w, h]'));
        expect(s, contains('nativeProduct('));
        expect(s, isNot(contains('chw, 3 * w * h,')));
      });
  });

  group('Lot 497', () {
    // original file: pdf_ocr_lot497_test.dart
    /* Lot 497: the OCR boundary carries the capacity of every input buffer.
       The dynamic parity and refusal cases live in pdf_ocr_smoke.cpp and run
       in the native CI, with and without ASan/UBSan. These source contracts
       keep the Dart lookup, the public header and the CI proof aligned.
       SPDX-License-Identifier: MIT. */

    const List<String> _checked = <String>[
      'pdfo_dict_size_ex',
      'pdfo_dict_entry_ex',
      'pdfo_ctc_decode_ex',
      'pdfo_step_confidence_ex',
      'pdfo_line_confidence_ex',
      'pdfo_boxes_from_map_ex',
      'pdfo_split_band_ex',
      'pdfo_prep_det_ex',
      'pdfo_prep_rec_ex',
      'pdfo_recognize_rgb_ex',
    ];

      final header = File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
      final core = _pdfOcrNativeSource() +
          File('native/pdf_ocr/pdf_ocr_ex.cpp').readAsStringSync();
      final checked = File('native/pdf_ocr/pdf_ocr_checked.h').readAsStringSync();
      final smoke = File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();
      final dart = File('lib/pdf_editor/ocr/ocr_native.dart').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final docs = File('docs/ffi-robustesse.md').readAsStringSync();

      test('the checked exports are published and the legacy ABI remains', () {
        for (final name in _checked) {
          expect(header, contains('PDFO_EXPORT'), reason: name);
          expect(header, contains('$name('), reason: '$name is not declared');
          expect(core, contains('PDFO_EXPORT'), reason: name);
          expect(core, contains('$name('), reason: '$name is not defined');
          expect(ci, contains(name), reason: '$name is not checked in CI');
        }
        for (final legacy in <String>[
          'pdfo_dict_size(',
          'pdfo_ctc_decode(',
          'pdfo_boxes_from_map(',
          'pdfo_recognize_rgb(',
        ]) {
          expect(header, contains(legacy), reason: 'the legacy ABI was removed');
        }
      });

      test('Dart resolves only the checked recognition entry', () {
        expect(dart, contains("'pdfo_recognize_rgb_ex'"));
        expect(dart, isNot(contains("'pdfo_recognize_rgb'")));
        expect(dart, contains('width, height, rgb.length, ymlP,'));
        expect(dart, contains('ymlBytes.length + 1, detFn, _ctxSlot,'));
        expect(dart.split('rgb.length, ymlP,').length - 1, 2,
            reason: 'the first call and the retry must both carry rgbCap');
      });

      test('products and floating to int conversions are checked', () {
        expect(checked, contains('b > ((size_t)-1) / a'),
            reason: 'the multiplication is not checked by division');
        expect(core, contains('pdfoTensorLength(steps, classes, 1, &logitsNeeded)'));
        expect(core, contains('(size_t)probLength != probNeeded'));
        expect(core, contains('pdfoTensorLength(3, rec, kRecHeight, &frameLength)'));
        expect(core, contains('natural > (double)gRecMaxWidth'),
            reason: 'the REC ratio must be clamped before its int conversion');
        expect(core, isNot(contains('logitsLength == steps * classes')));
        expect(core, isNot(contains('int rec = (int)((double)kRecHeight * ratio);')));
      });

      test('the native smoke proves parity and refuses malformed capacities', () {
        for (final proof in <String>[
          'checked step parity',
          'checked line parity',
          'checked recognition score',
          'pdfo_dict_size_ex(unterminated, 4) == -2',
          'pdfo_boxes_from_map_ex(map.data(), INT_MAX, INT_MAX, INT_MAX',
          'pdfo_prep_rec_ex(dummyPixel, extremeW, 1, INT_MAX',
          'checkedDet.calls == callsBeforeRefusal',
          'std::memcmp(checkedFrame.data(), frame.data()',
        ]) {
          expect(smoke, contains(proof), reason: 'missing dynamic proof: $proof');
        }
        expect(ci, contains('-fsanitize=address,undefined'));
        expect(docs, contains('Lot 497'));
        expect(docs, contains('noyau malveillant'),
            reason: 'the residual malicious-native limitation must stay explicit');
      });
  });

  group('Lot 503', () {
    // original file: pdf_ocr_lot503_test.dart
    /* Lot 503: protocol, ABI and OCR-space geometry contracts for page realign. */

      test('the deskew FFI structures keep their native ABI sizes', () {
        expect(ffi.sizeOf<PdfoDeskewOptionsNative>(), 64);
        expect(ffi.sizeOf<PdfoDeskewResultNative>(), 336);
        expect(ffi.sizeOf<PdfoQuadWordNative>(), 80);
        expect(ffi.sizeOf<PdfoWordNative>(), 32);
      });

      test('a worker word round trips its quad and OCR-space line ids', () {
        const word = OcrWorkerWord('facture', 0.95, 1, 2, 30, 12,
            quad: [1, 2, 31, 2, 31, 14, 1, 14], lineId: 4, lineIndex: 2);
        final map = jsonDecode(jsonEncode(word.toMap())) as Map<String, dynamic>;
        final back = OcrWorkerWord.fromMap(map);
        expect(back, isNotNull);
        expect(back!.text, 'facture');
        expect(back.quad, word.quad);
        expect(back.lineId, 4);
        expect(back.lineIndex, 2);
        expect(OcrWorkerWord.fromMap({
          'text': 'x',
          'score': 0.9,
          'x': 0,
          'y': 0,
          'w': 1,
          'h': 1,
          'quad': [1, 2],
        }), isNull);
      });

      test('the realign command, progress and result have separate contracts', () {
        expect(ocrRealignCmd(595, 842, 90), {
          'cmd': 'realign',
          'deskewV': 2,
          'pageWidthPt': 595.0,
          'pageHeightPt': 842.0,
          'quality': 90,
        });
        expect(ocrRealignOutputName('tok', 7), 'realign-tok-7.jpg');
        expect(ocrProgressFileName('tok', 7), 'prg-tok-7.json');
        expect(responseFileName('tok', 7), 'res-tok-7.json');
        expect(OcrRealignProgress.fromMap(
            {'id': 7, 'phase': 'estimate', 'fraction': 0.45})!.fraction, 0.45);
        expect(OcrRealignProgress.fromMap(
            {'id': 7, 'phase': 'estimate', 'fraction': 1.5}), isNull);

        final result = OcrRealignResult(
          applied: true,
          status: 0,
          angleDeg: 1.2,
          correctionDeg: -1.2,
          validZones: 6,
          inlierZones: 5,
          dispersionDeg: 0.1,
          inlierWeightRatio: 0.9,
          sourceWidth: 2480,
          sourceHeight: 3507,
          outputWidth: 2481,
          outputHeight: 3508,
          sourcePageWidthPt: 595,
          sourcePageHeightPt: 842,
          outputPageWidthPt: 595.24,
          outputPageHeightPt: 841.92,
          dpi: 300,
          zones: [
            const OcrDeskewZone(
              angleDeg: 1.2,
              varianceDeg2: 0.01,
              weight: 100,
              score: 0.8,
              lineCount: 4,
              valid: true,
              inlier: true,
            ),
          ],
          jpegBytes: Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]),
        );
        final map = result.toMap();
        map['jpegBytes'] = result.jpegBytes;
        final back = OcrRealignResult.fromMap(map);
        expect(back, isNotNull);
        expect(back!.applied, isTrue);
        expect(back.jpegBytes, result.jpegBytes);
        expect(back.zones.single.weight, 100);
        expect(back.sourceWidth, 2480);
        expect(map.containsKey('words'), isFalse);
        expect(map.containsKey('text'), isFalse);
      });

      test('reprojection changes geometry but never text or reading order', () {
        final words = ocrAssignLineIds([
          const OcrWorkerWord('second', 0.9, 0, 100, 50, 20),
          const OcrWorkerWord('first', 0.95, 0, 0, 50, 20),
          const OcrWorkerWord('line', 0.92, 60, 0, 40, 20),
        ]);
        expect(words.map((w) => w.text), ['first', 'line', 'second']);
        expect(words.map((w) => w.lineId), [0, 0, 1]);
        expect(words.map((w) => w.lineIndex), [0, 1, 0]);
        expect(words.map((w) => w.paragraphBreakBefore), [false, false, true]);
        final text = ocrPageText(words);
        expect(text, 'first line \nsecond');

        final quads = [
          for (var i = 0; i < words.length; i++)
            const DeskewQuad(1.2, 2.2, 5.8, 2.2, 5.8, 6.1, 1.2, 6.1),
        ];
        final restored = ocrRestoreDeskewedWords(words, quads);
        expect(restored.singleWhere((w) => w.text == 'first').x, 1);
        expect(restored.singleWhere((w) => w.text == 'first').y, 2);
        expect(restored.singleWhere((w) => w.text == 'first').w, 5);
        expect(restored.singleWhere((w) => w.text == 'first').h, 5);
        expect(restored.map((w) => w.lineId), words.map((w) => w.lineId));
        expect(restored.map((w) => w.paragraphBreakBefore),
            words.map((w) => w.paragraphBreakBefore));
        expect(ocrPageText(restored), text);
        expect(() => ocrRestoreDeskewedWords(words, []), throwsStateError);
        expect(
            () => ocrRestoreDeskewedWords(
                [words.first],
                [const DeskewQuad(double.nan, 0, 1, 0, 1, 1, 0, 1)]),
            throwsStateError);
      });

      test('the native cache has one owner and Dart keeps a guarded view', () {
        final cpp = File('native/pdf_ocr/pdf_ocr_deskew_ex.cpp').readAsStringSync();
        final dart =
            File('lib/pdf_editor/ocr/ocr_deskew_native.dart').readAsStringSync();
        expect(cpp, contains('void** outOwner'));
        expect(cpp, contains('*outOwner = cache.release();'));
        expect(cpp, contains('delete static_cast<pdfo_deskew::PageCache*>(pointer);'));
        expect(cpp, isNot(contains('std::malloc(cache.bytes())')));
        expect(dart, contains('nativeView(rgbPointer, cap, cap)'));
        expect(dart, contains('if (!transferred && owner != ffi.nullptr) _free(owner);'));
        expect(dart, contains('if (_disposed) return;'));
      });
  });

  group('Lot 504', () {
    // original file: pdf_ocr_lot504_test.dart
    /* Lot 504: parallel realign cancellation, crash retry and progress accounting. */

      final bytes = Uint8List(0);

      test('cancel stops active and queued pages without any retry', () async {
        final script = _Script(ceiling: 2, configure: (worker, _) {
          worker.gate = Completer<OcrRealignResult?>();
        });
        final pool = script.build();
        final calls = [
          pool.realign(1, bytes, pageWidthPt: 100, pageHeightPt: 200),
          pool.realign(2, bytes, pageWidthPt: 100, pageHeightPt: 200),
          pool.realign(3, bytes, pageWidthPt: 100, pageHeightPt: 200),
        ];
        await _lot504flush();
        expect(script.workers.length, 2);
        expect(script.workers[0].realignCalls, 1);
        expect(script.workers[1].realignCalls, 1);

        await pool.cancelRealign();
        final results = await Future.wait(calls).timeout(const Duration(seconds: 1));
        expect(results, [null, null, null]);
        expect(script.workers.length, 2);
        expect(script.workers[0].cancelCount, 1);
        expect(script.workers[1].cancelCount, 1);
        await pool.dispose();
      });

      test('a result arriving after cancel is ignored without a retry', () async {
        final script = _Script(ceiling: 1, configure: (worker, _) {
          worker.gate = Completer<OcrRealignResult?>();
          worker.completeGateOnCancel = false;
        });
        final pool = script.build();
        final call = pool.realign(7, bytes, pageWidthPt: 100, pageHeightPt: 200);
        await _lot504flush();
        final worker = script.workers.single;
        expect(worker.realignCalls, 1);

        await pool.cancelRealign();
        worker.gate!.complete(_lot504result());
        expect(await call.timeout(const Duration(seconds: 1)), isNull);
        expect(worker.realignCalls, 1);
        expect(script.workers.length, 1);
        await pool.dispose();
      });

      test('simultaneous ordinary calls reserve ceiling slots before spawning',
          () async {
        final script = _Script(ceiling: 2, configure: (worker, _) {
          worker.recognizeGate = Completer<List<OcrWorkerWord>?>();
        });
        final pool = script.build();
        final calls = [
          pool.recognize(bytes),
          pool.recognize(bytes),
          pool.recognize(bytes),
        ];
        await _lot504flush();
        expect(script.workers.length, 2);
        for (final worker in script.workers) {
          worker.recognizeGate!.complete(const []);
        }
        final results =
            await Future.wait(calls).timeout(const Duration(seconds: 1));
        expect(results.every((words) => words != null), isTrue);
        expect(script.workers.map((worker) => worker.maxActiveRecognize),
            everyElement(1));
        await pool.dispose();
      });

      test('cancel releases a blocked spawn and the next generation can reuse it',
          () async {
        final spawnGate = Completer<OcrPoolWorker>();
        final worker = _FakeDeskewWorker(1);
        var spawns = 0;
        final pool = OcrWorkerPool(spawn: () {
          spawns++;
          return spawnGate.future;
        }, ceiling: 1, memoryPressed: () => false);
        final first = pool.realign(1, bytes, pageWidthPt: 100, pageHeightPt: 200);
        await _lot504flush();
        expect(spawns, 1);

        await pool.cancelRealign();
        expect(await first.timeout(const Duration(seconds: 1)), isNull);
        final second = pool.realign(2, bytes, pageWidthPt: 100, pageHeightPt: 200);
        await _lot504flush();
        expect(worker.realignCalls, 0);

        spawnGate.complete(worker);
        final result = await second.timeout(const Duration(seconds: 1));
        expect(result, isNotNull);
        expect(result!.applied, isTrue);
        expect(spawns, 1);
        expect(worker.realignCalls, 1);
        await pool.dispose();
        expect(worker.disposeCount, 1);
      });

      test('repeated voluntary cancellations never spend the crash budget',
          () async {
        final script = _Script(ceiling: 1, configure: (worker, index) {
          if (index <= 4) worker.gate = Completer<OcrRealignResult?>();
        });
        final pool = script.build();
        for (var page = 1; page <= 4; page++) {
          final call = pool.realign(page, bytes,
              pageWidthPt: 100, pageHeightPt: 200);
          await _lot504flush();
          await pool.cancelRealign();
          expect(await call.timeout(const Duration(seconds: 1)), isNull);
        }
        expect(script.workers.length, 4);

        /* The pool is still alive: this immediate page needs one fresh worker. */
        final last = pool.realign(99, bytes, pageWidthPt: 100, pageHeightPt: 200);
        final result = await last.timeout(const Duration(seconds: 1));
        expect(result, isNotNull);
        expect(result!.applied, isTrue);
        await pool.dispose();
      });

      test('one crash retries the same page id with a new worker id', () async {
        final script = _Script(ceiling: 2, configure: (worker, index) {
          if (index == 1) worker.crash = true;
        });
        final pool = script.build();
        final events = <OcrRealignPoolProgress>[];
        final result = await pool.realign(42, bytes, pageWidthPt: 100, pageHeightPt: 200, onProgress: events.add);
        expect(result, isNotNull);
        expect(result!.applied, isTrue);
        expect(script.workers.length, 2);
        expect(events, isNotEmpty);
        expect(events.every((e) => e.pageId == 42), isTrue);
        expect(events.every((e) => e.generation == 0), isTrue);
        expect(events.map((e) => e.workerId).toSet(), {1, 2});
        await pool.dispose();
      });

      test('the global progress is monotone and workers keep their counters', () {
        final tracker = OcrRealignProgressTracker(2);
        tracker.update(const OcrRealignPoolProgress(
            pageId: 1, workerId: 1, generation: 0, phase: 'ocr', fraction: 0.45));
        tracker.update(const OcrRealignPoolProgress(
            pageId: 2, workerId: 2, generation: 0, phase: 'ocr', fraction: 0.45));
        expect(tracker.snapshot.fraction, closeTo(0.45, 1e-9));
        tracker.update(const OcrRealignPoolProgress(
            pageId: 1, workerId: 1, generation: 0, phase: 'ocr', fraction: 0.85));
        expect(tracker.snapshot.fraction, closeTo(0.65, 1e-9));
        tracker.completePage(1, 1);
        expect(tracker.processedPages, 1);
        expect(tracker.snapshot.fraction, closeTo(0.725, 1e-9));
        tracker.update(const OcrRealignPoolProgress(
            pageId: 2, workerId: 1, generation: 0, phase: 'estimate', fraction: 0.25));
        final worker = tracker.snapshot.workers.singleWhere((w) => w.workerId == 1);
        expect(worker.processedPages, 1);
        expect(worker.pageId, 2);
        tracker.completePage(2, 1);
        tracker.completePage(2, 1);
        expect(tracker.processedPages, 2);
        expect(tracker.snapshot.fraction, 1);
      });

      test('abandoning active work never makes the global bar move backwards', () {
        final tracker = OcrRealignProgressTracker(2);
        tracker.update(const OcrRealignPoolProgress(
            pageId: 1, workerId: 1, generation: 0, phase: 'ocr', fraction: 0.85));
        tracker.update(const OcrRealignPoolProgress(
            pageId: 2, workerId: 2, generation: 0, phase: 'ocr', fraction: 0.45));
        final before = tracker.snapshot.fraction;
        tracker.abandonPage(1, 1);
        expect(tracker.snapshot.fraction, before);
        expect(tracker.processedPages, 0);
        expect(OcrRealignProgressTracker(0).snapshot.fraction, 0);
        expect(OcrRealignProgressTracker(0).snapshot.workers, isEmpty);
      });
  });

  group('Lot 505', () {
    // original file: pdf_ocr_lot505_test.dart
    /* Lot 505: the expanded deskew raster and cache share the existing 4000-pixel
       budget. Pure scale tests run everywhere; the worker guard is a source
       contract because the confined native engine is not spawned by the CI.
       SPDX-License-Identifier: MIT. */

      test('an ordinary A4 keeps its historical raster scale', () {
        const width = 595.0;
        const height = 842.0;
        final ordinary = ocrRasterScale(width, height);
        expect(ocrRealignRasterScale(width, height), ordinary);
      });

      test('the expanded bounding box counts in the 4000-pixel budget', () {
        const side = 1000.0;
        final ordinary = ocrRasterScale(side, side);
        final asked = ocrRealignRasterScale(side, side);
        const angle = 5.0 * math.pi / 180.0;
        final expandedLong = side * (math.cos(angle) + math.sin(angle));
        expect(asked, lessThan(ordinary));
        expect(asked * expandedLong, closeTo(kRealignMaxSide, 1e-6));
      });

      test('the render profile multiplier stays outside the asked scale', () {
        const side = 1000.0;
        const factor = 1.25;
        final asked = ocrRealignRasterScale(side, side,
            renderScaleFactor: factor);
        const angle = 5.0 * math.pi / 180.0;
        final expandedLong = side * (math.cos(angle) + math.sin(angle));
        expect(asked * factor * expandedLong,
            closeTo(kRealignMaxSide, 1e-6));
      });

      test('invalid optional inputs leave the ordinary policy untouched', () {
        const width = 595.0;
        const height = 842.0;
        final ordinary = ocrRasterScale(width, height);
        expect(ocrRealignRasterScale(width, height, renderScaleFactor: 0),
            ordinary);
        expect(ocrRealignRasterScale(width, height, maxAngleDeg: 0), ordinary);
        expect(ocrRealignRasterScale(0, height), kOcrRasterDpi / 72.0);
      });

      test('the worker keeps the expanded cache inside the pixel budget', () {
        final source = _ocrWorkerMainSource();
        expect(source, contains("import 'ocr_realign_plan.dart';"));
        expect(source, contains('expected[0] > kRealignMaxSide'));
        expect(source, contains('expected[1] > kRealignMaxSide'));
        expect(source, contains('expected[0] * expected[1] * 3 > kRealignMaxCacheBytes'));
        expect(source, contains('native.estimate('));
        expect(source, contains('native.createCache('));
        expect(source, contains('created.width != expected[0]'));
        expect(source, contains('created.height != expected[1]'));
        expect(source, contains('cache?.dispose();'));
        expect(source, contains('No buildEngine here: realign measures and resamples pixels only.'));
      });
  });

  group('Lot 507', () {
    // original file: pdf_ocr_lot507_test.dart
    /* Lot 507: inclined OCR words keep their quads, line ids and reading order.
       The polygonal hit test excludes the corners of the bounding rectangle,
       while historical rectangular words keep their behavior.
       SPDX-License-Identifier: MIT. */

      test('word mapping scales quads and preserves OCR-space line ids', () {
        const word = OcrWorkerWord('incline', 0.9, 10, 20, 30, 40,
            quad: [10, 20, 40, 20, 40, 60, 10, 60],
            lineId: 4,
            lineIndex: 2);
        final page = ocrWordToPage(word, 2);
        expect(page.quad, const [5, 10, 20, 10, 20, 30, 5, 30]);
        expect(page.lineId, 4);
        expect(page.lineIndex, 2);

        final placed = ocrLayerPositions([page], 200, 200, 100, 100);
        expect(placed.single.quad,
            const [10, 20, 40, 20, 40, 60, 10, 60]);
        expect(placed.single.lineId, 4);
        expect(placed.single.lineIndex, 2);
        expect(() => ocrWordToPage(word, 0), throwsArgumentError);
        expect(() => ocrWordToPage(word, double.nan), throwsArgumentError);
        expect(ocrScaleQuad(word.quad, 0, 1), isNull);
        expect(ocrScaleQuad(word.quad, -1, 1), isNull);
        expect(ocrScaleQuad(word.quad, double.infinity, 1), isNull);
        expect(ocrLayerPositions([page], double.nan, 200, 100, 100), isEmpty);
      });

      test('the polygonal hit test includes the boundary and excludes corners', () {
        const diamond = [5.0, 0.0, 10.0, 5.0, 5.0, 10.0, 0.0, 5.0];
        expect(ocrQuadContains(diamond, 5, 5), isTrue);
        expect(ocrQuadContains(diamond, 5, 0), isTrue);
        expect(ocrQuadContains(diamond, 0, 0), isFalse);
        expect(ocrQuadContains(diamond, 11, 5), isFalse);
        expect(ocrQuadContains(null, 5, 5), isFalse);
        expect(ocrQuadContains(const [1, 2], 5, 5), isFalse);
      });

      test('the padded hit test keeps distant polygon corners outside',
          () {
        const diamond = [50.0, 0.0, 100.0, 50.0, 50.0, 100.0, 0.0, 50.0];
        expect(ocrQuadContainsPadded(diamond, 50, 50), isTrue);
        expect(ocrQuadContainsPadded(diamond, 40, 5), isTrue);
        expect(ocrQuadContainsPadded(diamond, 10, 10), isFalse);
        expect(ocrQuadContainsPadded(diamond, 40, 5, 0), isFalse);
        expect(ocrQuadContainsPadded(null, 40, 5), isFalse);
      });

      test('the affine frame maps a rotated quad', () {
        const quad = [0.0, 0.0, 0.0, 10.0, -5.0, 10.0, -5.0, 0.0];
        const word = PageOcrWord('tourne', -5, 0, 5, 10, quad: quad);
        final placed = ocrLayerPositions([word], 100, 100, 100, 100).single;
        final frame = ocrLayerFrame(placed);
        expect(frame.hasQuad, isTrue);
        expect(frame.left, 0);
        expect(frame.top, 0);
        expect(frame.width, closeTo(10, 1e-9));
        expect(frame.height, closeTo(5, 1e-9));
        expect(frame.fontSize, closeTo(3.6, 1e-9));
        expect(frame.angleRad, closeTo(math.pi / 2, 1e-9));
        expect(frame.xAxisX, closeTo(0, 1e-9));
        expect(frame.xAxisY, closeTo(1, 1e-9));
        expect(frame.yAxisX, closeTo(-1, 1e-9));
        expect(frame.yAxisY, closeTo(0, 1e-9));
        expect(frame.left + frame.width * frame.xAxisX, 0);
        expect(frame.top + frame.width * frame.xAxisY, 10);
        expect(frame.left + frame.height * frame.yAxisX, -5);
        expect(frame.top + frame.height * frame.yAxisY, 0);

        const plain = OcrLayerWord(
            PageOcrWord('plat', 1, 2, 3, 4), 1, 2, 3, 4, 5);
        expect(ocrLayerFrame(plain).angleRad, 0);
        expect(ocrLayerFrame(plain).hasQuad, isFalse);
        expect(ocrLayerFrame(plain).fontSize, 5);
        expect(ocrLayerFrame(plain).left, 1);
      });

      test('the affine frame keeps every corner under non-uniform scaling', () {
        const word = PageOcrWord('losange', 0, 0, 100, 100,
            quad: [50, 0, 100, 50, 50, 100, 0, 50]);
        final placed = ocrLayerPositions([word], 200, 100, 100, 100).single;
        final q = placed.quad!;
        final frame = ocrLayerFrame(placed);
        expect(frame.hasQuad, isTrue);
        final corners = [
          [frame.left, frame.top],
          [
            frame.left + frame.width * frame.xAxisX,
            frame.top + frame.width * frame.xAxisY,
          ],
          [
            frame.left + frame.width * frame.xAxisX + frame.height * frame.yAxisX,
            frame.top + frame.width * frame.xAxisY + frame.height * frame.yAxisY,
          ],
          [
            frame.left + frame.height * frame.yAxisX,
            frame.top + frame.height * frame.yAxisY,
          ],
        ];
        for (var i = 0; i < 4; i++) {
          expect(corners[i][0], closeTo(q[2 * i], 1e-9));
          expect(corners[i][1], closeTo(q[2 * i + 1], 1e-9));
        }
      });

      test('complete line ids decide separators instead of inclined geometry', () {
        const words = [
          PageOcrWord('a', 0, 0, 10, 10, lineId: 0, lineIndex: 0),
          PageOcrWord('b', 5, 1, 10, 10, lineId: 1, lineIndex: 0),
          PageOcrWord('c', 20, 1, 10, 10, lineId: 0, lineIndex: 1),
        ];
        final placed = ocrLayerPositions(words, 100, 100, 100, 100);
        expect(ocrLayerStrings(placed), const ['a ', 'b\n', 'c ']);
        expect(ocrLayerReadingOrder(placed), const [0, 2, 1]);

        final mixed = ocrLayerPositions(const [
          PageOcrWord('a', 0, 0, 10, 10, lineId: 0, lineIndex: 0),
          PageOcrWord('b', 20, 0, 10, 10),
        ], 100, 100, 100, 100);
        expect(ocrLayerStrings(mixed), const ['a ', 'b\n']);
      });

      testWidgets('the gate uses the quad rather than its bounding rectangle',
          (tester) async {
        final taps = <Offset>[];
        const word = PageOcrWord('losange', 0, 0, 100, 100,
            quad: [50, 0, 100, 50, 50, 100, 0, 50]);
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Stack(children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTapUp: (d) => taps.add(d.localPosition),
                  child: const SizedBox.expand(),
                ),
              ),
              const Positioned.fill(
                child: OcrTextLayer(words: [word], pdfW: 100, pdfH: 100),
              ),
            ]),
          ),
        ));
        await tester.pumpAndSettle();
        final layer = tester.getRect(find.byType(OcrTextLayer));

        /* Inside the bounding box, outside the diamond: the background wins. */
        await tester.tapAt(layer.topLeft + const Offset(10, 10));
        await tester.pump();
        expect(taps, hasLength(1));

        /* The centre belongs to the diamond: the text layer claims the tap. */
        await tester.tapAt(layer.center);
        await tester.pump();
        expect(taps, hasLength(1));
        expect(
            find.descendant(
              of: find.byType(OcrTextLayer),
              matching: find.byWidgetPredicate(
                  (w) => w is Transform && w.alignment == Alignment.topLeft),
            ),
            findsOneWidget);
      });

      testWidgets('the transparent word ignores system text scaling and fits',
          (tester) async {
        const word = PageOcrWord('mmmm', 40, 40, 10, 20);
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: OcrTextLayer(words: [word], pdfW: 100, pdfH: 100),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        final transparent = tester
            .widgetList<Text>(find.byType(Text))
            .where((w) => w.style?.color == Colors.transparent)
            .toList();
        expect(transparent, hasLength(1));
        expect(transparent.single.textScaler, TextScaler.noScaling);
        expect(transparent.single.style!.letterSpacing, isNot(0.0));
      });
  });

  group('Lot 509', () {
    // original file: pdf_ocr_lot509_test.dart
    /* Lot 509 + 510: scripted walks prove sequential rendering, immediate
       parallel submission, measured counters and cancellation without a native
       worker. Realign produces JPEG pixels, never OCR words or text.
       SPDX-License-Identifier: MIT. */

      test('each page gets its own realign plan and duplicate ids are refused', () {
        final plan = ocrRealignPlanOf(100, 200, renderScaleFactor: 0.5);
        expect(plan.pageWidthPt, 100);
        expect(plan.pageHeightPt, 200);
        expect(plan.askedScale, greaterThan(0));
        expect(() => ocrRealignPlanOf(0, 200), throwsArgumentError);
        expect(() => _Harness([1, 1]), throwsArgumentError);
      });

      test('render is sequential while native calls and application stay immediate',
          () async {
        final h = _Harness([1, 2, 3]);
        final running = h.walk.run();
        await _lot509flush();
        expect(h.events, ['render:1']);
        expect(h.tracker.snapshot.fraction, 0);

        h.renders[1]!.complete(Uint8List.fromList([1]));
        await _lot509flush();
        expect(h.events, ['render:1', 'submit:1', 'render:2']);
        expect(h.applied, isEmpty);
        expect(h.pageSizes[1], [100, 200]);

        h.renders[2]!.complete(Uint8List.fromList([2]));
        await _lot509flush();
        expect(h.events,
            ['render:1', 'submit:1', 'render:2', 'submit:2', 'render:3']);
        h.renders[3]!.complete(Uint8List.fromList([3]));
        await _lot509flush();
        expect(h.events.last, 'submit:3');
        expect(h.answers.keys, containsAll([1, 2, 3]));

        h.progress[1]!(const OcrRealignPoolProgress(
            pageId: 1, workerId: 1, generation: 0, phase: 'estimate', fraction: 0.25));
        h.progress[2]!(const OcrRealignPoolProgress(
            pageId: 2, workerId: 2, generation: 0, phase: 'transform', fraction: 0.5));
        expect(h.tracker.snapshot.fraction, closeTo(0.25, 1e-9));
        expect(h.tracker.snapshot.workers.map((w) => w.workerId), [1, 2]);
        expect(h.publishes, greaterThan(0));

        /* Page 2 answers first: it is applied while pages 1 and 3 still wait. */
        h.answers[2]!.complete(_lot509result(true));
        await _lot509flush();
        expect(h.applied, [2]);
        expect(h.walk.processed, 1);
        expect(h.walk.applied, 1);
        expect(h.walk.failed, 0);

        /* A usable answer with applied=false is processed, not failed. */
        h.answers[1]!.complete(_lot509result(false));
        await _lot509flush();
        expect(h.applied, [2]);
        expect(h.results.containsKey(1), isTrue);
        expect(h.walk.processed, 2);
        expect(h.walk.applied, 1);
        expect(h.walk.failed, 0);

        h.answers[3]!.complete(null);
        final summary = await running.timeout(const Duration(seconds: 1));
        expect(summary.processed, 3);
        expect(summary.applied, 1);
        expect(summary.failed, 1);
        expect(summary.rendered, 3);
        expect(summary.cancelled, isFalse);
        expect(h.tracker.snapshot.fraction, 1);
      });

      test('at most four native calls wait before the next render', () async {
        final h = _Harness([1, 2, 3, 4, 5]);
        final running = h.walk.run();
        await _lot509flush();
        for (var page = 1; page <= 4; page++) {
          h.renders[page]!.complete(Uint8List.fromList([page]));
          await _lot509flush();
        }
        expect(h.answers.keys, containsAll([1, 2, 3, 4]));
        expect(h.renders.containsKey(5), isFalse);

        h.answers[1]!.complete(_lot509result(true));
        await _lot509flush();
        expect(h.renders.containsKey(5), isTrue);
        h.renders[5]!.complete(Uint8List.fromList([5]));
        await _lot509flush();
        for (final page in [2, 3, 4, 5]) {
          h.answers[page]!.complete(_lot509result(true));
        }
        final summary = await running.timeout(const Duration(seconds: 1));
        expect(summary.processed, 5);
        expect(summary.applied, 5);
        expect(summary.failed, 0);
      });

      test('cancel ignores a render and a late answer but keeps applied pages',
          () async {
        final h = _Harness([1, 2, 3]);
        var finished = false;
        final observed = h.walk.run().then((summary) {
          finished = true;
          return summary;
        });
        await _lot509flush();
        h.renders[1]!.complete(Uint8List.fromList([1]));
        await _lot509flush();
        h.renders[2]!.complete(Uint8List.fromList([2]));
        await _lot509flush();
        expect(h.events, contains('render:3'));

        h.progress[1]!(const OcrRealignPoolProgress(
            pageId: 1, workerId: 1, generation: 0, phase: 'estimate', fraction: 0.4));
        h.answers[1]!.complete(_lot509result(true));
        await _lot509flush();
        expect(h.applied, [1]);
        h.progress[2]!(const OcrRealignPoolProgress(
            pageId: 2, workerId: 2, generation: 0, phase: 'transform', fraction: 0.6));
        expect(h.tracker.snapshot.workers.single.pageId, 2);

        h.cancelGate = Completer<void>();
        h.walk.cancel();
        h.walk.cancel();
        expect(h.cancelCalls, 1);
        expect(h.tracker.processedPages, 1);
        expect(h.tracker.snapshot.workers, isEmpty);

        /* The JPEG of page 3 and the late answer of page 2 arrive after Cancel. */
        h.renders[3]!.complete(Uint8List.fromList([3]));
        h.answers[2]!.complete(_lot509result(true));
        await _lot509flush();
        expect(h.answers.containsKey(3), isFalse);
        expect(h.applied, [1]);
        expect(h.walk.processed, 1);
        expect(h.walk.failed, 0);
        expect(finished, isFalse);

        /* The walk waits for pool cancellation as well as outstanding calls. */
        h.cancelGate!.complete();
        final summary = await observed.timeout(const Duration(seconds: 1));
        expect(summary.cancelled, isTrue);
        expect(summary.processed, 1);
        expect(summary.applied, 1);
        expect(summary.failed, 0);
        expect(summary.rendered, 2);
        expect(h.results.keys, [1]);
      });

      test('a stale document stops the pool without applying a late answer',
          () async {
        final h = _Harness([1]);
        final running = h.walk.run();
        await _lot509flush();
        h.renders[1]!.complete(Uint8List.fromList([1]));
        await _lot509flush();
        expect(h.answers.keys, [1]);

        h.current = false;
        h.answers[1]!.complete(_lot509result(true));
        final summary = await running.timeout(const Duration(seconds: 1));
        expect(summary.cancelled, isTrue);
        expect(summary.applied, 0);
        expect(h.applied, isEmpty);
        expect(h.cancelCalls, 1);
      });

      test('cancel during the final answer wait is fully awaited', () async {
        final h = _Harness([1]);
        var finished = false;
        final observed = h.walk.run().then((summary) {
          finished = true;
          return summary;
        });
        await _lot509flush();
        h.renders[1]!.complete(Uint8List.fromList([1]));
        await _lot509flush();
        expect(h.answers.keys, [1]);

        h.cancelGate = Completer<void>();
        h.walk.cancel();
        h.answers[1]!.complete(null);
        await _lot509flush();
        expect(finished, isFalse);
        expect(h.walk.processed, 0);
        expect(h.walk.failed, 0);

        h.cancelGate!.complete();
        final summary = await observed.timeout(const Duration(seconds: 1));
        expect(summary.cancelled, isTrue);
        expect(summary.processed, 0);
        expect(summary.failed, 0);
        expect(summary.rendered, 1);
        expect(h.cancelCalls, 1);
      });

      test('render refusals are processed failures without a worker submission',
          () async {
        final h = _Harness([1, 2]);
        final running = h.walk.run();
        await _lot509flush();
        h.renders[1]!.complete(null);
        await _lot509flush();
        expect(h.answers.containsKey(1), isFalse);
        expect(h.events, contains('render:2'));
        expect(h.walk.processed, 1);
        expect(h.walk.failed, 1);

        h.renders[2]!.completeError(StateError('broken render'));
        final summary = await running.timeout(const Duration(seconds: 1));
        expect(summary.processed, 2);
        expect(summary.failed, 2);
        expect(summary.rendered, 0);
        expect(summary.applied, 0);
        expect(h.submitted, isEmpty);
        expect(h.tracker.snapshot.fraction, 1);
      });

      test('the screen wires inspection, native realign and the PDF writer', () {
        final screen = _screenSource();
        final ocr = File('lib/pdf_editor/screen_ocr.dart').readAsStringSync();
        expect(screen, contains("case 'b_realign':"));
        expect(screen, contains('replacePdfPagesWithJpegTask'));
        expect(ocr, contains('inspectPdfRealignPagesTask'));
        expect(ocr, contains('ocr.realign('));
        expect(ocr, contains('pageWidthPt: widthPt'));
        expect(ocr, contains('replacePdfPagesWithJpegTask'));
        expect(ocr, contains('pdf-realign-marks'));
        expect(ocr, contains('d.marks.count'));
        expect(ocr, isNot(contains('d.ocrTexts')));
      });
  });

  group('Lot 510', () {
    // original file: pdf_ocr_lot510_test.dart
    /* Lot 510: pixel realign planning, protocol and incremental PDF writing.
       The fixtures are deliberately small and use a classic xref table, so the
       tests exercise the writer without a native worker or a PDF plugin. */

    /// A minimal JPEG marker sequence with a SOF0 header. The writer checks the
    /// dimensions and hash, not the entropy-coded scan, so this is a valid fixture
    /// for the byte-level contract.
    Uint8List _jpeg(int width, int height) => Uint8List.fromList([
          0xff, 0xd8,
          0xff, 0xc0, 0x00, 0x11, 0x08,
          (height >> 8) & 0xff, height & 0xff,
          (width >> 8) & 0xff, width & 0xff,
          0x03,
          0x01, 0x11, 0x00,
          0x02, 0x11, 0x00,
          0x03, 0x11, 0x00,
          0xff, 0xd9,
        ]);
    /// One scanned page: a full MediaBox image is the last painted content. The
    /// optional covered text and RG operator exercise the conservative lexer.
    Uint8List _scanPdf(
        {bool coveredText = false,
        bool group = false,
        bool unknownKey = false,
        bool clipping = false}) {
      final jpeg = _jpeg(4, 2);
      final out = BytesBuilder();
      void ascii(String value) => out.add(latin1.encode(value));
      final offsets = <int, int>{};
      void object(int number, String dictionary, [Uint8List? data]) {
        offsets[number] = out.length;
        ascii('$number 0 obj\n');
        if (data == null) {
          ascii('$dictionary\nendobj\n');
        } else {
          ascii('$dictionary\nstream\n');
          out.add(data);
          ascii('\nendstream\nendobj\n');
        }
      }
      ascii('%PDF-1.4\n');
      object(1, '<< /Type /Catalog /Pages 2 0 R >>');
      object(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 '
          '/Resources << /XObject << /Im1 5 0 R >> >> >>');
      final groupDict = group ? ' /Group << /S /Transparency >>' : '';
      final extra = unknownKey ? ' /Unexpected true' : '';
      object(3, '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] '
          '/Contents 4 0 R$groupDict$extra >>');
      final before = coveredText ? 'BT /F1 12 Tf (covered) Tj ET\n' : '';
      final clip = clipping ? 'q\n0 0 200 100 re W n\nQ\n' : '';
      final content = '$before${clip}0 0 0 RG\n'
          'q\n200 0 0 100 0 0 cm\n/Im1 Do\nQ\n';
      final contentBytes = Uint8List.fromList(latin1.encode(content));
      object(4, '<< /Length ${contentBytes.length} >>', contentBytes);
      object(5, '<< /Type /XObject /Subtype /Image /Width 4 /Height 2 '
          '/ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode '
          '/Length ${jpeg.length} >>', jpeg);
      final xrefAt = out.length;
      ascii('xref\n0 6\n0000000000 65535 f \n');
      for (var number = 1; number <= 5; number++) {
        ascii('${offsets[number]!.toString().padLeft(10, '0')} 00000 n \n');
      }
      ascii('trailer\n<< /Size 6 /Root 1 0 R >>\n');
      ascii('startxref\n$xrefAt\n%%EOF\n');
      return out.toBytes();
    }
    PdfPageJpegReplacement _replacement(Uint8List src,
        {bool allowCoveredText = false}) {
      final jpeg = _jpeg(4, 2);
      return PdfPageJpegReplacement(
        page: 1,
        jpeg: jpeg,
        width: 4,
        height: 2,
        pageWidthPt: 200,
        pageHeightPt: 100,
        sha256: sha256.convert(jpeg).toString(),
        allowCoveredText: allowCoveredText,
      );
    }

      test('A4 reserves the 15 degree cache budget and the profile stays outside',
          () {
        final a4 = ocrRealignPlanOf(595, 842);
        const radians = kRealignMaxCorrectionDeg * math.pi / 180.0;
        final expandedLong = math.max(
            595 * math.cos(radians) + 842 * math.sin(radians),
            595 * math.sin(radians) + 842 * math.cos(radians));
        expect(a4.askedScale,
            closeTo(kOcrRasterMaxSide / expandedLong, 1e-9));
        final small = ocrRealignPlanOf(1000, 1000, renderScaleFactor: 0.75);
        expect(small.askedScale, lessThan(300 / 72));
        expect(kRealignJpegQuality, 90);
        expect(kRealignMaxNativeCalls, 4);
      });

      test('expanded dimensions and byte budgets are checked before native work',
          () {
        expect(deskewExpandedDimensions(100, 200, 0), [100, 200]);
        final expanded = deskewExpandedDimensions(100, 200, 5);
        expect(expanded[0], greaterThan(100));
        expect(expanded[1], greaterThan(200));
        expect(validateOcrRealignMetrics(
          sourceWidth: 100,
          sourceHeight: 200,
          outputWidth: 101,
          outputHeight: 201,
          sourcePageWidthPt: 100,
          sourcePageHeightPt: 200,
          outputPageWidthPt: 101,
          outputPageHeightPt: 201,
          dpi: 72,
        ), isEmpty);
        expect(validateOcrRealignMetrics(
          sourceWidth: 100,
          sourceHeight: 200,
          outputWidth: 4001,
          outputHeight: 201,
          sourcePageWidthPt: 100,
          sourcePageHeightPt: 200,
          outputPageWidthPt: 4001,
          outputPageHeightPt: 201,
          dpi: 72,
        ), isNotEmpty);
      });

      test('the v2 result refuses missing JPEG bytes and OCR fields', () {
        final result = OcrRealignResult(
          applied: true,
          status: 0,
          angleDeg: 1,
          correctionDeg: -1,
          validZones: 6,
          inlierZones: 6,
          dispersionDeg: 0,
          inlierWeightRatio: 1,
          sourceWidth: 4,
          sourceHeight: 2,
          outputWidth: 4,
          outputHeight: 2,
          sourcePageWidthPt: 200,
          sourcePageHeightPt: 100,
          outputPageWidthPt: 200,
          outputPageHeightPt: 100,
          dpi: 72,
          jpegBytes: _jpeg(4, 2),
        );
        final map = result.toMap();
        expect(OcrRealignResult.fromMap(map), isNull);
        map['jpegBytes'] = result.jpegBytes;
        expect(OcrRealignResult.fromMap(map)!.applied, isTrue);
        expect(map.containsKey('words'), isFalse);
        expect(map.containsKey('text'), isFalse);
      });

      test('inspection accepts a full page image and reads the RG operator', () {
        final inspection = inspectPdfRealignPages(_scanPdf(), [1]).single;
        expect(inspection.ok, isTrue);
        expect(inspection.coveredText, isFalse);
        expect(inspection.widthPt, 200);
        expect(inspection.heightPt, 100);
        final clipped = inspectPdfRealignPages(_scanPdf(clipping: true), [1]).single;
        expect(clipped.ok, isFalse);
        expect(clipped.reason, contains('clipping'));
      });

      test('covered text requires confirmation and unknown page keys are refused',
          () {
        final covered = _scanPdf(coveredText: true);
        expect(inspectPdfRealignPages(covered, [1]).single.coveredText, isTrue);
        expect(() => replacePdfPagesWithJpeg(covered, [_replacement(covered)]),
            throwsA(isA<PdfStampException>()));
        expect(
            replacePdfPagesWithJpeg(
                covered, [_replacement(covered, allowCoveredText: true)])
                .length,
            greaterThan(covered.length));
        final unknown = inspectPdfRealignPages(_scanPdf(unknownKey: true), [1]).single;
        expect(unknown.ok, isFalse);
        expect(unknown.reason, contains('page key'));
        final grouped = inspectPdfRealignPages(_scanPdf(group: true), [1]).single;
        expect(grouped.ok, isFalse);
        expect(grouped.reason, contains('transparency group'));
      });

      test('the writer keeps the source prefix and appends a DCT page and xref',
          () {
        final src = _scanPdf();
        final out = replacePdfPagesWithJpeg(src, [_replacement(src)]);
        expect(out.sublist(0, src.length), src);
        final tail = latin1.decode(out.sublist(src.length));
        expect(tail, contains('/DCTDecode'));
        expect(tail, contains('/RealignIm Do'));
        expect(tail, contains('/Prev'));
        expect(tail, contains('startxref'));
        final info = readPdfStampInfo(out);
        expect(info.pageObjects, [3]);
        expect(info.contentObjects[3]!.length, 1);
      });

      test('a second incremental replacement preserves the first update', () {
        final src = _scanPdf();
        final first = replacePdfPagesWithJpeg(src, [_replacement(src)]);
        final second = replacePdfPagesWithJpeg(
            first, [_replacement(first)]);
        expect(second.sublist(0, first.length), first);
        expect(second.length, greaterThan(first.length));
        expect(readPdfStampInfo(second).pageObjects, [3]);
      });

      test('the writer validates hash and dimensions and its task sends simple values',
          () {
        final src = _scanPdf();
        final replacement = _replacement(src);
        final badHash = PdfPageJpegReplacement(
          page: replacement.page,
          jpeg: replacement.jpeg,
          width: replacement.width,
          height: replacement.height,
          pageWidthPt: replacement.pageWidthPt,
          pageHeightPt: replacement.pageHeightPt,
          sha256: '0' * 64,
        );
        expect(() => replacePdfPagesWithJpeg(src, [badHash]), throwsArgumentError);
        final wrongSize = PdfPageJpegReplacement(
          page: replacement.page,
          jpeg: replacement.jpeg,
          width: 3,
          height: 2,
          pageWidthPt: replacement.pageWidthPt,
          pageHeightPt: replacement.pageHeightPt,
          sha256: replacement.sha256,
        );
        expect(() => replacePdfPagesWithJpeg(src, [wrongSize]), throwsArgumentError);
        final raw = <dynamic>[
          1,
          replacement.jpeg,
          replacement.width,
          replacement.height,
          replacement.pageWidthPt,
          replacement.pageHeightPt,
          replacement.sha256,
          false,
        ];
        final out = replacePdfPagesWithJpegTask((src, [raw]));
        expect(out.sublist(0, src.length), src);
      });
  });

  group('Lot 522', () {
    // original file: pdf_ocr_lot522_test.dart
    /* Lot 522: the inert transparency group of the NAPS2 scans. The
     * inspection of the realignment refused every page NAPS2 writes:
     * PDFsharp marks each page with a plain /Group over DeviceRGB and
     * the guard of the lot 510 read it as live transparency, so no
     * NAPS2 scan ever answered. An opaque full-page JPEG cannot
     * interact with that group: the inspection answers inert now and
     * keeps the refusal for the groups that carry a real blend space.
     * The screen logs the reason of every refused page.
     *
     * SPDX-License-Identifier: MIT. */

    Uint8List _jpeg(int width, int height) => Uint8List.fromList([
          0xff, 0xd8,
          0xff, 0xc0, 0x00, 0x11, 0x08,
          (height >> 8) & 0xff, height & 0xff,
          (width >> 8) & 0xff, width & 0xff,
          0x03,
          0x01, 0x11, 0x00,
          0x02, 0x11, 0x00,
          0x03, 0x11, 0x00,
          0xff, 0xd9,
        ]);
    /// One NAPS2 scan: an invisible text layer under one full-page
    /// JPEG, an inert ExtGState and the plain /Group PDFsharp writes
    /// on every page. The group parameter answers the guards below.
    Uint8List _naps2Pdf(
        {String group = '/Group << /CS /DeviceRGB /S /Transparency >>'}) {
      final jpeg = _jpeg(4, 2);
      final out = BytesBuilder();
      void ascii(String value) => out.add(latin1.encode(value));
      final offsets = <int, int>{};
      void object(int number, String dictionary, [Uint8List? data]) {
        offsets[number] = out.length;
        ascii('$number 0 obj\n');
        if (data == null) {
          ascii('$dictionary\nendobj\n');
        } else {
          ascii('$dictionary\nstream\n');
          out.add(data);
          ascii('\nendstream\nendobj\n');
        }
      }
      ascii('%PDF-1.4\n');
      object(1, '<< /Type /Catalog /Pages 2 0 R >>');
      object(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 >>');
      object(3, '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] '
          '/Contents [6 0 R 4 0 R] /Resources << /ProcSet [/PDF /Text] '
          '/ExtGState << /GS0 7 0 R >> /XObject << /I0 5 0 R >> '
          '/Font << /F0 8 0 R >> >> $group >>');
      final draw = Uint8List.fromList(
          latin1.encode('q\n200 0 0 100 0 0 cm\n/I0 Do\nQ\n'));
      object(4, '<< /Length ${draw.length} >>', draw);
      object(5, '<< /Type /XObject /Subtype /Image /Width 4 /Height 2 '
          '/ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode '
          '/Length ${jpeg.length} >>', jpeg);
      final text = Uint8List.fromList(
          latin1.encode('BT\n/F0 12 Tf\n3 Ts\n(facture) Tj\nET\n'));
      object(6, '<< /Length ${text.length} >>', text);
      object(7, '<< /Type /ExtGState /ca 1 >>');
      object(8, '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>');
      final xrefAt = out.length;
      ascii('xref\n0 9\n0000000000 65535 f \n');
      for (var number = 1; number <= 8; number++) {
        ascii('${offsets[number]!.toString().padLeft(10, '0')} 00000 n \n');
      }
      ascii('trailer\n<< /Size 9 /Root 1 0 R >>\n');
      ascii('startxref\n$xrefAt\n%%EOF\n');
      return out.toBytes();
    }
    PdfPageJpegReplacement _replacement(Uint8List src,
        {bool allowCoveredText = false}) {
      final jpeg = _jpeg(4, 2);
      return PdfPageJpegReplacement(
        page: 1,
        jpeg: jpeg,
        width: 4,
        height: 2,
        pageWidthPt: 200,
        pageHeightPt: 100,
        sha256: sha256.convert(jpeg).toString(),
        allowCoveredText: allowCoveredText,
      );
    }

      test('the inert group of NAPS2 passes the inspection', () {
        final naps2 = inspectPdfRealignPages(_naps2Pdf(), [1]).single;
        expect(naps2.ok, isTrue);
        expect(naps2.reason, '');
        expect(naps2.coveredText, isTrue);
        expect(naps2.widthPt, 200);
        expect(naps2.heightPt, 100);
      });

      test('the guards keep their refusal', () {
        final bare = inspectPdfRealignPages(
            _naps2Pdf(group: '/Group << /S /Transparency >>'), [1]).single;
        expect(bare.ok, isFalse);
        expect(bare.reason, contains('transparency group'));
        final isolated = inspectPdfRealignPages(
            _naps2Pdf(
                group: '/Group << /CS /DeviceRGB /S /Transparency /I true >>'),
            [1]).single;
        expect(isolated.ok, isFalse);
        expect(isolated.reason, contains('transparency group'));
        final cmyk = inspectPdfRealignPages(
            _naps2Pdf(group: '/Group << /CS /DeviceCMYK /S /Transparency >>'),
            [1]).single;
        expect(cmyk.ok, isFalse);
        expect(cmyk.reason, contains('transparency group'));
      });

      test('the NAPS2 page answers the JPEG replacement', () {
        final src = _naps2Pdf();
        expect(() => replacePdfPagesWithJpeg(src, [_replacement(src)]),
            throwsA(isA<PdfStampException>()));
        final out = replacePdfPagesWithJpeg(
            src, [_replacement(src, allowCoveredText: true)]);
        expect(out.length, greaterThan(src.length));
        expect(out.sublist(0, src.length), src);
        final tail = latin1.decode(out.sublist(src.length));
        expect(tail, contains('/DCTDecode'));
        expect(tail, isNot(contains('/Group')));
      });

      test('the screen logs the reason of every refused page', () {
        final screen =
            File('lib/pdf_editor/screen_ocr.dart').readAsStringSync();
        expect(screen,
            contains('final unsupportedReasons = <int, String>{};'));
        expect(screen,
            contains(r"unsupportedReasons[page] = '${raw['reason']}'.trim();"));
        expect(screen, contains(r"'reasons: $unsupportedReasons');"));
      });
  });

  group('Lot 523', () {
    // original file: pdf_ocr_lot523_test.dart
    /* Lot 523: the sharp, lean realign. The inspection answers the raw
       DCT span of a page it proved to be one bare /DCTDecode image, the
       slice task validates the announced JPEG before the walk feeds the
       deskew worker with the ORIGINAL bytes ( no render, no q80 tile
       between the scan and the redressement ), the eligibility gate
       mirrors the worker budgets, the deskew cache resamples through the
       lanczos3 window of the shared kernel, the rewrite drops the objects
       its reachability walk never meets and the final JPEG answers the
       quality of the fold-out menu of the screen.
       SPDX-License-Identifier: MIT. */

      test('the inspection answers the raw DCT span of a bare full-page image',
          () {
        final src = _scanPdf();
        final inspection = inspectPdfRealignPages(src, const <int>[1]).single;
        expect(inspection.ok, isTrue);
        expect(inspection.imageWidth, 4);
        expect(inspection.imageHeight, 2);
        expect(inspection.jpegLength, _jpeg(4, 2).length);
        expect(inspection.jpegOffset, greaterThan(0));
        final slice = Uint8List.sublistView(src, inspection.jpegOffset,
            inspection.jpegOffset + inspection.jpegLength);
        expect(realignDirectJpegValid(slice, 4, 2), isTrue);
      });

      test('an array filter keeps the ordinary render', () {
        final inspection =
            inspectPdfRealignPages(_scanPdf(arrayFilter: true), const <int>[1])
                .single;
        expect(inspection.ok, isTrue);
        expect(inspection.jpegOffset, 0);
        expect(inspection.jpegLength, 0);
      });

      test('the probe refuses a slice that does not open like the announced jpeg',
          () {
        expect(realignDirectJpegValid(_jpeg(4, 2), 4, 2), isTrue);
        expect(realignDirectJpegValid(_jpeg(4, 2), 4, 3), isFalse);
        expect(
            realignDirectJpegValid(_jpeg(4, 2, components: 4), 4, 2), isFalse);
        expect(
            realignDirectJpegValid(
                Uint8List.fromList(<int>[1, 2, 3, 4]), 4, 2),
            isFalse);
      });

      test('the eligibility gate mirrors the worker budgets', () {
        expect(ocrRealignDirectEligible(1240, 1753, 595.28, 841.89), isTrue);
        /* At the 15 degree fallback, this A4 scan exceeds the expanded
           cache budget and must use the ordinary render road. */
        expect(ocrRealignDirectEligible(2480, 3507, 595.28, 841.89), isFalse);
        /* the aspect of the image must read like the page */
        expect(ocrRealignDirectEligible(2480, 2000, 595.28, 841.89), isFalse);
        /* the worst-case expanded cache of a 3999 square leaves the
           4000 side budget: the ordinary render answers */
        expect(ocrRealignDirectEligible(3999, 3999, 2880, 2880), isFalse);
        expect(ocrRealignDirectEligible(0, 100, 200, 100), isFalse);
      });

      test('the rewrite drops the orphan objects and keeps the drawn pages', () {
        final src = _scanPdf(orphan: true, info: true);
        expect(latin1.decode(src).contains('ORPHANSCAN'), isTrue);
        final rewritten = compressPdfTask(src);
        final text = latin1.decode(rewritten);
        expect(text.contains('ORPHANSCAN'), isFalse);
        /* the drawn page and the info of the trailer keep their seats */
        expect(text.contains('/Im1 Do'), isTrue);
        expect(text.contains('KeepMeProducer'), isTrue);
        /* the rewritten file still parses: the inspection of the same
           page answers ok on the answer of the rewrite */
        expect(
            inspectPdfRealignPages(rewritten, const <int>[1]).single.ok, isTrue);
      });

      test('a file without a root keeps every object ( the walk never guesses )',
          () {
        final src = _scanPdf(orphan: true);
        /* a trailer without /Root: the sweep answers null and the copy
           of the lot 300 answers, orphan included */
        final broken = Uint8List.fromList(
            latin1.encode(latin1.decode(src).replaceFirst('/Root 1 0 R ', '')));
        final rewritten = compressPdfTask(broken);
        expect(latin1.decode(rewritten).contains('ORPHANSCAN'), isTrue);
      });

      test('the sources keep the contract of the lot', () {
        final stamperRealign = File(
            'lib/pdf_format/pdf_stamper_realign.dart').readAsStringSync();
        final stamperSave =
            File('lib/pdf_format/pdf_stamper_save.dart').readAsStringSync();
        expect(
            stamperRealign, contains('Uint8List? realignDirectJpegTask('));
        expect(stamperRealign, contains('bool realignDirectJpegValid('));
        expect(
            stamperSave, contains('Set<int>? _rewriteReachable(_Pdf pdf)'));
        expect(stamperRealign,
            contains(r"pdfNameOf(image.dict['Filter']) == 'DCTDecode'"));
        final screen = File('lib/pdf_editor/screen_ocr.dart').readAsStringSync();
        expect(screen, contains('realignDirectJpegTask'));
        expect(screen, contains('quality: _realignQuality,'));
        expect(screen, contains('RealignOptionsDialog'));
        final cache =
            File('native/pdf_ocr/pdf_ocr_deskew_cache.cpp').readAsStringSync();
        expect(cache, contains('double deskewLanczos3(double x)'));
        expect(cache, contains('const int kDeskewLanczosTaps = 6;'));
        expect(cache, contains('const double* deskewLanczosLut()'));
        final header = File('native/pdf_ocr/pdf_ocr_deskew.h').readAsStringSync();
        expect(header, contains('lanczos3 resampling into an expanded white'));
        final worker = _ocrWorkerMainSource();
        expect(worker, contains('ImageConvertRequest(quality: quality)'));
        final protocol =
            File('lib/pdf_editor/ocr/ocr_worker_protocol.dart').readAsStringSync();
        expect(protocol, contains("'quality': quality"));
        final dialog = File(
                'lib/pdf_editor/ui/dialogs/realign_options_dialog.dart')
            .readAsStringSync();
        expect(dialog, contains('const List<int> kRealignQualityChoices ='));
        final ci = File('.github/workflows/ci.yml').readAsStringSync();
        expect(ci, contains("'lot-*'"));
        /* the lot 526 moved the comment of the branch list to its own
           ceiling, the pin walks with the living comment, the lot 531
           moved it the same way, the lot 533 moved it once more, the
           lot 534 moves it again */
        expect(ci, contains('311-620'));
      });

      testWidgets('the options dialog answers the chosen quality',
          (tester) async {
        int? answered;
        await tester.pumpWidget(MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                answered = await showDialog<int>(
                  context: context,
                  builder: (dialog) => const RealignOptionsDialog(
                      t: _Echo.t, initialQuality: 90),
                );
              },
              child: const Text('open'),
            ),
          ),
        ));
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(find.text('pdf-quality'), findsOneWidget);
        await tester.tap(find.byType(DropdownButton<int>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('60').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        expect(answered, 60);
      });
  });

  group('Lot 625', () {
    DeskewEstimate estimateWithCorrection(double correction) {
      return DeskewEstimate(
        status: deskewStatusOk,
        validZones: 6,
        inlierZones: 6,
        analysisWidth: 100,
        analysisHeight: 100,
        angleEvaluations: 0,
        angleDeg: -correction,
        correctionDeg: correction,
        varianceDeg2: 0.001,
        dispersionDeg: 0.0,
        inlierWeightRatio: 1.0,
        zones: const <DeskewZone>[],
      );
    }

    test('the inclusive deadband is shared by native and Dart', () {
      expect(estimateWithCorrection(0.20).canApply, isFalse);
      expect(estimateWithCorrection(0.30).canApply, isFalse);
      expect(estimateWithCorrection(-0.30).canApply, isFalse);
      expect(estimateWithCorrection(0.31).canApply, isTrue);
      expect(estimateWithCorrection(-0.31).canApply, isTrue);
    });

    test('a refused native estimate is never applied by the worker', () {
      final estimate = DeskewEstimate(
        status: 4,
        validZones: 2,
        inlierZones: 0,
        analysisWidth: 100,
        analysisHeight: 100,
        angleEvaluations: 10,
        angleDeg: 10.0,
        correctionDeg: -10.0,
        varianceDeg2: 0.0,
        dispersionDeg: 0.0,
        inlierWeightRatio: 0.0,
        zones: const <DeskewZone>[],
      );
      expect(estimate.canApply, isFalse);
      final worker = File('lib/pdf_editor/ocr/ocr_worker_operations.dart')
          .readAsStringSync();
      expect(worker, contains('final apply = estimate.canApply;'));
    });
  });
}


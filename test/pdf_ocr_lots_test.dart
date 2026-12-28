/* Lot 580: the OCR lot suites of the lots walk one file. Every
   original suite keeps its header, its lot group and its pins
   verbatim below; the consolidation never rewrites an
   assertion, it only packs the suites ( a colliding private
   class walks the prefix of its lot ). The ceiling pin of
   the living comment walks here too (1 pins of 311-614).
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

      test('the C API keeps its twenty-five names ( lots 421 to 497 )', () {
        /* every name is a contract: the Dart binding looks up
           pdfo_recognize_rgb, the smoke calls the other thirteen. A rename
           without its callers is a dead lot, the count is the alarm. */
        expect(_exports.length, 25); // lot 497: ten capacity-checked _ex variants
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

        test('a newline at the end of each line, never a glue', () {
          final texts = ocrLayerStrings([
            word('premiere', 0, 0),
            word('ligne', 80, 0),
            word('seconde', 0, 20),
            word('ligne', 80, 20),
          ]);
          expect(texts, ['premiere ', 'ligne\n', 'seconde ', 'ligne\n']);
          expect(texts.join(), 'premiere ligne\nseconde ligne\n');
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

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
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_reading/domain/page_text.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_diag.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_probe.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_worker_protocol.dart';

/// One word of the answer of the models, in the pixels of the render.
OcrWorkerWord word(String text, double score, int x, int y, int w, int h) =>
    OcrWorkerWord(text, score, x, y, w, h);

/// One word of the text layer, in the pixels of the render.
OcrDiagLayerWord layerWord(String text, double x, double y, double w,
        double h, [int line = 0]) =>
    OcrDiagLayerWord(text, x, y, w, h, line);

void main() {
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
        File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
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
        File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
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
}

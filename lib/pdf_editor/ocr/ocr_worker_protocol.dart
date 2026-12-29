/* The protocol of the confined OCR worker ( lot 338b ): the same
   file channel as the render worker of the PDF ( one JSON request
   per file in in/, one JSON response in out/, the session token
   in every file name and every response ), plus one binary
   sidecar for the page image. The parent writes the JPEG bytes
   of the page into req-<token>-<id>.bin BEFORE the JSON request
   that names them, the worker reads both and never sees a half
   written image. The words of the answer ride the JSON alone, a
   page answers a few kilobytes. Pure code, the test suite walks
   it.  */

import 'dart:typed_data' show Uint8List;

import 'ocr_realign_plan.dart' show kRealignJpegQuality;

export 'package:lestang_outils/core/file_channel/file_channel.dart';

/// The argument that runs the confined OCR worker, the main of
/// the app dispatches it before its window opens. The client
/// walks the argv [kOcrWorkerArg, workDir, token] then appends
/// the id of a pinned pack when the user picked one ( the lot
/// 350 ), an empty tail answers the socle of the fifty languages.
const String kOcrWorkerArg = '--ocr-worker';

/// Lot 476: the flag that pins the cap of the detector of a worker,
/// appended by the client AFTER the pack ( the argv of the lots 338b
/// and 350 keeps its positions, the worker strips the flag before it
/// reads them ). Only the probe of ocr_probe.dart passes it: the app
/// never pins a cap, the 1568 of the tiles answers every click.
const String kOcrDetCapFlag = '--det-cap=';

/// The cap a worker was spawned with, 0 when the argv carries no flag
/// ( the default of the core, the 1568 of the tiles ).
int ocrDetCapArg(List<String> args) {
  for (final a in args) {
    if (a.startsWith(kOcrDetCapFlag)) {
      final v = int.tryParse(a.substring(kOcrDetCapFlag.length));
      if (v != null && v > 0) return v;
    }
  }
  return 0;
}

/// The argv of a worker without the flags this lot appends, so the
/// positions of the lots 338b and 350 read as they always did.
List<String> ocrArgsSansDetCap(List<String> args) =>
    [for (final a in args) if (!a.startsWith(kOcrDetCapFlag)) a];

/// The name of the binary sidecar of one request: the JPEG bytes
/// of the page land here before the JSON request that names them,
/// the worker reads them and deletes both with the answer.
String ocrRequestPayloadName(String token, int id) =>
    'req-$token-$id.bin';

/// The start request ( lot 338b ): the worker builds its engine (
/// the pinned models, the dictionary, the onnxruntime sessions )
/// and answers the classes of its recognition head, a missing
/// library or a broken asset answers its error instead.
Map<String, dynamic> ocrStartCmd() => {'cmd': 'start'};

/// The recognize request: the image rides the sidecar of the id
/// of the request, the answer carries the words of the page. The optional
/// page identity and metrics flag are diagnostic only. Optional page geometry
/// describes the raster the worker will decode, not the original PDF page;
/// the old no-argument form remains valid for every existing caller.
Map<String, dynamic> ocrRecognizeCmd(
    {String? document,
    int? page,
    bool metrics = false,
    double? pageWidthPt,
    double? pageHeightPt}) {
  final command = <String, dynamic>{'cmd': 'recognize'};
  if (document != null) command['document'] = document;
  if (page != null) command['page'] = page;
  if (metrics) command['metrics'] = true;
  /* The geometry describes the raster the worker will decode, never the
     original PDF page. Older callers omit both values and keep the legacy
     request shape. */
  if (pageWidthPt != null && pageHeightPt != null) {
    command['pageWidthPt'] = pageWidthPt;
    command['pageHeightPt'] = pageHeightPt;
  }
  return command;
}

/// The diagnostic comparison request: one JPEG sidecar is decoded once,
/// then the RGB, 140-level gray and threshold-140 roads run in the same
/// confined worker. The version lets an older parent refuse a newer pair.
const int ocrCompareProtocolVersion = 1;
Map<String, dynamic> ocrCompareCmd(
  double pageWidthPt,
  double pageHeightPt, {
  int grayLevels = 140,
  int threshold = 140,
}) =>
    {'cmd': 'compare', 'compareV': ocrCompareProtocolVersion,
     'pageWidthPt': pageWidthPt, 'pageHeightPt': pageHeightPt,
     'grayLevels': grayLevels, 'threshold': threshold};

/// Lot 613 real-page benchmark request. The worker decodes the JPEG once,
/// then runs the same RGB buffer through CPU FP32 and GPU FP16. The
/// request never carries document text and the response keeps recognized
/// words only for the dedicated comparison report.
const int ocrBenchmarkProtocolVersion = 1;
Map<String, dynamic> ocrBenchmarkCmd({
  required int cpuDevice,
  required int gpuDevice,
  int warmup = 3,
  int iterations = 10,
}) =>
    {'cmd': 'benchmark', 'benchmarkV': ocrBenchmarkProtocolVersion,
     'cpuDevice': cpuDevice, 'gpuDevice': gpuDevice,
     'warmup': warmup, 'iterations': iterations};

/// Lot 613 production A/B request. Unlike the benchmark command, this
/// command builds the two production WinML engines explicitly: a CPU FP32
/// reference and the opt-in GPU FP16 io32 graphs. The GPU target comes only
/// from the five OCR_WINML_* values; no OCR_BENCH_* setting is consulted.
const int ocrProductionAbProtocolVersion = 1;
Map<String, dynamic> ocrProductionAbCmd(
    {int warmup = 3, int iterations = 10}) =>
    {'cmd': 'productionAb', 'productionAbV': ocrProductionAbProtocolVersion,
     'warmup': warmup, 'iterations': iterations};

/// A separate local diagnostic request for word differences. It has its own
/// version and is refused unless OCR_WINML_DIAGNOSTIC_WORDS=1 is explicit.
/// The ordinary productionAb response never carries recognized words.
const int ocrProductionAbWordsProtocolVersion = 1;
Map<String, dynamic> ocrProductionAbWordsCmd() =>
    {'cmd': 'productionAbWords',
     'productionAbWordsV': ocrProductionAbWordsProtocolVersion};

bool isOcrProductionAbCommand(Map<String, dynamic> request) =>
    request['cmd'] == 'productionAb';

bool isOcrProductionAbWordsCommand(Map<String, dynamic> request) =>
    request['cmd'] == 'productionAbWords';

/// Validates the versioned production A/B request without touching the
/// worker. Null means valid; the returned string is a stable refusal reason.
String? ocrProductionAbRequestError(Map<String, dynamic> request,
    {required bool wordsDiagnostic}) {
  final versionField = wordsDiagnostic
      ? 'productionAbWordsV'
      : 'productionAbV';
  final expectedCommand = wordsDiagnostic ? 'productionAbWords' : 'productionAb';
  if (request['cmd'] != expectedCommand) {
    return 'productionAb command';
  }
  final expectedVersion = wordsDiagnostic
      ? ocrProductionAbWordsProtocolVersion
      : ocrProductionAbProtocolVersion;
  final version = request[versionField];
  if (version is! int || version != expectedVersion) {
    return 'productionAb protocol version';
  }
  if (wordsDiagnostic) {
    return request.containsKey('warmup') ||
            request.containsKey('iterations')
        ? 'invalid productionAb words parameters'
        : null;
  }
  final warmup = request['warmup'];
  final iterations = request['iterations'];
  if (warmup is! int || iterations is! int || warmup < 0 || warmup > 20 ||
      iterations < 1 || iterations > 100) {
    return 'invalid productionAb parameters';
  }
  return null;
}

/// Lot 503: the deskew request and its own protocol version. The image uses
/// the same sidecar as recognize; intermediate progress uses separate files.
const int deskewProtocolVersion = 2;
Map<String, dynamic> ocrRealignCmd(double pageWidthPt,
        double pageHeightPt, int quality) =>
    {'cmd': 'realign', 'deskewV': deskewProtocolVersion,
     'pageWidthPt': pageWidthPt, 'pageHeightPt': pageHeightPt,
     'quality': quality};

/// The JPEG quality 90 answered by the confined worker for one applied page.
String ocrRealignOutputName(String token, int id) =>
    'realign-$token-$id.jpg';

/// Intermediate progress never completes a request. The client removes these
/// files as it reads them; the final res- response remains the only completion.
String ocrProgressFileName(String token, int id) => 'prg-$token-$id.json';

/// One recognized word of the worker, its box in the pixels of
/// the image the parent sent ( the JPEG of the page at its render
/// scale, the caller maps them into its own frame ).
class OcrWorkerWord {
  const OcrWorkerWord(this.text, this.score, this.x, this.y, this.w, this.h,
      {this.quad,
      this.lineId = -1,
      this.lineIndex = -1,
      this.paragraphBreakBefore});

  /// The decoded text of the word.
  final String text;

  /// The mean confidence of the recognition steps.
  final double score;

  /// The left edge of the box, in pixels of the input image.
  final int x;

  /// The top edge of the box, in pixels of the input image.
  final int y;

  /// The width of the box, in pixels of the input image.
  final int w;

  /// The height of the box, in pixels of the input image.
  final int h;

  /// Eight coordinates in top-left, top-right, bottom-right, bottom-left
  /// order when a deskewed box was reprojected. Null for an ordinary rectangle.
  final List<double>? quad;

  /// OCR-space line identity and reading index. They are computed BEFORE the
  /// inverse geometric transform and must never be recomputed on original-page
  /// rectangles, which would merge inclined lines again.
  final int lineId;
  final int lineIndex;

  /// Whether a real paragraph starts before this word. Null means that the
  /// separator must be inferred from the current geometry. The value is
  /// computed before an inverse deskew and survives its coordinate change.
  final bool? paragraphBreakBefore;

  Map<String, dynamic> toMap() {
    final out = <String, dynamic>{
      'text': text,
      'score': score,
      'x': x,
      'y': y,
      'w': w,
      'h': h,
    };
    if (quad != null) out['quad'] = quad;
    if (lineId >= 0) out['lineId'] = lineId;
    if (lineIndex >= 0) out['lineIndex'] = lineIndex;
    if (paragraphBreakBefore != null) {
      out['paragraphBreakBefore'] = paragraphBreakBefore;
    }
    return out;
  }

  /// Parses one word of the answer, null when the map misses a
  /// field or wears a wrong type, the walk never throws.
  static OcrWorkerWord? fromMap(Map<String, dynamic> m) {
    final text = m['text'];
    final score = m['score'];
    final x = m['x'];
    final y = m['y'];
    final w = m['w'];
    final h = m['h'];
    if (text is! String ||
        score is! num ||
        x is! int ||
        y is! int ||
        w is! int ||
        h is! int) {
      return null;
    }
    List<double>? quad;
    final rawQuad = m['quad'];
    if (rawQuad != null) {
      if (rawQuad is! List || rawQuad.length != 8) return null;
      quad = <double>[];
      for (final v in rawQuad) {
        if (v is! num || !v.toDouble().isFinite) return null;
        quad.add(v.toDouble());
      }
    }
    final lineId = m['lineId'];
    final lineIndex = m['lineIndex'];
    final paragraphBreakBefore = m['paragraphBreakBefore'];
    if ((lineId != null && lineId is! int) ||
        (lineIndex != null && lineIndex is! int) ||
        (paragraphBreakBefore != null && paragraphBreakBefore is! bool)) {
      return null;
    }
    return OcrWorkerWord(
      text,
      score.toDouble(),
      x,
      y,
      w,
      h,
      quad: quad,
      lineId: lineId is int ? lineId : -1,
      lineIndex: lineIndex is int ? lineIndex : -1,
      paragraphBreakBefore: paragraphBreakBefore as bool?,
    );
  }
}

/// One zone diagnostic of the robust six-zone consensus.
class OcrDeskewZone {
  const OcrDeskewZone({
    required this.angleDeg,
    required this.varianceDeg2,
    required this.weight,
    required this.score,
    required this.lineCount,
    required this.valid,
    required this.inlier,
  });

  final double angleDeg;
  final double varianceDeg2;
  final double weight;
  final double score;
  final int lineCount;
  final bool valid;
  final bool inlier;

  Map<String, dynamic> toMap() => {
        'angleDeg': angleDeg,
        'varianceDeg2': varianceDeg2,
        'weight': weight,
        'score': score,
        'lineCount': lineCount,
        'valid': valid,
        'inlier': inlier,
      };

  static OcrDeskewZone? fromMap(Map<String, dynamic> m) {
    final angle = m['angleDeg'];
    final variance = m['varianceDeg2'];
    final weight = m['weight'];
    final score = m['score'];
    final lines = m['lineCount'];
    final valid = m['valid'];
    final inlier = m['inlier'];
    if (angle is! num ||
        variance is! num ||
        weight is! num ||
        score is! num ||
        lines is! int ||
        valid is! bool ||
        inlier is! bool) {
      return null;
    }
    return OcrDeskewZone(
      angleDeg: angle.toDouble(),
      varianceDeg2: variance.toDouble(),
      weight: weight.toDouble(),
      score: score.toDouble(),
      lineCount: lines,
      valid: valid,
      inlier: inlier,
    );
  }
}

/// The completed v2 realign answer. No recognition engine runs on this road:
/// words and text are never part of the protocol. An applied answer carries
/// the JPEG quality 90 bytes read from the worker sidecar by the client.
class OcrRealignResult {
  const OcrRealignResult({
    required this.applied,
    required this.status,
    required this.angleDeg,
    required this.correctionDeg,
    required this.validZones,
    required this.inlierZones,
    required this.dispersionDeg,
    required this.inlierWeightRatio,
    required this.sourceWidth,
    required this.sourceHeight,
    required this.outputWidth,
    required this.outputHeight,
    required this.sourcePageWidthPt,
    required this.sourcePageHeightPt,
    required this.outputPageWidthPt,
    required this.outputPageHeightPt,
    required this.dpi,
    this.zones = const [],
    this.jpegBytes,
    this.toDeskewed,
    this.toOriginal,
  });

  final bool applied;
  final int status;
  final double angleDeg;
  final double correctionDeg;
  final int validZones;
  final int inlierZones;
  final double dispersionDeg;
  final double inlierWeightRatio;
  final int sourceWidth;
  final int sourceHeight;
  final int outputWidth;
  final int outputHeight;
  final double sourcePageWidthPt;
  final double sourcePageHeightPt;
  final double outputPageWidthPt;
  final double outputPageHeightPt;
  final double dpi;
  final List<OcrDeskewZone> zones;
  final Uint8List? jpegBytes;

  /// Native affine matrices of an applied deskew, in source/output pixel
  /// coordinates. They carry geometry only, never recognized text. Null for
  /// an unapplied page or for older producers.
  final List<double>? toDeskewed;
  final List<double>? toOriginal;

  Map<String, dynamic> toMap() => {
        'applied': applied,
        'status': status,
        'angleDeg': angleDeg,
        'correctionDeg': correctionDeg,
        'validZones': validZones,
        'inlierZones': inlierZones,
        'dispersionDeg': dispersionDeg,
        'inlierWeightRatio': inlierWeightRatio,
        'sourceWidth': sourceWidth,
        'sourceHeight': sourceHeight,
        'outputWidth': outputWidth,
        'outputHeight': outputHeight,
        'sourcePageWidthPt': sourcePageWidthPt,
        'sourcePageHeightPt': sourcePageHeightPt,
        'outputPageWidthPt': outputPageWidthPt,
        'outputPageHeightPt': outputPageHeightPt,
        'dpi': dpi,
        'hasJpeg': applied,
        'zones': [for (final z in zones) z.toMap()],
        if (toDeskewed != null) 'toDeskewed': toDeskewed,
        if (toOriginal != null) 'toOriginal': toOriginal,
      };

  static OcrRealignResult? fromMap(Map<String, dynamic> m) {
    bool finite(dynamic value) =>
        value is num && value.toDouble().isFinite;
    final applied = m['applied'];
    final status = m['status'];
    final angle = m['angleDeg'];
    final correction = m['correctionDeg'];
    final validZones = m['validZones'];
    final inlierZones = m['inlierZones'];
    final dispersion = m['dispersionDeg'];
    final weightRatio = m['inlierWeightRatio'];
    final sourceWidth = m['sourceWidth'];
    final sourceHeight = m['sourceHeight'];
    final outputWidth = m['outputWidth'];
    final outputHeight = m['outputHeight'];
    final sourcePageW = m['sourcePageWidthPt'];
    final sourcePageH = m['sourcePageHeightPt'];
    final outputPageW = m['outputPageWidthPt'];
    final outputPageH = m['outputPageHeightPt'];
    final dpi = m['dpi'];
    final rawBytes = m['jpegBytes'];
    List<double>? matrix(String field) {
      final raw = m[field];
      if (raw == null) return null;
      if (raw is! List || raw.length != 6) return null;
      final out = <double>[];
      for (final v in raw) {
        if (v is! num || !v.toDouble().isFinite) return null;
        out.add(v.toDouble());
      }
      return out;
    }
    final toDeskewed = matrix('toDeskewed');
    final toOriginal = matrix('toOriginal');
    if ((m.containsKey('toDeskewed') && toDeskewed == null) ||
        (m.containsKey('toOriginal') && toOriginal == null)) {
      return null;
    }
    if (applied is! bool ||
        status is! int ||
        !finite(angle) ||
        !finite(correction) ||
        validZones is! int ||
        inlierZones is! int ||
        !finite(dispersion) ||
        !finite(weightRatio) ||
        sourceWidth is! int ||
        sourceHeight is! int ||
        outputWidth is! int ||
        outputHeight is! int ||
        !finite(sourcePageW) ||
        !finite(sourcePageH) ||
        !finite(outputPageW) ||
        !finite(outputPageH) ||
        !finite(dpi) ||
        (rawBytes != null && rawBytes is! Uint8List)) {
      return null;
    }
    if (sourceWidth <= 0 || sourceHeight <= 0 ||
        outputWidth <= 0 || outputHeight <= 0 ||
        sourcePageW <= 0 || sourcePageH <= 0 ||
        outputPageW <= 0 || outputPageH <= 0 || dpi <= 0) {
      return null;
    }
    final zones = <OcrDeskewZone>[];
    final rawZones = m['zones'];
    if (rawZones != null) {
      if (rawZones is! List) return null;
      for (final raw in rawZones) {
        if (raw is! Map<String, dynamic>) return null;
        final zone = OcrDeskewZone.fromMap(raw);
        if (zone == null) return null;
        zones.add(zone);
      }
    }
    final jpegBytes = rawBytes as Uint8List?;
    if (applied) {
      if (jpegBytes == null || jpegBytes.length < 4 ||
          jpegBytes[0] != 0xff || jpegBytes[1] != 0xd8) {
        return null;
      }
    } else if (jpegBytes != null) {
      return null;
    }
    return OcrRealignResult(
      applied: applied,
      status: status,
      angleDeg: angle.toDouble(),
      correctionDeg: correction.toDouble(),
      validZones: validZones,
      inlierZones: inlierZones,
      dispersionDeg: dispersion.toDouble(),
      inlierWeightRatio: weightRatio.toDouble(),
      sourceWidth: sourceWidth,
      sourceHeight: sourceHeight,
      outputWidth: outputWidth,
      outputHeight: outputHeight,
      sourcePageWidthPt: sourcePageW.toDouble(),
      sourcePageHeightPt: sourcePageH.toDouble(),
      outputPageWidthPt: outputPageW.toDouble(),
      outputPageHeightPt: outputPageH.toDouble(),
      dpi: dpi.toDouble(),
      zones: zones,
      jpegBytes: jpegBytes,
      toDeskewed: toDeskewed,
      toOriginal: toOriginal,
    );
  }
}

/// One intermediate worker stage, always inside the zero-to-one page fraction.
class OcrRealignProgress {
  const OcrRealignProgress(this.id, this.phase, this.fraction);

  final int id;
  final String phase;
  final double fraction;

  static OcrRealignProgress? fromMap(Map<String, dynamic> m) {
    final id = m['id'];
    final phase = m['phase'];
    final fraction = m['fraction'];
    if (id is! int ||
        phase is! String ||
        phase.isEmpty ||
        fraction is! num) {
      return null;
    }
    final value = fraction.toDouble();
    if (!value.isFinite || value < 0 || value > 1) return null;
    return OcrRealignProgress(id, phase, value);
  }
}

/// Separate from OcrPoolWorker so every existing fake and ordinary OCR worker
/// keeps its old interface. OcrWorkerClient implements both interfaces.
abstract class OcrDeskewWorker {
  Future<OcrRealignResult?> realign(Uint8List jpeg,
      {required double pageWidthPt,
      required double pageHeightPt,
      int quality = kRealignJpegQuality,
      void Function(OcrRealignProgress progress)? onProgress});

  /// Stops native work by killing the confined worker. Completed answers are
  /// not revoked; the pool prevents any retry of a cancelled generation.
  Future<void> cancelRealign();
}

/// Optional page-aware surface implemented by the real client. Keeping it
/// separate from [OcrPoolWorker] means existing scripted fakes keep their old
/// interface and the pool can fall back to [OcrPoolWorker.recognize].
abstract class OcrPageWorker {
  Future<List<OcrWorkerWord>?> recognizePage(Uint8List jpeg,
      {String? document,
      int? page,
      bool metrics = false,
      double? pageWidthPt,
      double? pageHeightPt});
}

/// The surface the pool of the lot 339 drives: the client of the
/// worker walks it, the tests of the pool script a fake. The pool
/// owns the policy ( the count of the workers, the respawn, the
/// calm that kills the extras ), the worker owns its channel.
abstract class OcrPoolWorker {
  /// True once the worker died, its pending calls answer null.
  bool get dead;

  /// The watchdog of the worker wakes it on a quiet death ( a
  /// crash, an exit ): the pool counts it against its budget.
  set onDied(void Function()? f);

  /// The watchdog wakes it when the child leaves its confinement:
  /// the pool fails closed for the whole session.
  set onViolation(void Function(String message)? f);

  /// Builds the engine of the worker ( the pinned models, the
  /// dictionary, the sessions ), false answers a refusal.
  Future<bool> startEngine();

  /// Recognizes the words of one page image ( the JPEG bytes the
  /// render worker answered ), null answers a refusal, a death or
  /// a mute worker.
  Future<List<OcrWorkerWord>?> recognize(Uint8List jpeg);

  /// Kills the worker and drops its working folder.
  Future<void> dispose();
}


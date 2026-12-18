/* The protocol of the confined OCR worker ( lot 338b ): the same
   file channel as the render worker of the PDF ( one JSON request
   per file in in/, one JSON response in out/, the session token
   in every file name and every response ), plus one binary
   sidecar for the page image. The parent writes the JPEG bytes
   of the page into req-<token>-<id>.bin BEFORE the JSON request
   that names them, the worker reads both and never sees a half
   written image. The words of the answer ride the JSON alone, a
   page answers a few kilobytes. Pure code, the test suite walks
   it. SPDX-License-Identifier: MIT. */

import 'dart:typed_data' show Uint8List;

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
/// of the request, the answer carries the words of the page.
Map<String, dynamic> ocrRecognizeCmd() => {'cmd': 'recognize'};

/// One recognized word of the worker, its box in the pixels of
/// the image the parent sent ( the JPEG of the page at its render
/// scale, the caller maps them into its own frame ).
class OcrWorkerWord {
  const OcrWorkerWord(this.text, this.score, this.x, this.y, this.w,
      this.h);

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

  Map<String, dynamic> toMap() =>
      {'text': text, 'score': score, 'x': x, 'y': y, 'w': w, 'h': h};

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
    return OcrWorkerWord(text, score.toDouble(), x, y, w, h);
  }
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

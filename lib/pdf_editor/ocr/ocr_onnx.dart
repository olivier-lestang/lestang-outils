/* Lot 338: the concrete model runner of the OCR: the pinned
   PP-OCRv6 small models run on the onnxruntime through the FFI table
   of ocr_ort.dart. The sessions build from the verified bytes of
   the assets, the names of the graph answer the runtime, the
   recognition head picks its ctc output by name and its classes
   must answer the dictionary: the blank + the characters + the
   space. The worker process of the next lots keeps this runner to
   itself, one thread and no network. SPDX-License-Identifier: MIT. */
import 'dart:typed_data' show Float32List, Uint8List;

import 'ocr_engine.dart';
import 'ocr_image_prep.dart';
import 'ocr_ort.dart';

/// The OcrModelRunner of a machine with the onnxruntime: the tests
/// of the lot 338 exercise it, the worker of the next lots owns it.
class OcrOnnxRunner implements OcrModelRunner {
  OcrOnnxRunner._(this._ort, this._det, this._rec, this._detHead,
      this._recHead, this._recClasses);

  final OcrOrt _ort;
  final OrtModelSession _det;
  final OrtModelSession _rec;

  /// The index of the sigmoid output of the detection graph,
  /// the first output answers when no name says sigmoid.
  final int _detHead;

  /// The index of the ctc output of the recognition graph, the
  /// first output answers when no name says ctc.
  final int _recHead;

  /// The output names of the detection graph, the diagnostics
  /// of the tests read them.
  List<String> get detOutputNames => _det.outputNames;

  /// The classes the recognition head must answer: the blank, the
  /// dictionary characters and the trailing space.
  final int _recClasses;

  /// Builds the two sessions from the model bytes, [recClasses]
  /// pins the classes of [recModel] ( the dictionary characters +
  /// 2, the blank and the space ): a wrong model throws before the
  /// first word.
  factory OcrOnnxRunner.open(
      {required Uint8List detModel,
      required Uint8List recModel,
      required int recClasses}) {
    final ort = OcrOrt.open();
    OrtModelSession? det;
    OrtModelSession? rec;
    try {
      det = ort.sessionFromBytes(detModel);
      rec = ort.sessionFromBytes(recModel);
      var detHead = det.outputNames.indexWhere(
          (n) => n.contains('sigmoid'));
      if (detHead < 0) detHead = 0;
      var head = rec.outputNames.indexWhere((n) => n.contains('ctc'));
      if (head < 0) head = 0;
      return OcrOnnxRunner._(
          ort, det, rec, detHead, head, recClasses);
    } catch (_) {
      rec?.close();
      det?.close();
      ort.close();
      rethrow;
    }
  }

  @override
  Future<Float32List> runDet(PrepInput input) async {
    final out = _det.run(
        input.data, [1, 3, input.height, input.width], [_detHead]);
    final dims = out[0].dims;
    if (dims.length != 4 ||
        dims[0] != 1 ||
        dims[1] != 1 ||
        dims[2] != input.height ||
        dims[3] != input.width) {
      throw StateError('the detection map answers ${dims.join(' x ')}, '
          'the input wanted 1 x 1 x ${input.height} x '
          '${input.width}');
    }
    return out[0].data;
  }

  @override
  Future<RecLogits> runRec(PrepInput input) async {
    final out = _rec.run(
        input.data, [1, 3, input.height, input.width], [_recHead]);
    final dims = out[0].dims;
    int steps, classes;
    if (dims.length == 3) {
      steps = dims[1];
      classes = dims[2];
    } else if (dims.length == 2) {
      steps = dims[0];
      classes = dims[1];
    } else {
      throw StateError('the recognition head answers '
          '${dims.join(' x ')}, the steps x classes were wanted');
    }
    if (classes != _recClasses) {
      throw StateError('the recognition head answers $classes '
          'classes, $_recClasses were wanted');
    }
    return (data: out[0].data, steps: steps, classes: classes);
  }

  /// Releases the sessions and the environment.
  void close() {
    _det.close();
    _rec.close();
    _ort.close();
  }
}

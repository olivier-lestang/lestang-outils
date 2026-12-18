/* Lot 338: the concrete model runner of the OCR: the pinned
   PP-OCRv6 small models run on the onnxruntime through the FFI table
   of ocr_ort.dart. The sessions build from the verified bytes of
   the assets, the names of the graph answer the runtime, the
   recognition head picks its ctc output by name and its classes
   must answer the dictionary: the blank + the characters + the
   space. The worker process of the next lots keeps this runner to
   itself, one thread and no network. Lot 403: the sessions answer
   the synchronous inference of the native core, the Dart pipeline
   is gone. SPDX-License-Identifier: MIT. */
import 'dart:ffi' as ffi;
import 'dart:typed_data' show Uint8List;

import 'package:lestang_outils/core/native_buffer.dart'
    show nativeProduct;

import 'ocr_native.dart';
import 'ocr_ort.dart';

/// The OcrNativeInference of a machine with the onnxruntime ( lot
/// 403 ): the native core calls the sessions through its two
/// callbacks, the worker owns the runner.
class OcrOnnxRunner implements OcrNativeInference {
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

  /// lot 495: a repeated close never releases a session twice.
  bool _closed = false;

  int _inputFloats(int w, int h) =>
      nativeProduct([3, w, h], kOrtMaxTensorBytes ~/ 4);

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
      try {
        rec?.close();
      } finally {
        try {
          det?.close();
        } finally {
          ort.close();
        }
      }
      rethrow;
    }
  }

  @override
  DetOut detSync(ffi.Pointer<ffi.Float> chw, int w, int h) {
    if (_closed) throw StateError('the OCR runner is closed');
    /* lot 481: both tensors point at native memory, the input of the
       core and the output of the runtime, and neither is copied */
    releaseOutputs();
    final inputLength = _inputFloats(w, h);
    final out = _det.runPointerBorrowed(
        chw, inputLength, [1, 3, h, w], _detHead);
    final dims = out.dims;
    if (dims.length != 4 ||
        dims[0] != 1 ||
        dims[1] != 1 ||
        dims[2] != h ||
        dims[3] != w) {
      throw StateError('the detection map answers ${dims.join(' x ')}, '
          'the input wanted 1 x 1 x $h x $w');
    }
    final expected = nativeProduct([w, h], kOrtMaxTensorBytes ~/ 4);
    if (out.length != expected) {
      throw StateError('the detection map answers ${out.length} floats, '
          '$expected were wanted');
    }
    return (data: out.data, length: out.length);
  }

  @override
  RecOut recSync(ffi.Pointer<ffi.Float> chw, int w, int h) {
    if (_closed) throw StateError('the OCR runner is closed');
    releaseOutputs();
    final inputLength = _inputFloats(w, h);
    final out = _rec.runPointerBorrowed(
        chw, inputLength, [1, 3, h, w], _recHead);
    final dims = out.dims;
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
    final expected = nativeProduct(
        [steps, classes], kOrtMaxTensorBytes ~/ 4);
    if (out.length != expected) {
      throw StateError('the recognition head answers ${out.length} '
          'floats for $steps x $classes');
    }
    return (
      data: out.data,
      length: out.length,
      steps: steps,
      classes: classes,
    );
  }

  /// Releases both borrowed outputs before their sessions are reused.
  @override
  void releaseOutputs() {
    _det.releaseBorrowed();
    _rec.releaseBorrowed();
  }

  /// Releases the outputs, the sessions and the environment. Every
  /// handle walks out even when an earlier release fails, and a second
  /// close answers without touching the native handles again.
  void close() {
    if (_closed) return;
    try {
      releaseOutputs();
    } finally {
      _closed = true;
      try {
        _det.close();
      } finally {
        try {
          _rec.close();
        } finally {
          _ort.close();
        }
      }
    }
  }
}

/* Lot 335: the CTC decoding of the recognition model, pure Dart:
   the argmax of every time step, its softmax confidence and the
   greedy collapse of the repeats and the blank.
   SPDX-License-Identifier: MIT. */
import 'dart:math' show exp;
import 'dart:typed_data';

/// The argmax class of every time step, [logits] is row major
/// [steps][classes].
List<int> argmaxPerStep(Float32List logits, int steps, int classes) {
  final out = List<int>.filled(steps, 0);
  for (var s = 0; s < steps; s++) {
    var best = 0;
    var bestV = logits[s * classes];
    for (var c = 1; c < classes; c++) {
      final v = logits[s * classes + c];
      if (v > bestV) {
        bestV = v;
        best = c;
      }
    }
    out[s] = best;
  }
  return out;
}

/// The probability the argmax class wins in one row, the
/// confidence of a step.
double maxSoftmax(Float32List row, int classes) {
  var maxV = row[0];
  for (var c = 1; c < classes; c++) {
    if (row[c] > maxV) maxV = row[c];
  }
  var sum = 0.0;
  for (var c = 0; c < classes; c++) {
    sum += exp(row[c] - maxV);
  }
  return 1.0 / sum;
}

/// The confidence of one step of the recognition head. The head
/// of the pinned models answers PROBABILITIES, the softmax rides
/// the graph of the export: a row that already sums to one reads
/// its max as the confidence. The softmax of the lot 335
/// normalized a row of probabilities AGAIN, every step answered
/// ~1/18000 and the confidence floor of the screen dropped every
/// word of every page ( the report of the lot 397: the best word
/// of a clean print scored 0.000128 ). A row of raw logits keeps
/// its softmax, a row of probabilities never sees it twice.
double stepConfidence(Float32List row, int classes) {
  var maxV = row[0];
  var sum = 0.0;
  for (var c = 0; c < classes; c++) {
    final v = row[c];
    sum += v;
    if (v > maxV) maxV = v;
  }
  if (sum > 0.5 && sum < 1.5) {
    if (maxV < 0.0) return 0.0;
    if (maxV > 1.0) return 1.0;
    return maxV;
  }
  return maxSoftmax(row, classes);
}

/// The greedy CTC decode: the consecutive repeats collapse, the
/// blank ( class 0 ) drops, class c reads dict[c - 1]. A class out
/// of the dictionary drops too, the walk never throws.
String ctcGreedyDecode(List<int> indices, List<String> dict) {
  final buf = StringBuffer();
  var prev = -1;
  for (final c in indices) {
    if (c == prev) continue;
    prev = c;
    if (c == 0) continue;
    if (c >= 1 && c <= dict.length) buf.write(dict[c - 1]);
  }
  return buf.toString();
}

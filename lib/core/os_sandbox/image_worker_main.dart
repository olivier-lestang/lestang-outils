/* Decoder entry point of the confined image worker.
   No image bytes are decoded by the UI process. SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:lestang_outils/core/image_edge.dart' show imageEdgeOf;

import 'image_worker_protocol.dart';

/// Runs one decode request described by [args].
Future<void> runImageWorker(List<String> args) async {
  if (args.length < 3 || args[0] != kImageWorkerArg) {
    stderr.writeln('invalid image worker arguments');
    return;
  }
  final workDir = args[1];
  final token = args[2];
  final maxInput = int.tryParse(args.length > 3 ? args[3] : '') ?? 104857600;
  final maxEdge = int.tryParse(args.length > 4 ? args[4] : '') ?? 8192;
  final maxPixels =
      int.tryParse(args.length > 5 ? args[5] : '') ?? 67108864;
  final quality = int.tryParse(args.length > 6 ? args[6] : '') ?? 85;
  final outDir = Directory('${workDir}/out')..createSync(recursive: true);
  final answer = File('${outDir.path}/res-$token.json');
  try {
    final input = File('${workDir}/in/source-$token.bin');
    if (await input.length() > maxInput) {
      throw StateError('image input exceeds maxInputBytes');
    }
    final bytes = await input.readAsBytes();
    final declaredEdge = imageEdgeOf(bytes);
    if (declaredEdge != null && declaredEdge > maxEdge) {
      throw StateError('image dimensions exceed maxEdge');
    }
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw StateError('unsupported or corrupt image');
    }
    final oriented = img.bakeOrientation(decoded);
    final width = oriented.width;
    final height = oriented.height;
    if (width <= 0 ||
        height <= 0 ||
        width > maxEdge ||
        height > maxEdge ||
        width * height > maxPixels) {
      throw StateError('decoded image exceeds the pixel budget');
    }
    final rgb = oriented.numChannels == 3
        ? oriented
        : oriented.convert(numChannels: 3);
    final jpeg = img.encodeJpg(rgb, quality: quality);
    final payload = File('${outDir.path}/img-$token.jpg');
    await payload.writeAsBytes(jpeg, flush: true);
    await answer.writeAsString(
        jsonEncode({
          'token': token,
          'ok': true,
          'width': width,
          'height': height,
          'file': 'img-$token.jpg',
        }),
        flush: true);
  } catch (e) {
    await answer.writeAsString(
        jsonEncode({'token': token, 'ok': false, 'error': e.toString()}),
        flush: true);
  }
}

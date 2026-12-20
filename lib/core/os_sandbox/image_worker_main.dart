/* Decoder entry point of the confined image worker.
   No image bytes are decoded by the UI process. Lot 514: the decode
   walks the native image conversion core through its Dart facade,
   the EXIF orientation bakes into the pixels, the re-encode drops
   everything the decoder ignored ( the bytes after the EOI, the
   EXIF, the GPS ) and the pure Dart decode of the worker is
   gone. The protocol and the answers never changed. Lot 515: the
   argv carries one more entry, the import ceiling of the pure
   plan, the core shrinks the image to it and never upscales.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';

import 'package:lestang_outils/image_convert/image_convert_client.dart'
    show ImageConvertClient, ImageConvertRequest, imgcFmtJpeg,
        imgcProbeFlagDimensionsPending, imgcProbeFlagOversize;

import 'image_worker_protocol.dart';

/// Runs one decode request described by [args].
Future<void> runImageWorker(List<String> args) async {
  if (args.length < 3 || args[0] != kImageWorkerArg) {
    stderr.writeln('invalid image worker arguments');
    return;
  }
  final workDir = args[1];
  final token = args[2];
  final outDir = Directory('$workDir/out')..createSync(recursive: true);
  final answer = File('${outDir.path}/res-$token.json');
  try {
    int option(int index, int fallback) {
      if (args.length <= index) return fallback;
      final value = int.tryParse(args[index]);
      if (value == null) {
        throw ArgumentError.value(args[index], 'image worker argument $index');
      }
      return value;
    }

    final maxInput = option(3, 104857600);
    final maxEdge = option(4, 8192);
    final maxPixels = option(5, 67108864);
    final quality = option(6, 85);
    final convertMaxSide = option(7, 0);
    if (maxInput <= 0) {
      throw ArgumentError.value(maxInput, 'maxInputBytes');
    }
    if (maxEdge <= 0) throw ArgumentError.value(maxEdge, 'maxEdge');
    if (maxPixels <= 0) throw ArgumentError.value(maxPixels, 'maxPixels');
    if (quality < 1 || quality > 100) {
      throw ArgumentError.value(quality, 'image worker JPEG quality');
    }
    if (convertMaxSide < 0) {
      throw ArgumentError.value(convertMaxSide, 'image worker convertMaxSide');
    }

    final input = File('$workDir/in/source-$token.bin');
    if (await input.length() > maxInput) {
      throw StateError('image input exceeds maxInputBytes');
    }
    final bytes = await input.readAsBytes();

    /* The native core answers the probe and the decode, the guards
       refuse a bomb BEFORE any allocation. */
    final client = ImageConvertClient.open();
    final info = client.probe(bytes);
    if ((info.flags & imgcProbeFlagDimensionsPending) != 0 ||
        info.width <= 0 ||
        info.height <= 0) {
      throw StateError('unsupported or corrupt image header');
    }
    if ((info.flags & imgcProbeFlagOversize) != 0 ||
        info.width > maxEdge ||
        info.height > maxEdge ||
        info.width * info.height > maxPixels) {
      throw StateError('image dimensions exceed the budget before decoding');
    }

    final jpeg = client.convert(bytes,
        ImageConvertRequest(
            targetFormat: imgcFmtJpeg,
            quality: quality,
            maxSide: convertMaxSide));
    final answerInfo = client.probe(jpeg);
    final width = answerInfo.width;
    final height = answerInfo.height;
    if (width <= 0 ||
        height <= 0 ||
        width > maxEdge ||
        height > maxEdge ||
        width * height > maxPixels) {
      throw StateError('decoded image exceeds the pixel budget');
    }
    if (jpeg.isEmpty || jpeg.length > maxInput) {
      throw StateError('encoded JPEG exceeds the output byte budget');
    }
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
/* Decoder entry point of the confined image worker.
   No image bytes are decoded by the UI process. Lot 514: the decode
   walks the native image conversion core through its Dart facade,
   the EXIF orientation bakes into the pixels, the re-encode
   sanitises by construction and the pure Dart decode of the worker
   is gone. The protocol and the answers never changed. Lot 515: the
   argv carries one more entry, the import ceiling of the pure
   plan, the core shrinks the image to it and never upscales.
   Lot 516: one more entry again, the target format of the
   conversion tool, and the answer reports the trailing weight
   of the input. Lot 520: the resize road rides the same worker:
   the argv carries the mode and its values, the worker decodes,
   resizes and encodes in process, the native core owns every
   pixel walk. Lot 609: the worker REDUCES an over-budget image
   instead of refusing it ( ADR 0017, the road of Chrome's
   ImageDecoder ): decode, fit into the budgets, encode, the
   answer reports the honest flag of the reduction; the bomb
   guard of the core keeps refusing the headers its decoder
   would refuse. Lot 531: the raw RGB roads reapply the native
   metadata policy after their encode, the normal convert road
   already doing it inside imgc_convert.
    */
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show Uint8List;

import 'package:lestang_outils/image_convert/image_convert_client.dart'
    show ImageConvertClient, ImageConvertRequest, ImageResizeRequest, imgcFmtJpeg,
        imgcFmtPng, imgcProbeFlagDimensionsPending, imgcProbeFlagOversize,
        imgcResizeColorLinear, imgcResizeColorSrgb, imgcResizeFilterAuto,
        imgcResizeFilterLanczos3, imgcResizeFitBox, imgcResizeNone,
        imgcResizePaper;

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
    final targetFormat = option(8, 1);
    final resizeMode = option(9, 0);
    final resizeValue = option(10, 0);
    final resizeValue2 = option(11, 0);
    final resizeValue3 = option(12, 0);
    final resizeFilter = option(13, 0);
    final resizeColorSpace = option(14, 0);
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
    if (!kImageWorkerTargets.contains(targetFormat)) {
      throw ArgumentError.value(targetFormat, 'image worker targetFormat');
    }
    if (resizeMode < imgcResizeNone || resizeMode > imgcResizePaper) {
      throw ArgumentError.value(resizeMode, 'image worker resizeMode');
    }
    if (resizeValue < 0) {
      throw ArgumentError.value(resizeValue, 'image worker resizeValue');
    }
    if (resizeValue2 < 0) {
      throw ArgumentError.value(resizeValue2, 'image worker resizeValue2');
    }
    if (resizeValue3 < 0) {
      throw ArgumentError.value(resizeValue3, 'image worker resizeValue3');
    }
    if (resizeFilter < imgcResizeFilterAuto ||
        resizeFilter > imgcResizeFilterLanczos3) {
      throw ArgumentError.value(resizeFilter, 'image worker resizeFilter');
    }
    if (resizeColorSpace < imgcResizeColorSrgb ||
        resizeColorSpace > imgcResizeColorLinear) {
      throw ArgumentError.value(
          resizeColorSpace, 'image worker resizeColorSpace');
    }

    final input = File('$workDir/in/source-$token.bin');
    if (await input.length() > maxInput) {
      throw StateError('image input exceeds maxInputBytes');
    }
    final bytes = await input.readAsBytes();

    /* The native core answers the probe and the decode, the bomb
       guard of the core refuses a bomb BEFORE any allocation.
       Lot 609: the budgets of the caller ( maxEdge, maxPixels )
       REDUCE instead of refusing ( ADR 0017, the road of
       Chrome's ImageDecoder ): an honest photo over the budget
       downsamples into it and the answer reports the reduction,
       the flag of the core keeps refusing the headers its own
       decoder would refuse. */
    final client = ImageConvertClient.open();
    final info = client.probe(bytes);
    if ((info.flags & imgcProbeFlagDimensionsPending) != 0 ||
        info.width <= 0 ||
        info.height <= 0) {
      throw StateError('unsupported or corrupt image header');
    }
    if ((info.flags & imgcProbeFlagOversize) != 0) {
      throw StateError('image dimensions exceed the budget before decoding');
    }
    final headerOver = info.width > maxEdge ||
        info.height > maxEdge ||
        info.width * info.height > maxPixels;

    var reduced = false;
    Uint8List out;
    int width;
    int height;
    if (resizeMode != imgcResizeNone) {
      /* Lot 520: the resize road of the conversion tool: decode,
         resize, encode, one confined process, the native core
         owns every pixel walk and the UI never sees a raw pixel. */
      final decoded = client.decodeRgb(bytes);
      var pixels = client.resizeRgb(
          decoded,
          ImageResizeRequest(
              mode: resizeMode,
              value: resizeValue,
              value2: resizeValue2,
              value3: resizeValue3,
              filter: resizeFilter,
              colorSpace: resizeColorSpace));
      /* Lot 609: an answer over the budget downsamples instead of
         refusing: the fit keeps the ratio, never upscales, and the
         flag of the reduction walks the answer. */
      if (pixels.width > maxEdge ||
          pixels.height > maxEdge ||
          pixels.width * pixels.height > maxPixels) {
        final fit = imageWorkerFitDims(
            pixels.width, pixels.height, maxEdge, maxPixels);
        pixels = client.resizeRgb(
            pixels,
            ImageResizeRequest(
                mode: imgcResizeFitBox,
                value: fit[0],
                value2: fit[1],
                filter: imgcResizeFilterAuto,
                colorSpace: resizeColorSpace));
        reduced = true;
      }
      out = client.encodeRgb(
          pixels.rgb,
          pixels.width,
          pixels.height,
          ImageConvertRequest(targetFormat: targetFormat, quality: quality));
      width = pixels.width;
      height = pixels.height;
    } else if (headerOver) {
      /* Lot 609: the plain convert road of an over-budget input
         downsamples too ( ADR 0017 ): decode, fit into the
         budgets, encode, the reduction walks the answer. */
      final decoded = client.decodeRgb(bytes);
      final fit = imageWorkerFitDims(
          decoded.width, decoded.height, maxEdge, maxPixels);
      final fitted = client.resizeRgb(
          decoded,
          ImageResizeRequest(
              mode: imgcResizeFitBox,
              value: fit[0],
              value2: fit[1],
              filter: imgcResizeFilterAuto,
              colorSpace: imgcResizeColorSrgb));
      out = client.encodeRgb(
          fitted.rgb,
          fitted.width,
          fitted.height,
          ImageConvertRequest(targetFormat: targetFormat, quality: quality));
      width = fitted.width;
      height = fitted.height;
      reduced = true;
    } else {
      out = client.convert(bytes,
          ImageConvertRequest(
              targetFormat: targetFormat,
              quality: quality,
              maxSide: convertMaxSide));
      final answerInfo = client.probe(out);
      width = answerInfo.width;
      height = answerInfo.height;
    }
    /* Lot 531 and lot 532: the raw RGB roads encode pixels alone. The
       normal convert road already injected the policy; these roads do
       it now, after their real resize, so ICC, rights and resolution
       ride a JPEG or PNG answer instead of disappearing. */
    if ((resizeMode != imgcResizeNone || headerOver) &&
        info.format == imgcFmtJpeg) {
      if (targetFormat == imgcFmtJpeg) {
        out = client.injectJpegMetadata(out, bytes, keepIcc: true);
      } else if (targetFormat == imgcFmtPng) {
        out = client.injectPngMetadata(out, bytes, keepIcc: true);
      }
    }
    if (width <= 0 ||
        height <= 0 ||
        width > maxEdge ||
        height > maxEdge ||
        width * height > maxPixels) {
      throw StateError('decoded image exceeds the pixel budget');
    }
    if (out.isEmpty || out.length > maxInput) {
      throw StateError('the encoded image exceeds the output byte budget');
    }
    final ext = imageWorkerExtOf(targetFormat);
    final payload = File('${outDir.path}/img-$token.$ext');
    await payload.writeAsBytes(out, flush: true);
    await answer.writeAsString(
        jsonEncode({
          'token': token,
          'ok': true,
          'width': width,
          'height': height,
          'trailing': info.trailingBytes,
          /* lot 609: the honest flag of the reduction ( ADR 0017 ):
             true when the worker shrank the image into the
             budgets of the caller */
          'reduced': reduced,
          'file': 'img-$token.$ext',
        }),
        flush: true);
  } catch (e) {
    await answer.writeAsString(
        jsonEncode({'token': token, 'ok': false, 'error': e.toString()}),
        flush: true);
  }
}
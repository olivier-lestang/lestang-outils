/* One-shot client of the confined image worker.
   The source never reaches the decoder of the UI process. Lot 515:
   the argv hands the ceiling of the import plan to the worker
   behind the quality, the core shrinks to it and never upscales.
   Lot 516: the conversion tool walks the same sandbox, the argv
   carries the target format and the answer rides with the
   trailing weight the probe of the input reported. Lot 520: the
   argv carries the resize request of the conversion tool too,
   six entries behind the target format, the worker resizes in
   its sandbox. Lot 609: the worker reduces an over-budget image
   instead of refusing it ( ADR 0017 ), the answer carries the
   honest flag of the reduction.
    */
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:lestang_outils/core/file_channel/file_channel.dart'
    show newSessionToken, parseResponse;
import 'package:lestang_outils/core/os_sandbox/src/sandbox_channel.dart'
    show containerWorkDir, containerWorkDirFailure, hardenSandboxDir;
import 'package:lestang_outils/core/os_sandbox/src/sandbox_profile.dart';
import 'package:lestang_outils/core/os_sandbox/src/sandboxed_process.dart';
import 'package:lestang_outils/core/os_sandbox/sandbox_lifecycle.dart'
    show markSandboxAlive;

import 'image_worker_protocol.dart';

/// The confined image worker: one sandbox, one decoder, one encoder,
/// every conversion road of the application walks it.
class ImageSandboxClient {
  /// The JPEG road of the PDF pages ( lot 500 ): the answer always
  /// rides a JPEG whatever the input was.
  static Future<DecodedImage> decodeFile(String path,
      {ImageSandboxOptions options = const ImageSandboxOptions()}) async {
    if (options.targetFormat != kImageWorkerJpeg) {
      throw ArgumentError.value(options.targetFormat, 'targetFormat');
    }
    final answer = await convertFile(path, options: options);
    return DecodedImage(answer.bytes, answer.width, answer.height);
  }

  /// The conversion road of the tool ( lot 516 ): the target format
  /// of the options names the answer, the trailing weight of the
  /// input rides along ( -1 when its format carries none ).
  static Future<ImageConvertAnswer> convertFile(String path,
      {ImageSandboxOptions options = const ImageSandboxOptions()}) async {
    options.validate();
    if (!Platform.isWindows) {
      throw StateError(
          'image worker requires the Windows AppContainer sandbox');
    }
    final source = File(path);
    final sourceLength = await source.length();
    if (sourceLength > options.maxInputBytes) {
      throw StateError('image input exceeds maxInputBytes');
    }

    final container = await containerWorkDir();
    if (container == null) {
      throw StateError('no AppContainer workDir for the image worker '
          '( $containerWorkDirFailure )');
    }
    final workDir = await Directory(container).createTemp('lestang-image-');
    SandboxedProcess? process;
    try {
      final inDir = Directory('${workDir.path}/in')..createSync(recursive: true);
      final outDir = Directory('${workDir.path}/out')
        ..createSync(recursive: true);
      if (!await hardenSandboxDir(workDir.path)) {
        throw StateError('cannot harden the image worker workDir');
      }
      markSandboxAlive(workDir.path);
      final token = newSessionToken();
      final input = File('${inDir.path}/source-$token.bin');
      await source.copy(input.path);
      if (await input.length() > options.maxInputBytes) {
        throw StateError('copied image exceeds maxInputBytes');
      }

      final profile = SandboxProfile.forCurrent(workDir: workDir.path);
      if (profile.kind == SandboxKind.none || !profile.needsNativeSpawn) {
        throw StateError('image worker requires a confined Windows sandbox');
      }
      final argv = [
        kImageWorkerArg,
        workDir.path,
        token,
        '${options.maxInputBytes}',
        '${options.maxEdge}',
        '${options.maxPixels}',
        '${options.jpegQuality}',
        '${options.convertMaxSide}',
        '${options.targetFormat}',
        '${options.resizeMode}',
        '${options.resizeValue}',
        '${options.resizeValue2}',
        '${options.resizeValue3}',
        '${options.resizeFilter}',
        '${options.resizeColorSpace}',
      ];
      final memory = options.memoryMb ?? 2048;
      process = await SandboxedProcess.start(
        profile,
        Platform.resolvedExecutable,
        argv,
        memoryMb: memory,
      );

      final answer = File('${outDir.path}/res-$token.json');
      final deadline = DateTime.now().add(options.timeout);
      Map<String, dynamic>? response;
      while (DateTime.now().isBefore(deadline)) {
        if (await answer.exists()) {
          try {
            final parsed = parseResponse(await answer.readAsString());
            if (parsed != null && parsed['token'] == token) {
              response = parsed;
              break;
            }
          } catch (_) {
            // A half-written answer waits for the next pass.
          }
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      if (response == null) {
        throw TimeoutException('image worker timeout', options.timeout);
      }
      if (response['ok'] != true) {
        throw StateError(
            response['error']?.toString() ?? 'image worker failed');
      }
      final ext = imageWorkerExtOf(options.targetFormat);
      if (response['file'] != 'img-$token.$ext') {
        throw StateError('image worker answered an invalid payload name');
      }
      final width = response['width'];
      final height = response['height'];
      if (width is! int || height is! int || width <= 0 || height <= 0) {
        throw StateError('image worker answered invalid dimensions');
      }
      final w = width;
      final h = height;
      if (w > options.maxEdge ||
          h > options.maxEdge ||
          w * h > options.maxPixels) {
        throw StateError('image worker answered dimensions outside the budget');
      }
      final out = await File('${outDir.path}/img-$token.$ext').readAsBytes();
      if (out.isEmpty || out.length > options.maxInputBytes) {
        throw StateError('image worker answered an invalid payload');
      }
      final trailing = response['trailing'];
      /* lot 609: the honest flag of a downsampling ( ADR 0017 ):
         true when the worker shrank the image into the budgets */
      final reduced = response['reduced'];
      return ImageConvertAnswer(Uint8List.fromList(out), w, h,
          trailing is int ? trailing : -1,
          reduced: reduced == true);
    } finally {
      await process?.kill();
      try {
        workDir.deleteSync(recursive: true);
      } catch (_) {
        // The lifecycle sweep removes a folder left by a killed worker.
      }
    }
  }
}

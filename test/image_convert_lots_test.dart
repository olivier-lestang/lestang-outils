/* Lot 580: the image conversion lot suites of the lots walk one file. Every
   original suite keeps its header, its lot group and its pins
   verbatim below; the consolidation never rewrites an
   assertion, it only packs the suites ( a colliding private
   class walks the prefix of its lot ). The ceiling pin of
   the living comment walks here too (0 pins of 311-644).
   SPDX-License-Identifier: MIT. */
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/image_convert/image_convert_plan.dart';

/// Reads the editor state across its textual `part` modules so the
/// original source contracts keep seeing every moved declaration.
String _screenSource() => [
      'screen.dart',
      'screen_actions.dart',
      'screen_view.dart',
      'screen_impl.dart',
    ]
        .map((name) => File('lib/pdf_editor/$name').readAsStringSync())
        .join();

String _ocrWorkerMainSource() {
  final source =
      File('lib/pdf_editor/ocr/ocr_worker_main.dart').readAsStringSync();
  return source.replaceFirstMapped(
    "part 'ocr_worker_operations.dart';\n",
    (_) => File('lib/pdf_editor/ocr/ocr_worker_operations.dart')
        .readAsStringSync(),
  );
}

void main() {
  group('Lot 512', () {
    // original file: image_convert_lot512_test.dart
    /* Lot 512: the source contracts of the native image conversion
       core. After the codecs of the lot 513 landed, this file pins what must
       never drift silently: the ABI surface, the bomb guards, the HEIC
       royalty refusal, the never-upscale plan, the honest refusals and
       the CI lines that keep the export table proven on every push.
       SPDX-License-Identifier: MIT. */

      final header =
          File('native/image_convert/image_convert.h').readAsStringSync();
      final core =
          File('native/image_convert/image_convert.cpp').readAsStringSync();
      final detect =
          File('native/image_convert/internal/imgc_detect.cpp').readAsStringSync();
      final jpegScan = File('native/image_convert/internal/imgc_jpeg_scan.cpp')
          .readAsStringSync();
      final plan =
          File('native/image_convert/internal/imgc_plan.cpp').readAsStringSync();
      final guards =
          File('native/image_convert/internal/imgc_guards.h').readAsStringSync();
      final codec =
          File('native/image_convert/internal/imgc_codec.cpp').readAsStringSync();
      final smoke =
          File('native/image_convert/image_convert_smoke.cpp').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the ABI answers the export macro and the minimal surface', () {
        expect(
            header,
            contains(
                '#define IMGC_EXPORT extern "C" __declspec(dllexport)'));
        expect(header,
            contains('__attribute__((visibility("default")))'));
        for (final pin in <String>[
          'IMGC_EXPORT int imgc_probe(',
          'IMGC_EXPORT int imgc_decode_rgb(',
          'IMGC_EXPORT int imgc_convert(',
          'IMGC_EXPORT const char* imgc_last_error(void) noexcept;',
          '#define IMGC_ERR_UNSUPPORTED -3',
          '#define IMGC_ERR_BOMB -4',
          '#define IMGC_ERR_NO_CODEC -7',
          '#define IMGC_PROBE_FLAG_OVERSIZE 2',
          '#define IMGC_PROBE_FLAG_NO_EOI 8',
          'IMGC_FMT_JXL',
          'IMGC_FMT_HEIC',
        ]) {
          expect(header, contains(pin));
        }
      });

      test('the bomb guards stay pinned', () {
        for (final pin in <String>[
          'const int kImgcMaxSidePx = 32768;',
          'const long long kImgcMaxAreaPx = 268435456;',
          'return w * h <= kImgcMaxAreaPx;',
        ]) {
          expect(guards, contains(pin));
        }
      });

      test('the HEIC refusal and the honest refusals stay pinned', () {
        expect(detect, contains('IMGC_FMT_HEIC'));
        expect(detect, contains('IMGC_PROBE_FLAG_NO_EOI'));
        expect(detect, contains('TRUEVISION-XFILE.'));
        expect(core, contains('HEVC'));
        expect(core, contains('imgc::guardsPass'));
        expect(core, contains('no codec answers this format yet'));
      });

      test('the JPEG walk keeps the EOI measurement', () {
        for (final pin in <String>[
          'int jpegTrailingAfterEoi(',
          'int jpegDimensions(',
          'marker == 0xD9',
        ]) {
          expect(jpegScan, contains(pin));
        }
      });

      test('the plan never upscales', () {
        for (final pin in <String>[
          'params.quality < 1 || params.quality > 100',
          'if (scale > 1.0) scale = 1.0;',
          'IMGC_FMT_JXL',
        ]) {
          expect(plan, contains(pin));
        }
      });

      test('the codec registry stays extensible', () {
        for (final pin in <String>[
          'void registerCodec(const Codec* codec) {',
          'const Codec* findDecoder(int format) {',
          'const Codec* findEncoder(int format) {',
        ]) {
          expect(codec, contains(pin));
        }
      });

      test('the smoke and the CI keep proving the core', () {
        expect(smoke, contains('imgc smoke: OK'));
        expect(smoke, contains('IMGC_ERR_BOMB'));
        expect(smoke, contains('30000, 30000'));
        for (final pin in <String>[
          "'lot-*'",
          'imgc_check.dll',
          // lot 518: imgc_encode_rgb joins the exported names, lot 519
          // answers the resize twins
          'imgc_probe imgc_decode_rgb imgc_convert imgc_convert_plan '
          'imgc_encode_rgb imgc_encode_rgb_plan '
          'imgc_inject_jpeg_metadata imgc_inject_png_metadata '
          'imgc_resize_plan imgc_resize_rgb '
          'imgc_last_error',
          'native/image_convert/image_convert_smoke.cpp',
        ]) {
          expect(ci, contains(pin));
        }
      });
  });

  group('Lot 513', () {
    // original file: image_convert_lot513_test.dart
    /* Lot 513: the source contracts of the vendored stb codecs, the EXIF
       orientation bake, the ICC flags and the capacity probes. The pins
       keep the pipeline honest: the built-in table answers behind the
       registered codecs, the re-encode sanitises by construction and the
       vendor stays public domain, untouched.
       SPDX-License-Identifier: MIT. */

      final header =
          File('native/image_convert/image_convert.h').readAsStringSync();
      final core =
          File('native/image_convert/image_convert.cpp').readAsStringSync();
      final meta =
          File('native/image_convert/internal/imgc_meta.cpp').readAsStringSync();
      final orient =
          File('native/image_convert/internal/imgc_orient.cpp').readAsStringSync();
      final resample = File('native/image_convert/internal/imgc_resample.cpp')
          .readAsStringSync();
      final stb =
          File('native/image_convert/internal/imgc_stb.cpp').readAsStringSync();
      final codecStb = File('native/image_convert/internal/imgc_codec_stb.cpp')
          .readAsStringSync();
      final codec =
          File('native/image_convert/internal/imgc_codec.cpp').readAsStringSync();
      final jpegScan = File('native/image_convert/internal/imgc_jpeg_scan.cpp')
          .readAsStringSync();
      final vendor =
          File('native/image_convert/vendor/stb_image.h').readAsStringSync();
      final vendorWrite =
          File('native/image_convert/vendor/stb_image_write.h').readAsStringSync();
      final smoke =
          File('native/image_convert/image_convert_smoke.cpp').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the vendored stb stays public domain and pinned', () {
        expect(vendor, contains('stb_image - v2.34'));
        expect(vendorWrite, contains('stb_image_write - v1.19'));
        expect(stb, contains('#define STB_IMAGE_IMPLEMENTATION'));
        expect(stb, contains('#define STB_IMAGE_WRITE_IMPLEMENTATION'));
      });

      test('the probe answers the ICC and the EXIF flags', () {
        expect(header, contains('#define IMGC_PROBE_FLAG_HAS_ICC 16'));
        expect(header, contains('#define IMGC_PROBE_FLAG_EXIF_ROTATED 32'));
        expect(core, contains('IMGC_PROBE_FLAG_EXIF_ROTATED'));
        expect(core, contains('IMGC_PROBE_FLAG_HAS_ICC'));
      });

      test('the EXIF orientation bakes into the pixels', () {
        expect(meta, contains('int jpegExifOrientation('));
        expect(meta, contains('0x0112'));
        expect(meta, contains('ICC_PROFILE'));
        expect(meta, contains('iCCP'));
        expect(orient, contains('case 6: sx = y; sy = h - 1 - x; break;'));
        expect(orient, contains('case 8:'));
        expect(core, contains('imgc::orientRgb'));
      });

      test('the plan resamples through the box filter', () {
        expect(resample, contains('void boxDownscale('));
        expect(core, contains('imgc::boxDownscale'));
      });

      test('the built-in codec table answers behind the registry', () {
        expect(codecStb, contains('IMGC_FMT_JPEG'));
        expect(codecStb, contains('IMGC_FMT_PNG'));
        expect(codecStb, contains('IMGC_FMT_TGA'));
        expect(codecStb, contains('nullptr'));
        expect(codec, contains('builtinCount()'));
        expect(codec, contains('builtinTable()'));
      });

      test('the honest refusals survive the codecs', () {
        expect(core, contains('no codec answers this format yet'));
        expect(core, contains('HEVC'));
        expect(core, contains('IMGC_ERR_BOMB'));
        // lot 527: the vendored libwebp answers WebP, the AVIF and JPEG
        // XL libraries keep the honest follow of the later lots
        expect(core, contains('the vendored libwebp answers WebP'));
        expect(jpegScan, contains('jpegAppSegment'));
      });

      test('the smoke proves the real pipeline', () {
        expect(smoke, contains('HIDDEN-PAYLOAD'));
        expect(smoke, contains('IMGC_PROBE_FLAG_EXIF_ROTATED'));
        expect(smoke, contains('stbEncodePng'));
        expect(smoke, contains('imgc smoke: OK'));
      });

      test('the CI keeps the five new units proven', () {
        for (final pin in <String>[
          "'lot-*'",
          'imgc_meta.cpp',
          'imgc_orient.cpp',
          'imgc_resample.cpp',
          'imgc_stb.cpp',
          'imgc_codec_stb.cpp',
        ]) {
          expect(ci, contains(pin));
        }
      });
  });

  group('Lot 514', () {
    // original file: image_convert_lot514_test.dart
    /* Lot 514: the source contracts of the Dart facade and of the native
       worker reroute. The pins keep the boundary honest: the ordinals of
       the ABI never drift, every buffer the native side sizes walks the
       guards of native_buffer.dart, the worker decodes through the core
       only ( no package:image anymore ) and the runner links the ten
       units of the image core into the executable.
       SPDX-License-Identifier: MIT. */

      final client =
          File('lib/image_convert/image_convert_client.dart').readAsStringSync();
      final worker =
          File('lib/core/os_sandbox/image_worker_main.dart').readAsStringSync();
      final cmake = File('windows/runner/CMakeLists.txt').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the ordinals of the ABI stay pinned', () {
        for (final pin in <String>[
          'imgcFmtUnknown = 0',
          'imgcFmtJpeg = 1',
          'imgcFmtJxl = 10',
          'imgcFmtHeic = 11',
          'imgcOk = 0',
          'imgcErrShortBuffer = -1',
          'imgcErrBomb = -4',
          'imgcErrNoCodec = -7',
          'imgcProbeFlagAnimated = 1',
          'imgcProbeFlagHasIcc = 16',
          'imgcProbeFlagExifRotated = 32',
          'imgcOrientPortrait = 1',
        ]) {
          expect(client, contains(pin));
        }
      });

      test('the structs mirror the C layouts field by field', () {
        for (final pin in <String>[
          'final class ImgcProbeResultNative extends ffi.Struct {',
          'final class ImgcConvertParamsNative extends ffi.Struct {',
          'external int trailingBytes;',
          'external int trailingAllZero;',
          '@ffi.Array(4)',
          'external ffi.Array<ffi.Int32> reserved;',
        ]) {
          expect(client, contains(pin));
        }
      });

      test('the facade resolves the four exports on the process', () {
        expect(client, contains('DynamicLibrary.process()'));
        for (final pin in <String>[
          "('imgc_probe')",
          "('imgc_decode_rgb')",
          "('imgc_convert')",
          "('imgc_last_error')",
        ]) {
          expect(client, contains(pin));
        }
        expect(client, contains('the runner exports no image conversion core'));
        expect(client, contains('nativeCapacity'));
        expect(client, contains('nativeCount'));
        expect(client, contains('NativeBufferScope'));
        expect(client, contains('ImageConvertException'));
      });

      test('the worker decodes through the native core only', () {
        expect(worker, isNot(contains('package:image')));
        expect(worker, isNot(contains('image_edge')));
        expect(worker, contains('ImageConvertClient.open()'));
        expect(worker, contains('exceed the budget before decoding'));
        // Lot 516: the payload name carries the target format now.
        expect(worker, contains(r'img-$token.$ext'));
        expect(worker, contains(r'res-$token.json'));
        expect(worker, contains('kImageWorkerArg'));
        // Lot 516: the target format rides the argv, the worker validates it.
        expect(worker, contains('kImageWorkerTargets'));
        expect(worker, contains('targetFormat: targetFormat'));
      });

      test('the runner links the image core into the executable', () {
        for (final unit in <String>[
          'native/image_convert/image_convert.cpp',
          'native/image_convert/internal/imgc_codec.cpp',
          'native/image_convert/internal/imgc_codec_stb.cpp',
          'native/image_convert/internal/imgc_detect.cpp',
          'native/image_convert/internal/imgc_jpeg_scan.cpp',
          'native/image_convert/internal/imgc_meta.cpp',
          'native/image_convert/internal/imgc_orient.cpp',
          'native/image_convert/internal/imgc_plan.cpp',
          'native/image_convert/internal/imgc_resample.cpp',
          'native/image_convert/internal/imgc_stb.cpp',
        ]) {
          expect(cmake, contains(unit));
        }
        expect(cmake, contains('lot 514'));
      });

      test('the CI keeps the lot proven', () {
        expect(ci, contains("'lot-*'"));
      });
  });

  group('Lot 515', () {
    // original file: image_convert_lot515_test.dart
    /* Lot 515: the source contracts of the pure import plan and of the
       rerouted import. The pins keep the boundary honest: the plan
       owns the quality, the ICC seat and the dynamic ceiling of the
       cahier des charges, the editor screen owns no codec logic
       anymore, the argv of the worker carries the ceiling and the
       native core shrinks only ( the ceiling never upscales ).
       SPDX-License-Identifier: MIT. */

      final plan =
          File('lib/image_convert/image_convert_plan.dart').readAsStringSync();
      final protocol =
          File('lib/core/os_sandbox/image_worker_protocol.dart').readAsStringSync();
      final workerClient = File('lib/core/os_sandbox/image_worker_client.dart')
          .readAsStringSync();
      final worker =
          File('lib/core/os_sandbox/image_worker_main.dart').readAsStringSync();
      final screen = _screenSource();
      final screenIo = File('lib/pdf_editor/screen_io.dart').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the plan pins the validated import defaults', () {
        expect(kImportJpegQuality, 90);
        expect(kImportDpi, 300);
        expect(kImportFallbackMaxSide, 3507);
        for (final pin in <String>[
          'const int kImportJpegQuality = 90;',
          'const int kImportDpi = 300;',
          'const int kImportFallbackMaxSide = 3507;',
          'the ICC profile kept',
          'the native core never upscales',
        ]) {
          expect(plan, contains(pin));
        }
      });

      test('the A4 measure answers the published pixels', () {
        // 595.28 x 841.89 pt at 300 dpi answers 2480 x 3507, the floor.
        expect(importPixelsFromPoints(595.28), 2480);
        expect(importPixelsFromPoints(841.89), 3507);
        expect(() => importPixelsFromPoints(0), throwsArgumentError);
      });

      test('the ceiling follows the pages of the document', () {
        // The A4 portrait page answers its height.
        final a4 = importPlanForPointSizes([
          [595.28, 841.89]
        ]);
        expect(a4.quality, 90);
        expect(a4.keepIcc, true);
        expect(a4.maxSide, 3507);
        // The A3 landscape vector page: 1190.55 pt answers 4960 px.
        final a3 = importPlanForPointSizes([
          [1190.55, 841.89]
        ]);
        expect(a3.maxSide, 4960);
        // The greatest side of the document wins.
        final mixed = importPlanForPointSizes([
          [595.28, 841.89],
          [1190.55, 841.89],
        ]);
        expect(mixed.maxSide, 4960);
        // A broken size never lowers the ceiling.
        final broken = importPlanForPointSizes([
          [595.28, 841.89],
          [0, 0],
          [300],
        ]);
        expect(broken.maxSide, 3507);
        // An empty document answers the A4 fallback.
        expect(importPlanForPointSizes(const []).maxSide, kImportFallbackMaxSide);
        // The pixel walk answers the same ceiling.
        expect(
            importMaxSide(const [
              ImageImportPagePixels(2480, 3507),
              ImageImportPagePixels(4000, 3000),
            ]),
            4000);
      });

      test('the worker protocol carries the ceiling', () {
        for (final pin in <String>[
          'this.convertMaxSide = 0,',
          'final int convertMaxSide;',
          "throw ArgumentError.value(convertMaxSide, 'convertMaxSide');",
        ]) {
          expect(protocol, contains(pin));
        }
        // The argv hands the ceiling to the worker behind the quality.
        final qualityAt = workerClient.indexOf(r'${options.jpegQuality}');
        final ceilingAt = workerClient.indexOf(r'${options.convertMaxSide}');
        expect(qualityAt, greaterThanOrEqualTo(0));
        expect(ceilingAt, greaterThan(qualityAt));
      });

      test('the worker applies the plan through the native core', () {
        expect(worker, contains('final convertMaxSide = option(7, 0);'));
        expect(worker, contains('maxSide: convertMaxSide'));
        expect(worker, contains("'image worker convertMaxSide'"));
        expect(worker,
            contains('argv carries one more entry, the import ceiling of '
                'the pure'));
      });

      test('the import of the editor walks the plan', () {
        expect(
            screen,
            contains(
                "import 'package:lestang_outils/image_convert/image_convert_plan.dart';"));
        expect(screen, contains('image_worker_protocol.dart'));
        // Both import walks of the editor ask the plan.
        expect(screenIo.split('importPlanForPointSizes(d.sizes)').length, 3);
        for (final pin in <String>[
          'jpegQuality: plan.quality',
          'convertMaxSide: plan.maxSide',
        ]) {
          expect(screenIo, contains(pin));
        }
        // No codec number stays in the screen.
        expect(screenIo, isNot(contains('jpegQuality: 85')));
        expect(screenIo, isNot(contains('jpegQuality: 90')));
      });

      test('the CI keeps the lot proven', () {
        expect(ci, contains("'lot-*'"));
      });
  });

  group('Lot 516', () {
    // original file: image_convert_lot516_test.dart
    /* Lot 516: the source contracts of the conversion tool. The pins
       keep the boundary honest: the tool owns no codec and no FFI, the
       sandbox carries the target format on its argv, the answer rides
       with the trailing weight of the input, and the registry welcomes
       the card.
       SPDX-License-Identifier: MIT. */

      final protocol = File('lib/core/os_sandbox/image_worker_protocol.dart')
          .readAsStringSync();
      final client = File('lib/core/os_sandbox/image_worker_client.dart')
          .readAsStringSync();
      final worker = File('lib/core/os_sandbox/image_worker_main.dart')
          .readAsStringSync();
      final screen = File('lib/features/tools/image_convert.dart')
          .readAsStringSync();
      final registry = File('lib/core/card_registry.dart').readAsStringSync();
      final maind = File('lib/main.dart').readAsStringSync();
      final mainApp = File('lib/main_app.dart').readAsStringSync();
      final mainSidePanel =
          File('lib/main_side_panel.dart').readAsStringSync();
      final frArb = File('lib/core/l10n/fr.arb').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the protocol names the targets and the answer', () {
        for (final pin in <String>[
          'const int kImageWorkerJpeg = 1;',
          'const Set<int> kImageWorkerTargets = <int>{1, 2, 3, 4, 10};',
          'String imageWorkerExtOf(int format)',
          'class ImageConvertAnswer {',
          'this.targetFormat = 1,',
        ]) {
          expect(protocol, contains(pin));
        }
        expect(protocol, contains('final int trailingBytes;'));
      });

      test('the client walks one sandbox for both roads', () {
        expect(
            client,
            contains(
                'static Future<ImageConvertAnswer> convertFile(String path,'));
        expect(client,
            contains("throw ArgumentError.value(options.targetFormat, 'targetFormat');"));
        expect(client, contains(r'img-$token.$ext'));
        final ceilingAt = client.indexOf(r'${options.convertMaxSide}');
        final targetAt = client.indexOf(r'${options.targetFormat}');
        expect(ceilingAt, greaterThanOrEqualTo(0));
        expect(targetAt, greaterThan(ceilingAt));
      });

      test('the worker converts to the asked format', () {
        for (final pin in <String>[
          'final targetFormat = option(8, 1);',
          'targetFormat: targetFormat,',
          "'image worker targetFormat'",
          'imageWorkerExtOf(targetFormat)',
          "'trailing': info.trailingBytes,",
          r"'file': 'img-$token.$ext',",
        ]) {
          expect(worker, contains(pin));
        }
      });

      test('the tool owns no codec and no ffi', () {
        expect(screen, isNot(contains('dart:ffi')));
        expect(screen, isNot(contains('DynamicLibrary')));
        expect(screen, isNot(contains('imgc_convert')));
        for (final pin in <String>[
          'imgcFmtJxl',
          'imgcFmtAvif',
          'openFiles(',
          'ImageSandboxClient.convertFile(',
          'imageWorkerExtOf(',
          'min: 10,',
          'max: 100,',
          "t('imgc-pick')",
          "t('imgc-convert')",
          "t('imgc-trailing')",
          'imageWorkerExtOf(_target)',
        ]) {
          expect(screen, contains(pin));
        }
      });

      test('the registry and the window welcome the card', () {
        expect(registry, contains("'image-convert',"));
        expect(registry, contains("'image-convert']"));
        expect(maind, contains("import 'package:lestang_outils/features/tools/image_convert.dart';"));
        expect(mainApp, contains("case 'image-convert':"));
        expect(mainApp, contains('return ImageConvertScreen(translator);'));
        expect(mainSidePanel,
            contains("'image-convert' => const Icon(Icons.image),"));
      });

      test('the glossary carries the words of the tool', () {
        for (final pin in <String>[
          '"image-convert": "Conversion d’images"',
          '"imgc-pick": "Choisir des images…"',
          '"imgc-folder": "Dossier de sortie…"',
          '"imgc-format": "Format de sortie"',
          '"imgc-quality": "Qualité"',
          '"imgc-convert": "Convertir"',
          '"imgc-none": "Aucune image choisie."',
          '"imgc-running": "Conversion en cours…"',
          '"imgc-trailing": "octets traînants éliminés : {n}"',
          '"imgc-done": "converti"',
        ]) {
          expect(frArb, contains(pin));
        }
      });

      test('the CI keeps the lot proven', () {
        expect(ci, contains("'lot-*'"));
      });
  });

  group('Lot 517', () {
    // original file: image_convert_lot517_test.dart
    /* Lot 517: the source contracts of the page export reroute. The
       export button of the main application answers the selection of
       the rail, the re-encode of the renders walks the confined image
       worker of the shared module ( the chosen quality, the honest
       budgets, the trailing bytes of a render dropped ), and the pure
       Dart qualityTask of the lot 289 leaves the codebase with the
       package:image import that fed it.
       SPDX-License-Identifier: MIT. */

      final tasks =
          File('lib/pdf_editor/io/export_tasks.dart').readAsStringSync();
      final screen = _screenSource();
      final ocr = File('lib/pdf_editor/screen_ocr.dart').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the pure Dart re-encode of the raster exports is gone', () {
        expect(tasks, isNot(contains('qualityTask')));
        expect(tasks, isNot(contains('package:image')));
        expect(ocr, isNot(contains('qualityTask')));
      });

      test('the assembly tasks of the raster exports stay', () {
        for (final pin in <String>[
          'Future<Uint8List> compressTask(',
          'Future<Uint8List> pdfaTask(',
        ]) {
          expect(tasks, contains(pin));
        }
      });

      test('the export of the pages walks the confined image worker', () {
        for (final pin in <String>[
          'Future<List<Uint8List>?> _exportJpegs(_EditorDoc d, {List<int>? pages}) async {',
          'final walk = pages ?? [for (var p = 1; p <= d.pageCount; p++) p];',
          'ImageSandboxClient.convertFile(src.path,',
          'ImageSandboxOptions(jpegQuality: _quality)',
          'the native core answers the chosen quality',
        ]) {
          expect(ocr, contains(pin));
        }
      });

      test('the export button answers the selection of the rail', () {
        for (final pin in <String>[
          'final picked = <int>[',
          ': await _exportJpegs(d, pages: picked);',
        ]) {
          expect(screen, contains(pin));
        }
      });

      test('the CI keeps the lot proven', () {
        expect(ci, contains("'lot-*'"));
      });
  });

  group('Lot 518', () {
    // original file: image_convert_lot518_test.dart
    /* Lot 518: the source contracts of the realignment road through the
       shared image core. The cahier des charges names imgc_convert on the
       output, but the deskewed pixels are already decoded RGB: the ABI
       gains its encode twin, imgc_encode_rgb, and these pins prove the
       fifth export, the facade that binds it, the confined worker that
       rides it, and the retirement of the pure Dart twins of the old road.
       SPDX-License-Identifier: MIT. */

      final header =
          File('native/image_convert/image_convert.h').readAsStringSync();
      final core =
          File('native/image_convert/image_convert.cpp').readAsStringSync();
      final smoke =
          File('native/image_convert/image_convert_smoke.cpp').readAsStringSync();
      final facade =
          File('lib/image_convert/image_convert_client.dart').readAsStringSync();
      final worker = _ocrWorkerMainSource();
      final engine =
          File('lib/pdf_editor/ocr/ocr_engine.dart').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the ABI answers the encode of packed RGB', () {
        expect(header, contains('IMGC_EXPORT int imgc_encode_rgb('));
        expect(core,
            contains('imgc_encode_rgb: the bomb guards refuse the pixels'));
        expect(core,
            contains('imgc_encode_rgb: the raw encode keeps the native size'));
      });

      test('the smoke proves the encode road', () {
        expect(smoke, contains('static void testEncodeRgb()'));
        expect(smoke, contains('run("testEncodeRgb", testEncodeRgb);'));
      });

      test('the facade binds the fifth export', () {
        expect(
            facade,
            contains(
                "lib.lookupFunction<_EncodeC, _EncodeD>('imgc_encode_rgb')"));
        expect(facade,
            contains('Uint8List encodeRgb(Uint8List rgb, int width, int height,'));
        expect(
            facade,
            contains(
                'the realignment output: the deskewed pixels ride the one encoder'));
      });

      test('the confined worker rides the shared core', () {
        expect(worker, contains('final page = core.decodeRgb(bytes);'));
        expect(worker, contains('final rgb = page.rgb;'));
        expect(worker, contains('core.encodeRgb(created.rgb, outputWidth,'));
        expect(worker, contains('ImageConvertRequest(quality: quality)'));
        expect(worker, isNot(contains('ocrRgbToJpeg')));
        expect(engine, isNot(contains('ocrRgbToJpeg')));
      });

      test('the CI keeps proving the fifth export', () {
        expect(ci, contains("'lot-*'"));
        expect(
            ci,
            // lot 519: the resize twins join the exported names
            contains('imgc_probe imgc_decode_rgb imgc_convert imgc_convert_plan '
                'imgc_encode_rgb imgc_encode_rgb_plan '
                'imgc_inject_jpeg_metadata imgc_inject_png_metadata '
                'imgc_resize_plan imgc_resize_rgb '
                'imgc_last_error'));
      });
  });

  group('Lot 519', () {
    // original file: image_convert_lot519_test.dart
    /* Lot 519: the source contracts of the resize core. The pins walk
     * the exact lines the CI proves: the ABI answers the resize twins,
     * the plan keeps the aspect ratio on every mode, the separable
     * resample stays honest in both colour spaces and the exported
     * names ride the three compilers of the native jobs.
     *
     * SPDX-License-Identifier: MIT. */

      final header = File('native/image_convert/image_convert.h')
          .readAsStringSync();
      final core =
          File('native/image_convert/image_convert.cpp').readAsStringSync();
      final plan =
          File('native/image_convert/internal/imgc_plan.cpp').readAsStringSync();
      final resample = File('native/image_convert/internal/imgc_resample.cpp')
          .readAsStringSync();
      final smoke =
          File('native/image_convert/image_convert_smoke.cpp').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the ABI answers the resize twins', () {
        for (final pin in <String>[
          'IMGC_EXPORT int imgc_resize_plan(',
          'IMGC_EXPORT int imgc_resize_rgb(',
          '#define IMGC_RESIZE_PERCENT 1',
          '#define IMGC_RESIZE_FIT_BOX 4',
          '#define IMGC_RESIZE_PAPER 6',
          '#define IMGC_RESIZE_FILTER_BOX 1',
          '#define IMGC_RESIZE_FILTER_LANCZOS3 2',
          '#define IMGC_RESIZE_COLOR_LINEAR 1',
        ]) {
          expect(header, contains(pin));
        }
      });

      test('the plan keeps the ratio and the guards stay honest', () {
        expect(core, contains('imgc_resize_rgb: the bomb guards refuse the target'));
        expect(core, contains('imgc_resize_rgb: the bomb guards refuse the input'));
        expect(core,
            contains('imgc_resize_rgb: the intermediate of the horizontal'));
        expect(plan, contains('the enlargement answers an honest ask'));
        expect(plan, contains('case IMGC_RESIZE_PAPER:'));
      });

      test('the resample stays separable and honest', () {
        expect(resample,
            contains('void resampleRgb(const unsigned char* src, int sw,'));
        expect(resample, contains('double lanczos3(double x)'));
        expect(resample, contains('double srgbToLinear(int v)'));
        expect(resample, contains('int linearToSrgbByte(double l)'));
      });

      test('the smoke proves the resize', () {
        expect(smoke, contains('static void testResizePlan()'));
        expect(smoke, contains('static void testResizeRgb()'));
        expect(smoke, contains('run("testResizePlan", testResizePlan);'));
        expect(smoke, contains('run("testResizeRgb", testResizeRgb);'));
      });

      test('the CI keeps proving the exports', () {
        expect(ci, contains("'lot-*'"));
        expect(
            ci,
            contains('imgc_probe imgc_decode_rgb imgc_convert imgc_convert_plan '
                'imgc_encode_rgb imgc_encode_rgb_plan '
                'imgc_inject_jpeg_metadata imgc_inject_png_metadata '
                'imgc_resize_plan imgc_resize_rgb '
                'imgc_last_error'));
      });
  });

  group('Lot 520', () {
    // original file: image_convert_lot520_test.dart
    /* Lot 520: the source contracts of the resize road of the
     * worker. The facade answers the resize twins of the core, the
     * protocol carries the resize request on its options, the argv
     * hands the six entries to the confined worker and the worker
     * chains decode, resize and encode in process. The PDF editor
     * rides the same facade.
     *
     * SPDX-License-Identifier: MIT. */

      final facade =
          File('lib/image_convert/image_convert_client.dart').readAsStringSync();
      final protocol =
          File('lib/core/os_sandbox/image_worker_protocol.dart')
              .readAsStringSync();
      final workerClient =
          File('lib/core/os_sandbox/image_worker_client.dart').readAsStringSync();
      final worker =
          File('lib/core/os_sandbox/image_worker_main.dart').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the facade answers the resize twins', () {
        for (final pin in <String>[
          'const int imgcResizePercent = 1;',
          'const int imgcResizePaper = 6;',
          'const int imgcResizeFilterLanczos3 = 2;',
          'const int imgcResizeColorLinear = 1;',
          'final class ImgcResizeParamsNative extends ffi.Struct {',
          '@ffi.Array(2)',
          'class ImageResizeRequest {',
          'class ImageResizePlan {',
          "lookupFunction<_ResizePlanC, _ResizePlanD>('imgc_resize_plan')",
          "lookupFunction<_ResizeC, _ResizeD>('imgc_resize_rgb')",
        ]) {
          expect(facade, contains(pin));
        }
      });

      test('the facade keeps the resize honest', () {
        expect(facade, contains('ImageResizePlan resizePlan('));
        expect(facade, contains('ImageConvertPixels resizeRgb('));
        expect(facade, contains('the capacity plan and the resize disagreed'));
        expect(facade, contains('p.mode = request.mode;'));
        expect(facade, contains('the native resize answered'));
      });

      test('the protocol carries the resize request', () {
        for (final pin in <String>[
          'this.resizeMode = 0,',
          'final int resizeMode;',
          "throw ArgumentError.value(resizeMode, 'resizeMode');",
          'this.resizeFilter = 0,',
          'this.resizeColorSpace = 0,',
          'final int resizeColorSpace;',
        ]) {
          expect(protocol, contains(pin));
        }
      });

      test('the argv hands the resize to the worker', () {
        final targetAt = workerClient.indexOf(r'${options.targetFormat}');
        final modeAt = workerClient.indexOf(r'${options.resizeMode}');
        final colorAt = workerClient.indexOf(r'${options.resizeColorSpace}');
        expect(targetAt, greaterThanOrEqualTo(0));
        expect(modeAt, greaterThan(targetAt));
        expect(colorAt, greaterThan(modeAt));
      });

      test('the worker chains decode, resize and encode', () {
        for (final pin in <String>[
          'final resizeMode = option(9, 0);',
          "throw ArgumentError.value(resizeMode, 'image worker resizeMode');",
          'client.decodeRgb(bytes)',
          'client.resizeRgb(',
          'client.encodeRgb(',
          'maxSide: convertMaxSide',
        ]) {
          expect(worker, contains(pin));
        }
      });

      test('the worker reduces an over-budget image instead of refusing ( lot 609 )', () {
        /* ADR 0017, the road of Chrome's ImageDecoder: an honest
           photo over the budgets downsamples into them and the
           answer reports the reduction; the bomb guard of the core
           keeps refusing the headers its decoder would refuse and
           the final invariant keeps its guard */
        for (final pin in <String>[
          'imageWorkerFitDims(',
          'mode: imgcResizeFitBox',
          "'reduced': reduced",
        ]) {
          expect(worker, contains(pin));
        }
        expect(worker, isNot(contains('resized image exceeds the pixel budget')),
            reason: 'lot 609: the resize road downsamples into the budget, '
                'the refusal of the lot 520 walks out');
        expect(worker, contains('decoded image exceeds the pixel budget'),
            reason: 'the final invariant keeps its guard on the answer');
      });

      test('the CI keeps the lot proven', () {
        expect(ci, contains("'lot-*'"));
        expect(
            ci,
            contains('imgc_probe imgc_decode_rgb imgc_convert imgc_convert_plan '
                'imgc_encode_rgb imgc_encode_rgb_plan '
                'imgc_inject_jpeg_metadata imgc_inject_png_metadata '
                'imgc_resize_plan imgc_resize_rgb '
                'imgc_last_error'));
      });
  });

  group('Lot 521', () {
    // original file: image_convert_lot521_test.dart
    /* Lot 521: the source contracts of the resize card of the image
     * conversion tool. The resize rides the options of the tool, no
     * second tool, the words answer in the seventeen languages of the
     * app and the CI keeps the lot proven.
     *
     * SPDX-License-Identifier: MIT. */

      final screen =
          File('lib/features/tools/image_convert.dart').readAsStringSync();
      final frArb = File('lib/core/l10n/fr.arb').readAsStringSync();
      final frGen = File('lib/core/l10n_gen/fr.dart').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the resize answers on the conversion card', () {
        for (final pin in <String>[
          'Lot 521: the\n   resize answers on the same card',
          "(imgcResizeNone, 'imgc-resize-none')",
          "(imgcResizePercent, 'imgc-resize-percent')",
          "(imgcResizeFitBox, 'imgc-resize-fit')",
          "(imgcResizePaper, 'imgc-resize-paper')",
          "(imgcResizeFilterLanczos3, 'imgc-resize-lanczos')",
          "(imgcResizeColorLinear, 'imgc-resize-linear')",
          'resizeMode: _resizeMode,',
          'resizeValue: _resizeMode == imgcResizeNone',
          'resizeColorSpace: _resizeColor));',
          'row.w = answer.width;',
          'final dims = r.w > 0',
          'Widget _resizeField(',
          "t('imgc-resize')",
          'final TextEditingController',
        ]) {
          expect(screen, contains(pin));
        }
      });

      test('the resize words answer in every language', () {
        for (final lang in <String>[
          'fr',
          'en',
          'es',
          'pt',
          'it',
          'de',
          'nl',
          'da',
          'nb',
          'sv',
          'fi',
          'pl',
          'cs',
          'el',
          'zh-Hans',
          'zh-Hant',
          'ja',
        ]) {
          final arb = File('lib/core/l10n/$lang.arb')
              .readAsStringSync();
          expect(arb, contains('"imgc-resize":'));
          expect(arb, contains('"imgc-resize-linear":'));
        }
        expect(frArb, contains('"imgc-resize": "Redimensionnement"'));
        expect(frArb, contains('"imgc-resize-linear": "Lumière linéaire"'));
        expect(frGen, contains("'imgc-resize': 'Redimensionnement',"));
      });

      test('the CI keeps the lot proven', () {
        expect(ci, contains("'lot-*'"));
        expect(
            ci,
            contains('imgc_probe imgc_decode_rgb imgc_convert imgc_convert_plan '
                'imgc_encode_rgb imgc_encode_rgb_plan '
                'imgc_inject_jpeg_metadata imgc_inject_png_metadata '
                'imgc_resize_plan imgc_resize_rgb '
                'imgc_last_error'));
      });
  });

  group('Lot 527', () {
    // original file: image_convert_lot527_test.dart
    /* Lot 527: the source contracts of the vendored libwebp WebP codec.
       The pins keep the vendor honest: the WebP encode and decode answer
       through the codec registry, the vendor compiles as C in every job
       of the CI, the runner links its static library and the lot 528
       moved the AVIF and the JPEG XL lines to the vendored libavif and
       libjxl.
       SPDX-License-Identifier: MIT. */

      final header = File('native/image_convert/internal/imgc_codec_webp.h')
          .readAsStringSync();
      final codec = File('native/image_convert/internal/imgc_codec_webp.cpp')
          .readAsStringSync();
      final registry =
          File('native/image_convert/internal/imgc_codec.cpp').readAsStringSync();
      final core =
          File('native/image_convert/image_convert.cpp').readAsStringSync();
      final detect =
          File('native/image_convert/internal/imgc_detect.cpp').readAsStringSync();
      final smoke =
          File('native/image_convert/image_convert_smoke.cpp').readAsStringSync();
      final copying =
          File('native/image_convert/vendor/libwebp/COPYING').readAsStringSync();
      final encodeHeader =
          File('native/image_convert/vendor/libwebp/src/webp/encode.h')
              .readAsStringSync();
      final decodeHeader =
          File('native/image_convert/vendor/libwebp/src/webp/decode.h')
              .readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final cmake = File('windows/runner/CMakeLists.txt').readAsStringSync();
      final readme = File('native/image_convert/README.md').readAsStringSync();

      test('the vendored libwebp stays pinned and licensed', () {
        expect(copying, contains('Google Inc.'));
        expect(codec, contains('WebPEncodeRGB'));
        expect(codec, contains('WebPEncodeLosslessRGB'));
        expect(codec, contains('WebPDecodeRGB'));
        expect(codec, contains('WebPFree'));
        expect(encodeHeader, contains('WebPEncodeRGB'));
        expect(decodeHeader, contains('WebPDecodeRGB'));
      });

      test('the codec table answers through the registry', () {
        expect(header, contains('const Codec* webpTable()'));
        expect(header, contains('int webpCount()'));
        expect(codec, contains('IMGC_FMT_WEBP'));
        expect(codec, contains('libwebp WebP ( vendored )'));
        expect(registry, contains('webpTable()'));
        expect(registry, contains('webpCount()'));
        // the lot 528 moved the AVIF and the JPEG XL lines to their
        // vendored codecs, only the TIFF line keeps its refusal
        expect(core, contains('the TIFF decoder lands with its library'));
        expect(core,
            contains('every encodable format answers its vendored encoder'));
        expect(core, contains('the vendored libwebp answers WebP'));
      });

      test('the smoke proves the real WebP pipeline', () {
        expect(smoke, contains('testWebpCodec'));
        expect(smoke, contains('webpEncodeLosslessRgb'));
        expect(smoke, contains("webp[0] == 'R' && webp[1] == 'I'"));
        expect(smoke, contains('IMGC_ERR_DECODE'));
        expect(smoke, contains('run("testWebpCodec", testWebpCodec);'));
        // lot 527: the real VP8L signature of the spec, the synthetic
        // 0x2E of the lot 512 mirror answered no real encoder
        expect(detect, contains('data[20] == 0x2F'));
        expect(smoke, contains('put8(payload, 0x2F)'));
      });

      test('the CI and the runner keep the vendor proven', () {
        expect(ci, contains("'lot-*'"));
        for (final pin in <String>[
          'native/image_convert/internal/imgc_codec_webp.cpp',
          'gcc -O1 -I native/image_convert/vendor/libwebp',
          'x86_64-w64-mingw32-gcc -O1 -I native/image_convert/vendor/libwebp',
          '@webp.rsp',
          'webp_san_obj',
          'vendor\\libwebp\\*.c',
        ]) {
          expect(ci, contains(pin));
        }
        expect(cmake, contains('imgc_webp_vendor'));
        expect(cmake, contains('vendor/libwebp/*.c'));
        expect(readme, contains('libwebp v1.6.0'));
        expect(readme, contains('lots 512, 513, 527, 528, 530, 531 and 532'));
      });
  });

  group('Lot 528', () {
    // original file: image_convert_lot528_test.dart
    /* Lot 528: the source contracts of the vendored libavif AVIF and
       libjxl JPEG XL codecs. The pins keep the vendors honest: the AVIF
       and JPEG XL encode and decode answer through the codec registry
       behind the vendored libaom, the vendor of libaom reads its own
       cmake in every job of the CI, the files of libavif compile as
       plain C everywhere, the vendor of libjxl reads its own cmake too
       and the runner links the static libraries of the four vendors.
       SPDX-License-Identifier: MIT. */

      final header = File('native/image_convert/internal/imgc_codec_avif.h')
          .readAsStringSync();
      final codec = File('native/image_convert/internal/imgc_codec_avif.cpp')
          .readAsStringSync();
      final registry =
          File('native/image_convert/internal/imgc_codec.cpp').readAsStringSync();
      final core =
          File('native/image_convert/image_convert.cpp').readAsStringSync();
      final smoke =
          File('native/image_convert/image_convert_smoke.cpp').readAsStringSync();
      final avifLicense =
          File('native/image_convert/vendor/libavif/LICENSE').readAsStringSync();
      final aomLicense =
          File('native/image_convert/vendor/libaom/LICENSE').readAsStringSync();
      final aomPatents =
          File('native/image_convert/vendor/libaom/PATENTS').readAsStringSync();
      final aomCmake =
          File('native/image_convert/vendor/libaom/CMakeLists.txt')
              .readAsStringSync();
      final yuvLicense =
          File('native/image_convert/vendor/libyuv/LICENSE').readAsStringSync();
      final jxlHeader = File('native/image_convert/internal/imgc_codec_jxl.h')
          .readAsStringSync();
      final jxlCodec = File('native/image_convert/internal/imgc_codec_jxl.cpp')
          .readAsStringSync();
      final jxlLicense =
          File('native/image_convert/vendor/libjxl/LICENSE').readAsStringSync();
      final jxlPatents =
          File('native/image_convert/vendor/libjxl/PATENTS').readAsStringSync();
      final brotliLicense = File(
              'native/image_convert/vendor/libjxl/third_party/brotli/LICENSE')
          .readAsStringSync();
      final highwayLicense = File(
              'native/image_convert/vendor/libjxl/third_party/highway/LICENSE')
          .readAsStringSync();
      final skcmsLicense = File(
              'native/image_convert/vendor/libjxl/third_party/skcms/LICENSE')
          .readAsStringSync();
      final jxlCmake = File('native/image_convert/vendor/libjxl/CMakeLists.txt')
          .readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final cmake = File('windows/runner/CMakeLists.txt').readAsStringSync();
      final readme = File('native/image_convert/README.md').readAsStringSync();

      test('the vendored libavif, libaom, libyuv and libjxl stay licensed', () {
        expect(avifLicense, contains('Copyright 2019 Joe Drago'));
        expect(aomLicense, contains('Alliance for Open Media'));
        expect(aomPatents, contains('Alliance for Open Media Patent License 1.0'));
        expect(yuvLicense, contains('Copyright 2011 The LibYuv Project Authors'));
        expect(jxlLicense, contains('Copyright (c) the JPEG XL Project Authors'));
        expect(jxlPatents, contains('Additional IP Rights Grant'));
        expect(brotliLicense, contains('Brotli Authors'));
        expect(highwayLicense, contains('Apache License'));
        expect(skcmsLicense, contains('Google Inc.'));
      });

      test('the codec table answers through the registry', () {
        expect(header, contains('const Codec* avifTable()'));
        expect(header, contains('int avifCount()'));
        expect(codec, contains('IMGC_FMT_AVIF'));
        expect(codec, contains('libavif AVIF ( vendored )'));
        expect(codec, contains('avifDecoderSetIOMemory'));
        expect(codec, contains('avifEncoderWrite'));
        expect(codec, contains('AVIF_MATRIX_COEFFICIENTS_IDENTITY'));
        expect(registry, contains('avifTable()'));
        expect(registry, contains('avifCount()'));
        // the lot 528 moved the AVIF and the JPEG XL lines to their
        // vendored codecs, only the TIFF line keeps its refusal
        expect(core, contains('the TIFF decoder lands with its library'));
        expect(core,
            contains('every encodable format answers its vendored encoder'));
        expect(core, contains('the vendored libavif answers AVIF'));
        expect(core, contains('the vendored libjxl answers JPEG XL'));
        expect(core, contains('the TIFF library follows'));
        // the dimensions of the AVIF ride the SHORT_BUFFER probe of its
        // codec, the decode reads them BEFORE any allocation
        expect(core, contains('the dimensions of AVIF ride inside its codec'));
      });

      test('the JPEG XL codec table answers through the registry', () {
        expect(jxlHeader, contains('const Codec* jxlTable()'));
        expect(jxlHeader, contains('int jxlCount()'));
        expect(jxlCodec, contains('IMGC_FMT_JXL'));
        expect(jxlCodec, contains('libjxl JPEG XL ( vendored )'));
        expect(jxlCodec, contains('JxlDecoderSetImageOutBuffer'));
        expect(jxlCodec, contains('JxlEncoderProcessOutput'));
        expect(jxlCodec, contains('JxlEncoderSetFrameLossless'));
        expect(jxlCodec, contains('JxlColorEncodingSetToSRGB'));
        expect(registry, contains('jxlTable()'));
        expect(registry, contains('jxlCount()'));
      });

      test('the smoke proves the real AVIF pipeline', () {
        expect(smoke, contains('testAvifCodec'));
        expect(smoke, contains("avif[4] == 'f' && avif[5] == 't'"));
        expect(smoke, contains('params.targetFormat = IMGC_FMT_JXL;'));
        expect(smoke, contains('params.targetFormat = IMGC_FMT_AVIF;'));
        expect(smoke, contains('IMGC_ERR_DECODE'));
      });

      test('the smoke proves the real JPEG XL pipeline', () {
        expect(smoke, contains('testJxlCodec'));
        expect(smoke, contains("jxl[0] == 0xFF && jxl[1] == 0x0A"));
        expect(smoke, contains('params.targetFormat = IMGC_FMT_JXL;'));
        expect(smoke, contains('run("testJxlCodec", testJxlCodec);'));
        expect(smoke, contains('IMGC_ERR_DECODE'));
      });

      test('the CI and the runner keep the vendor proven', () {
        expect(ci, contains("'lot-*'"));
        for (final pin in <String>[
          'cmake -S native/image_convert/vendor/libaom -B aom_build',
          'aom_win_build',
          'aom_san_build',
          'native/image_convert/internal/imgc_codec_avif.cpp',
          '-DAVIF_CODEC_AOM_ENCODE=1',
          'avif_obj/*.o',
          'avif_win_obj/*.o',
          'avif_san_obj/*.o',
          'aom_build/libaom.a',
          'AVIF_CODEC_AOM=1',
          'if not exist aom_build\\aom.lib',
          'copy /y aom_build\\aom.lib libaom.lib',
          'libaom.lib jxl_build\\lib\\jxl.lib jxl_build\\lib\\jxl_cms.lib',
          'jxl_build\\third_party\\highway\\hwy.lib jxl_build\\third_party\\brotli\\brotlienc.lib',
          '/Fe:imgc_smoke.exe',
          '/Fe:imgc_check.dll',
          '-DCMAKE_CXX_COMPILER=x86_64-w64-mingw32-g++',
          '@avif.rsp',
          'AOM_TARGET_CPU=generic',
          'CMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded',
          'CONFIG_LIBYUV=0',
          'yuv_obj/*.o',
          'yuv_win_obj/*.o',
          'yuv_san_obj/*.o',
          '@yuv.rsp',
          'cmake -S native/image_convert/vendor/libjxl -B jxl_build',
          'jxl_win_build',
          'jxl_san_build',
          'jxl_build/lib/libjxl.a',
          'libhwy.a',
          '--target jxl',
          'JPEGXL_ENABLE_SKCMS=ON',
          'native/image_convert/internal/imgc_codec_jxl.cpp',
          'jxl_build\\lib\\jxl.lib',
          'brotlienc.lib',
          '--parallel 2 --target jxl',
          '/DJXL_STATIC_DEFINE',
          '-DJXL_STATIC_DEFINE',
        ]) {
          expect(ci, contains(pin));
        }
        expect(cmake, contains('imgc_avif_vendor'));
        expect(cmake, contains('vendor/libavif/src/*.c'));
        expect(cmake, contains('AOM_TARGET_CPU "generic"'));
        expect(cmake, contains('CONFIG_LIBYUV "0"'));
        expect(cmake, contains('AVIF_CODEC_AOM=1'));
        expect(aomCmake,
            contains('if(EXISTS "\${AOM_ROOT}/test/test.cmake")'));
        expect(cmake, contains('imgc_yuv_vendor'));
        expect(cmake, contains('vendor/libyuv/source/*.cc'));
        expect(cmake,
            contains('add_subdirectory("\${CMAKE_SOURCE_DIR}/../native/image_convert/vendor/libaom"'));
        expect(cmake,
            contains('add_subdirectory("\${CMAKE_SOURCE_DIR}/../native/image_convert/vendor/libjxl"'));
        expect(cmake, contains('imgc_codec_jxl.cpp'));
        expect(cmake,
            contains('jxl jxl_cms hwy brotlienc brotlidec brotlicommon'));
        expect(cmake, contains('JPEGXL_ENABLE_SKCMS ON'));
        expect(jxlCmake,
            contains('if(EXISTS "\${CMAKE_CURRENT_SOURCE_DIR}/tools/CMakeLists.txt")'));
        expect(readme, contains('libavif v1.4.2'));
        expect(readme, contains('libyuv 1994'));
        expect(readme, contains('libjxl 0.13.0'));
        expect(readme, contains('The JPEG XL route of the lot 528'));
        expect(readme, contains('lots 512, 513, 527, 528, 530, 531 and 532'));
      });
  });

  group('Lot 529', () {
    // original file: image_convert_lot529_test.dart
    /* Lot 529: the source contracts of the Windows 10 floor of the runner.
       The pins keep the build honest: the cmake of the vendored libaom
       writes its Windows flags into the global cache flag variables, the
       Windows 7 floor hides the AppContainer of the sandbox and the runner
       stops compiling, the tokens of the vendor ride out of the cache, the
       runner flags come back after the vendor and its C additions ride
       again on the targets of the aom build alone, the app never targets
       anything older than Windows 10 and the install rules of the vendors
       stage below a folder of the build tree instead of the bundle.
       SPDX-License-Identifier: MIT. */

      final runner = File('windows/runner/CMakeLists.txt').readAsStringSync();
      final root = File('windows/CMakeLists.txt').readAsStringSync();

      test('the vendor tokens ride out of the cache flags', () {
        expect(
            runner,
            contains(
                r'list(FILTER _imgc_flag_vars INCLUDE REGEX "^CMAKE_(C|CXX)_FLAGS")'));
        expect(runner, contains('the configures before this lot let the vendor'));
        // the polluting set of the aom_configure of the vendor
        for (final pin in <String>[
          r'"-D_WIN32_WINNT=0x0601"',
          r'"-D_CRT_SECURE_NO_WARNINGS"',
          r'"/std:c11"',
          r'"/std:c++17"',
          r'"/W3"',
          r'"/wd4996"',
          r'"/MP"',
        ]) {
          expect(runner, contains(pin));
        }
        expect(
            runner,
            contains(
                r'string(REPLACE "${_imgc_junk}" "" _imgc_clean "${${_imgc_flag_var}}")'));
        expect(runner,
            contains(r'set(${_imgc_flag_var} "${_imgc_clean}" CACHE STRING "" FORCE)'));
      });

      test('the runner flags come back after the vendor', () {
        expect(
            runner,
            contains(
                r'add_subdirectory("${CMAKE_SOURCE_DIR}/../native/image_convert/vendor/libaom"'));
        expect(runner,
            contains(r'set(_imgc_flag_saved_${_imgc_flag_var} "${${_imgc_flag_var}}")'));
        expect(
            runner,
            contains(
                r'set(${_imgc_flag_var} "${_imgc_flag_was}" CACHE STRING "" FORCE)'));
        expect(runner, contains(r'get_directory_property(_imgc_aom_targets'));
        // the C additions of the vendor ride on the compiling targets of the
        // aom build alone, never on the runner, never on the custom targets
        expect(
            runner,
            contains(
                r'^(STATIC_LIBRARY|OBJECT_LIBRARY|SHARED_LIBRARY|MODULE_LIBRARY|EXECUTABLE)$'));
        expect(
            runner,
            contains(
                r'target_compile_options(${_imgc_aom_target} PRIVATE ${_imgc_aom_c_flags})'));
        // the vendor remembers its flags in its own AOM_C_FLAGS cache and
        // never re-adds them, the exact list rides on the aom build alone
        expect(runner, contains(r'set(_imgc_aom_c_flags'));
        expect(runner, contains('never re-adds them on the configures that follow'));
      });

      test('the app never targets anything older than Windows 10', () {
        expect(
            runner,
            contains(
                r'target_compile_definitions(${BINARY_NAME} PRIVATE "_WIN32_WINNT=0x0A00" "WINVER=0x0A00")'));
      });

      test('the vendors stage their install rules below the build tree', () {
        // the vendors never install into the bundle: the staging pair of
        // the root points the fallback prefix of the install scripts at a
        // quarantine folder ( the builtin skip of CMake proved a no-op on a
        // subdirectory scope here, the fix rides the vendor: the docs of
        // the brotli are whole again, its unguarded man rule finds its
        // pages )
        expect(runner, contains('proved a no-op on a subdirectory scope here'));
        expect(runner, contains('the docs of the vendored brotli are whole again'));
        expect(root, contains('the vendors of the codecs under the runner'));
        expect(root,
            contains(r'set(CMAKE_INSTALL_PREFIX "${BUILD_BUNDLE_DIR}" CACHE PATH "" FORCE)'));
        expect(
            root,
            contains(r'set(CMAKE_INSTALL_PREFIX "${CMAKE_BINARY_DIR}/imgc_vendor_stage" CACHE PATH "" FORCE)'));
        // the raw bundle prefix cannot name a folder on Windows at install
        // time, the vendors never write into the bundle
        expect(root,
            contains('folder on Windows at install time ( the angle brackets )'));
        expect(root, contains('imgc_vendor_stage'));
        // Brotli reincludes GNUInstallDirs in its own directory scope.
        final brotliCMake = File(
                'native/image_convert/vendor/libjxl/third_party/brotli/CMakeLists.txt')
            .readAsStringSync();
        expect(
            brotliCMake.indexOf('include(GNUInstallDirs)'),
            lessThan(brotliCMake.indexOf('set(CMAKE_INSTALL_FULL_MANDIR')));
        expect(
            brotliCMake,
            contains(
                r'"${CMAKE_BINARY_DIR}/imgc_vendor_stage/share/man")'));
        // the brotli cmake installs four man pages through an unguarded
        // rule, the docs ride the vendor again since this lot
        for (final page in <String>[
          'constants.h.3',
          'decode.h.3',
          'encode.h.3',
          'types.h.3',
        ]) {
          expect(
              File('native/image_convert/vendor/libjxl/third_party/brotli/docs/'
                      '$page')
                  .existsSync(),
              isTrue);
        }
      });
  });

  group('Lot 530', () {
    // original file: image_convert_lot530_test.dart
    /* Lot 530: the plan twins and the fixed error buffer. The capacity
       of every encode answers BEFORE the pixels, the facade allocates
       once, the double walk of the capacity probe retires. The error
       road of the native core never allocates either: the message lives
       in a fixed thread_local buffer, a long message truncates instead
       of throwing. */

      final header = File('native/image_convert/image_convert.h')
          .readAsStringSync();
      final core = File('native/image_convert/image_convert.cpp')
          .readAsStringSync();
      final smoke = File('native/image_convert/image_convert_smoke.cpp')
          .readAsStringSync();
      final facade = File('lib/image_convert/image_convert_client.dart')
          .readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the ABI answers the plan twins', () {
        expect(header, contains('IMGC_EXPORT int imgc_convert_plan('));
        expect(header, contains('IMGC_EXPORT int imgc_encode_rgb_plan('));
        expect(core, contains('imgc_convert_plan: the bomb guards refuse the image'));
        expect(core, contains('imgc_encode_rgb_plan: the bomb guards refuse the'));
      });

      test('the native error buffer stays fixed and noexcept', () {
        expect(core, contains('thread_local char g_lastError[256]'));
        expect(core, contains('void setError(const char* message) noexcept'));
        expect(core, contains('IMGC_EXPORT const char* imgc_last_error(void) noexcept'));
      });

      test('the smoke proves the plan twins', () {
        expect(smoke, contains('static void testConvertPlan()'));
        expect(smoke, contains('static void testEncodePlan()'));
        expect(smoke, contains('run("testConvertPlan", testConvertPlan);'));
        expect(smoke, contains('run("testEncodePlan", testEncodePlan);'));
      });

      test('the facade binds the plan twins', () {
        for (final pin in <String>[
          "lib.lookupFunction<_ConvertPlanC, _ConvertPlanD>('imgc_convert_plan')",
          "lib.lookupFunction<_EncodePlanC, _EncodePlanD>('imgc_encode_rgb_plan')",
          'ImageConvertPlan convertPlan(',
          'ImageEncodePlan encodePlan(',
          'class ImageConvertPlan {',
          'class ImageEncodePlan {',
          'final plan = convertPlan(bytes, request);',
          'final plan = encodePlan(rgb, width, height, request);',
          'final plan = resizePlan(pixels.width, pixels.height, request);',
          'the native convert plan answered',
          'the native encode plan answered',
        ]) {
          expect(facade, contains(pin));
        }
      });

      test('the CI keeps the lot proven', () {
        expect(ci, contains("'lot-*'"));
        expect(ci, contains('imgc_convert_plan'));
        expect(ci, contains('imgc_encode_rgb_plan'));
      });
  });

  group('Lot 531 metadata raw road', () {
    final header =
        File('native/image_convert/image_convert.h').readAsStringSync();
    final core =
        File('native/image_convert/image_convert.cpp').readAsStringSync();
    final smoke =
        File('native/image_convert/image_convert_smoke.cpp').readAsStringSync();
    final facade =
        File('lib/image_convert/image_convert_client.dart').readAsStringSync();
    final worker =
        File('lib/core/os_sandbox/image_worker_main.dart').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();

    test('the ABI answers the metadata injection after a raw encode', () {
      expect(header, contains('IMGC_EXPORT int imgc_inject_jpeg_metadata('));
      expect(core, contains('imgc_inject_jpeg_metadata: both buffers answer'));
      expect(core, contains('scaleMetadataResolution'));
    });

    test('the smoke proves explicit resize and budget fit', () {
      expect(smoke, contains('static void testMetadataRawRoad()'));
      expect(smoke, contains('run("testMetadataRawRoad", testMetadataRawRoad);'));
    });

    test('the facade binds the injection export', () {
      expect(
          facade, contains('lookupFunction<_InjectMetadataC, _InjectMetadataD>'));
      expect(facade, contains("'imgc_inject_jpeg_metadata'"));
      expect(facade, contains('Uint8List injectJpegMetadata('));
    });

    test('the worker reapplies the policy only on its raw roads', () {
      expect(worker, contains('resizeMode != imgcResizeNone || headerOver'));
      expect(worker, contains('info.format == imgcFmtJpeg'));
      expect(worker, contains('targetFormat == imgcFmtJpeg'));
      expect(
          worker, contains('client.injectJpegMetadata(out, bytes, keepIcc: true)'));
    });

    test('the CI keeps the new export proven', () {
      expect(ci, contains('imgc_inject_jpeg_metadata'));
    });
  });

  group('Lot 532 PNG metadata and compression', () {
    final header =
        File('native/image_convert/image_convert.h').readAsStringSync();
    final core =
        File('native/image_convert/image_convert.cpp').readAsStringSync();
    final meta =
        File('native/image_convert/internal/imgc_meta.cpp').readAsStringSync();
    final stb =
        File('native/image_convert/internal/imgc_stb.cpp').readAsStringSync();
    final smoke =
        File('native/image_convert/image_convert_smoke.cpp').readAsStringSync();
    final facade =
        File('lib/image_convert/image_convert_client.dart').readAsStringSync();
    final worker =
        File('lib/core/os_sandbox/image_worker_main.dart').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final cmake =
        File('windows/runner/CMakeLists.txt').readAsStringSync();

    test('the ABI answers PNG metadata injection after a raw encode', () {
      expect(header, contains('IMGC_EXPORT int imgc_inject_png_metadata('));
      expect(core, contains('imgc_inject_png_metadata: the target answers'));
      expect(core, contains('buildPngMetadataChunks'));
    });

    test('the PNG chunks keep ICC, resolution and rights', () {
      expect(meta, contains('appendPngChunk(out, "iCCP"'));
      expect(meta, contains('appendPngChunk(out, "pHYs"'));
      expect(meta, contains('appendPngChunk(out, "eXIf"'));
      expect(meta, contains('mz_crc32'));
      expect(stb, contains('#define STBIW_ZLIB_COMPRESS imgcMinizCompress'));
      expect(stb, contains('stbi_write_png_compression_level = 9'));
    });

    test('the smoke proves the PNG raw road', () {
      expect(smoke, contains('static void testMetadataPngRoad()'));
      expect(smoke, contains('run("testMetadataPngRoad", testMetadataPngRoad);'));
    });

    test('the facade and the worker bind the PNG road', () {
      expect(facade, contains("'imgc_inject_png_metadata'"));
      expect(facade, contains('Uint8List injectPngMetadata('));
      expect(worker, contains('targetFormat == imgcFmtPng'));
      expect(
          worker, contains('client.injectPngMetadata(out, bytes, keepIcc: true)'));
    });

    test('every native build compiles miniz as C', () {
      expect(ci, contains('imgc_inject_png_metadata'));
      expect(ci, contains('imgc_miniz.c'));
      expect(ci, contains('imgc_miniz.o'));
      expect(cmake, contains('imgc_miniz.c'));
      expect(cmake, contains('project(runner LANGUAGES C CXX)'));
    });
  });
}

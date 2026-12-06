import 'dart:ffi';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/pdf_pages_model.dart'
    show bgraToJpeg;
import 'package:lestang_outils/pdf_editor/render_worker/page_type_repair.dart'
    show repairPageTypeStrings;
import 'package:pdfrx/pdfrx.dart';

/* lot 254: pdfium refuses the page 1 of SV25-FR (1)-annote.pdf, the
   file PDF-XChange rewrote. The first bisect walk cleared the four
   annotations: even the page stripped of every annot fails both
   ways. The second walk cleared the contents and the resources
   too and read the broken page at the DEFAULT size of pdfium
   ( 612x792 ): pdfium REJECTS the whole page dictionary. The third
   walk adds one field family at a time back to the working page
   ( boxes, /Group by ref, /Group inline, /Type as a literal
   string, PieceInfo with its UTF-16 strings, /Tabs and /Thumb,
   an empty /Annots ): the family that breaks the render names
   the culprit. The fourth walk re-runs the isolation with a
   clean generator and proves the repair: the full PXC dict with
   the 23 annotations, its /Type repaired to the /Page name -> if
   that renders, the app rescues foreign files with a one-line
   incremental update. The last check runs the repair of the lot
   255, the production code itself, on the broken original:
   repaired-v0 must render WITH its annotations. The controls
   ride the same file: its pages 2 and 3,
   and the page 1 of the original SV25-FR (1).pdf, the file before
   the rewrite of PDF-XChange. The updates ride the tails of
   build/pdfium-bisect/tails, the jpegs of the renders land in
   build/pdfium-bisect/out. */

const source = r'C:\Users\olivl\Downloads\SV25-FR (1)-annoté.pdf';
const sourceOriginal = r'C:\Users\olivl\Downloads\SV25-FR (1).pdf';

const tails = <(String, String)>[
  ('w3-contents-resources', 'w3-contents-resources.tail'),
  ('y3-type-string', 'y3-type-string.tail'),
  ('y1-boxes', 'y1-boxes.tail'),
  ('y2-group', 'y2-group.tail'),
  ('y4-pieceinfo', 'y4-pieceinfo.tail'),
  ('y5-thumb-tabs', 'y5-thumb-tabs.tail'),
  ('y6-annots-empty', 'y6-annots-empty.tail'),
  ('y7-full-fixed', 'y7-full-fixed.tail'),
  ('y8-full-fixed-annots', 'y8-full-fixed-annots.tail'),
  ('y9-full-string-annots', 'y9-full-string-annots.tail'),
];

void main() {
  test('bisect the page body pdfium refuses', () async {
    /* lot 257: the pdfium modules answer from the folder of the
       last build of windows, the bisect walks the machine of the
       author alone: the runner of linux keeps its silence */
    if (!Platform.isWindows) {
      // ignore: avoid_print
      print('bisect skipped: the pdfium modules speak windows');
      return;
    }
    final root = Directory.current.path;
    /* lot 254: the init of pdfrx asks path_provider its temp folder,
       the plugin channel of flutter test answers nothing without a
       mock: a real folder of the build answers in its place */
    final tmp = Directory('$root\\build\\pdfium-bisect\\tmp')
      ..createSync(recursive: true);
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (call) async => tmp.path);
    final debug = '$root\\build\\windows\\x64\\runner\\Debug';
    /* flutter test runs from dart.exe of the sdk, the dlls of the
       app answer from the folder of the last build: the plain open
       pins the modules by their name, the loader of pdfrx finds
       them in place */
    try {
      DynamicLibrary.open('$debug\\pdfrx_pdfium_gate.dll');
    } catch (e) {
      // ignore: avoid_print
      print('gate dll: $e');
    }
    DynamicLibrary.open('$debug\\pdfium.dll');
    await pdfrxFlutterInitialize();
    final out = Directory('$root\\build\\pdfium-bisect\\out')
      ..createSync(recursive: true);
    final pdfs = Directory('$root\\build\\pdfium-bisect\\pdfs')
      ..createSync(recursive: true);

    /* the controls: the neighbors of the broken page in the same
       file prove the pipeline, the page 1 of the file before the
       rewrite of PDF-XChange measures the damage of the rewrite */
    final src = File(source);
    if (!src.existsSync()) {
      // ignore: avoid_print
      print('bisect skipped: $source is missing');
      return;
    }
    await probe(out, pdfs, src.path, 'v0-original', [0, 1, 2]);
    final orig = File(sourceOriginal);
    if (orig.existsSync()) {
      await probe(out, pdfs, orig.path, 'orig-page1', [0]);
    } else {
      // ignore: avoid_print
      print('orig-page1: MISSING $sourceOriginal');
    }
    /* the repair of the lot 255 walks the broken original through
       the production code: the answer must render WITH its
       annotations, this is the end-to-end proof on the real
       file */
    final fixed = repairPageTypeStrings(src.readAsBytesSync());
    if (fixed == null) {
      // ignore: avoid_print
      print('repaired-v0: the repair answered null');
    } else {
      final fixedPath = '${pdfs.path}\\repaired-v0.pdf';
      File(fixedPath).writeAsBytesSync(fixed);
      await probe(out, pdfs, fixedPath, 'repaired-v0', [0]);
    }

    for (final (name, tail) in tails) {
      final path = '${pdfs.path}\\$name.pdf';
      src.copySync(path);
      final raf = File(path).openSync(mode: FileMode.append);
      raf.writeFromSync(File('$root\\build\\pdfium-bisect\\tails\\$tail')
          .readAsBytesSync());
      raf.closeSync();
      try {
        await probe(out, pdfs, path, name, [0]);
      } catch (e) {
        // ignore: avoid_print
        print('$name: FAILED $e');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 15)));
}

/* walks the pages ( zero-based indices ) of one file and reports
   the verdict of the render, with then without the annotations */
Future<void> probe(Directory out, Directory pdfs, String path, String name,
    List<int> pages) async {
  final doc = await PdfDocument.openFile(path);
  for (final i in pages) {
    final p = doc.pages[i];
    const w = 700.0;
    final h = p.height * w / p.width;
    final tag = pages.length > 1 ? '$name-page${i + 1}' : name;
    final withAnnots = await p.render(
        fullWidth: w,
        fullHeight: h,
        annotationRenderingMode:
            PdfAnnotationRenderingMode.annotationAndForms);
    String verdict;
    if (withAnnots != null) {
      verdict = 'RENDERS with annotations';
      save(out, tag, 'with', withAnnots);
    } else {
      final bare = await p.render(
          fullWidth: w,
          fullHeight: h,
          annotationRenderingMode: PdfAnnotationRenderingMode.none);
      verdict = bare != null
          ? 'FAILS with annotations, renders without them'
          : 'FAILS both ways';
      if (bare != null) save(out, tag, 'without', bare);
    }
    // ignore: avoid_print
    print('$tag ${p.width}x${p.height}: $verdict');
  }
  await doc.dispose();
}

void save(Directory out, String name, String tag, PdfImage image) {
  final jpeg = bgraToJpeg((image.pixels, image.width, image.height, 80));
  image.dispose();
  if (jpeg != null) {
    File('${out.path}\\$name-$tag.jpg').writeAsBytesSync(jpeg);
  }
}

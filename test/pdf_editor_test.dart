/* Lot 582: the pdf_editor family walks one file. Every original
   file keeps its header, its tests and its assertions
   verbatim below; its top-level declarations walk the
   top level of this file ( the lesson of the lot 581: a
   const demoted to a local of a closure reddens the
   analyze ), a colliding name walks the prefix of the
   original lot of its file. The ceiling pin of the
   living comment walks here too (29 sources, 311-582).
    */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/pdf_editor.dart';
import 'package:lestang_outils/pdf_editor/ui/dialogs/close_confirm.dart';
import 'dart:io';
import 'package:lestang_outils/pdf_editor/io/draft_files.dart';
import 'package:lestang_outils/pdf_editor/io/edit_temp_files.dart';
import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:lestang_outils/pdf_editor/io/export_tasks.dart';
import 'package:lestang_outils/pdf_editor/model/marks_store.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_mark_annots.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart';
import 'package:lestang_outils/pdf_editor/ui/dialogs/color_palette_dialog.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'package:lestang_outils/pdf_editor/model/mark_defaults.dart';
import 'dart:convert';
import 'package:lestang_outils/pdf_editor/model/pdf_annot_meta.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart';
import 'package:lestang_outils/pdf_editor/model/mark_runs.dart';
import 'package:lestang_outils/pdf_editor/model/pages_store.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/side_rail.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/thumbnails_panel.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/number_field.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/zoom_control.dart';
import 'package:crypto/crypto.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_assets.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_dict.dart';
import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride;
import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart';
import 'package:lestang_outils/pdf_editor/ui/viewer/ocr_text_layer.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_machine.dart';
import 'dart:async';
import 'package:fake_async/fake_async.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_pool.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_worker_protocol.dart';
import 'dart:ffi' as ffi;
import 'package:lestang_outils/pdf_editor/ocr/ocr_native.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/format/format_buttons.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/format/format_tab.dart';
import 'package:lestang_outils/pdf_editor/model/page_undo_stack.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/bookmarks_panel.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/comment_row.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/comments_panel.dart';
import 'package:lestang_outils/pdf_editor/ui/viewer/pdf_viewer.dart';
import 'package:lestang_outils/pdf_format/pdf_pages_model.dart';
import 'package:lestang_outils/pdf_editor/model/editor_signals.dart';
import 'package:lestang_outils/pdf_editor/ui/doctabs/doc_tabs.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/ink_badge.dart';
import 'package:lestang_outils/pdf_editor/ui/shell/pdf_editor_shell.dart';
import 'package:lestang_outils/pdf_editor/model/side_buttons.dart';
import 'package:lestang_outils/pdf_editor/model/signature_status.dart';

// original file: pdf_editor_backstage_test.dart ( declarations hoisted, lot 582 )
class _FakeActions implements PdfEditorActions {
  final calls = <String>[];

  @override
  Future<void> open() async => calls.add('open');

  @override
  Future<void> openPath(String path) async => calls.add('openPath:$path');

  @override
  void forgetRecent(String path) => calls.add('forgetRecent:$path');

  @override
  Future<void> save() async => calls.add('save');

  @override
  Future<void> saveAs() async => calls.add('saveAs');

  @override
  Future<void> share() async => calls.add('share');

  @override
  Future<void> printDocument() async => calls.add('print');

  @override
  Future<void> optimize() async => calls.add('optimize');

  @override
  Future<void> makeDefault() async => calls.add('makeDefault');

  @override
  Future<void> openTools() async => calls.add('openTools');

  @override
  Future<void> closeDocument() async => calls.add('close');

  @override
  void toggleSelectAll() {}

  @override
  void togglePageSelect(int page) {}
  @override
  void selectPageTile(int page) {}
  @override
  void movePage(int from, int to) {}

  @override
  Future<void> insertBlank() async {}

  @override
  Future<void> insertPdf() async {}

  @override
  void toggleSearch() {}

  @override
  void toggleOutline() {}

  @override
  void cycleViewMode() {}

  @override
  void toggleRail() {}

  @override
  void showHistory() {}

  @override
  void showDocInfo() {}

  @override
  void showDiagnostics() {}

  @override
  Future<void> exportOriginal() async {}

  @override
  Future<void> exportAnnotated() async {}

  @override
  Future<void> exportCompressed() async {}

  @override
  Future<void> exportPdfa() async {}

  @override
  Future<void> exportJpeg() async {}

  @override
  void undoMark() {}

  @override
  void redoMark() {}

  @override
  void setDpi(int dpi) {}

  @override
  void setQuality(int quality) {}

  @override
  String get authorName => 'Test';

  @override
  void setAuthor(String name) {}

  @override
  void runCommand(String command) {}

  @override
  void minimizeWindow() {}

  @override
  void maximizeOrRestoreWindow() {}

  @override
  void closeWindow() {}

  @override
  void setZoomPercent(double percent) {}

  @override
  void zoomDelta(double deltaPercent) {}

  @override
  void goToPage(int page) {}

  @override
  void stepPage(int delta) {}

  @override
  void setLayoutMode(int mode) {}

  @override
  void fitWidth() {}

  @override
  void fitHeight() {}

  @override
  void toggleTheme() {}

  @override
  void setInterfaceLang(String lang) {}
}

PdfEditorViewState _state() => const PdfEditorViewState(
      busy: false,
      hasDocument: false,
      documentPath: null,
      pageCount: 0,
      selectedCount: 0,
      marksCount: 0,
      recentPaths: ['/tmp/rapport-256.pdf'],
      canMakeDefault: false,
      searchOpen: false,
      outlineOpen: false,
      railOpen: false,
      viewMode: 0,
      formatVisible: false,
      dpi: 150,
      quality: 90,
      activeTool: 'select',
      docName: null,
      modified: false,
      zoomPercent: 100,
      currentPage: 0,
      fileSizeLabel: '',
      isProtected: false,
      interfaceLang: 'fr',
    );

// original file: pdf_editor_export_test.dart ( declarations hoisted, lot 582 )
Uint8List tinyJpeg() {
  final im = img.Image(width: 4, height: 4);
  img.fill(im, color: img.ColorRgb8(255, 255, 255));
  return Uint8List.fromList(img.encodeJpg(im, quality: 80));
}

// original file: pdf_editor_marks_test.dart ( declarations hoisted, lot 582 )
/* A one page file with one sticky note in its /Annots array ( the
   same builder as test/pdf_annots_test.dart ). */
Uint8List _onePage() {
  final bodies = <int, String>{
    1: '<< /Type /Catalog /Pages 2 0 R >>',
    2: '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    3: '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] '
        '/Contents 4 0 R /Annots [5 0 R] >>',
    4: '<< /Length 3 >>\nstream\nBT\nendstream',
    5: '<< /Type /Annot /Subtype /Text /Rect [10 10 50 30] '
        '/Contents (old note) /T (Olivier) /F 4 >>',
  };
  var out = '%PDF-1.4\n';
  final offsets = <int, int>{};
  for (final e in bodies.entries) {
    offsets[e.key] = out.length;
    out += '${e.key} 0 obj\n${e.value}\nendobj\n';
  }
  final xrefAt = out.length;
  out += 'xref\n0 6\n0000000000 65535 f \n';
  for (var n = 1; n <= 5; n++) {
    out += '${offsets[n]!.toString().padLeft(10, '0')} 00000 n \n';
  }
  out += 'trailer\n<< /Size 6 /Root 1 0 R >>\n';
  out += 'startxref\n$xrefAt\n%%EOF\n';
  return Uint8List.fromList(latin1.encode(out));
}

// original file: pdf_editor_number_field_test.dart ( declarations hoisted, lot 582 )
class _lot327FakeActions implements PdfEditorActions {
  final calls = <String>[];
  @override
  Future<void> open() async => calls.add('open');
  @override
  Future<void> openPath(String path) async => calls.add('openPath');
  @override
  void forgetRecent(String path) => calls.add('forgetRecent');
  @override
  Future<void> save() async => calls.add('save');
  @override
  Future<void> saveAs() async => calls.add('saveAs');
  @override
  Future<void> share() async => calls.add('share');
  @override
  Future<void> printDocument() async => calls.add('print');
  @override
  Future<void> optimize() async => calls.add('optimize');
  @override
  Future<void> makeDefault() async => calls.add('makeDefault');
  @override
  Future<void> openTools() async => calls.add('tools');
  @override
  Future<void> closeDocument() async => calls.add('close');
  @override
  void toggleSelectAll() => calls.add('selectAll');
  @override
  void togglePageSelect(int page) => calls.add('pageSel:$page');
  @override
  void selectPageTile(int page) => calls.add('tileSel:$page');
  @override
  void movePage(int from, int to) {}
  @override
  Future<void> insertBlank() async => calls.add('insertBlank');
  @override
  Future<void> insertPdf() async => calls.add('insertPdf');
  @override
  void toggleSearch() => calls.add('search');
  @override
  void toggleOutline() => calls.add('outline');
  @override
  void cycleViewMode() => calls.add('viewMode');
  @override
  void toggleRail() => calls.add('rail');
  @override
  void showHistory() => calls.add('history');
  @override
  void showDocInfo() => calls.add('docInfo');
  @override
  void showDiagnostics() => calls.add('diagnostics');
  @override
  Future<void> exportOriginal() async => calls.add('original');
  @override
  Future<void> exportAnnotated() async => calls.add('annotated');
  @override
  Future<void> exportCompressed() async => calls.add('compressed');
  @override
  Future<void> exportPdfa() async => calls.add('pdfa');
  @override
  Future<void> exportJpeg() async => calls.add('jpeg');
  @override
  void undoMark() => calls.add('undo');
  @override
  void redoMark() => calls.add('redo');
  @override
  void setDpi(int dpi) => calls.add('dpi');
  @override
  void setQuality(int quality) => calls.add('quality');
  @override
  String get authorName => 'Test';
  @override
  void setAuthor(String name) => calls.add('author');
  @override
  void runCommand(String command) => calls.add('cmd:$command');
  @override
  void minimizeWindow() => calls.add('min');
  @override
  void maximizeOrRestoreWindow() => calls.add('max');
  @override
  void closeWindow() => calls.add('closeWin');
  @override
  void setZoomPercent(double percent) => calls.add('zoom');
  @override
  void zoomDelta(double deltaPercent) => calls.add('zoomDelta');
  @override
  void goToPage(int page) => calls.add('page:$page');
  @override
  void stepPage(int delta) => calls.add('step:$delta');
  @override
  void setLayoutMode(int mode) => calls.add('layout:$mode');
  @override
  void fitWidth() => calls.add('fitWidth');
  @override
  void fitHeight() => calls.add('fitHeight');
  @override
  void toggleTheme() => calls.add('theme');
  @override
  void setInterfaceLang(String lang) => calls.add('lang:$lang');
}

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

StatusNumberField _field(ValueChanged<int> onApply) =>
    StatusNumberField(
      palette: editorPalette(false),
      width: 34,
      value: '5',
      min: 1,
      max: 9,
      onApply: onApply,
    );

// original file: pdf_editor_ocr_layer_test.dart ( declarations hoisted, lot 582 )
/* The stand-in of the marks overlay: the translucent detector
   of the real overlay, its taps recorded, no pan when the
   select tool walks without a selected mark */
Widget _marksStandIn(List<Offset> taps) => MouseRegion(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTapUp: (d) => taps.add(d.localPosition),
        onDoubleTap: () {},
        child: const SizedBox.expand(),
      ),
    );

/* The page of the viewer: the wrapper keeps its tap, the
   bitmap, the marks overlay and the OCR layer ride the stack
   the screen builds: lot 401 walks the words ABOVE the marks,
   the gate of the layer claims their boxes alone */
Widget _page(OcrTextLayer layer, List<Offset> markTaps) => GestureDetector(
      onTap: () {},
      child: Container(
        width: 595 * 1.2,
        height: 842 * 1.2,
        decoration: const BoxDecoration(color: Colors.white),
        child: ClipRect(
          child: RepaintBoundary(
            child: Stack(children: [
              const Positioned.fill(
                  child: ColoredBox(color: Colors.white)),
              Positioned.fill(child: _marksStandIn(markTaps)),
              Positioned.fill(
                  child: IgnorePointer(
                      ignoring: false, child: layer)),
            ]),
          ),
        ),
      ),
    );

Widget _lot401host(Widget page) => MaterialApp(
      home: Scaffold(
        body: ListView.builder(
          itemCount: 1,
          itemBuilder: (context, i) => Center(child: page),
        ),
      ),
    );

const List<PageOcrWord> _words = [
  PageOcrWord('Facture', 100, 100, 120, 12),
  PageOcrWord('001870', 100, 130, 80, 12),
];

/* The drag walks in steps with a frame between every move:
   the updates of the end edge ride the frames, one jump of
   the pointer never selects */
Future<void> _drag(WidgetTester tester, Offset from,
    Offset step, int count) async {
  final gesture = await tester.startGesture(from,
      kind: PointerDeviceKind.mouse);
  for (var i = 0; i < count; i++) {
    await gesture.moveBy(step);
    await tester.pump();
  }
  await gesture.up();
  await tester.pumpAndSettle();
}

/* The double tap of the stand-in holds the single taps: the
   arena answers after its window, every tap pumps past it */
Future<void> _tap(WidgetTester tester, Offset at) async {
  await tester.tapAt(at, kind: PointerDeviceKind.mouse);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

/* The invariant of the binding wants every debug variable
   unset when the test ends: the override rides inside the
   body, its teardown registers after the postTest of the
   binding and answers before it */
void _platformWindows() {
  debugDefaultTargetPlatformOverride = TargetPlatform.windows;
  addTearDown(() => debugDefaultTargetPlatformOverride = null);
}

// original file: pdf_editor_ocr_pool_test.dart ( declarations hoisted, lot 582 )
const List<OcrWorkerWord> _lot339words = [
  OcrWorkerWord('abc', 0.9, 10, 20, 30, 40),
];

enum _Mode { words, dieMidCall, violateMidCall }

/* One scripted worker: its recognize waits the gate of its id
   when the script holds one, the modes die or violate mid call. */
class _FakePoolWorker implements OcrPoolWorker {
  _FakePoolWorker(this.id, this.gates, this.mode);

  final String id;
  final Map<String, Completer<List<OcrWorkerWord>?>> gates;
  final _Mode mode;
  int disposes = 0;
  @override
  bool dead = false;

  @override
  void Function()? onDied;

  @override
  void Function(String message)? onViolation;

  @override
  Future<bool> startEngine() async => true;

  @override
  Future<List<OcrWorkerWord>?> recognize(Uint8List jpeg) async {
    switch (mode) {
      case _Mode.dieMidCall:
        dead = true;
        onDied?.call();
        return null;
      case _Mode.violateMidCall:
        dead = true;
        onViolation?.call('out of confinement');
        return null;
      case _Mode.words:
        final gate = gates[id];
        if (gate != null) return gate.future;
        return _lot339words;
    }
  }

  @override
  Future<void> dispose() async {
    disposes++;
    dead = true;
  }
}

/* The script of one test: the spawner counts, the gates hold the
   busy workers, the mode of every spawn answers the index, the
   ceiling and the memory veto ride the pool instead of the
   machine. */
class _Script {
  _Script({this.ceiling = 2, this.pressed});

  final int ceiling;

  /// The scripted memory veto of the extra spawns ( lot 342 ):
  /// false keeps the honest spawn policy of the pool.
  final bool Function()? pressed;

  final gates = <String, Completer<List<OcrWorkerWord>?>>{};
  final workers = <_FakePoolWorker>[];
  int spawns = 0;

  OcrWorkerPool build({_Mode Function(int index)? mode}) {
    return OcrWorkerPool(spawn: () async {
      spawns++;
      final w = _FakePoolWorker(
          'w$spawns', gates, mode?.call(spawns) ?? _Mode.words);
      workers.add(w);
      return w;
    }, ceiling: ceiling,
        memoryPressed: pressed ?? () => false);
  }
}

// original file: pdf_editor_ocr_text_test.dart ( declarations hoisted, lot 582 )
OcrWorkerWord _w(String text, double score, int x, int y,
        [int h = 20, int w = 60]) =>
    OcrWorkerWord(text, score, x, y, w, h);

// original file: pdf_editor_opacity_steps_test.dart ( declarations hoisted, lot 582 )
bool _carriesOpacity(String selKind) {
  for (final c in formatTabSpec(selKind).categories) {
    for (final b in c.buttons) {
      if (b.id == 'b_opacity') return true;
    }
  }
  return false;
}

// original file: pdf_editor_page_undo_test.dart ( declarations hoisted, lot 582 )
/* one step of a walk: the marks stay light here, the history
   never reads them, the seat tells the steps apart */
PageSnapshot _snap(String path, {bool temp = true, int current = 1}) =>
    PageSnapshot(
      path: path,
      marks: const [PdfMarkModel(type: PdfMarkType.rect, page: 1)],
      selection: const [false],
      currentPage: current,
      savedMarks: 0,
      modified: false,
      temp: temp,
    );

// original file: pdf_editor_pinch_test.dart ( declarations hoisted, lot 582 )
PdfViewer _stage(Translator tr, void Function(double)? onPinch) =>
    PdfViewer(
      translator: tr,
      dark: false,
      layout: 2,
      zoomPercent: 100,
      pageCount: 3,
      currentPage: 1,
      onPage: (_) {},
      pageOf: (page) => Container(color: Colors.grey),
      onOpen: () {},
      onPinchSettle: onPinch,
    );

Future<void> _pinch(WidgetTester tester, double scale,
    {Offset? endAt}) async {
  final center = tester.getCenter(find.byType(PdfViewer));
  await tester.sendEventToBinding(PointerPanZoomStartEvent(
      pointer: 10, position: center));
  await tester.sendEventToBinding(PointerPanZoomUpdateEvent(
      pointer: 10, position: center, scale: scale, pan: Offset.zero));
  await tester.pump();
  await tester.sendEventToBinding(PointerPanZoomEndEvent(
      pointer: 10, position: endAt ?? center));
  await tester.pump();
}

// original file: pdf_editor_shell_test.dart ( declarations hoisted, lot 582 )
class _lot285FakeActions implements PdfEditorActions {
  final calls = <String>[];
  @override
  Future<void> open() async => calls.add('open');
  @override
  Future<void> openPath(String path) async => calls.add('openPath');
  @override
  void forgetRecent(String path) => calls.add('forgetRecent');
  @override
  Future<void> save() async => calls.add('save');
  @override
  Future<void> saveAs() async => calls.add('saveAs');
  @override
  Future<void> share() async => calls.add('share');
  @override
  Future<void> printDocument() async => calls.add('print');
  @override
  Future<void> optimize() async => calls.add('optimize');
  @override
  Future<void> makeDefault() async => calls.add('makeDefault');
  @override
  Future<void> openTools() async => calls.add('tools');
  @override
  Future<void> closeDocument() async => calls.add('close');
  @override
  void toggleSelectAll() => calls.add('selectAll');

  @override
  void togglePageSelect(int page) => calls.add('pageSel:$page');
  @override
  void selectPageTile(int page) => calls.add('tileSel:$page');
  @override
  void movePage(int from, int to) {}
  @override
  Future<void> insertBlank() async => calls.add('insertBlank');
  @override
  Future<void> insertPdf() async => calls.add('insertPdf');
  @override
  void toggleSearch() => calls.add('search');
  @override
  void toggleOutline() => calls.add('outline');
  @override
  void cycleViewMode() => calls.add('viewMode');
  @override
  void toggleRail() => calls.add('rail');
  @override
  void showHistory() => calls.add('history');
  @override
  void showDocInfo() => calls.add('docInfo');
  @override
  void showDiagnostics() => calls.add('diagnostics');
  @override
  Future<void> exportOriginal() async => calls.add('original');
  @override
  Future<void> exportAnnotated() async => calls.add('annotated');
  @override
  Future<void> exportCompressed() async => calls.add('compressed');
  @override
  Future<void> exportPdfa() async => calls.add('pdfa');
  @override
  Future<void> exportJpeg() async => calls.add('jpeg');
  @override
  void undoMark() => calls.add('undo');
  @override
  void redoMark() => calls.add('redo');
  @override
  void setDpi(int dpi) => calls.add('dpi');
  @override
  void setQuality(int quality) => calls.add('quality');

  @override
  String get authorName => 'Test';

  @override
  void setAuthor(String name) => calls.add('author');
  @override
  void runCommand(String command) => calls.add('cmd:$command');
  @override
  void minimizeWindow() => calls.add('min');
  @override
  void maximizeOrRestoreWindow() => calls.add('max');
  @override
  void closeWindow() => calls.add('closeWin');
  @override
  void setZoomPercent(double percent) => calls.add('zoom');
  @override
  void zoomDelta(double deltaPercent) => calls.add('zoomDelta');
  @override
  void goToPage(int page) => calls.add('page:$page');
  @override
  void stepPage(int delta) => calls.add('step:$delta');
  @override
  void setLayoutMode(int mode) => calls.add('layout:$mode');
  @override
  void fitWidth() => calls.add('fitWidth');
  @override
  void fitHeight() => calls.add('fitHeight');
  @override
  void toggleTheme() => calls.add('theme');
  @override
  void setInterfaceLang(String lang) => calls.add('lang:$lang');
}

PdfEditorViewState _lot285state({required bool hasDoc, double zoom = 100}) =>
    PdfEditorViewState(
      busy: false,
      hasDocument: hasDoc,
      documentPath: hasDoc ? '/tmp/contrat.pdf' : null,
      pageCount: hasDoc ? 3 : 0,
      selectedCount: 0,
      marksCount: 0,
      recentPaths: const [],
      canMakeDefault: false,
      searchOpen: false,
      outlineOpen: false,
      railOpen: true,
      viewMode: 2,
      formatVisible: false,
      dpi: 150,
      quality: 90,
      activeTool: 'select',
      docName: hasDoc ? 'contrat.pdf' : null,
      modified: hasDoc,
      zoomPercent: zoom,
      currentPage: 1,
      fileSizeLabel: hasDoc ? '2.4 Mo' : '',
      isProtected: false,
      interfaceLang: 'fr',
    );

Widget _lot285host(Widget child) => MaterialApp(home: Scaffold(body: child));

Future<void> _wide(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

PdfViewer _viewer(Translator tr, PdfEditorViewState s) => PdfViewer(
      translator: tr,
      dark: false,
      layout: 2,
      zoomPercent: s.zoomPercent,
      pageCount: s.pageCount,
      currentPage: s.currentPage,
      onPage: (_) {},
      pageOf: (page) => Container(key: ValueKey('p$page'), color: Colors.grey),
      onOpen: () {},
    );

// original file: pdf_editor_signature_status_test.dart ( declarations hoisted, lot 582 )
/// One tiny signed PDF: a catalog, one page, one /Sig object whose
/// /ByteRange and hex /Contents ride the dictionary, an /ID pair in
/// the trailer. The offsets of the xref table are computed the way
/// the writers do.
Uint8List _signedPdf() {
  final objs = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [ 3 0 R ] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [ 0 0 612 792 ] >>',
    '<< /Type /Sig /Filter /Adobe.PPKLite '
        '/ByteRange [ 0 20 80 20 ] /Contents <FEEDFACE> >>',
  ];
  final body = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objs.length; i++) {
    offsets.add(body.length);
    body.write('${i + 1} 0 obj ${objs[i]} endobj\n');
  }
  final xrefAt = body.length;
  body.write('xref\n0 5\n0000000000 65535 f \n');
  for (final o in offsets) {
    body.write('${o.toString().padLeft(10, '0')} 00000 n \n');
  }
  body.write('trailer << /Size 5 /Root 1 0 R '
      '/ID [ <0123456789abcdef0123456789abcdef> '
      '<feedfacefeedfacefeedfacefeedface> ] >>\n'
      'startxref\n$xrefAt\n%%EOF\n');
  return Uint8List.fromList(body.toString().codeUnits);
}

/// The /ID pairs of a file, in the order of the trailer chain.
List<List<String>> _idsOf(Uint8List bytes) {
  final text = latin1.decode(bytes);
  return [
    for (final m in RegExp(
            r'/ID \[ <([0-9a-fA-F]+)> <([0-9a-fA-F]+)> \]')
        .allMatches(text))
      [m.group(1)!, m.group(2)!]
  ];
}

void main() {
  group('pdf editor backstage', () {
    // original file: pdf_editor_backstage_test.dart
    /* The backstage of the lot 256 ( the File menu ): the eight
       entries answer, the recent documents list and the details
       column read the picked file, the trailing button of the lot 346
       walks a stale recent out, the close walks the user back,
       and the blank PDF builder writes a file that never lies about
       itself ( the offsets of the xref compute while the objects
       append ).  */
    testWidgets('the eight entries sit in the first column',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final tr = Translator('fr');
      final a = _FakeActions();
      var closed = false;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: FileBackstage(
        translator: tr,
        dark: false,
        state: _state(),
        actions: a,
        onClose: () => closed = true,
      ))));
      expect(find.text(tr.t('pdf-bs-new')), findsOneWidget);
      expect(find.text(tr.t('pdf-bs-open')), findsOneWidget);
      expect(find.text(tr.t('pdf-bs-save')), findsOneWidget);
      expect(find.text(tr.t('pdf-bs-save-as')), findsOneWidget);
      expect(find.text(tr.t('pdf-bs-print')), findsOneWidget);
      expect(find.text(tr.t('pdf-bs-share')), findsOneWidget);
      expect(find.text(tr.t('pdf-bs-optimize')), findsOneWidget);
      expect(find.text(tr.t('pdf-bs-settings')), findsOneWidget);
      expect(find.text(tr.t('pdf-bs-general')), findsOneWidget);
      expect(find.text(tr.t('pdf-bs-info')), findsOneWidget);
      expect(find.text(tr.t('pdf-bs-license')), findsOneWidget);
      expect(find.text(tr.t('pdf-bs-account')), findsOneWidget);
      /* the back arrow walks the user back */
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pump();
      expect(closed, isTrue);
    });

    testWidgets('the recent opens from the details column',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final tr = Translator('fr');
      final a = _FakeActions();
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: FileBackstage(
        translator: tr,
        dark: false,
        state: _state(),
        actions: a,
        onClose: () {},
      ))));
      /* the recent documents column lists the file */
      expect(find.text('rapport-256'), findsOneWidget);
      await tester.tap(find.text('rapport-256'));
      await tester.pump();
      /* the details column shows the folder, the open button fires */
      expect(find.text(tr.t('pdf-file-folder')), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, tr.t('open')));
      await tester.pump();
      expect(a.calls, contains('openPath:/tmp/rapport-256.pdf'));
    });

    testWidgets('the trailing button walks a stale recent out', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final tr = Translator('fr');
      final a = _FakeActions();
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: FileBackstage(
        translator: tr,
        dark: false,
        state: _state(),
        actions: a,
        onClose: () {},
      ))));
      /* the removal button of the row fires the forget, the picked
         recent empties with it */
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pump();
      expect(a.calls, contains('forgetRecent:/tmp/rapport-256.pdf'));
    });

    test('the blank PDF carries a truthful xref', () {
      final bytes = blankPdfBytes();
      final text = String.fromCharCodes(bytes);
      expect(text.startsWith('%PDF-1.4'), isTrue);
      expect(text.contains('/Type /Page'), isTrue);
      expect(text.contains('/MediaBox [0 0 595 842]'), isTrue);
      expect(text.trimRight().endsWith('%%EOF'), isTrue);
      /* startxref points at the xref table */
      final mark = text.lastIndexOf('startxref\n') + 'startxref\n'.length;
      final xrefAt = int.parse(text.substring(mark, text.indexOf('\n', mark)));
      expect(text.substring(xrefAt, xrefAt + 4), 'xref');
      /* the first entry of the table points at the first object */
      final entry = RegExp(r'\n(\d{10}) 00000 n').firstMatch(text)!;
      final objAt = int.parse(entry.group(1)!);
      expect(text.substring(objAt, objAt + 7), '1 0 obj');
    });
  });

  group('pdf editor close confirm', () {
    // original file: pdf_editor_close_confirm_test.dart
    /* Lot 319: the close confirm of a modified tab: the decision is a
       pure function of the flag and the marks, the dialog names the
       document and answers its two buttons, the barrier keeps the tab
       when the user walks away.
        */

    test('the unsaved truth reads the flag and the marks', () {
      expect(docHasUnsavedChanges(marksCount: 3, savedMarks: 3), isFalse);
      expect(docHasUnsavedChanges(marksCount: 3, savedMarks: 2), isTrue);
      expect(
        docHasUnsavedChanges(
          modified: true,
          marksCount: 3,
          savedMarks: 3,
        ),
        isTrue,
      );
    });

    testWidgets('the confirm names the doc and closes on the button',
        (tester) async {
      late Future<bool> asked;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (c) => Center(
              child: FilledButton(
                onPressed: () {
                  asked = showCloseConfirm(c, Translator('en'), 'Doc.pdf');
                },
                child: const Text('ask'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('ask'));
      await tester.pumpAndSettle();
      expect(find.text('Close this tab?'), findsOneWidget);
      expect(find.text('"Doc.pdf" has unsaved changes.'), findsOneWidget);
      await tester.tap(find.text('Close without saving'));
      await tester.pumpAndSettle();
      expect(await asked, isTrue);
    });

    testWidgets('the cancel keeps the tab open', (tester) async {
      late Future<bool> asked;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (c) => Center(
              child: FilledButton(
                onPressed: () {
                  asked = showCloseConfirm(c, Translator('en'), 'Doc.pdf');
                },
                child: const Text('ask'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('ask'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await asked, isFalse);
      expect(find.text('Close this tab?'), findsNothing);
    });
  });

  group('pdf editor draft', () {
    // original file: pdf_editor_draft_test.dart
    /* Lot 321: the automatic draft. The hash answers the same name
       every session, the stale walk reads the clock the caller hands
       ( the pure half of draft_files.dart ), the io half never
       throws, a folder that refuses answers the log door alone.
        */

    test('the hash of the draft name walks the same walk every run', () {
      /* the FNV-1a walk, checked against its published vectors */
      expect(fnv1a32Hex(''), '811c9dc5');
      expect(fnv1a32Hex('a'), 'e40c292c');
      expect(fnv1a32Hex('report.pdf'), '9ba50147');
      expect(fnv1a32Hex('C:/Users/olivier/docs/sv25.pdf'), '9663c42b');
      /* the non latin names of the world answer the same walk */
      expect(fnv1a32Hex('café.pdf'), '43927aac');
      expect(fnv1a32Hex('文档.pdf'), 'f22646c3');
    });

    test('the draft name of a document stays stable and apart', () {
      final a = draftNameOf('/docs/rapport.pdf');
      final b = draftNameOf('/docs/rapport.pdf');
      expect(a, b);
      expect(a.startsWith(kDraftPrefix), isTrue);
      expect(a.endsWith('.pdf'), isTrue);
      /* two documents never share a draft */
      expect(draftNameOf('/docs/rapport.pdf'),
          isNot(draftNameOf('/docs/other.pdf')));
      /* the path and the file answer the same walk */
      expect(draftNameOf('rapport.pdf'), isNot(a));
      /* the folder of the walk answers the injection */
      expect(
          draftPathOf('/docs/rapport.pdf', folder: '/tmp'),
          '/tmp/${draftNameOf('/docs/rapport.pdf')}');
    });

    test('the prefix tells the drafts apart', () {
      expect(isDraftFile('lestang-v2-draft-9663c42b.pdf'), isTrue);
      expect(isDraftFile('rapport.pdf'), isFalse);
      expect(isDraftFile('lestang-v2-edit-1.pdf'), isFalse);
      expect(isDraftFile(''), isFalse);
    });

    test('the stale walk reads the injected clock', () {
      final now = DateTime(2026, 12, 9, 10);
      final fresh = now.subtract(const Duration(hours: 2));
      final old = now.subtract(const Duration(hours: 25));
      /* a young draft stays: its window may still sit behind */
      expect(isStaleDraft('lestang-v2-draft-1.pdf', fresh, now), isFalse);
      /* an old draft walks out with the purge */
      expect(isStaleDraft('lestang-v2-draft-1.pdf', old, now), isTrue);
      /* a foreign file never answers, whatever its age */
      expect(isStaleDraft('rapport.pdf', old, now), isFalse);
      /* the boundary sits at modified plus maxAge */
      expect(
          isStaleDraft('lestang-v2-draft-1.pdf',
              now.subtract(const Duration(hours: 24)), now),
          isTrue);
      expect(
          isStaleDraft('lestang-v2-draft-1.pdf',
              now.subtract(const Duration(hours: 24)),
              now.subtract(const Duration(milliseconds: 1))),
          isFalse);
      /* a custom maxAge answers the same walk */
      expect(
          isStaleDraft('lestang-v2-draft-1.pdf', fresh, now,
              maxAge: const Duration(hours: 1)),
          isTrue);
    });

    test('the io half writes, answers and deletes, never throws', () async {
      final folder = await Directory.systemTemp.createTemp('draft-test');
      addTearDown(() => folder.delete(recursive: true));
      final path = draftPathOf('/docs/rapport.pdf', folder: folder.path);
      expect(await draftExists(path), isFalse);
      await writeDraft(path, [1, 2, 3, 4]);
      expect(await draftExists(path), isTrue);
      expect(await File(path).length(), 4);
      await deleteDraft(path);
      expect(await draftExists(path), isFalse);
      /* a delete of a miss stays silent */
      await deleteDraft(path);
      /* a folder that refuses never throws, the log answers alone */
      await writeDraft('/no/such/folder/x.pdf', [1]);
      expect(await draftExists('/no/such/folder/x.pdf'), isFalse);
    });
  });

  group('pdf editor edit temp', () {
    // original file: pdf_editor_edit_temp_test.dart
    /* Lot 317: the temp files of the page walks. The prefix tells
       them apart, the stale walk reads the clock the caller hands (
       the pure half of edit_temp_files.dart ), the purge walk itself
       needs a live folder, it answers the log door alone.
        */

    test('the prefix tells the temps of the page walks', () {
      expect(isEditTempFile('/tmp/lestang-v2-edit-1765287743210.pdf'),
          isTrue);
      expect(isEditTempFile(r'C:\Temp\lestang-v2-edit-1.pdf'), isTrue);
      expect(isEditTempFile('/tmp/rapport.pdf'), isFalse);
      expect(isEditTempFile('/tmp/lestang-v2-print-1.pdf'), isFalse);
      expect(isEditTempFile(''), isFalse);
    });

    test('the stale walk reads the injected clock', () {
      final now = DateTime(2026, 12, 9, 10);
      final fresh = now.subtract(const Duration(hours: 2));
      final old = now.subtract(const Duration(hours: 25));
      /* a young temp stays: another window of the app may hold it */
      expect(isStaleEditTemp('lestang-v2-edit-1.pdf', fresh, now), isFalse);
      /* an old orphan walks out */
      expect(isStaleEditTemp('lestang-v2-edit-1.pdf', old, now), isTrue);
      /* a foreign file never answers, whatever its age */
      expect(isStaleEditTemp('rapport.pdf', old, now), isFalse);
      /* the boundary sits at modified plus maxAge */
      expect(
          isStaleEditTemp('lestang-v2-edit-1.pdf',
              now.subtract(const Duration(hours: 24)), now),
          isTrue);
      expect(
          isStaleEditTemp('lestang-v2-edit-1.pdf',
              now.subtract(const Duration(hours: 24)),
              now.subtract(const Duration(milliseconds: 1))),
          isFalse);
      /* a custom maxAge answers the same walk */
      expect(
          isStaleEditTemp('lestang-v2-edit-1.pdf', fresh, now,
              maxAge: const Duration(hours: 1)),
          isTrue);
    });
  });

  group('pdf editor export', () {
    // original file: pdf_editor_export_test.dart
    /* Lot 289: the export tasks of the v2 editor: the compressed PDF
       and the PDF/A archive assemble their bytes from the JPEGs of the
       worker and the point sizes of the pages. Pure Dart, no engine.
        */

    test('compressTask assembles a PDF from jpegs and point sizes',
        () async {
      final bytes = await compressTask((
        [tinyJpeg(), tinyJpeg()],
        [
          [595.0, 842.0],
          [842.0, 595.0],
        ],
      ));
      expect(bytes.sublist(0, 5), [0x25, 0x50, 0x44, 0x46, 0x2d]); // %PDF-
      expect(bytes.length, greaterThan(500));
      final text = String.fromCharCodes(bytes);
      expect(text.contains('/Type /Page') || text.contains('/Type/Page'), true);
    });

    test('compressTask tolerates a missing size ( A4 fallback )', () async {
      final bytes = await compressTask(([tinyJpeg()], const []));
      expect(bytes.sublist(0, 5), [0x25, 0x50, 0x44, 0x46, 0x2d]);
    });

    test('pdfaTask assembles a PDF/A archive with its title', () async {
      final bytes = await pdfaTask((
        [tinyJpeg()],
        [
          [595.0, 842.0]
        ],
        'rapport',
      ));
      expect(bytes.sublist(0, 5), [0x25, 0x50, 0x44, 0x46, 0x2d]);
      final text = String.fromCharCodes(bytes);
      expect(text.contains('rapport'), true);
      expect(text.contains('/DCTDecode'), true);
    });
  });

  group('pdf editor format actions', () {
    // original file: pdf_editor_format_actions_test.dart
    /* Lot 358: the format buttons of the strip act for real: the
       justification, the line spacing and the colours of the
       marks, their /Q /DS /IC export and their read back, the
       palette hands its swatch. Pure walks.
        */

    test('the copies keep align, lineSpacing and fillColor', () {
      const m = PdfMarkModel(
          type: PdfMarkType.typewriter,
          page: 1,
          x: 10,
          y: 20,
          w: 100,
          h: 40,
          align: 1,
          lineSpacing: 1.6,
          fillColor: 0xff00ff00);
      expect(m.withBox(x: 20).align, 1);
      expect(m.withBox(x: 20).lineSpacing, 1.6);
      expect(m.styled(color: 0xff0000ff).align, 1);
      expect(m.styled(color: 0xff0000ff).fillColor, 0xff00ff00);
      expect(m.cloneMark().lineSpacing, 1.6);
      expect(turnMark(m, 1, 200, 100).align, 1);
      expect(unrotateMark(m, 1, 200, 100).fillColor, 0xff00ff00);
    });

    test('the export writes /Q, the line height of /DS and /IC',
        () {
      final tw = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.typewriter,
              page: 1,
              x: 10,
              y: 20,
              w: 100,
              h: 40,
              align: 2,
              lineSpacing: 1.6,
              text: 'hello'),
          pageW: 200,
          pageH: 100);
      expect(tw.align, 2);
      expect(tw.defaultStyle, contains('line-height:1.6'));
      final pdf = annotObjectToPdf(tw, pageNum: 3, apNum: 7);
      expect(pdf.contains(' /Q 2'), isTrue);
      final box = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.rect,
              page: 1,
              x: 10,
              y: 20,
              w: 100,
              h: 50,
              fillColor: 0xffff0000),
          pageW: 200,
          pageH: 100);
      expect(box.interior, isNotNull);
      expect(annotObjectToPdf(box, pageNum: 3, apNum: 7)
          .contains(' /IC'), isTrue);
    });

    test('markFromAnnot reads /Q, the line height and /IC back',
        () {
      const a = PdfAnnot(
        subtype: PdfAnnotSubtype.freeText,
        page: 1,
        rect: [10, 30, 110, 80],
        align: 1,
        defaultStyle: 'font-size:14pt; line-height:1.3',
      );
      final m = markFromAnnot(a, pageH: 100)!;
      expect(m.align, 1);
      expect(m.lineSpacing, 1.3);
      const sq = PdfAnnot(
        subtype: PdfAnnotSubtype.square,
        page: 1,
        rect: [10, 30, 110, 80],
        interior: [1.0, 0.0, 0.0],
      );
      expect(markFromAnnot(sq, pageH: 100)!.fillColor, 0xffff0000);
    });

    test('the appearance fills /IC and shifts the centred line',
        () {
      final box = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.rect,
              page: 1,
              x: 10,
              y: 20,
              w: 100,
              h: 50,
              fillColor: 0xffff0000),
          pageW: 200,
          pageH: 100);
      expect(buildAppearanceObject(box).contains(' re f'), isTrue);
      final left = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.typewriter,
              page: 1,
              x: 10,
              y: 20,
              w: 100,
              h: 40,
              text: 'hello'),
          pageW: 200,
          pageH: 100);
      final centre = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.typewriter,
              page: 1,
              x: 10,
              y: 20,
              w: 100,
              h: 40,
              align: 1,
              text: 'hello'),
          pageW: 200,
          pageH: 100);
      expect(buildAppearanceObject(centre),
          isNot(buildAppearanceObject(left)));
    });

    test('the store lands the align, the spacing and the colours',
        () {
      final s = MarksStore(author: 'Olivier');
      s.add(const PdfMarkModel(
          type: PdfMarkType.typewriter, page: 1, x: 0, y: 0, w: 80, h: 30));
      expect(s.alignSelected(1), isTrue);
      expect(s.marks[0].align, 1);
      expect(s.alignSelected(1), isFalse);
      expect(s.undo(), isTrue);
      expect(s.marks[0].align, 0);
      expect(s.stepLineSpacingSelected(), isTrue);
      expect(s.marks[0].lineSpacing, 1.3);
      expect(s.colorSelected(0xff0000ff), isTrue);
      expect(s.marks[0].color, 0xff0000ff);
      s.add(const PdfMarkModel(
          type: PdfMarkType.ellipse, page: 1, x: 0, y: 60, w: 40, h: 20));
      expect(s.fillSelected(0xff00ff00), isTrue);
      expect(s.marks[1].fillColor, 0xff00ff00);
      expect(s.marks[0].fillColor, isNull);
    });

    testWidgets('the palette hands the tapped swatch back',
        (tester) async {
      var picked = -1;
      await tester.pumpWidget(MaterialApp(
          home: Builder(
              builder: (c) => Scaffold(
                  body: FilledButton(
                      onPressed: () async {
                        picked = await showColorPalette(
                                c, Translator('fr'), 'Couleurs') ??
                            -1;
                      },
                      child: const Text('open'))))));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('swatch0')));
      await tester.pumpAndSettle();
      expect(picked, kPaletteColors.first);
    });
  });

  group('pdf editor mark defaults', () {
    // original file: pdf_editor_mark_defaults_test.dart
    /* Lot 347: the frozen criteria of the Définir par défaut: the
       freeze reads a mark, the encode walks the preferences and back,
       a blank or a rotten string never breaks the birth of a mark.
        */

    test('the frozen criteria walk the preferences and back', () {
      const d = MarkDefaults(color: 0xff00ff00, fontSize: 18, dashed: true);
      final back = markDefaultsDecode(markDefaultsEncode(d));
      expect(back.color, 0xff00ff00);
      expect(back.fontSize, 18);
      expect(back.dashed, isTrue);
    });

    test('a blank or rotten string answers the plain defaults', () {
      expect(markDefaultsDecode('').color, 0xffdc2626);
      expect(markDefaultsDecode('nonsense').fontSize, 14);
      expect(markDefaultsDecode('x|y|z').dashed, isFalse);
      expect(markDefaultsDecode('1|2').color, 0xffdc2626);
    });

    test('the freeze reads the criteria of the selected mark', () {
      const m = PdfMarkModel(
          type: PdfMarkType.typewriter,
          page: 1,
          color: 0xff123456,
          fontSize: 22,
          dashed: true);
      final d = MarkDefaults.ofMark(m);
      expect(d.color, 0xff123456);
      expect(d.fontSize, 22);
      expect(d.dashed, isTrue);
    });
  });

  group('pdf editor mark opacity', () {
    // original file: pdf_editor_mark_opacity_test.dart
    /* Lot 351: the opacity of the marks walks its whole road: the
       model carries it, the copies keep it, the export writes it as
       /CA on the annotation and as an ExtGState on its appearance,
       the import reads it back. Pure walks, the test suite judges.
        */

    test('annotFromMark writes the /CA of a faded mark, never of a full one',
        () {
      final faded = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.rect,
              page: 1,
              x: 10,
              y: 20,
              w: 100,
              h: 50,
              opacity: 0.5),
          pageW: 200,
          pageH: 100);
      expect(faded.opacity, 0.5);
      final plain = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 100, h: 50),
          pageW: 200,
          pageH: 100);
      expect(plain.opacity, isNull);
    });

    test('markFromAnnot reads the /CA back and clamps the wild values', () {
      const a = PdfAnnot(
        subtype: PdfAnnotSubtype.square,
        page: 1,
        rect: [10, 30, 110, 80],
        opacity: 0.5,
      );
      final m = markFromAnnot(a, pageH: 100)!;
      expect(m.opacity, 0.5);
      const wild = PdfAnnot(
        subtype: PdfAnnotSubtype.square,
        page: 1,
        rect: [10, 30, 110, 80],
        opacity: 1.7,
      );
      expect(markFromAnnot(wild, pageH: 100)!.opacity, 1.0);
    });

    test('the copies of the model keep the opacity', () {
      const m = PdfMarkModel(
          type: PdfMarkType.rect,
          page: 1,
          x: 10,
          y: 20,
          w: 100,
          h: 50,
          opacity: 0.5);
      expect(m.withBox(x: 20).opacity, 0.5);
      expect(m.styled(color: 0xff0000ff).opacity, 0.5);
      expect(m.cloneMark().opacity, 0.5);
      expect(turnMark(m, 1, 200, 100).opacity, 0.5);
      expect(unrotateMark(m, 1, 200, 100).opacity, 0.5);
    });

    test('buildAppearanceObject answers the ExtGState of the fade', () {
      final faded = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.rect,
              page: 1,
              x: 10,
              y: 20,
              w: 100,
              h: 50,
              opacity: 0.5),
          pageW: 200,
          pageH: 100);
      final ap = buildAppearanceObject(faded);
      expect(ap.contains('/LsCa gs'), isTrue);
      expect(ap.contains('/CA 0.5'), isTrue);
      expect(ap.contains('/ca 0.5'), isTrue);
      final plain = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 100, h: 50),
          pageW: 200,
          pageH: 100);
      expect(buildAppearanceObject(plain).contains('/LsCa'), isFalse);
    });

    test('annotObjectToPdf writes the /CA of the annotation', () {
      final faded = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.rect,
              page: 1,
              x: 10,
              y: 20,
              w: 100,
              h: 50,
              opacity: 0.5),
          pageW: 200,
          pageH: 100);
      final pdf = annotObjectToPdf(faded, pageNum: 3, apNum: 7);
      expect(pdf.contains(' /CA 0.5'), isTrue);
    });
  });

  group('pdf editor mark rotation', () {
    // original file: pdf_editor_mark_rotation_test.dart
    /* Lot 340: the rotation handle of the framed objects. The angle
       walks whole degrees ( 0..359, never a decimal in the model nor
       in the file ), the drag snaps to the multiples of 90 inside its
       tolerance, the upright frame of the object never moves ( the
       axis aligned box of the corners answers the /Rect ), the
       appearance of the stamper bakes the angle into its cm ( the
       integer coefficients of the quarter turns, four decimals for
       the other angles, no float dust, no minus zero ) and /Rotation
       rides along for the other editors ( Foxit and PDF-XChange write
       it, Adobe answers /Rotate, PXC carries fractionary values ).
        */

    test('norm360 keeps the angle inside 0..359', () {
      expect(norm360(0), 0);
      expect(norm360(30), 30);
      expect(norm360(359), 359);
      expect(norm360(360), 0);
      expect(norm360(390), 30);
      expect(norm360(-30), 330);
      expect(norm360(-360), 0);
      expect(norm360(-390), 330);
    });

    test('snappedRotation pulls the multiples of 90 inside the tolerance',
        () {
      expect(snappedRotation(88), 90);
      expect(snappedRotation(92), 90);
      expect(snappedRotation(87), 90);
      expect(snappedRotation(178), 180);
      expect(snappedRotation(183), 180);
      expect(snappedRotation(359), 0);
      expect(snappedRotation(1), 0);
      expect(snappedRotation(0), 0);
      expect(snappedRotation(90), 90);
      expect(snappedRotation(-92), 270);
      expect(snappedRotation(44), 44);
    });

    test('rotatedPoint walks clockwise in the display frame', () {
      /* the point above the centre walks east at a quarter, west at
         three quarters, under at the half */
      expect(rotatedPoint(60, 35, 90, 60, 45)[0], closeTo(70, 1e-6));
      expect(rotatedPoint(60, 35, 90, 60, 45)[1], closeTo(45, 1e-6));
      expect(rotatedPoint(60, 35, 180, 60, 45)[0], closeTo(60, 1e-6));
      expect(rotatedPoint(60, 35, 180, 60, 45)[1], closeTo(55, 1e-6));
      expect(rotatedPoint(60, 35, 270, 60, 45)[0], closeTo(50, 1e-6));
      expect(rotatedPoint(60, 35, 270, 60, 45)[1], closeTo(45, 1e-6));
      expect(rotatedPoint(60, 35, 0, 60, 45), [60, 35]);
    });

    test('markAabb keeps the smallest box of the turned corners', () {
      const plain = PdfMarkModel(
          type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 100, h: 50);
      expect(markAabb(plain), [10, 20, 110, 70]);
      /* the quarter turn of a 100 x 50 frame answers a 50 x 100 box
         centred on the same centre */
      const q = PdfMarkModel(
          type: PdfMarkType.rect,
          page: 1,
          x: 10,
          y: 20,
          w: 100,
          h: 50,
          rotation: 90);
      final bb = markAabb(q);
      expect(bb[0], closeTo(35, 1e-6));
      expect(bb[1], closeTo(-5, 1e-6));
      expect(bb[2], closeTo(85, 1e-6));
      expect(bb[3], closeTo(95, 1e-6));
    });

    test('unrotatedFrameOf solves the upright frame of the bounding box',
        () {
      expect(unrotatedFrameOf([0, 0, 100, 50], 0), [0, 0, 100, 50]);
      /* the quarter turns swap the sides, the corners stay centred */
      expect(unrotatedFrameOf([0, 0, 50, 100], 90), [-25, 25, 100, 50]);
      expect(unrotatedFrameOf([0, 0, 100, 50], 180), [0, 0, 100, 50]);
      /* the round trip of every other angle walks both ways */
      for (final r in [30, 60, 90, 120, 150, 210, 300]) {
        final m = PdfMarkModel(
            type: PdfMarkType.rect,
            page: 1,
            x: 10,
            y: 20,
            w: 100,
            h: 50,
            rotation: r);
        final u = unrotatedFrameOf(markAabb(m), r);
        expect(u[2], closeTo(100, 1e-4), reason: 'width at $r');
        expect(u[3], closeTo(50, 1e-4), reason: 'height at $r');
        expect(u[0] + u[2] / 2, closeTo(60, 1e-4), reason: 'cx at $r');
        expect(u[1] + u[3] / 2, closeTo(45, 1e-4), reason: 'cy at $r');
      }
      /* the 45 degree turns own one degree of freedom, the square
         takes the place of the lost pair */
      const m45 = PdfMarkModel(
          type: PdfMarkType.rect,
          page: 1,
          x: 10,
          y: 20,
          w: 100,
          h: 50,
          rotation: 45);
      final u45 = unrotatedFrameOf(markAabb(m45), 45);
      expect(u45[2], closeTo(75, 0.01));
      expect(u45[3], closeTo(75, 0.01));
    });

    test('a turned frame answers the hit test of its ink', () {
      const m = PdfMarkModel(
          type: PdfMarkType.rect,
          page: 1,
          x: 0,
          y: 0,
          w: 100,
          h: 50,
          rotation: 45);
      /* the centre always answers */
      expect(m.hits(50, 25), isTrue);
      /* the low right corner of the bounding box sits outside the
         turned frame, the tap never picks the empty corner */
      expect(m.hits(95, 70), isFalse);
      /* a point of the turned frame answers wherever it sits */
      expect(m.hits(95, 45), isTrue);
    });

    test('only the framed kinds rotate', () {
      expect(markRotatable(PdfMarkType.rect), isTrue);
      expect(markRotatable(PdfMarkType.ellipse), isTrue);
      expect(markRotatable(PdfMarkType.stamp), isTrue);
      expect(markRotatable(PdfMarkType.typewriter), isTrue);
      expect(markRotatable(PdfMarkType.line), isFalse);
      expect(markRotatable(PdfMarkType.arrow), isFalse);
      expect(markRotatable(PdfMarkType.freehand), isFalse);
      expect(markRotatable(PdfMarkType.polygon), isFalse);
      expect(markRotatable(PdfMarkType.highlight), isFalse);
      expect(markRotatable(PdfMarkType.redact), isFalse);
    });

    test('the store rotates, undoes and keeps the angle through the edits',
        () {
      final store = MarksStore(author: 'Test');
      store.add(const PdfMarkModel(
          type: PdfMarkType.rect,
          page: 1,
          x: 10,
          y: 20,
          w: 100,
          h: 50));
      store.beginGesture();
      expect(store.rotateSelected(405), isTrue);
      store.endGesture();
      expect(store.marks.single.rotation, 45);
      expect(store.opsCount, 2);
      /* the same angle lands nothing */
      store.beginGesture();
      expect(store.rotateSelected(45), isFalse);
      store.endGesture();
      expect(store.opsCount, 2);
      /* the undo walks the angle back, the redo walks it again */
      expect(store.undo(), isTrue);
      expect(store.marks.single.rotation, 0);
      expect(store.redo(), isTrue);
      expect(store.marks.single.rotation, 45);
      /* the resize, the move and the text edit keep the angle */
      store.beginGesture();
      store.resizeSelected(5, 8, 30, 40, const []);
      store.endGesture();
      expect(store.marks.single.rotation, 45);
      expect(store.marks.single.x, 5);
      store.moveSelected(1, 2);
      expect(store.marks.single.rotation, 45);
      expect(store.marks.single.y, closeTo(10, 1e-9));
      /* the turn of the page carries the angle along */
      store.rotatePageDisplay(1, 90, 30, 40);
      expect(store.marks.single.rotation, 45);
    });

    test('annotFromMark answers the axis aligned /Rect of the corners',
        () {
      const m = PdfMarkModel(
          type: PdfMarkType.rect,
          page: 1,
          x: 10,
          y: 20,
          w: 100,
          h: 50,
          rotation: 90);
      final a = annotFromMark(m, pageW: 200, pageH: 100);
      expect(a.rotation, 90);
      expect(a.rect[0], closeTo(35, 1e-6));
      expect(a.rect[1], closeTo(5, 1e-6));
      expect(a.rect[2], closeTo(85, 1e-6));
      expect(a.rect[3], closeTo(105, 1e-6));
      /* the kinds without a frame never carry an angle */
      const line = PdfMarkModel(
          type: PdfMarkType.line,
          page: 1,
          x: 10,
          y: 20,
          w: 100,
          h: 50,
          points: [10, 20, 110, 70],
          rotation: 90);
      expect(annotFromMark(line, pageW: 200, pageH: 100).rotation, 0);
    });

    test('annotObjectToPdf writes /Rotation only when it turns', () {
      final turned = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.rect,
              page: 1,
              x: 10,
              y: 20,
              w: 100,
              h: 50,
              rotation: 90),
          pageW: 200,
          pageH: 100);
      final pdf = annotObjectToPdf(turned, pageNum: 3, apNum: 7);
      expect(pdf.contains(' /Rotation 90'), isTrue);
      final plain = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 100, h: 50),
          pageW: 200,
          pageH: 100);
      final pdf0 = annotObjectToPdf(plain, pageNum: 3, apNum: 7);
      expect(pdf0.contains('/Rotation'), isFalse);
    });

    test('buildAppearanceObject bakes the quarter turn with clean integers',
        () {
      final a = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.rect,
              page: 1,
              x: 10,
              y: 20,
              w: 100,
              h: 50,
              rotation: 90),
          pageW: 200,
          pageH: 100);
      final ap = buildAppearanceObject(a);
      /* the BBox keeps the axis aligned /Rect */
      expect(ap.contains('/BBox [ 35 5 85 105 ]'), isTrue);
      /* the cm turns the upright frame around the centre: the
         quarter turn answers the plain integers, never a 0.0000
         nor a minus zero */
      expect(ap.contains('q 0 -1 1 0 5 115 cm'), isTrue);
      /* the body draws the upright frame: the writer interpolates
         its doubles raw, the tail of 10.0 never broke a reader */
      expect(ap.contains('10.0 30.0 100.0 50.0 re S'), isTrue);
      expect(ap.contains('0.0000'), isFalse);
      expect(ap.contains('-0'), isFalse);
    });

    test('buildAppearanceObject keeps the plain objects of before', () {
      final plain = buildAppearanceObject(const PdfAnnot(
          subtype: PdfAnnotSubtype.square, page: 1, rect: [10, 72, 110, 122]));
      expect(plain.contains(' cm '), isFalse);
      expect(plain.contains('/BBox [ 10 72 110 122 ]'), isTrue);
    });

    test('bakedRotationMatrix cuts its floats at six decimals', () {
      expect(bakedRotationMatrix(90, 60, 55), [0, -1, 1, 0, 5, 115]);
      expect(bakedRotationMatrix(0, 12.5, 7.25), [1, 0, 0, 1, 0, 0]);
      expect(bakedRotationMatrix(180, 12.5, 7.25), [-1, 0, 0, -1, 25, 14.5]);
      expect(bakedRotationMatrix(270, 60, 55), [0, 1, -1, 0, 115, -5]);
      /* the other angles keep four decimals at most */
      final m = bakedRotationMatrix(30, 60, 55);
      expect(m[0], closeTo(0.866025, 1e-6));
      expect(m[1], closeTo(-0.5, 1e-6));
    });

    test('markFromAnnot walks the angle and the frame back', () {
      const m = PdfMarkModel(
          type: PdfMarkType.rect,
          page: 1,
          x: 10,
          y: 20,
          w: 100,
          h: 50,
          rotation: 30);
      final a = annotFromMark(m, pageW: 200, pageH: 100);
      final back = markFromAnnot(a, pageH: 100);
      expect(back!.rotation, 30);
      expect(back.x, closeTo(10, 1e-4));
      expect(back.y, closeTo(20, 1e-4));
      expect(back.w, closeTo(100, 1e-4));
      expect(back.h, closeTo(50, 1e-4));
      /* the /Rotation of the wild writers reads back ( the
         fractionary values round at annotFromParsedDict, covered
         below ) */
      const foxit = PdfAnnot(
          subtype: PdfAnnotSubtype.square,
          page: 1,
          rect: [10, 10, 110, 60],
          rotation: 309);
      final fm = markFromAnnot(foxit, pageH: 100);
      expect(fm!.rotation, 309);
      /* an angle of a kind without a frame never lands */
      const ink = PdfAnnot(
          subtype: PdfAnnotSubtype.ink,
          page: 1,
          rect: [10, 10, 110, 60],
          rotation: 45,
          inkList: [
            [10, 10, 110, 60]
          ]);
      expect(markFromAnnot(ink, pageH: 100)!.rotation, 0);
    });

    test('the quarter turn of the page composes with the angle', () {
      const m = PdfMarkModel(
          type: PdfMarkType.rect,
          page: 1,
          x: 10,
          y: 20,
          w: 100,
          h: 50,
          rotation: 30);
      /* the angle of the handle rides as is through the
         quarter turn of the page */
      final a = annotFromMark(m, pageW: 200, pageH: 100, rotate: 90);
      expect(a.rotation, 30);
      final back =
          markFromAnnot(a, pageH: 100, pageW: 200, rotate: 90);
      expect(back!.rotation, 30);
    });

    test('the map of the annotation carries the angle', () {
      const a = PdfAnnot(
          subtype: PdfAnnotSubtype.square,
          page: 1,
          rect: [10, 10, 50, 40],
          rotation: 45);
      expect(PdfAnnot.fromMap(a.toMap())!.rotation, 45);
      const plain = PdfAnnot(
          subtype: PdfAnnotSubtype.square, page: 1, rect: [10, 10, 50, 40]);
      expect(PdfAnnot.fromMap(plain.toMap())!.rotation, 0);
    });

    test('annotFromParsedDict reads the three conventions of the editors',
        () {
      /* our own save and Foxit: /Rotation */
      final ours = annotFromParsedDict(
          {'Subtype': 'Square', 'Rect': [10, 10, 50, 40], 'Rotation': 45},
          page: 1);
      expect(ours!.rotation, 45);
      /* Adobe stamps /Rotate on its squares */
      final adobe = annotFromParsedDict(
          {'Subtype': 'Square', 'Rect': [10, 10, 50, 40], 'Rotate': 90},
          page: 1);
      expect(adobe!.rotation, 90);
      /* PXC carries fractionary values, the degree rounds */
      final pxc = annotFromParsedDict({
        'Subtype': 'Square',
        'Rect': [10, 10, 50, 40],
        'Rotation': -51.255196
      }, page: 1);
      expect(pxc!.rotation, 309);
      /* /Rotation wins when both sit in the dictionary */
      final both = annotFromParsedDict({
        'Subtype': 'Square',
        'Rect': [10, 10, 50, 40],
        'Rotation': 45,
        'Rotate': 90
      }, page: 1);
      expect(both!.rotation, 45);
      /* without any key the angle stays flat */
      final none = annotFromParsedDict(
          {'Subtype': 'Square', 'Rect': [10, 10, 50, 40]},
          page: 1);
      expect(none!.rotation, 0);
    });

    test('the typewriter keeps its padded box through the turn', () {
      const tw = PdfMarkModel(
          type: PdfMarkType.typewriter,
          page: 1,
          x: 10,
          y: 20,
          w: 100,
          h: 28,
          text: 'hello',
          rotation: 90);
      final a = annotFromMark(tw, pageW: 200, pageH: 100);
      expect(a.rotation, 90);
      /* the padded box ( w >= 40, h >= the leading of the font )
         turns the same way, the AABB answers the /Rect */
      expect(a.rect[0], closeTo(46, 1e-4));
      expect(a.rect[1], closeTo(16, 1e-4));
      expect(a.rect[2], closeTo(74, 1e-4));
      expect(a.rect[3], closeTo(116, 1e-4));
    });
  });

  group('pdf editor marks', () {
    // original file: pdf_editor_marks_test.dart
    /* Lot 287: the annotations of the v2 editor: the metadata module,
       the mark to annotation converter, the store of the overlay and
       the incremental write of the stamper.
        */

    test('pdfAnnotDateTz writes the instant with its UTC offset', () {
      expect(pdfAnnotDateTz(DateTime.utc(2026, 12, 8, 0, 56)),
          "D:20261208005600+00'00'");
      final d = DateTime(2026, 12, 8, 1, 56, 0);
      final s = pdfAnnotDateTz(d);
      expect(
          RegExp(r"^D:[0-9]{14}[+-][0-9]{2}'[0-9]{2}'$").hasMatch(s), isTrue);
      final off = d.timeZoneOffset.abs();
      final sign = d.timeZoneOffset.isNegative ? '-' : '+';
      expect(
          s,
          endsWith(
              "$sign${off.inHours.toString().padLeft(2, '0')}'"
              "${(off.inMinutes % 60).toString().padLeft(2, '0')}'"));
    });

    test('the metadata bundle wears author, dates and a uuid name', () {
      final m = annotMeta(author: 'Olivier', now: DateTime.utc(2026, 12, 8));
      expect(m.author, 'Olivier');
      expect(m.created, startsWith('D:20261208'));
      expect(m.modified, m.created);
      final uuid = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}'
          r'-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');
      expect(uuid.hasMatch(m.nm), isTrue);
    });

    test('the store walks add, undo, redo, erase, move and text', () {
      final s = MarksStore(author: 'Olivier');
      s.add(const PdfMarkModel(
          type: PdfMarkType.rect, page: 1, x: 0, y: 0, w: 30, h: 40));
      s.add(const PdfMarkModel(
          type: PdfMarkType.typewriter, page: 1, x: 50, y: 50, text: 'hi'));
      expect(s.count, 2);
      expect(s.selected, 1);
      expect(s.marks[0].author, 'Olivier');
      expect(s.marks[0].created, isNotNull);
      expect(s.updateSelectedText('hello'), isTrue);
      expect(s.marks[1].text, 'hello');
      expect(s.undo(), isTrue);
      expect(s.redo(), isTrue);
      expect(s.marks[1].text, 'hello');
      expect(s.moveSelected(2, 3), isTrue);
      expect(s.marks[1].x, 52);
      expect(s.eraseAt(10, 10), isTrue);
      expect(s.count, 1);
      expect(s.selected, -1);
    });

    test('the selection counts inside the page ( lot 295 )', () {
      final s = MarksStore(author: 'Olivier');
      s.add(const PdfMarkModel(
          type: PdfMarkType.rect, page: 1, x: 0, y: 0, w: 10, h: 10));
      s.add(const PdfMarkModel(
          type: PdfMarkType.rect, page: 2, x: 0, y: 0, w: 10, h: 10));
      s.add(const PdfMarkModel(
          type: PdfMarkType.rect, page: 1, x: 5, y: 5, w: 10, h: 10));
      /* the last add selected the second mark of page 1 */
      expect(s.selected, 2);
      expect(s.selectedOnPage(1), 1);
      expect(s.selectedOnPage(2), -1);
      /* the overlay picks the first mark of page 2 by its local
         index, the store maps it to the global one */
      s.selectOnPage(2, 0);
      expect(s.selected, 1);
      expect(s.selectedOnPage(2), 0);
      s.selectOnPage(1, -1);
      expect(s.selected, -1);
      s.selectOnPage(9, 0);
      expect(s.selected, -1);
    });

    test('markFromDrag normalizes the box, a tremble leaves no mark', () {
      final m = markFromDrag(
          tool: 'rect', page: 1, x1: 50, y1: 60, x2: 10, y2: 20);
      expect(m, isNotNull);
      expect(m!.type, PdfMarkType.rect);
      expect(m.x, 10);
      expect(m.y, 20);
      expect(m.w, 40);
      expect(m.h, 40);
      expect(
          markFromDrag(tool: 'rect', page: 1, x1: 5, y1: 5, x2: 6, y2: 6),
          isNull);
    });

    test('the highlight wears yellow, the arrow snaps to the ray', () {
      final h = markFromDrag(
          tool: 'highlight', page: 1, x1: 0, y1: 0, x2: 20, y2: 10);
      expect(h!.color, kHighlightColor);
      final a =
          markFromDrag(tool: 'arrow', page: 1, x1: 0, y1: 0, x2: 10, y2: 1);
      expect(a!.type, PdfMarkType.arrow);
      expect(a.points[3], closeTo(0, 0.001));
      expect(
          markFromDrag(
              tool: 'freehand', page: 1, x1: 0, y1: 0, x2: 1, y2: 1,
              points: const [0, 0]),
          isNull);
      final f = markFromDrag(
          tool: 'freehand', page: 1, x1: 0, y1: 0, x2: 8, y2: 8,
          points: const [0, 0, 8, 8]);
      expect(f!.w, 8);
      expect(f.h, 8);
    });

    test('annotFromMark flips the frame and maps the subtypes', () {
      final meta =
          annotMeta(author: 'Olivier', now: DateTime.utc(2026, 12, 8, 0, 56));
      final r = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 30, h: 40),
          pageW: 200,
          pageH: 100,
          meta: meta);
      expect(r.subtype, PdfAnnotSubtype.square);
      expect(r.rect, [10, 40, 40, 80]);
      expect(r.author, 'Olivier');
      expect(r.created, "D:20261208005600+00'00'");
      expect(r.nm, isNotNull);
      expect(r.flags, 4);

      final a = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.arrow, page: 1, points: [0, 0, 50, 0]),
          pageW: 200, pageH: 100, meta: meta);
      expect(a.subtype, PdfAnnotSubtype.line);
      expect(a.line, [0, 100, 50, 100]);
      expect(a.lineEnds, ['None', 'OpenArrow']);

      final ink = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.freehand, page: 1, points: [0, 0, 10, 10]),
          pageW: 200, pageH: 100, meta: meta);
      expect(ink.subtype, PdfAnnotSubtype.ink);
      expect(ink.inkList, [
        [0, 100, 10, 90]
      ]);

      final h = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.highlight, page: 1, x: 5, y: 6, w: 20, h: 8),
          pageW: 200, pageH: 100, meta: meta);
      expect(h.subtype, PdfAnnotSubtype.highlight);
      expect(h.quadPoints, [5, 94, 25, 94, 5, 86, 25, 86]);

      final t = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.typewriter, page: 1, x: 7, y: 8, text: 'Bonjour'),
          pageW: 200, pageH: 100, meta: meta);
      expect(t.subtype, PdfAnnotSubtype.freeText);
      expect(t.contents, 'Bonjour');
    });

    test('a mark that wears its own metadata keeps it', () {
      const m = PdfMarkModel(
        type: PdfMarkType.rect,
        page: 1,
        x: 1,
        y: 2,
        w: 3,
        h: 4,
        author: 'Ada',
        created: "D:20260101000000+01'00'",
        modified: "D:20260102000000+01'00'",
      );
      final a = annotFromMark(m, pageW: 200, pageH: 100);
      expect(a.author, 'Ada');
      expect(a.created, "D:20260101000000+01'00'");
      expect(a.modified, "D:20260102000000+01'00'");
    });

    test('stampAnnots writes the annotation with metadata and appearance', () {
      final meta =
          annotMeta(author: 'Olivier', now: DateTime.utc(2026, 12, 8, 0, 56));
      final a = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 30, h: 40),
          pageW: 200,
          pageH: 100,
          meta: meta);
      final out = stampAnnots(_onePage(), [a]);
      final raw = latin1.decode(out);
      expect(raw, contains('/Subtype /Square'));
      expect(raw, contains('/T (Olivier)'));
      expect(raw, contains("/CreationDate (D:20261208005600+00'00')"));
      expect(raw, contains('/AP << /N'));
      final back = readAnnots(out);
      expect(back.length, 2);
      final sq = back.firstWhere((e) => e.subtype == PdfAnnotSubtype.square);
      expect(sq.author, 'Olivier');
      expect(sq.created, "D:20261208005600+00'00'");
      expect(sq.rect, [10, 40, 40, 80]);
    });

    test('the clipboard copies, cuts and pastes a mark ( lots 299 '
        'and 331 )', () {
      final s = MarksStore(author: 'Olivier');
      s.add(const PdfMarkModel(
          type: PdfMarkType.rect, page: 2, x: 10, y: 10, w: 30, h: 40));
      final clip = s.copySelection();
      expect(clip, isNotNull);
      expect(s.paste(clip!), isTrue);
      expect(s.count, 2);
      /* the paste lands a step right and down, fresh metadata */
      expect(s.marks[1].x, 24);
      expect(s.marks[1].y, 20);
      expect(s.marks[1].author, 'Olivier');
      expect(s.marks[1].created, isNotNull);
      /* the second paste of the same clip steps again */
      s.selected = 0;
      expect(s.paste(clip), isTrue);
      expect(s.marks[2].x, 38);
      /* the cut copies then drops, undo brings the drop back */
      s.selected = 0;
      final cut = s.cutSelection();
      expect(cut, isNotNull);
      expect(s.count, 2);
      expect(s.undo(), isTrue);
      expect(s.count, 3);
      /* the paste walks its own undo entry */
      expect(s.paste(cut!, page: 5), isTrue);
      expect(s.marks.last.page, 5);
      expect(s.undo(), isTrue);
      expect(s.marks.last.page, 2);
      /* nothing selected: nothing copies */
      s.selected = -1;
      expect(s.copySelection(), isNull);
      expect(s.cutSelection(), isNull);
    });

    /* lot 331: the clip rides between the stores, the screen owns
       one clipboard for every document of the tabs */
    test('the clip travels between stores ( lot 331 )', () {
      final a = MarksStore(author: 'Anna');
      a.add(const PdfMarkModel(
          type: PdfMarkType.rect, page: 2, x: 10, y: 10, w: 30, h: 40));
      final b = MarksStore(author: 'Olivier');
      final clip = a.copySelection();
      expect(clip, isNotNull);
      /* the paste into the other store stamps the author of that
         store and lands the page the screen hands, the source
         keeps its mark untouched */
      expect(b.paste(clip!, page: 3), isTrue);
      expect(b.count, 1);
      expect(b.marks[0].author, 'Olivier');
      expect(b.marks[0].page, 3);
      expect(b.marks[0].x, 24);
      expect(a.count, 1);
      expect(a.marks[0].author, 'Anna');
    });

    /* lot 332: every op the store lands tells the screen, the
       unified history of the document pushes one step per op */
    test('every op of the store tells the listener ( lot 332 )', () {
      final heard = <int>[];
      final s = MarksStore(author: 'Olivier')..onOp = () => heard.add(1);
      s.add(const PdfMarkModel(
          type: PdfMarkType.rect, page: 1, x: 10, y: 10, w: 30, h: 40));
      expect(heard.length, 1);
      final clip = s.copySelection();
      expect(clip, isNotNull);
      expect(s.paste(clip!, page: 2), isTrue);
      expect(heard.length, 2);
      s.selected = 0;
      expect(s.cutSelection(), isNotNull);
      expect(heard.length, 3);
      /* the walk of the store moves an op between the stacks, it
         lands nothing: the listener stays silent */
      expect(s.undo(), isTrue);
      expect(s.undo(), isTrue);
      expect(heard.length, 3);
      expect(s.redo(), isTrue);
      expect(heard.length, 3);
      /* the restore of a step lands nothing either */
      s.restore(const []);
      expect(heard.length, 3);
      expect(s.count, 0);
    });

    test('the annotations wear the subject, the rich text and the '
        'intent ( lot 300 )', () {
      final marks = [
        const PdfMarkModel(
            type: PdfMarkType.typewriter,
            page: 1,
            x: 10, y: 10, w: 100, h: 30,
            text: 'hello',
            color: 0xff0000ff,
            fontSize: 12),
        const PdfMarkModel(
            type: PdfMarkType.arrow,
            page: 1,
            x: 10, y: 60, w: 80, h: 2,
            points: [10, 60, 90, 60]),
      ];
      final annots = annotsFromMarks(
        marks,
        const [
          [595.0, 842.0]
        ],
        author: 'Olivier',
        now: DateTime(2026, 12, 9),
        subjectOf: (t) =>
            t == PdfMarkType.typewriter ? 'Machine à écrire' : 'Flèche',
      );
      expect(annots[0].subj, 'Machine à écrire');
      expect(annots[0].richContents, contains('hello'));
      expect(annots[0].richContents, contains('<body'));
      expect(annots[0].defaultStyle, contains('font-size:12pt'));
      /* lot 310: the typewriter wears the intent and the border of
         the readers, Foxit and PDF-XChange stamp the same pair */
      expect(annots[0].intent, 'FreeTextTypewriter');
      expect(annots[1].intent, 'LineArrow');
      expect(annots[1].richContents, isNull);
      /* the file carries them: the stamped bytes hold the keys */
      final out = stampAnnots(_onePage(), annots);
      final raw = String.fromCharCodes(out);
      /* lot 304: the accented subject travels as the UTF-16BE of
         the metadata strings, the bytes walk as octal escapes */
      expect(raw, contains('/Subj (\\376\\377'));
      expect(raw, contains('/RC (<?xml'));
      expect(raw, contains('/DS (font-family:'));
      expect(raw, contains('/IT /FreeTextTypewriter'));
      expect(raw, contains('/BS << /W 0 >>'));
    });

    /* lot 300: the Ctrl selection of the overlay: the toggle, the
       multi copy/cut/paste, the batch undo and the group move */
    test('marks store: ctrl selection toggles, copies and pastes as a batch',
        () {
      final s = MarksStore(author: 'Olivier');
      s.add(const PdfMarkModel(
          type: PdfMarkType.rect, page: 1, x: 10, y: 10, w: 40, h: 20));
      s.add(const PdfMarkModel(
          type: PdfMarkType.ellipse, page: 1, x: 60, y: 10, w: 40, h: 20));
      s.selectOnPage(1, 0);
      s.toggleMultiOnPage(1, 1);
      /* the ctrl tap folds the primary into the group: the painter
         of page 1 frames both objects */
      expect(s.multiOnPage(1), {0, 1});
      final clip = s.copySelection();
      expect(clip, isNotNull);
      expect(s.paste(clip!, page: 1), true);
      /* both objects of the clip landed, one undo drops them both */
      expect(s.count, 4);
      expect(s.undo(), true);
      expect(s.count, 2);
      expect(s.redo(), true);
      expect(s.count, 4);
    });

    test('marks store: the ctrl cut of N objects is one undo op', () {
      final s = MarksStore(author: 'Olivier');
      s.add(const PdfMarkModel(
          type: PdfMarkType.rect, page: 1, x: 10, y: 10, w: 40, h: 20));
      s.add(const PdfMarkModel(
          type: PdfMarkType.ellipse, page: 1, x: 60, y: 10, w: 40, h: 20));
      s.selectOnPage(1, 0);
      s.toggleMultiOnPage(1, 1);
      expect(s.cutSelection(), isNotNull);
      expect(s.count, 0);
      expect(s.undo(), true);
      expect(s.count, 2);
    });

    test('marks store: one drag moves the whole ctrl selection as one op', () {
      final s = MarksStore(author: 'Olivier');
      s.add(const PdfMarkModel(
          type: PdfMarkType.rect, page: 1, x: 10, y: 10, w: 40, h: 20));
      s.add(const PdfMarkModel(
          type: PdfMarkType.ellipse, page: 1, x: 60, y: 10, w: 40, h: 20));
      s.selectOnPage(1, 0);
      s.toggleMultiOnPage(1, 1);
      s.beginGesture();
      expect(s.moveSelected(5, 5), true);
      expect(s.moveSelected(5, 5), true);
      s.endGesture();
      final marks = s.marks;
      expect(marks[0].x, 20);
      expect(marks[1].x, 70);
      /* the whole group drag lands as ONE op: one undo puts both
         objects back */
      expect(s.undo(), true);
      expect(s.marks[0].x, 10);
      expect(s.marks[1].x, 60);
    });

    test('marks store: a plain selection drops the ctrl set', () {
      final s = MarksStore(author: 'Olivier');
      s.add(const PdfMarkModel(
          type: PdfMarkType.rect, page: 1, x: 10, y: 10, w: 40, h: 20));
      s.add(const PdfMarkModel(
          type: PdfMarkType.ellipse, page: 1, x: 60, y: 10, w: 40, h: 20));
      /* after the adds the primary is the ellipse ( the last one ):
         the first ctrl tap folds it into the group with the rect */
      s.toggleMultiOnPage(1, 0);
      expect(s.multiOnPage(1), {0, 1});
      /* a ctrl tap on a mark of the group drops it out again */
      s.toggleMultiOnPage(1, 1);
      expect(s.multiOnPage(1), {0});
      s.selectOnPage(1, 0);
      expect(s.multiOnPage(1), isEmpty);
    });

    /* lot 311: the idempotent save. The legacy stampAnnots wrote
       over the seats of the pages without dropping the seats read
       by the older saves, the doubles of the KIP file landed this
       way: the save task reads every seat of the file itself and
       drops them all before writing the marks back, so a save on
       a save answers the same file, a fixpoint. */
    test('the save owns every seat, a save on a save never doubles', () {
      final annot = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.typewriter,
              page: 1,
              x: 10, y: 20, w: 100, h: 30,
              text: 'Bonjour'),
          pageW: 200,
          pageH: 100);
      /* the legacy save wrote its annot over the page without
         dropping the old sticky seat: two seats on one page */
      final legacy = stampAnnots(_onePage(), [annot], removeNums: const []);
      expect(readAnnotSeats(legacy).length, 2);
      /* the idempotent save reads the seats itself, drops them all
         ( the sticky seat too, the store owns every mark ) and
         writes the typewriter back exactly once */
      final saved = stampAnnotsSaveTask((legacy, [annot.toMap()], const {}));
      var seats = readAnnotSeats(saved);
      expect(seats.length, 1, reason: 'the old seats dropped, one mark back');
      expect(seats[0].value.subtype, PdfAnnotSubtype.freeText);
      expect(seats[0].value.contents, 'Bonjour');
      /* the save of the saved file answers the same shape: the
         walk is a fixpoint, no doubling ever grows again */
      final again = stampAnnotsSaveTask((saved, [annot.toMap()], const {}));
      seats = readAnnotSeats(again);
      expect(seats.length, 1);
      expect(seats[0].value.contents, 'Bonjour');
    });

    /* lot 311: the faithful paste. The legacy first-wins remap left
       a duplicated or pasted page empty, its marks never traveled:
       the plan walk maps EVERY seat a page owns. */
    test('remapPagesOfPlan carries the marks to every occurrence', () {
      final s = MarksStore(author: 'Olivier');
      s.add(const PdfMarkModel(
          type: PdfMarkType.rect, page: 1, x: 5, y: 5, w: 10, h: 10));
      s.add(const PdfMarkModel(
          type: PdfMarkType.typewriter, page: 2, x: 1, y: 2, text: 'Bonjour'));
      s.add(const PdfMarkModel(
          type: PdfMarkType.ellipse, page: 9, x: 0, y: 0, w: 4, h: 4));
      /* the plan duplicates page 1 and keeps page 2, page 9 walks
         out of the document with the ellipse on it */
      s.remapPagesOfPlan(const [
        PageRef(0, 1, 0),
        PageRef(0, 1, 0),
        PageRef(0, 2, 0),
      ]);
      /* the rect landed on BOTH copies of page 1, the typewriter
         walked to its new seat, the ellipse dropped with its page */
      expect(s.count, 3);
      expect(s.marks[0].page, 1);
      expect(s.marks[1].page, 2);
      expect(s.marks[1].type, PdfMarkType.rect);
      expect(s.marks[2].page, 3);
      expect(s.marks[2].text, 'Bonjour');
      /* the metadata rides along on every copy */
      expect(s.marks[1].created, s.marks[0].created);
      expect(s.marks[2].author, 'Olivier');
      /* the indices of the undo stack point into a list that no
         longer exists: the walk empties the stacks */
      expect(s.undo(), isFalse);
    });

    /* lot 311: the deep copy the undo snapshots of the page
       operations own */
    test('cloneMark copies every field, the points own a fresh list', () {
      const m = PdfMarkModel(
          type: PdfMarkType.freehand,
          page: 2,
          x: 1, y: 2, w: 3, h: 4,
          points: [5, 6],
          text: 'hello',
          author: 'Ada');
      final c = m.cloneMark();
      expect(c.type, PdfMarkType.freehand);
      expect(c.page, 2);
      expect(c.points, [5, 6]);
      expect(identical(c.points, m.points), isFalse);
      expect(c.text, 'hello');
      expect(c.author, 'Ada');
    });

    /* lot 316: the format bar of the inline editor styles a range
       of the words, the words of the editor commit inside the same
       ask, ONE undo op lands the whole walk ( the cases answer the
       Python simulation of the lot ) */
    test('the store styles a range of the words in one undo op', () {
      final s = MarksStore(author: 'Olivier');
      s.add(const PdfMarkModel(
          type: PdfMarkType.typewriter,
          page: 1,
          x: 0, y: 0, w: 100, h: 20,
          text: 'Hello world'));
      expect(s.selected, 0);
      /* bold over the first word, the rest stays plain */
      expect(
          s.styleSelectedText('Hello world', 0, 5,
              const PdfRunStyleDelta(bold: true)),
          isTrue);
      expect(s.marks[0].text, 'Hello world');
      expect(s.marks[0].runs.length, 2);
      expect(s.marks[0].runs[0].text, 'Hello');
      expect(s.marks[0].runs[0].bold, isTrue);
      expect(s.marks[0].runs[1].bold, isFalse);
      /* ONE undo op lands the whole ask */
      expect(s.undo(), isTrue);
      expect(s.marks[0].runs, isEmpty);
      expect(s.redo(), isTrue);
      expect(s.marks[0].runs[0].bold, isTrue);
      /* the words of the editor commit inside the same ask: the
         typed words inherit the style of the char before the caret */
      expect(
          s.styleSelectedText('Hello world!', 11, 12,
              const PdfRunStyleDelta(underline: true)),
          isTrue);
      expect(s.marks[0].text, 'Hello world!');
      expect(s.marks[0].runs.length, 3);
      expect(s.marks[0].runs[1].text, ' world');
      expect(s.marks[0].runs[1].underline, isFalse);
      expect(s.marks[0].runs[2].text, '!');
      expect(s.marks[0].runs[2].underline, isTrue);
      /* an empty delta or no selection answers false */
      expect(
          s.styleSelectedText(
              'Hello world!', 0, 1, const PdfRunStyleDelta()),
          isFalse);
      s.selected = -1;
      expect(
          s.styleSelectedText(
              'Hello world!', 0, 1, const PdfRunStyleDelta(bold: true)),
          isFalse);
    });
  });

  group('pdf editor number field', () {
    // original file: pdf_editor_number_field_test.dart
    /* Lot 327: the shared numeric field of the status bar ( the
       gabarit of number_field.dart ): Escape leaves with the value
       of the state and never asks the screen, Enter and the blur
       apply the typed number, the number clamps to the range of the
       caller. The zoom field opens its preset panel above the bar
       the way the mockup draws it, a pick walks setZoomPercent, and
       the rail resizes behind its handle. Lot 366: the resize waits
       for the release before the panel re-flows. */
    // 

    testWidgets('Escape cancels the typed number of the field',
        (tester) async {
      final applied = <int>[];
      await tester.pumpWidget(_host(Center(child: _field(applied.add))));
      await tester.pump();

      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.enterText(find.byType(TextField), '9');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();

      /* the words read the value of the state again, the typed
         number never reached the screen */
      expect(find.text('5'), findsOneWidget);
      expect(find.text('9'), findsNothing);
      expect(applied, isEmpty);
    });

    testWidgets('Enter applies the typed number of the field',
        (tester) async {
      final applied = <int>[];
      await tester.pumpWidget(_host(Center(child: _field(applied.add))));
      await tester.pump();

      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.enterText(find.byType(TextField), '9');
      await tester.pump();
      /* the SDK doc of onSubmitted: sendKeyEvent never walks the
         submit in a test, the engine translates the Enter key into
         a done action, the test IME plays the engine */
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(applied, [9]);
      /* Enter unfocuses, the field wears the applied number */
      expect(find.text('9'), findsOneWidget);
    });

    testWidgets('the blur applies and clamps the typed number',
        (tester) async {
      final applied = <int>[];
      await tester.pumpWidget(_host(Center(child: _field(applied.add))));
      await tester.pump();

      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.enterText(find.byType(TextField), '99');
      await tester.pump();
      /* a tap outside the field walks the focus out: the blur
         applies, the number clamps to the range of the caller */
      /* the SDK doc of the tap outside: a touch never walks the
         focus out on a mobile platform, the test host reads
         android, the mouse plays the desktop */
      await tester.tapAt(const Offset(10, 10),
          kind: PointerDeviceKind.mouse);
      await tester.pump();

      expect(applied, [9]);
      expect(find.text('9'), findsOneWidget);
    });

    testWidgets('the zoom field opens its preset panel and the pick walks',
        (tester) async {
      final tr = Translator('fr');
      final a = _lot327FakeActions();
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_host(Align(
        alignment: Alignment.bottomRight,
        child: ZoomControl(
          translator: tr,
          palette: editorPalette(false),
          actions: a,
          zoomPercent: 100,
        ),
      )));
      await tester.pump();

      /* the focus opens the panel above the field: the presets of
         the zoom and the two fits of the mockup read in it */
      await tester.tap(find.text('100 %'));
      await tester.pump();
      expect(find.text('150 %'), findsOneWidget);
      expect(find.text(tr.t('pdf-sb-fit-width')), findsOneWidget);
      /* the pick of a preset walks setZoomPercent */
      await tester.tap(find.text('150 %'));
      await tester.pump();
      expect(a.calls, contains('zoom'));
      /* the blur closes the panel */
      expect(find.text(tr.t('pdf-sb-fit-width')), findsNothing);
    });

    testWidgets('the zoom field cancels its typed number on Escape',
        (tester) async {
      final tr = Translator('fr');
      final a = _lot327FakeActions();
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_host(Align(
        alignment: Alignment.bottomRight,
        child: ZoomControl(
          translator: tr,
          palette: editorPalette(false),
          actions: a,
          zoomPercent: 100,
        ),
      )));
      await tester.pump();

      await tester.tap(find.text('100 %'));
      await tester.pump();
      /* the node the zoom lends the gabarit answers the Escape the
         way the node of the gabarit does */
      await tester.enterText(find.byType(TextField), '99');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();

      expect(find.text('100 %'), findsOneWidget);
      expect(find.text('99'), findsNothing);
      expect(a.calls.where((c) => c.startsWith('zoom')), isEmpty);
      /* the cancel closes the panel too: the road out never
         applied anything */
      expect(find.text(tr.t('pdf-sb-fit-width')), findsNothing);
    });

    testWidgets('the rail resizes behind its handle', (tester) async {
      final tr = Translator('fr');
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_host(ResizableSideRail(
        translator: tr,
        dark: false,
        panel: RailPanel.thumbnails,
        onPanel: (_) {},
        onHide: () {},
        child: const SizedBox(),
      )));
      await tester.pump();

      /* lot 419: the rail opens at the stride of its panel, the
         thumbnails read 220 */
      expect(tester.getSize(find.byType(SideRail)).width,
          kRailPanelWidth(RailPanel.thumbnails));
      final handle = find.byKey(const ValueKey('rail-resize'));
      final gesture = await tester.startGesture(tester.getCenter(handle),
          kind: PointerDeviceKind.mouse);
      await gesture.moveBy(const Offset(40, 0));
      await tester.pump();
      await gesture.up();
      /* the double tap recognizer of the handle wakes a 40 ms
         countdown at every press and never cancels it: the clock
         walks past it so the test ends with a quiet pocket */
      await tester.pump(const Duration(milliseconds: 100));
      /* the walk counts from the press ( dragStartBehavior.down ):
         the 40 px land whole on the width */
      final w = tester.getSize(find.byType(SideRail)).width;
      expect(w, allOf(greaterThan(255), lessThan(265)));
    });

    /* lot 366: the drag of the handle follows the pointer, the
       panel keeps the width the drag started from, the re-flow
       walks once at the release */
    testWidgets('the rail waits for the release to re-flow the panel',
        (tester) async {
      final tr = Translator('fr');
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_host(ResizableSideRail(
        translator: tr,
        dark: false,
        panel: RailPanel.thumbnails,
        onPanel: (_) {},
        onHide: () {},
        child: ThumbnailsPanel(
          dark: false,
          pageCount: 2,
          currentPage: 1,
          onPage: (_) {},
        ),
      )));
      await tester.pump();

      final w0 = tester.getSize(find.byType(ThumbnailsPanel)).width;
      final handle = find.byKey(const ValueKey('rail-resize'));
      final gesture = await tester.startGesture(tester.getCenter(handle),
          kind: PointerDeviceKind.mouse);
      await gesture.moveBy(const Offset(120, 0));
      await tester.pump();
      /* the frame follows the pointer, the body keeps its width */
      expect(tester.getSize(find.byType(SideRail)).width,
          allOf(greaterThan(w0 + 115), lessThan(w0 + 125)));
      expect(tester.getSize(find.byType(ThumbnailsPanel)).width, w0);
      await gesture.up();
      await tester.pump();
      /* the release walks the re-flow of the panel */
      expect(tester.getSize(find.byType(ThumbnailsPanel)).width,
          allOf(greaterThan(w0 + 115), lessThan(w0 + 125)));
      await tester.pump(const Duration(milliseconds: 100));
    });
  });

  group('pdf editor ocr assets', () {
    // original file: pdf_editor_ocr_assets_test.dart
    /* Lot 337: the integrity of the pinned OCR assets. Every file of
       assets/ocr answers the manifest of
       lib/pdf_editor/ocr/ocr_assets.dart with its exact size and
       its sha256, and every yml dictionary parses to its pinned
       character count. The weights are binaries, they only travel
       through the git of Olivier, the pins say what the engine
       accepts.  */
    test('every pinned OCR file answers with its pins ( lot 337 )',
        () async {
      for (final f in ocrAllPinnedFiles) {
        final file = File(f.asset);
        expect(file.existsSync(), isTrue,
            reason: '${f.asset} is missing, git add assets/ocr');
        final bytes = await file.readAsBytes();
        expect(bytes.length, f.bytes,
            reason: '${f.asset} answers the wrong size');
        expect(sha256.convert(bytes).toString(), f.sha256,
            reason: '${f.asset} answers the wrong sha256');
      }
    });

    test('every OCR dictionary parses to its pinned count ( lot 337 )',
        () async {
      final dicts = <String, int>{
        ocrBaseDictFile.asset: ocrBaseDictChars,
        for (final p in ocrPacks) p.dict.asset: p.dictChars,
      };
      for (final d in dicts.entries) {
        final dict = parseOcrYmlDict(await File(d.key).readAsString());
        expect(dict.length, d.value, reason: d.key);
      }
    });
  });

  group('pdf editor ocr layer', () {
    // original file: pdf_editor_ocr_layer_test.dart
    /* Lot 401: the drag of the mouse walks the words of the OCR
       layer through the chain of the viewer: the gate of the layer
       claims the boxes of the words alone, the translucent gestures
       of the marks overlay ride under the words and keep the taps
       and the double taps of the blank, the selection answers on a
       word, a word under a mark answers the mark, the double tap
       picks its word and the keyboard selects everything. The drag
       walks in steps: the continuous updates of the end edge ride
       the frames between the moves. The drag starts at the center
       of the box of the word: the edge reads the glyphs it finds,
       the assert walks the words the drag crossed, never the
       letters the start edge kept. The platform override rides
       inside the body of every test: the postTest of the binding
       registers its teardown before the body runs and the teardowns
       answer in the reverse order, an override dropped by the
       setUp lands after the invariant. The double tap of the
       stand-in holds the single taps of the blank: every tap pumps
       past its window before its assert.
        */

    testWidgets('the bare layer answers the mouse drag',
        (tester) async {
      _platformWindows();
      final picked = <String?>[];
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: OcrTextLayer(
            words: _words,
            pdfW: 595,
            pdfH: 842,
            onSelectionChanged: (c) => picked.add(c?.plainText),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await _drag(tester, tester.getCenter(find.textContaining('Facture')),
          const Offset(0, 12), 5);
      expect(picked.whereType<String>().join(' '),
          contains('001870'),
          reason: 'the drag answers the words it crossed, '
              'picked: $picked');
    });

    testWidgets('the drag on a word selects it through the chain',
        (tester) async {
      _platformWindows();
      final picked = <String?>[];
      final markTaps = <Offset>[];
      await tester.pumpWidget(_lot401host(_page(OcrTextLayer(
        words: _words,
        pdfW: 595,
        pdfH: 842,
        onSelectionChanged: (c) => picked.add(c?.plainText),
      ), markTaps)));
      await tester.pumpAndSettle();
      await _drag(tester, tester.getCenter(find.textContaining('Facture')),
          const Offset(0, 12), 5);
      expect(picked.whereType<String>().join(' '),
          contains('001870'),
          reason: 'the drag answers above the marks, '
              'picked: $picked');
    });

    testWidgets('the blank of the page answers the marks',
        (tester) async {
      _platformWindows();
      final picked = <String?>[];
      final markTaps = <Offset>[];
      await tester.pumpWidget(_lot401host(_page(OcrTextLayer(
        words: _words,
        pdfW: 595,
        pdfH: 842,
        onSelectionChanged: (c) => picked.add(c?.plainText),
      ), markTaps)));
      await tester.pumpAndSettle();
      /* the tap on the blank falls through the gate of the words:
         the marks overlay keeps its tap */
      await _tap(tester, const Offset(60, 60));
      expect(markTaps, hasLength(1),
          reason: 'the blank of the page answers the marks, '
              'taps: $markTaps');
      /* the tap on a word claims the layer: the marks never see
         it, the drag from the word sweeps the text */
      final word = tester.getCenter(find.textContaining('Facture'));
      await _tap(tester, word);
      expect(markTaps, hasLength(1),
          reason: 'the words claim their boxes, the marks keep '
              'the blank, taps: $markTaps');
      await _drag(tester, word, const Offset(0, 12), 5);
      expect(picked.whereType<String>().join(' '),
          contains('001870'),
          reason: 'the drag from the word answers the words it '
              'crossed, picked: $picked');
    });

    testWidgets('a word under a mark answers the mark',
        (tester) async {
      _platformWindows();
      final picked = <String?>[];
      final markTaps = <Offset>[];
      await tester.pumpWidget(_lot401host(_page(OcrTextLayer(
        words: _words,
        marks: const [Rect.fromLTWH(90, 95, 140, 20)],
        pdfW: 595,
        pdfH: 842,
        onSelectionChanged: (c) => picked.add(c?.plainText),
      ), markTaps)));
      await tester.pumpAndSettle();
      /* the mark of the reader covers the word: its tap answers
         the mark, the drag never sweeps the text under it */
      final word = tester.getCenter(find.textContaining('Facture'));
      await _tap(tester, word);
      expect(markTaps, hasLength(1),
          reason: 'the mark answers before the word it covers, '
              'taps: $markTaps');
      await _drag(tester, word, const Offset(0, 12), 5);
      expect(picked.whereType<String>().join(' '), isEmpty,
          reason: 'the word under the mark never selects, '
              'picked: $picked');
    });

    testWidgets('the double tap picks its word', (tester) async {
      _platformWindows();
      final picked = <String?>[];
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: OcrTextLayer(
            words: _words,
            pdfW: 595,
            pdfH: 842,
            onSelectionChanged: (c) => picked.add(c?.plainText),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      final word = tester.getCenter(find.textContaining('Facture'));
      await tester.tapAt(word, kind: PointerDeviceKind.mouse);
      await tester.pump(const Duration(milliseconds: 120));
      await tester.tapAt(word, kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
      expect(picked.whereType<String>().join(' '),
          contains('Facture'),
          reason: 'the double tap answers the word under it, '
              'picked: $picked');
    });

    testWidgets('the keyboard selects everything', (tester) async {
      _platformWindows();
      final picked = <String?>[];
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: OcrTextLayer(
            words: _words,
            pdfW: 595,
            pdfH: 842,
            onSelectionChanged: (c) => picked.add(c?.plainText),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      final word = tester.getCenter(find.textContaining('Facture'));
      await _tap(tester, word);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(picked.whereType<String>().join(' '),
          contains('Facture'),
          reason: 'the select all answers every word of the page, '
              'picked: $picked');
    });
  });

  group('pdf editor ocr machine', () {
    // original file: pdf_editor_ocr_machine_test.dart
    /* Lot 341: the tests of the rules of the machine. The formula
       of the ceiling walks INJECTED cores and ram, the parser of
       /proc/meminfo walks a fixture, the probe itself answers or
       stays null ( the Linux CI runner walks /proc/meminfo for real,
       the Windows and macOS probes answer the machines of Olivier ).
        */
    test('the meminfo parser reads the total of the machine', () {
      const fixture = 'MemTotal:       16326452 kB\n'
          'MemFree:         2412836 kB\n'
          'MemAvailable:    8102212 kB\n';
      expect(parseMeminfoKb(fixture), 16326452);
      /* a text without the line answers null, never a crash */
      expect(parseMeminfoKb('MemFree: 2412836 kB\n'), isNull);
      expect(parseMeminfoKb(''), isNull);
    });

    test('the ceiling answers the cores', () {
      /* two logical cores stay for the editor and its render
         worker: the tiny machine carries one */
      expect(ocrPoolCeiling(cores: 2, memoryMb: 16384), 1);
      expect(ocrPoolCeiling(cores: 4, memoryMb: 16384), 2);
      /* the logical cores halve themselves: eight logical cores
         answer four inference threads */
      expect(ocrPoolCeiling(cores: 8, memoryMb: 16384), 4);
      expect(ocrPoolCeiling(cores: 12, memoryMb: 32768), 6);
      /* the hard cap answers the fat machine */
      expect(ocrPoolCeiling(cores: 16, memoryMb: 32768), 8);
      expect(ocrPoolCeiling(cores: 32, memoryMb: 65536), 8);
    });

    test('the ceiling answers the ram', () {
      /* a starved machine carries fewer workers than its cores
         say: the pool never touches the reserved gigabyte */
      expect(ocrPoolCeiling(cores: 8, memoryMb: 2048), 2);
      expect(ocrPoolCeiling(cores: 4, memoryMb: 1536), 1);
    });

    test('a machine without a probe walks the cores alone', () {
      expect(ocrPoolCeiling(cores: 8, memoryMb: null), 4);
      expect(ocrPoolCeiling(cores: 12, memoryMb: null), 6);
    });

    test('the probe of the machine answers or stays honest', () {
      final m = systemMemoryMb();
      expect(m == null || m > 0, isTrue);
    });
  });

  group('pdf editor ocr pool', () {
    // original file: pdf_editor_ocr_pool_test.dart
    /* Lot 339 + 341: the tests of the pool of the confined OCR
       workers. The workers are SCRIPTED fakes behind the spawner, no
       process spawns here ( the confined child answers the runs of
       the machine of Olivier, the CI keeps its Linux runner without
       the spawn ). The ceiling and the memory veto ride the tests (
       the count and the pressure that answer the machine walk their
       own file ). The policy of the pool walks alone: the backlog
       spawns, the queue waits at the ceiling, the calm reclaims the
       extras, the quiet death retries once, the violation and the
       spent budget fail the session, the pressed machine vetoes the
       extra spawns ( lot 342 ).
        */
    final bytes = Uint8List(0);

    test('the workers spawn only under a real backlog', () async {
      final s = _Script(ceiling: 2);
      final pool = s.build();
      final gate = Completer<List<OcrWorkerWord>?>();
      s.gates['w1'] = gate;
      final r1 = pool.recognize(bytes);
      await Future<void>.delayed(Duration.zero);
      expect(s.spawns, 1);
      /* the first worker sits busy behind its gate, the second
         call spawns the second worker of the pool */
      final r2 = pool.recognize(bytes);
      await Future<void>.delayed(Duration.zero);
      expect(s.spawns, 2);
      /* the pool sits at its ceiling, the third call waits behind
         the busy workers, no third worker spawns */
      final r3 = pool.recognize(bytes);
      await Future<void>.delayed(Duration.zero);
      expect(s.spawns, 2);
      gate.complete(_lot339words);
      expect((await r1)!.length, 1);
      expect((await r2)!.length, 1);
      expect((await r3)!.length, 1);
      await pool.dispose();
    });

    test('a bigger ceiling carries more workers, the queue waits',
        () async {
      final s = _Script(ceiling: 4);
      final pool = s.build();
      final gate = Completer<List<OcrWorkerWord>?>();
      s.gates['w1'] = gate;
      /* the first worker sits busy, the next three calls spawn the
         workers the ceiling answers ( lot 341 ) */
      final calls = [
        pool.recognize(bytes),
        pool.recognize(bytes),
        pool.recognize(bytes),
        pool.recognize(bytes),
      ];
      await Future<void>.delayed(Duration.zero);
      expect(s.spawns, 4);
      gate.complete(_lot339words);
      for (final r in calls) {
        expect((await r)!.length, 1);
      }
      await pool.dispose();
    });

    test('the calm kills the extras, the first stays warm', () {
      fakeAsync((async) {
        final s = _Script(ceiling: 2);
        final pool = s.build();
        final gate = Completer<List<OcrWorkerWord>?>();
        s.gates['w1'] = gate;
        unawaited(pool.recognize(bytes));
        async.flushMicrotasks();
        unawaited(pool.recognize(bytes));
        async.flushMicrotasks();
        expect(s.spawns, 2);
        gate.complete(_lot339words);
        async.flushMicrotasks();
        /* both calls answered, the idle timer of the pool runs,
           the extra dies after the calm, the first stays warm */
        async.elapse(kOcrIdleShutdown + const Duration(seconds: 1));
        expect(s.workers[1].disposes, 1);
        expect(s.workers[0].disposes, 0);
        expect(s.workers[0].dead, false);
        pool.dispose();
        async.flushMicrotasks();
      });
    });

    test('a pressed machine keeps its workers, the queue waits',
        () async {
      final s = _Script(ceiling: 4, pressed: () => true);
      final pool = s.build();
      final gate = Completer<List<OcrWorkerWord>?>();
      s.gates['w1'] = gate;
      /* the first worker always walks ( a pool that never starts
         answers no ocr at all ), the pressed machine vetoes the
         extra: the second call queues behind the first ( lot 342
         ) */
      final r1 = pool.recognize(bytes);
      await Future<void>.delayed(Duration.zero);
      expect(s.spawns, 1);
      final r2 = pool.recognize(bytes);
      await Future<void>.delayed(Duration.zero);
      expect(s.spawns, 1);
      gate.complete(_lot339words);
      expect((await r1)!.length, 1);
      expect((await r2)!.length, 1);
      await pool.dispose();
    });

    test('a quiet death walks the page one more time', () async {
      final s = _Script(ceiling: 2);
      final pool = s.build(
          mode: (i) => i == 1 ? _Mode.dieMidCall : _Mode.words);
      final words = await pool.recognize(bytes);
      expect(words, isNotNull);
      expect(words!.length, 1);
      /* the first worker died mid call, the page walked again on
         the respawn */
      expect(s.spawns, 2);
      await pool.dispose();
    });

    test('a violation fails the pool closed for the session', () async {
      final s = _Script(ceiling: 2);
      final pool = s.build(mode: (_) => _Mode.violateMidCall);
      expect(await pool.recognize(bytes), isNull);
      /* the retry never spawns: the pool died at the violation */
      expect(s.spawns, 1);
      expect(await pool.recognize(bytes), isNull);
      expect(s.spawns, 1);
    });

    test('too many quiet deaths fail the pool for the session', () async {
      final s = _Script(ceiling: 2);
      final pool = s.build(mode: (_) => _Mode.dieMidCall);
      /* two deaths walk inside the budget, the answer stays
         honest ( null ) but the pool lives */
      expect(await pool.recognize(bytes), isNull);
      expect(s.spawns, 2);
      /* the third death of the window spends the budget */
      expect(await pool.recognize(bytes), isNull);
      expect(s.spawns, 3);
      /* the pool is dead for the session, no spawn anymore */
      expect(await pool.recognize(bytes), isNull);
      expect(s.spawns, 3);
    });

    test('a refused spawn fails the pool for the session', () async {
      var spawns = 0;
      final pool = OcrWorkerPool(spawn: () async {
        spawns++;
        throw StateError('no sandbox on the machine');
      }, ceiling: 2);
      expect(await pool.recognize(bytes), isNull);
      expect(spawns, 1);
      expect(await pool.recognize(bytes), isNull);
      expect(spawns, 1);
    });
  });

  group('pdf editor ocr', () {
    // original file: pdf_editor_ocr_test.dart
    /* Lot 403: the tests of the Dart side of the OCR: the yml
       dictionary the worker validates and the FFI contract pins of
       the native core. The pipeline itself ( the det prep, the det
       post, the band splitter, the rec prep, the argmax, the CTC
       greedy decode ) lives in the C++ core of the lot 402, its
       native smoke walks every piece on the CI, the pure Dart twins
       and their tests are gone.
        */
    test('the yml dictionary parses and the space closes it ( lot 337 )', () {
      const yml = 'PostProcess:\n  character_dict:\n  - a\n  - b\r\n'
          '  - c\nNext:\n  x: 1';
      expect(parseOcrYmlDict(yml), ['a', 'b', 'c']);
      expect(loadRecDict(yml), ['a', 'b', 'c', ' ']);
    });

    test('the yml quotes of the dictionary strip from the entries '
        '( lot 399 )', () {
      /* the yml quotes its digits and punctuation ( a plain 0
         reads as a number to YAML ) and doubles the quote inside */
      const yml = "PostProcess:\n  character_dict:\n  - a\n  - '0'\n"
          "  - '1'\r\n  - ''''\n  - '!'\n  - /\nNext:\n  x: 1";
      expect(parseOcrYmlDict(yml), ['a', '0', '1', "'", '!', '/']);
      expect(loadRecDict(yml), ['a', '0', '1', "'", '!', '/', ' ']);
    });

    test('the FFI structs pin the C layout ( lot 403 )', () {
      /* PdfoBox: int x, y, w, h then double score, the ABI aligns
         the double to its 8 bytes */
      expect(ffi.sizeOf<PdfoBoxNative>(), 24);
      /* PdfoWord: the box, the score, then the two int offsets of
         the text buffer */
      expect(ffi.sizeOf<PdfoWordNative>(), 32);
    });

    test('the native core answers null on the CI, its closure on the '
        'desktop ( lot 403 )', () {
      final native = nativeRecognizeWords();
      if (native == null) return; /* the CI runner carries no core */
      expect(native, isA<Function>());
    });
  });

  group('pdf editor ocr text', () {
    // original file: pdf_editor_ocr_text_test.dart
    /* Lot 361: the text pipeline of the OCR words. The confidence
       filter drops the words the recognition doubts, the NFC
       composition folds the split diacritics, the line bands read
       the flow ( the source of truth of the copy ), the hyphen at
       the end of a line stays what the page printed.
        */

    test('the confidence filter drops the doubtful words', () {
      final words = [
        _w('bonjour', 0.95, 0, 0),
        _w('x7..', 0.3, 100, 0), /* the junk of a photo border */
      ];
      expect(ocrKeepConfident(words).map((e) => e.text),
          ['bonjour']);
      expect(ocrKeepConfident(words, 0.9).map((e) => e.text),
          ['bonjour']);
      /* the cut sits at the boundary: a word AT the threshold
         stays, a hair under drops */
      expect(ocrKeepConfident([_w('limite', 0.5, 0, 0)]).length, 1);
      expect(
          ocrKeepConfident([_w('limite', 0.4999, 0, 0)]).length, 0);
    });

    test('the NFC composition folds the split diacritics', () {
      /* the base letter and its mark arrive APART: NFC folds
         them into the precomposed letter of the search */
      expect(nfcCompose('e\u0301'), 'é');
      expect(nfcCompose('de\u0301ja\u0300'), 'déjà');
      expect(nfcCompose('u\u0308'), 'ü');
      expect(nfcCompose('E\u0301'), 'É');
      expect(nfcCompose('c\u0327'), 'ç');
      /* the Greek pair of marks reads as ONE precomposed letter */
      expect(nfcCompose('\u03B9\u0308\u0301'), '\u0390');
      expect(nfcCompose('\u03B1\u0301'), '\u03AC');
      /* the Cyrillic short sign */
      expect(nfcCompose('\u0438\u0306'), '\u0439');
      /* the honest walk: a precomposed letter stays, an unknown
         mark stays beside its letter, nothing invents */
      expect(nfcCompose('déjà'), 'déjà');
      expect(nfcCompose('a\u0352'), 'a\u0352');
      expect(nfcCompose(''), '');
      expect(nfcCompose('e'), 'e');
    });

    test('the bands sort the words in the reading order', () {
      /* two lines, the SECOND one first in the raw list: the
         detection order is not the reading order, the bands are */
      final words = [
        _w('ligne', 0.9, 10, 120),
        _w('deux', 0.9, 90, 120),
        _w('première', 0.9, 10, 40),
        _w('ligne', 0.9, 120, 40),
      ];
      final bands = ocrLineBands(words);
      expect(bands.length, 2);
      expect(bands[0].map((e) => e.text), ['première', 'ligne']);
      expect(bands[1].map((e) => e.text), ['ligne', 'deux']);
    });

    test('the page text reads band by band and keeps the hyphen',
        () {
      /* the hyphen at the end of a line stays: the page printed
         it, the reconstitution on copy is risky, the low score
         word of the margin drops out */
      final words = [
        _w('démonstra-', 0.9, 10, 40),
        _w('tion', 0.9, 10, 120),
        _w('pub', 0.2, 300, 40), /* dropped: under the cut */
      ];
      expect(ocrPageText(words), 'démonstra- \ntion');
      /* an empty page answers an empty text */
      expect(ocrPageText([]), '');
      expect(ocrPageText([_w('x', 0.1, 0, 0)]), '');
    });

    test('the page text joins one paragraph and pads a real paragraph break',
        () {
      final words = [
        _w('premiere', 0.9, 10, 40),
        _w('ligne', 0.9, 100, 40),
        _w('seconde', 0.9, 10, 60),
        _w('ligne', 0.9, 100, 60),
        _w('nouveau', 0.9, 10, 140),
        _w('paragraphe', 0.9, 100, 140),
      ];
      expect(ocrPageText(words),
          'premiere ligne seconde ligne \nnouveau paragraphe');
      expect(ocrPageText(words).replaceAll('\n', ''),
          'premiere ligne seconde ligne nouveau paragraphe');
    });

    test('the words of a render map back to the points of the page '
        '( lot 400 )', () {
      /* the render walks at 300 dpi, 300 pixels every 72 points:
         the boxes walk back, the text folds by the NFC
         composition */
      final w = ocrWordToPage(
          _w('facture', 0.99, 1250, 1500, 50, 100),
          300 / 72);
      expect(w.text, 'facture');
      expect(w.x, closeTo(300.0, 1e-9));
      expect(w.y, closeTo(360.0, 1e-9));
      expect(w.w, closeTo(24.0, 1e-9));
      expect(w.h, closeTo(12.0, 1e-9));
      expect(ocrWordToPage(_w('e\u0301', 0.9, 0, 0), 300 / 72).text,
          'é');
    });

    test('the layer places the words at the scale of the view '
        '( lot 400 )', () {
      final words = [
        const PageOcrWord('bonjour', 100, 200, 150, 20),
        const PageOcrWord('monde', 260, 200, 80, 20),
      ];
      /* the view doubles the points of the page, the boxes follow
         and the glyphs ride 72 % of the height of their box */
      final placed = ocrLayerPositions(words, 1190, 1684, 595, 842);
      expect(placed.length, 2);
      expect(placed[0].word.text, 'bonjour');
      expect(placed[0].left, closeTo(200, 1e-9));
      expect(placed[0].top, closeTo(400, 1e-9));
      expect(placed[0].width, closeTo(300, 1e-9));
      expect(placed[0].height, closeTo(40, 1e-9));
      expect(placed[0].fontSize, closeTo(28.8, 1e-9));
      expect(placed[1].left, closeTo(520, 1e-9));
      expect(placed[1].width, closeTo(160, 1e-9));
      /* an empty page or an empty box answers nothing */
      expect(ocrLayerPositions([], 1190, 1684, 595, 842), isEmpty);
      expect(ocrLayerPositions(words, 0, 0, 595, 842), isEmpty);
    });
  });

  group('pdf editor ocr worker', () {
    // original file: pdf_editor_ocr_worker_test.dart
    /* Lot 338b: the tests of the protocol of the confined OCR
       worker: the sidecar names, the commands and the words of the
       answer walk the same JSON shapes as the worker. Pure code, no
       process spawns here ( the confined child answers the runs of
       the machine of Olivier, the CI keeps its Linux runner without
       the spawn ).  */
    test('the sidecar of a request carries the session and the id',
        () {
      expect(ocrRequestPayloadName('ab12', 7), 'req-ab12-7.bin');
      expect(
          ocrRequestPayloadName('cd34', 12), 'req-cd34-12.bin');
    });

    test('the commands answer their shape', () {
      expect(ocrStartCmd(), {'cmd': 'start'});
      expect(ocrRecognizeCmd(), {'cmd': 'recognize'});
    });

    test('a word walks to its map and back', () {
      const w = OcrWorkerWord('abc', 0.9, 10, 20, 30, 40);
      final m = w.toMap();
      expect(m['text'], 'abc');
      expect(m['score'], 0.9);
      expect(m['x'], 10);
      expect(m['y'], 20);
      expect(m['w'], 30);
      expect(m['h'], 40);
      final back = OcrWorkerWord.fromMap(m);
      expect(back, isNotNull);
      final b = back!;
      expect(b.text, 'abc');
      expect(b.score, 0.9);
      expect(b.x, 10);
      expect(b.y, 20);
      expect(b.w, 30);
      expect(b.h, 40);
    });

    test('the paragraph marker walks to its map and back', () {
      const w = OcrWorkerWord('abc', 0.9, 10, 20, 30, 40,
          lineId: 1, lineIndex: 0, paragraphBreakBefore: true);
      final back = OcrWorkerWord.fromMap(w.toMap());
      expect(back!.paragraphBreakBefore, isTrue);
      expect(OcrWorkerWord.fromMap({
        'text': 'abc',
        'score': 0.9,
        'x': 10,
        'y': 20,
        'w': 30,
        'h': 40,
        'paragraphBreakBefore': 'yes',
      }), isNull);
    });

    test('a broken word answers null, never a crash', () {
      expect(OcrWorkerWord.fromMap({'text': 'x'}), isNull);
      expect(
          OcrWorkerWord.fromMap({
            'text': 'x',
            'score': 0.5,
            'x': 1,
            'y': 2,
            'w': 3,
            'h': 'four',
          }),
          isNull);
    });
  });

  group('pdf editor opacity steps', () {
    // original file: pdf_editor_opacity_steps_test.dart
    /* Lot 353: the opacity steps of the ribbon button, pure walks:
       the cycle of the four steps, the store op of one tap, the
       button rides the object and the text strips.
        */

    test('the cycle of the opacity steps closes on itself', () {
      expect(nextOpacity(1.0), 0.75);
      expect(nextOpacity(0.75), 0.5);
      expect(nextOpacity(0.5), 0.25);
      expect(nextOpacity(0.25), 1.0);
      /* a wild imported value answers the full paint first */
      expect(nextOpacity(0.3), 1.0);
    });

    test('the store steps the selected mark, one undo op answers',
        () {
      final s = MarksStore(author: 'Olivier');
      s.add(const PdfMarkModel(
          type: PdfMarkType.rect, page: 1, x: 0, y: 0, w: 30, h: 40));
      expect(s.stepOpacitySelected(), isTrue);
      expect(s.marks[0].opacity, 0.75);
      expect(s.undo(), isTrue);
      expect(s.marks[0].opacity, 1.0);
      expect(s.redo(), isTrue);
      expect(s.marks[0].opacity, 0.75);
      s.clear();
      expect(s.stepOpacitySelected(), isFalse);
    });

    test('the b_opacity button rides the object and the text strips',
        () {
      expect(formatOpacity.id, 'b_opacity');
      expect(formatOpacity.icon, 'opacity');
      expect(formatOpacity.labelKey, 'pdf-ribbon-opacity');
      expect(_carriesOpacity('object'), isTrue);
      expect(_carriesOpacity('text'), isTrue);
      expect(_carriesOpacity('none'), isFalse);
    });
  });

  group('pdf editor page undo', () {
    // original file: pdf_editor_page_undo_test.dart
    /* Lot 311: the undo history of the page operations, lot 332
       the unified history of the document: the base of the open, the
       trade of the current state against the previous entry, the
       death of the redo branch on a new push, the eviction of the
       oldest step and the cleanup of the temps. Pure walks, the
       recorder answers for the delete callback of the screen.
        */

    test('the unified history walks back through every kind of step', () {
      final dropped = <String>[];
      final h = DocHistory(onDropTemp: dropped.add);
      h.base(_snap('original.pdf', temp: false));
      expect(h.canUndo, isFalse);
      /* a mark gesture, a page operation, another mark gesture */
      h.push(_snap('step1.pdf', current: 2));
      h.push(_snap('step1.pdf', current: 3));
      h.push(_snap('step1.pdf', current: 4));
      expect(h.canUndo, isTrue);
      /* the undo walks the steps back in order: every trade pops
         the top and returns the step BEFORE it, the base answers
         the last one, then nothing */
      final back1 = h.undo(_snap('step1.pdf', current: 4));
      expect(back1!.currentPage, 3);
      final back2 = h.undo(_snap('step1.pdf', current: 3));
      expect(back2!.currentPage, 2);
      expect(back2.path, 'step1.pdf');
      final back3 = h.undo(_snap('step1.pdf', current: 2));
      expect(back3!.currentPage, 1);
      expect(back3.path, 'original.pdf');
      expect(h.canUndo, isFalse);
      expect(h.undo(_snap('original.pdf', temp: false)), isNull);
      /* the redo walks the traded branch back in order */
      expect(h.redo()!.currentPage, 2);
      final again2 = h.redo();
      expect(again2!.currentPage, 3);
      expect(again2.path, 'step1.pdf');
      expect(h.redo()!.currentPage, 4);
      expect(h.canRedo, isFalse);
      expect(dropped, isEmpty, reason: 'a trade never deletes a temp');
    });

    test('a new walk kills the redo branch and deletes its temps', () {
      final dropped = <String>[];
      final h = DocHistory(onDropTemp: dropped.add);
      h.base(_snap('original.pdf', temp: false));
      h.push(_snap('step1.pdf', current: 2));
      h.undo(_snap('step1.pdf', current: 2));
      expect(h.canRedo, isTrue);
      h.push(_snap('step1.pdf', current: 3));
      expect(h.canRedo, isFalse);
      expect(dropped, ['step1.pdf']);
    });

    test('the capacity evicts the oldest step and deletes its temp', () {
      final dropped = <String>[];
      final h = DocHistory(capacity: 2, onDropTemp: dropped.add);
      h.base(_snap('original.pdf', temp: false));
      h.push(_snap('step1.pdf', current: 2));
      expect(h.undoCount, 2);
      h.push(_snap('step2.pdf', current: 3));
      /* the base walks out first, it owns no temp */
      expect(dropped, isEmpty);
      h.push(_snap('step3.pdf', current: 4));
      expect(dropped, ['step1.pdf']);
      expect(h.undoCount, 2);
      /* the newest steps answer */
      final top = h.undo(_snap('step3.pdf', current: 4));
      expect(top!.path, 'step2.pdf');
    });

    test('the rebase answers the open that seeds its annotations', () {
      final dropped = <String>[];
      final h = DocHistory(onDropTemp: dropped.add);
      h.base(_snap('original.pdf', temp: false));
      h.rebase(_snap('original.pdf', temp: false, current: 7));
      expect(h.stepless, isTrue);
      expect(h.canUndo, isFalse);
      /* a walk that landed before the seeding finished keeps its
         place: the rebase replaces the base alone, the redo branch
         dies with its temps */
      h.push(_snap('step1.pdf', current: 2));
      h.undo(_snap('step1.pdf', current: 2));
      h.rebase(_snap('original.pdf', temp: false, current: 7));
      expect(h.canUndo, isFalse);
      expect(h.canRedo, isFalse);
      expect(dropped, ['step1.pdf']);
    });

    test('the dispose drops every temp, the original never deletes', () {
      final dropped = <String>[];
      final h = DocHistory(onDropTemp: dropped.add);
      h.base(_snap('original.pdf', temp: false));
      h.push(_snap('step1.pdf', current: 2));
      h.push(_snap('step2.pdf', current: 3));
      /* the current state IS the top of the history in the real
         screen: the trade pops the top and the current state
         walks onto the redo branch, the step before it comes
         back */
      final back = h.undo(_snap('step2.pdf', current: 3));
      expect(back!.path, 'step1.pdf');
      h.dispose();
      /* at the close every temp of the document walks off the
         disk: the popped step rides the redo branch, both stacks
         answer the cleanup */
      expect(dropped, containsAll(['step1.pdf', 'step2.pdf']));
      expect(dropped, isNot(contains('original.pdf')));
      expect(h.canUndo, isFalse);
      expect(h.canRedo, isFalse);
    });
  });

  group('pdf editor pages', () {
    // original file: pdf_editor_pages_test.dart
    /* Lot 288: the page plans of the v2 editor: the selection helpers,
       the rotation, the deletion, the duplication, the insertion, the
       extraction, the expansion of the inserted documents and the
       remap of the marks. Pure Dart, no engine.
        */

    test('normRotation keeps the angle inside 0..359', () {
      expect(normRotation(0), 0);
      expect(normRotation(90), 90);
      expect(normRotation(360), 0);
      expect(normRotation(-90), 270);
      expect(normRotation(450), 90);
    });

    test('identityPlan holds one reference per page', () {
      final plan = identityPlan(3);
      expect(plan.length, 3);
      expect(plan[0].doc, 0);
      expect(plan[0].page, 1);
      expect(plan[2].page, 3);
      expect(plan[1].rotation, 0);
    });

    /* lot 300: the drag of a thumbnail tile walks movePlan: forward,
       backward, past the end, and the no-ops stay put */
    test('movePlan moves a page anywhere in the plan', () {
      var plan = identityPlan(5);
      plan = movePlan(plan, 1, 4);
      expect([for (final p in plan) p.page], [2, 3, 4, 1, 5]);
      plan = movePlan(plan, 5, 2);
      expect([for (final p in plan) p.page], [2, 5, 3, 4, 1]);
      /* the guards: out of range and the move onto itself */
      final same = movePlan(identityPlan(3), 2, 2);
      expect([for (final p in same) p.page], [1, 2, 3]);
      expect(movePlan(identityPlan(3), 0, 2).length, 3);
      expect(movePlan(identityPlan(3), 2, 9).length, 3);
    });

    test('the selection toggles one tile, all, and counts', () {
      var sel = [false, false, false];
      expect(insertAtOf(sel), 3);
      sel = toggleAtOf(sel, 1);
      expect(sel, [false, true, false]);
      expect(selectedCountOf(sel), 1);
      expect(insertAtOf(sel), 2);
      expect(toggleAllOf(sel), [true, true, true]);
      expect(toggleAllOf([true, true]), [false, false]);
      expect(toggleAllOf(const []), const []);
    });

    test('rotatePlan rotates the selection, the stage tile else', () {
      final plan = identityPlan(3);
      final r = rotatePlan(plan, [true, false, true], 2, 90);
      expect(r[0].rotation, 90);
      expect(r[1].rotation, 0);
      expect(r[2].rotation, 90);
      final cur = rotatePlan(plan, [false, false, false], 2, -90);
      expect(cur[1].rotation, 270);
      expect(cur[0].rotation, 0);
    });

    test('deletePlan and duplicatePlan walk the selection', () {
      final plan = identityPlan(3);
      expect(deletePlan(plan, [true, false, true]).length, 1);
      expect(deletePlan(plan, [true, false, true])[0].page, 2);
      final dup = duplicatePlan(plan, [false, true, false]);
      expect(dup.map((e) => e.page), [1, 2, 2, 3]);
      expect(duplicatePlan(plan, [false, false, false]).length, 3);
    });

    test('the insertions land after the last selected tile', () {
      final plan = identityPlan(3);
      final blank = insertBlankPlan(plan, [false, true, false]);
      expect(blank.length, 4);
      expect(blank[2].doc, -1);
      final doc = insertDocPlan(plan, [false, false, false], 1);
      expect(doc.length, 4);
      expect(doc[3], const PageRef(1, 0, 0));
    });

    test('extractPlan keeps the selection, all pages else', () {
      final plan = identityPlan(3);
      expect(extractPlan(plan, [true, false, false]).length, 1);
      expect(extractPlan(plan, [false, false, false]).length, 3);
    });

    test('expandPlan expands the marker of an inserted document', () {
      final plan = insertDocPlan(identityPlan(2), [true, false], 1);
      final full = expandPlan(plan, [2, 3]);
      expect(full.map((e) => [e.doc, e.page]), [
        [0, 1],
        [1, 1],
        [1, 2],
        [1, 3],
        [0, 2],
      ]);
    });

    test('remapOf maps the pages of the open document, first wins', () {
      final plan = duplicatePlan(identityPlan(2), [true, false]);
      expect(remapOf(plan), {1: 1, 2: 3});
      final del = deletePlan(identityPlan(3), [true, false, false]);
      expect(remapOf(del), {2: 1, 3: 2});
    });

    test('the marks follow their pages through a remap', () {
      final s = MarksStore(author: 'Olivier');
      s.add(const PdfMarkModel(
          type: PdfMarkType.rect, page: 1, x: 0, y: 0, w: 5, h: 5));
      s.add(const PdfMarkModel(
          type: PdfMarkType.typewriter, page: 3, x: 1, y: 1, text: 'hi'));
      s.remapPages({1: 2, 3: 4});
      expect(s.count, 2);
      expect(s.marks[0].page, 2);
      expect(s.marks[1].page, 4);
      s.remapPages({2: 1});
      expect(s.count, 1);
      expect(s.marks[0].page, 1);
      expect(s.marks[0].author, 'Olivier');
    });

    test('the clipboard of the rail copies and pastes tiles ( lot 299 )', () {
      final plan = identityPlan(4);
      /* tiles 2 and 4 selected, tile 2 rotated by a former op ( the
         rotation of one tile only, the selection never rotates it ) */
      final sel = [false, true, false, true];
      final rotated = rotatePlan(plan, [false, true, false, false], 1, 90);
      final clip = copyPagesOf(rotated, sel);
      expect(clip.length, 2);
      expect(clip[0], const PageRef(0, 2, 90));
      expect(clip[1], const PageRef(0, 4, 0));
      /* the paste splices after the last selected tile */
      final pasted = pastePagesOf(plan, clip, sel);
      expect(pasted.length, 6);
      expect(pasted[4], const PageRef(0, 2, 90));
      expect(pasted[5], const PageRef(0, 4, 0));
      /* nothing selected: the paste lands at the end */
      final none = pastePagesOf(plan, clip, [for (final _ in plan) false]);
      expect(none.length, 6);
      expect(none[5], const PageRef(0, 4, 0));
      /* an inserted source never rides the clipboard */
      final mixed = [
        const PageRef(0, 1, 0),
        const PageRef(1, 2, 0),
      ];
      expect(copyPagesOf(mixed, [true, true]).length, 1);
    });

    test('the Ctrl drag of a tile copies it between the seats ( lot 326 )', () {
      final plan = identityPlan(4);
      /* the copy of tile 2 sits before tile 3, the original keeps
         its seat */
      final a = copyPagePlan(plan, 2, 3);
      expect(a.length, 5);
      expect(a[2], const PageRef(0, 2, 0));
      expect(a[3], const PageRef(0, 3, 0));
      /* the last seat lands past the end, like the move */
      final b = copyPagePlan(plan, 1, 4);
      expect(b.length, 5);
      expect(b[3], const PageRef(0, 4, 0));
      expect(b[4], const PageRef(0, 1, 0));
      /* a drop on the source seat still copies, beside the source */
      final c = copyPagePlan(plan, 3, 3);
      expect(c.length, 5);
      expect(c[2], const PageRef(0, 3, 0));
      expect(c[3], const PageRef(0, 3, 0));
      /* the rotation of the tile rides along */
      final rotated = rotatePlan(plan, [false, false, true, false], 1, 90);
      final d = copyPagePlan(rotated, 3, 1);
      expect(d[0], const PageRef(0, 3, 90));
      /* the guards refuse the seats outside the plan */
      expect(copyPagePlan(plan, 0, 2), plan);
      expect(copyPagePlan(plan, 2, 5), plan);
    });
  });

  group('pdf editor panels', () {
    // original file: pdf_editor_panels_test.dart
    /* Lot 290: the outline panel of the v2 editor: it walks its rows
       and answers a tap with the page.
       Lot 430: the bandeau of the search walked out of the stage, the
       box of the title bar is the one door of the search ( its walk
       lives in the Lot 430 group of test/pdf_lots_test.dart ).
        */

    testWidgets('BookmarksPanel lists the rows, a tap answers the page',
        (tester) async {
      var went = -1;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: BookmarksPanel(
            dark: false,
            translator: Translator('fr'),
            rows: const [
              [0, 'Chapitre 1', 1],
              [1, 'Section A', 3],
            ],
            onGo: (p) => went = p,
          ),
        ),
      ));
      expect(find.text('Chapitre 1'), findsOneWidget);
      expect(find.text('Section A'), findsOneWidget);
      await tester.tap(find.text('Section A'));
      expect(went, 3);
    });

    /* lot 320: the comment search folds the accents away, the CJK
       matches as it stands */
    test('the comment rows answer the folded query', () {
      const row = PdfCommentRow(
        page: 3,
        mark: 1,
        tool: 'Machine à écrire',
        author: 'Olivier',
        text: 'Café ?',
        color: 0xffdc2626,
      );
      expect(commentRowMatches(row, ''), isTrue);
      expect(commentRowMatches(row, '   '), isTrue);
      expect(commentRowMatches(row, 'CAFE'), isTrue);
      expect(commentRowMatches(row, 'oliv'), isTrue);
      expect(commentRowMatches(row, 'e\u0301cri'), isTrue);
      expect(commentRowMatches(row, 'zzz'), isFalse);
      const cjk = PdfCommentRow(
        page: 1,
        mark: 0,
        tool: '',
        author: '',
        text: '你好',
        color: 0,
      );
      expect(commentRowMatches(cjk, '你'), isTrue);
      expect(commentRowMatches(cjk, '你好'), isTrue);
    });

    testWidgets('CommentsPanel filters the rows and opens the mark',
        (tester) async {
      final opened = <int>[];
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: CommentsPanel(
            dark: false,
            translator: Translator('fr'),
            rows: const [
              PdfCommentRow(
                page: 2,
                mark: 0,
                tool: 'Machine à écrire',
                author: 'Olivier',
                text: 'Café ?',
                color: 0xffdc2626,
              ),
              PdfCommentRow(
                page: 5,
                mark: 1,
                tool: 'Surlignage',
                author: '',
                text: 'Secret',
                color: 0xff2563eb,
              ),
            ],
            onOpen: (page, mark) => opened..add(page)..add(mark),
          ),
        ),
      ));
      expect(find.text('Café ?'), findsOneWidget);
      expect(find.text('Secret'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'cafe');
      await tester.pump();
      expect(find.text('Secret'), findsNothing);
      expect(find.text('Café ?'), findsOneWidget);
      await tester.tap(find.text('Café ?'));
      expect(opened, [2, 0]);
    });

    testWidgets('CommentsPanel speaks its two empty states',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: CommentsPanel(
            dark: false,
            translator: Translator('fr'),
            rows: const [],
            onOpen: (_, _) {},
          ),
        ),
      ));
      expect(find.text('Aucun commentaire'), findsOneWidget);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: CommentsPanel(
            dark: false,
            translator: Translator('fr'),
            rows: const [
              PdfCommentRow(
                page: 1,
                mark: 0,
                tool: '',
                author: '',
                text: 'Seul',
                color: 0,
              ),
            ],
            onOpen: (_, _) {},
          ),
        ),
      ));
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump();
      expect(
        find.text('Aucun commentaire ne correspond'),
        findsOneWidget,
      );
    });
  });

  group('pdf editor pinch', () {
    // original file: pdf_editor_pinch_test.dart
    /* Lot 360: the trackpad pinch arms. The noise of the pad
       ( the micro scales around 1.0005 ) travels as pan alone, an
       armed gesture announces its target in a badge beside the
       pointer ( a ValueNotifier walks the badge, the page tree
       never rebuilds during the travel ), the settle applies the
       target ONCE at the release, a release outside the viewer
       cancels instead of applying the last focal.
        */

    test('the focal correction keeps the point under the fingers', () {
      /* ( 100 + 50 ) * 1.5 - 50 = 175: the focal stays put */
      expect(pinchOffset(100, 50, 1.5, 0, 10000), 175);
      expect(pinchOffset(100, 50, 2.0, 0, 160), 160);
      expect(pinchOffset(10, 50, 1.0, 0, 100), 10);
      /* ( -5 + 50 ) * 1.2 - 50 = 4: the walk keeps the focal put,
         the clamp only answers the travel out of the range */
      expect(pinchOffset(-5, 50, 1.2, 0, 100), 4.0);
      expect(pinchOffset(-50, 10, 1.5, 0, 100), 0);
    });

    test('the arm threshold reads the noise of the pad', () {
      /* the micro variations of the Precision pads never arm */
      expect(pinchArmed(1.0005), isFalse);
      expect(pinchArmed(1.0199), isFalse);
      expect(pinchArmed(1.02), isTrue);
      /* the down side: 1.5 % under stays noise, the 3 % arms */
      expect(pinchArmed(0.985), isFalse);
      expect(pinchArmed(0.97), isTrue);
      expect(pinchArmed(1.0), isFalse);
    });

    test('the target accumulates and never leaves the bounds', () {
      expect(pinchTarget(100, 1.45, 25, 400), 145);
      /* the badge never announces 400 % when the ceiling sits
         lower */
      expect(pinchTarget(100, 6.0, 25, 200), 200);
      expect(pinchTarget(100, 0.9, 25, 400), 90);
      expect(pinchTarget(100, 0.1, 25, 400), 25);
    });

    testWidgets('the noise band never settles a zoom',
        (tester) async {
      final tr = Translator('fr');
      var settled = 0.0;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(body: _stage(tr, (p) => settled = p))));
      await _pinch(tester, 1.005);
      expect(settled, 0.0); /* a plain pan, the zoom never moved */
      expect(find.text('100 %'), findsNothing);
    });

    testWidgets('an armed pinch shows its badge then settles',
        (tester) async {
      final tr = Translator('fr');
      var settled = 0.0;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(body: _stage(tr, (p) => settled = p))));
      final center = tester.getCenter(find.byType(PdfViewer));
      await tester.sendEventToBinding(PointerPanZoomStartEvent(
          pointer: 10, position: center));
      await tester.sendEventToBinding(PointerPanZoomUpdateEvent(
          pointer: 10,
          position: center,
          scale: 1.45,
          pan: Offset.zero));
      await tester.pump();
      /* the badge answers DURING the travel, before the release */
      expect(find.text('145 %'), findsOneWidget);
      expect(settled, 0.0); /* the stage never moved yet */
      await tester.sendEventToBinding(PointerPanZoomEndEvent(
          pointer: 10, position: center));
      await tester.pump();
      expect(settled, 145.0); /* ONCE, at the release */
      expect(find.text('145 %'), findsNothing); /* the badge fell */
    });

    testWidgets('a release outside the viewer cancels',
        (tester) async {
      final tr = Translator('fr');
      var settled = 0.0;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(body: _stage(tr, (p) => settled = p))));
      /* the fingers lift OUTSIDE the page area: the cancel keeps
         the zoom, nothing applies to the last known focal */
      await _pinch(tester, 1.45, endAt: const Offset(-40, -40));
      expect(settled, 0.0);
      expect(find.text('145 %'), findsNothing);
    });
  });

  group('pdf editor review states', () {
    // original file: pdf_editor_review_states_test.dart
    /* Lot 352: the review states of the third parties ( /Marked,
       /Accepted ... ) parse into the model, they never become marks
       and the map voyage keeps them. Pure walks, the suite judges.
        */

    test('annotFromParsedDict reads /StateModel and its /State', () {
      final a = annotFromParsedDict({
        'Subtype': 'Text',
        'Rect': [10, 30, 110, 80],
        'StateModel': 'Marked',
        'State': 'Marked',
      }, page: 1)!;
      expect(a.stateModel, 'Marked');
      expect(a.state, 'Marked');
      final b = annotFromParsedDict({
        'Subtype': 'Text',
        'Rect': [10, 30, 110, 80],
        'StateModel': 'Review',
        'State': 'Accepted',
      }, page: 1)!;
      expect(b.stateModel, 'Review');
      expect(b.state, 'Accepted');
    });

    test('markFromAnnot refuses the state annots, no parasite mark', () {
      const a = PdfAnnot(
        subtype: PdfAnnotSubtype.text,
        page: 1,
        rect: [10, 30, 110, 80],
        stateModel: 'Marked',
        state: 'Marked',
      );
      expect(markFromAnnot(a, pageH: 100), isNull);
    });

    test('toMap and fromMap keep the review state on the voyage', () {
      const a = PdfAnnot(
        subtype: PdfAnnotSubtype.text,
        page: 1,
        rect: [10, 30, 110, 80],
        stateModel: 'Review',
        state: 'Accepted',
      );
      final back = PdfAnnot.fromMap(a.toMap())!;
      expect(back.stateModel, 'Review');
      expect(back.state, 'Accepted');
    });
  });

  group('pdf editor runs', () {
    // original file: pdf_editor_runs_test.dart
    /* Lot 312: the styled runs of the typewriter. The export writes
       the /RC the readers of Foxit and PDF-XChange parse, the parser
       reads theirs back tolerantly, the mark to annotation bridge
       carries the fragments, the appearance paints them run by run
       and line by line. Pure walks, no widget, no io.
        */

    test('the runs walk to the rich contents and back, stable', () {
      const runs = [
        PdfMarkRun(text: 'Hello '),
        PdfMarkRun(
            text: 'world', bold: true, fontSize: 16, color: 0xff0000ff),
        PdfMarkRun(text: ' 2x', sup: true),
        PdfMarkRun(
            text: '\nsecond & <line>',
            italic: true,
            underline: true,
            strike: true),
      ];
      final rc = richContentsOfRuns(runs, 14, 0xffdc2626);
      expect(rc, startsWith('<?xml version="1.0"?><body'));
      expect(rc, contains('<p dir="ltr">'));
      /* the defaults of the mark ride on the first span, the run
         overrides on their own */
      expect(rc, contains('font-size:14pt'));
      expect(rc, contains('font-weight:bold'));
      expect(rc, contains('font-size:16pt'));
      expect(rc, contains('color:#0000ff'));
      expect(rc, contains('<sup> 2x</sup>'));
      expect(rc, contains('&amp;'));
      expect(rc, contains('&lt;line&gt;'));
      final back = runsFromRichContents(rc)!;
      expect(plainTextOfRuns(back), plainTextOfRuns(runs));
      /* the second export of the parse answers the same bytes */
      expect(richContentsOfRuns(back, 14, 0xffdc2626), rc);
      expect(back[1].bold, isTrue);
      expect(back[1].fontSize, 16);
      expect(back[1].color, 0xff0000ff);
      expect(back[2].sup, isTrue);
      expect(back.last.italic, isTrue);
      expect(back.last.underline, isTrue);
      expect(back.last.strike, isTrue);
    });

    test('the parser reads the wild bodies, the broken answer null', () {
      /* the numeric entities outside the Windows ANSI: 你好 */
      final cjk = runsFromRichContents(
          '<body><p dir="ltr"><span>&#20320;&#22909;</span></p></body>');
      expect(plainTextOfRuns(cjk!), '你好');
      /* the &#13; line break of Foxit, the <p> of XChange */
      final breaks = runsFromRichContents('<body><p dir="ltr">'
          '<span>a&#13;</span></p><p dir="ltr"><span>b</span></p></body>');
      expect(plainTextOfRuns(breaks!), 'a\nb');
      /* single quoted styles and the numeric weight of the wild */
      final wild = runsFromRichContents(
          "<body><p><span style='font-weight:700;color:#dc2626'>x</span>"
          '</p></body>');
      expect(wild![0].bold, isTrue);
      expect(wild[0].color, 0xffdc2626);
      /* the size of the style answers the run */
      final sized = runsFromRichContents(
          '<body><p><span style="font-size:9.9pt">2</span></p></body>');
      expect(sized![0].fontSize, 9.9);
      /* a broken body answers null, the caller falls back to the
         plain words of /Contents */
      expect(runsFromRichContents('no markup'), isNull);
      expect(runsFromRichContents('<body><p></p></body>'), isNull);
      expect(runsFromRichContents(null), isNull);
      expect(runsFromRichContents(''), isNull);
    });

    test('the run map round trips through PdfMarkRun', () {
      const r = PdfMarkRun(
          text: 'm2', bold: true, italic: true, underline: true,
          strike: true, sup: true, fontSize: 10, color: 0xff00ff00);
      final back = PdfMarkRun.fromMap(r.toMap())!;
      expect(back.text, 'm2');
      expect(back.bold, isTrue);
      expect(back.italic, isTrue);
      expect(back.underline, isTrue);
      expect(back.strike, isTrue);
      expect(back.sup, isTrue);
      expect(back.fontSize, 10);
      expect(back.color, 0xff00ff00);
      /* a map without words answers null */
      expect(PdfMarkRun.fromMap({'b': 1}), isNull);
      expect(runsFromMaps(null), isNull);
      expect(runsFromMaps(const []), isNull);
    });

    test('the mark to annotation bridge carries the runs', () {
      final meta = annotMeta(author: 'Olivier', now: DateTime.utc(2026, 12, 8));
      final a = annotFromMark(
          const PdfMarkModel(
              type: PdfMarkType.typewriter,
              page: 1,
              x: 10, y: 10, w: 100, h: 30,
              text: 'Hello world',
              color: 0xffdc2626,
              fontSize: 12,
              runs: [
                PdfMarkRun(text: 'Hello '),
                PdfMarkRun(text: 'world', bold: true),
              ]),
          pageW: 200,
          pageH: 100,
          meta: meta);
      expect(a.contents, 'Hello world');
      expect(a.runs, isNotNull);
      expect(a.runs!.length, 2);
      expect(a.richContents, contains('font-weight:bold'));
      /* the appearance draws the faces and the words of every run */
      final ap = buildAppearanceObject(a);
      expect(ap, contains('/Helv-Bold'));
      expect(ap, contains('(Hello ) Tj'));
      expect(ap, contains('(world) Tj'));
      /* the map of the annotation round trips the runs ( the
         isolate of the save walks the same maps ) */
      final back = PdfAnnot.fromMap(a.toMap())!;
      expect(back.runs, isNotNull);
      expect(back.runs!.length, 2);
      expect(back.runs![1]['b'], 1);
      expect(back.runs![1]['tx'], 'world');
    });

    test('the annotation to mark bridge reads the runs and the size', () {
      const a = PdfAnnot(
        subtype: PdfAnnotSubtype.freeText,
        page: 1,
        rect: [10, 50, 110, 70],
        contents: 'Salut tout le monde',
        richContents: '<?xml version="1.0"?><body><p dir="ltr">'
            '<span style="font-size:11pt">Salut </span>'
            '<span style="font-weight:bold">tout</span>'
            '<span style="font-style:italic"> le monde</span>'
            '</p></body>',
        defaultStyle: 'font-family:sans-serif; font-size:11pt; '
            'color:#dc2626',
      );
      final m = markFromAnnot(a, pageH: 100)!;
      expect(m.type, PdfMarkType.typewriter);
      expect(m.text, 'Salut tout le monde');
      /* the /DS size answers the mark, the words keep the size
         their author chose */
      expect(m.fontSize, 11);
      expect(m.runs.length, 3);
      expect(m.runs[0].fontSize, 11);
      expect(m.runs[1].bold, isTrue);
      expect(m.runs[2].italic, isTrue);
      expect(plainTextOfRuns(m.runs), 'Salut tout le monde');
    });

    test('the appearance paints every line of the plain words', () {
      final ap = buildAppearanceObject(const PdfAnnot(
        subtype: PdfAnnotSubtype.freeText,
        page: 1,
        rect: [10, 40, 210, 80],
        contents: 'one\ntwo',
      ));
      /* lot 312: the second line paints too, the words never drop
         behind the first line, the four faces sit in the
         resources */
      expect(ap, contains('(one) Tj'));
      expect(ap, contains('(two) Tj'));
      expect(ap, contains('/Helvetica-BoldOblique'));
      /* the plain words paint no rule and no zone ( lot 309 ) */
      expect(ap, isNot(contains('re f')));
      expect(ap, isNot(contains('re S')));
    });

    test('the underline and the strike of a run paint their rules', () {
      final ap = buildAppearanceObject(const PdfAnnot(
        subtype: PdfAnnotSubtype.freeText,
        page: 1,
        rect: [10, 40, 210, 80],
        contents: 'grr',
        runs: [
          {'tx': 'grr', 'u': 1, 's': 1},
        ],
      ));
      /* two filled rules: one under the baseline, one through it */
      expect(ap.split('re f').length, 3);
      expect(ap, contains('/Helv '));
    });

    /* lot 312: the store walks the runs along the clipboard and
       the page plans, a text edit folds them back */
    test('the store keeps the runs through the walks', () {
      final s = MarksStore(author: 'Olivier');
      s.add(const PdfMarkModel(
          type: PdfMarkType.typewriter,
          page: 2,
          x: 0, y: 0, w: 50, h: 20,
          text: 'hi',
          runs: [PdfMarkRun(text: 'hi', bold: true)]));
      final clip = s.copySelection();
      expect(clip, isNotNull);
      expect(s.paste(clip!), isTrue);
      expect(s.marks[1].runs.length, 1);
      expect(s.marks[1].runs[0].bold, isTrue);
      /* every occurrence of the page owns its runs */
      s.remapPagesOfPlan(const [
        PageRef(0, 2, 0),
        PageRef(0, 2, 0),
      ]);
      expect(s.count, 4);
      for (final m in s.marks) {
        expect(m.runs.length, 1);
        expect(m.runs[0].bold, isTrue);
      }
      /* unchanged words keep their styles; lot 316: a change keeps
         the styles around the edit too, the typed words inherit the
         style of the char before the caret ( the old walk folded
         the runs back into plain words ) */
      expect(s.updateSelectedText('hi'), isTrue);
      expect(s.marks[s.selected].runs.length, 1);
      expect(s.updateSelectedText('hi!'), isTrue);
      expect(s.marks[s.selected].runs.length, 1);
      expect(s.marks[s.selected].runs[0].bold, isTrue);
      expect(s.marks[s.selected].text, 'hi!');
    });

    /* lot 316: the rich words of the inline editor. The merge keeps
       the styles around the edit, the style delta splits the range
       at the boundaries, the tri-state reads the uniform style of
       the selection. The cases answer the Python simulation of the
       lot ( work/sim316.walks ): every expect below landed there
       first. */
    test('the merge keeps the styles around the edit', () {
      const runs = [
        PdfMarkRun(text: 'Hello '),
        PdfMarkRun(text: 'world', bold: true),
        PdfMarkRun(text: ' 2x', sup: true),
      ];
      /* typing inside the bold run inherits the bold */
      final a = runsMergedIntoText(runs, 'Hello worlds 2x');
      expect(plainTextOfRuns(a), 'Hello worlds 2x');
      expect(a.length, 3);
      expect(a[0].bold, isFalse);
      expect(a[1].text, 'worlds');
      expect(a[1].bold, isTrue);
      expect(a[2].sup, isTrue);
      /* a deletion keeps the styles around it */
      final b = runsMergedIntoText(runs, 'Hello  2x');
      expect(plainTextOfRuns(b), 'Hello  2x');
      expect(b.length, 2);
      expect(b[1].sup, isTrue);
      /* a replace inside an italic run stays italic */
      final c = runsMergedIntoText(
          const [PdfMarkRun(text: 'abc', italic: true)], 'aXc');
      expect(c.length, 1);
      expect(c[0].italic, isTrue);
      expect(c[0].text, 'aXc');
      /* a whole replace answers plain words, the legacy shape */
      expect(
          runsMergedIntoText(
              const [PdfMarkRun(text: 'abc', italic: true)], 'XYZ'),
          isEmpty);
      expect(runsMergedIntoText(const [PdfMarkRun(text: 'hi')], 'hello'),
          isEmpty);
      /* the append inherits the last char, the prepend stays plain */
      final f = runsMergedIntoText(
          const [PdfMarkRun(text: 'a'), PdfMarkRun(text: 'b', bold: true)],
          'abc');
      expect(f.length, 2);
      expect(f[1].text, 'bc');
      expect(f[1].bold, isTrue);
      final g = runsMergedIntoText(
          const [PdfMarkRun(text: 'a'), PdfMarkRun(text: 'b', bold: true)],
          'Xab');
      expect(g.length, 2);
      expect(g[0].text, 'Xa');
      expect(g[0].bold, isFalse);
      /* the same words answer the same runs, the line breaks ride */
      final h = runsMergedIntoText(runs, 'Hello world 2x');
      expect(h.length, runs.length);
      expect(h[1].bold, isTrue);
      final i = runsMergedIntoText(
          const [PdfMarkRun(text: 'one\ntwo', underline: true)],
          'one\nTwo');
      expect(i.length, 1);
      expect(i[0].text, 'one\nTwo');
      expect(i[0].underline, isTrue);
    });

    test('the style delta splits the range at the boundaries', () {
      const runs = [
        PdfMarkRun(text: 'Hello '),
        PdfMarkRun(text: 'world', bold: true),
      ];
      /* bold over the first word: the run splits, the space keeps
         its plain style */
      final s1 = runsStyledInRange(runs, 0, 5,
          const PdfRunStyleDelta(bold: true));
      expect(plainTextOfRuns(s1), 'Hello world');
      expect(s1.length, 3);
      expect(s1[0].text, 'Hello');
      expect(s1[0].bold, isTrue);
      expect(s1[1].text, ' ');
      expect(s1[1].bold, isFalse);
      expect(s1[2].bold, isTrue);
      /* the whole range wears the ask, the adjacent folds join */
      final s2 = runsStyledInRange(runs, 0, 11, const PdfRunStyleDelta(
          underline: true, fontSize: 18, color: 0xff0000ff));
      expect(s2.length, 2);
      expect(s2[0].underline, isTrue);
      expect(s2[1].bold, isTrue);
      expect(s2[1].underline, isTrue);
      expect(s2[1].fontSize, 18);
      expect(s2[1].color, 0xff0000ff);
      /* unbolding the only styled run answers plain words */
      expect(
          runsStyledInRange(runs, 6, 11,
              const PdfRunStyleDelta(bold: false)),
          isEmpty);
      /* an empty range or an empty delta changes nothing */
      expect(runsStyledInRange(runs, 0, 0, const PdfRunStyleDelta(bold: true)),
          runs);
      expect(
          runsStyledInRange(runs, 0, 11, const PdfRunStyleDelta()),
          runs);
      /* a style spanning a line break splits the fragment */
      final j = runsStyledInRange(
          const [PdfMarkRun(text: 'one\ntwo', underline: true)], 2, 6,
          const PdfRunStyleDelta(bold: true));
      expect(j.length, 3);
      expect(j[1].text, 'e\ntw');
      expect(j[1].bold, isTrue);
      expect(j[1].underline, isTrue);
      expect(j[2].text, 'o');
      expect(j[2].bold, isFalse);
    });

    test('the tri-state reads the uniform style of the range', () {
      const runs = [
        PdfMarkRun(text: 'Hello '),
        PdfMarkRun(text: 'world', bold: true),
      ];
      /* the bold range answers true, the plain flags answer false */
      final t1 = runsStyleInRange(runs, 6, 11);
      expect(t1.bold, isTrue);
      expect(t1.italic, isFalse);
      expect(t1.underline, isFalse);
      expect(t1.strike, isFalse);
      expect(t1.fontSize, isNull);
      expect(t1.color, isNull);
      /* a range that mixes answers null */
      final t2 = runsStyleInRange(runs, 0, 11);
      expect(t2.bold, isNull);
      expect(t2.italic, isFalse);
      /* a mixed underline answers null, the plain flags false */
      final t3 = runsStyleInRange(
          const [PdfMarkRun(text: 'a', underline: true), PdfMarkRun(text: 'b')],
          0, 2);
      expect(t3.underline, isNull);
      expect(t3.bold, isFalse);
      /* an empty range answers the empty delta */
      expect(runsStyleInRange(runs, 0, 0).isEmpty, isTrue);
      /* the uniform size and colour answer their value */
      final t4 = runsStyleInRange(const [
        PdfMarkRun(text: 'ab', fontSize: 16, color: 0xff0000ff),
      ], 0, 2);
      expect(t4.fontSize, 16);
      expect(t4.color, 0xff0000ff);
    });
  });

  group('pdf editor session marks', () {
    // original file: pdf_editor_session_marks_test.dart
    /* Lot 354: the session map of the marks carries the angle of
       the rotation handle and the styled runs of the typewriter:
       the compact JSON of a session keeps them, the old sessions
       without them read their defaults. Pure walks.
        */

    test('markToMap rides the rotation and the runs, the roundtrip keeps them', () {
      final map = markToMap(
        type: 0,
        page: 2,
        x: 10,
        y: 20,
        w: 100,
        h: 40,
        points: const [],
        text: 'hi',
        color: 0xffdc2626,
        fontSize: 14,
        rotation: 30,
        runs: const [
          {'t': 'hi', 'b': 1},
        ],
      );
      expect(map['rot'], 30);
      expect((map['runs'] as List).length, 1);
      final back = markFromMap(map)!;
      expect(back['rot'], 30);
      expect((back['runs'] as List).length, 1);
      expect(((back['runs'] as List).first as Map)['b'], 1);
    });

    test('the old session maps without rot and runs read the defaults', () {
      final old = markFromMap({
        't': 0,
        'p': 1,
        'x': 1.0,
        'y': 2.0,
        'w': 3.0,
        'h': 4.0,
      });
      expect(old!['rot'], 0);
      expect((old['runs'] as List).isEmpty, isTrue);
    });
  });

  group('pdf editor shell', () {
    // original file: pdf_editor_shell_test.dart
    /* Lot 285: the standalone editor shell ( the whole mockup window ):
       the title bar, the ribbon, the document tabs, the side rail, the
       page area and the status bar assemble in one pure widget, the
       backstage covers the stage under the title bar when the File tab
       opens. The screen
       behind ( the worker, the files ) is not under test here.
        */

    testWidgets('empty stage: the mockup window with the empty viewer',
        (tester) async {
      final tr = Translator('fr');
      final a = _lot285FakeActions();
      await _wide(tester);
      final s = _lot285state(hasDoc: false);
      final sig = EditorSignals();

      await tester.pumpWidget(_lot285host(PdfEditorShell(
        translator: tr,
        dark: false,
        state: s,
        signals: sig,
        actions: a,
        onSelectRibbonTab: (_) {},
        onOpenFile: () {},
        backstageOpen: false,
        docs: const [],
        activeDoc: -1,
        onSelectDoc: (_) {},
        onCloseDoc: (_) {},
        onAddDoc: () {},
        onSelectPanel: (_) {},
        onToggleRail: a.toggleRail,
        viewer: _viewer(tr, s),
        onDragWindow: null,
      )));
      await tester.pump();

      /* the empty state of the viewer, the four rail panels, the tabs */
      expect(find.text(tr.t('pdf-v2-empty-title')), findsOneWidget);
      expect(find.text(tr.t('pdf-v2-panel-thumbnails')), findsOneWidget);
      expect(find.text(tr.t('pdf-v2-panel-bookmarks')), findsOneWidget);
      expect(find.text(tr.t('pdf-v2-panel-comments')), findsOneWidget);
      expect(find.text(tr.t('pdf-v2-panel-redaction')), findsOneWidget);
    });

    testWidgets('a document opens: tab, badge, page nav, thumbnails',
        (tester) async {
      final tr = Translator('fr');
      final a = _lot285FakeActions();
      await _wide(tester);
      /* zoom 25 %: the three pages fit the viewport, the lazy list
         builds them all */
      final s = _lot285state(hasDoc: true, zoom: 25);
      final sig = EditorSignals(zoom: 25);

      await tester.pumpWidget(_lot285host(PdfEditorShell(
        translator: tr,
        dark: false,
        state: s,
        signals: sig,
        actions: a,
        onSelectRibbonTab: (_) {},
        onOpenFile: () {},
        backstageOpen: false,
        docs: const [
          DocTabData('/tmp/contrat.pdf', 'contrat.pdf', modified: true)
        ],
        activeDoc: 0,
        onSelectDoc: (_) {},
        onCloseDoc: (_) {},
        onAddDoc: () {},
        onSelectPanel: (_) {},
        onToggleRail: a.toggleRail,
        viewer: _viewer(tr, s),
        onDragWindow: null,
      )));
      await tester.pump();

      /* the title bar badge and the document tab both wear the name */
      expect(find.text('contrat.pdf'), findsWidgets);
      /* lot 437: the tab badge shows the compact letter M, the full word
         Modifie stays in the tooltip; the title bar chip still wears
         the whole word */
      final tabBadge = tester.widget<InkBadge>(find.descendant(
          of: find.byType(DocTabs), matching: find.byType(InkBadge)));
      expect(tabBadge.short, 'M');
      expect(tabBadge.label, tr.t('pdf-v2-badge-modified'));
      expect(
          find.descendant(
              of: find.byType(PdfTitleBar),
              matching: find.text(tr.t('pdf-tb-modified'))),
          findsOneWidget);
      /* the status bar reads Page 1 sur 3 through the glossary */
      expect(find.textContaining('sur 3'), findsOneWidget);
      /* the continuous viewer lists the three pages, the ribbon of
         100 px leaves the stage the room of the three of them ( a
         group of the ribbon that asked the whole width of the strip
         wrapped the strip on four rows and pushed the third page
         out of the lazy list, the trap of lot 436 ) */
      expect(find.byKey(const ValueKey('p1')), findsOneWidget);
      expect(find.byKey(const ValueKey('p3')), findsOneWidget);
      /* the rail lists three thumbnails ( the page field of the
         status bar shows the current page, so 2 and 3 are unique );
         the full width tiles of lot 295 stand far taller than the
         old fixed ones, the third row starts below the cache zone
         of the lazy list, the rail travels to it */
      expect(find.text('2'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('3'),
        150,
        scrollable: find.descendant(
            of: find.byType(ThumbnailsPanel),
            matching: find.byType(Scrollable)),
      );
      await tester.pump();
      expect(find.text('3'), findsOneWidget);
    });

    /* lot 302: the plain tap of a thumbnail tile selects the page
       ( it walks on stage through the same door ), so the copy of
       the vignette then Ctrl+C carries the page, the walk of Foxit
       and PDF-XChange */
    testWidgets('a thumbnail tap selects the page of the tile', (tester) async {
      final tr = Translator('fr');
      final a = _lot285FakeActions();
      await _wide(tester);
      final s = _lot285state(hasDoc: true, zoom: 25);
      final sig = EditorSignals(zoom: 25);

      await tester.pumpWidget(_lot285host(PdfEditorShell(
        translator: tr,
        dark: false,
        state: s,
        signals: sig,
        actions: a,
        onSelectRibbonTab: (_) {},
        onOpenFile: () {},
        backstageOpen: false,
        docs: const [DocTabData('/tmp/contrat.pdf', 'contrat.pdf')],
        activeDoc: 0,
        onSelectDoc: (_) {},
        onCloseDoc: (_) {},
        onAddDoc: () {},
        onSelectPanel: (_) {},
        onToggleRail: a.toggleRail,
        viewer: _viewer(tr, s),
        onDragWindow: null,
      )));
      await tester.pump();

      /* the full width tiles of the rail stand far taller than the
         viewport, the tile of the page 2 travels into view first */
      await tester.scrollUntilVisible(
        find.text('2'),
        150,
        scrollable: find.descendant(
            of: find.byType(ThumbnailsPanel),
            matching: find.byType(Scrollable)),
      );
      await tester.pump();
      await tester.tap(find.text('2'));
      await tester.pump();
      expect(a.calls, contains('tileSel:2'));
      /* the tile never walks the plain goToPage door anymore, the
         stage follows the page the selection carries */
      expect(a.calls, isNot(contains('page:2')));
    });

    testWidgets('the rail hides and the backstage covers the window',
        (tester) async {
      final tr = Translator('fr');
      final a = _lot285FakeActions();
      await _wide(tester);
      final s = _lot285state(hasDoc: true);
      final sig = EditorSignals(railOn: false);

      await tester.pumpWidget(_lot285host(PdfEditorShell(
        translator: tr,
        dark: false,
        state: s,
        signals: sig,
        actions: a,
        onSelectRibbonTab: (_) {},
        onOpenFile: () {},
        backstageOpen: true,
        docs: const [DocTabData('/tmp/contrat.pdf', 'contrat.pdf')],
        activeDoc: 0,
        onSelectDoc: (_) {},
        onCloseDoc: (_) {},
        onAddDoc: () {},
        onSelectPanel: (_) {},
        onToggleRail: a.toggleRail,
        viewer: _viewer(tr, s),
        onDragWindow: null,
        backstage: Container(key: const ValueKey('bs'), color: Colors.red),
      )));
      await tester.pump();

      /* the backstage covers everything */
      expect(find.byKey(const ValueKey('bs')), findsOneWidget);
      /* lot 366: the title bar keeps its seat over the backstage */
      expect(find.byType(PdfTitleBar), findsOneWidget);
      /* the rail is hidden: only its show button stays */
      expect(find.byType(RailShowButton), findsOneWidget);
      expect(find.byType(SideRail), findsNothing);

      /* backstage closed: the show button answers */
      await tester.pumpWidget(_lot285host(PdfEditorShell(
        translator: tr,
        dark: false,
        state: s,
        signals: sig,
        actions: a,
        onSelectRibbonTab: (_) {},
        onOpenFile: () {},
        backstageOpen: false,
        docs: const [DocTabData('/tmp/contrat.pdf', 'contrat.pdf')],
        activeDoc: 0,
        onSelectDoc: (_) {},
        onCloseDoc: (_) {},
        onAddDoc: () {},
        onSelectPanel: (_) {},
        onToggleRail: a.toggleRail,
        viewer: _viewer(tr, s),
        onDragWindow: null,
      )));
      await tester.pump();
      await tester.tap(find.byType(RailShowButton));
      await tester.pump();
      expect(a.calls, contains('rail'));
    });

    /* lot 328: the retained UI. A walk of the zoom rebuilds the
       status bar alone, the ribbon keeps the state it was built
       with: every zone subscribes to the aspects it draws */
    testWidgets('a zoom walk never rebuilds the ribbon', (tester) async {
      final tr = Translator('fr');
      final a = _lot285FakeActions();
      await _wide(tester);
      final s = _lot285state(hasDoc: true);
      final sig = EditorSignals();

      await tester.pumpWidget(_lot285host(PdfEditorShell(
        translator: tr,
        dark: false,
        state: s,
        signals: sig,
        actions: a,
        onSelectRibbonTab: (_) {},
        onOpenFile: () {},
        backstageOpen: false,
        docs: const [DocTabData('/tmp/contrat.pdf', 'contrat.pdf')],
        activeDoc: 0,
        onSelectDoc: (_) {},
        onCloseDoc: (_) {},
        onAddDoc: () {},
        onSelectPanel: (_) {},
        onToggleRail: a.toggleRail,
        viewer: _viewer(tr, s),
        onDragWindow: null,
      )));
      await tester.pump();

      sig.zoom.value = 250;
      await tester.pump();

      /* the status bar follows the walk of the slider, the ribbon
         never heard about it ( it kept the state of its build ) */
      expect(
          tester
              .widget<PdfStatusBar>(find.byType(PdfStatusBar))
              .state
              .zoomPercent,
          250);
      expect(
          tester.widget<PdfRibbon>(find.byType(PdfRibbon)).state.zoomPercent,
          100);
    });

    /* lot 455: the band of the stage walked out ( the ground stays a
       flat solid ), the title bar keeps the tone of the tab strip */
    testWidgets('the stage wears no band, the title bar keeps the strip tone',
        (tester) async {
      final tr = Translator('fr');
      final a = _lot285FakeActions();
      await _wide(tester);
      final s = _lot285state(hasDoc: true);
      final sig = EditorSignals();
      const stageKey = ValueKey('stage');

      await tester.pumpWidget(_lot285host(PdfEditorShell(
        translator: tr,
        dark: false,
        state: s,
        signals: sig,
        actions: a,
        onSelectRibbonTab: (_) {},
        onOpenFile: () {},
        backstageOpen: false,
        docs: const [DocTabData('/tmp/contrat.pdf', 'contrat.pdf')],
        activeDoc: 0,
        onSelectDoc: (_) {},
        onCloseDoc: (_) {},
        onAddDoc: () {},
        onSelectPanel: (_) {},
        onToggleRail: a.toggleRail,
        viewer: const ColoredBox(key: stageKey, color: Colors.grey),
        onDragWindow: null,
      )));
      await tester.pump();

      /* lot 455: no shadow band covers the stage any more, the viewer
         alone fills the ground between the ribbon and the status bar
         ( the source keeps no trace of the bands, the test of the
         lot 455 walks the contract ) */
      expect(find.byKey(stageKey), findsOneWidget);
      expect(tester.widget<ColoredBox>(find.byKey(stageKey)).color,
          Colors.grey);
      /* the bar of the title reads the tone of the strip of the tabs */
      final bar = tester.widget<Material>(find
          .descendant(
              of: find.byType(PdfTitleBar), matching: find.byType(Material))
          .first);
      expect(bar.color, editorPalette(false).strip);
    });
  });

  group('pdf editor side buttons', () {
    // original file: pdf_editor_side_buttons_test.dart
    /* Lot 333: the pure mapping of the raw side buttons of the
       mouse, back rides the undo, forward rides the redo, the plain
       buttons answer nothing.  */

    test('the side buttons of the mouse ride the undo ( lot 333 )', () {
      expect(sideRideOf(kBackMouseButton), -1);
      expect(sideRideOf(kForwardMouseButton), 1);
      /* the plain buttons stay the business of the viewer */
      expect(sideRideOf(kPrimaryButton), 0);
      expect(sideRideOf(kSecondaryButton), 0);
      expect(sideRideOf(kTertiaryButton), 0);
      /* a side button pressed together with the plain button
         answers its side, the walk wins over the click */
      expect(sideRideOf(kPrimaryButton | kBackMouseButton), -1);
      /* back wins when both side buttons press at once */
      expect(sideRideOf(kBackMouseButton | kForwardMouseButton), -1);
      expect(sideRideOf(0), 0);
    });
  });

  group('pdf editor signature status', () {
    // original file: pdf_editor_signature_status_test.dart
    /* Lot 371: the signature status and the save mode it drives, pure
       tests, plus the append-only contract of the incremental save on a
       signed file: the original bytes never move, /Prev walks the
       chain, the second /ID regenerates at every save while the first
       keeps the identity of the original.
        */

    test('the ByteRange covers the whole file only when it spans it',
        () {
      expect(byteRangeCoversAll([0, 20, 80, 20], 100), isTrue);
      expect(byteRangeCoversAll([0, 20, 70, 20], 100), isFalse);
      expect(byteRangeCoversAll([1, 20, 79, 20], 100), isFalse);
      expect(byteRangeCoversAll([0, 20, 80], 100), isFalse);
    });

    test('the status: none, valid, partial', () {
      expect(sigStatusOf([], 100, []), 'none');
      expect(
        sigStatusOf([
          {
            'byteRange': [0, 20, 80, 20]
          }
        ], 100, [true]),
        'valid',
      );
      /* a partial coverage answers partial even when it verifies */
      expect(
        sigStatusOf([
          {
            'byteRange': [0, 20, 70, 20]
          }
        ], 100, [true]),
        'partial',
      );
      /* a full coverage that fails its verification answers partial */
      expect(
        sigStatusOf([
          {
            'byteRange': [0, 20, 80, 20]
          }
        ], 100, [false]),
        'partial',
      );
      /* two signatures, one partial: partial */
      expect(
        sigStatusOf([
          {
            'byteRange': [0, 20, 80, 20]
          },
          {
            'byteRange': [0, 20, 70, 20]
          }
        ], 100, [true, true]),
        'partial',
      );
    });

    test('only a signed or certified file asks an incremental save',
        () {
      expect(needsIncrementalSave('none', false), isFalse);
      expect(needsIncrementalSave('valid', false), isTrue);
      expect(needsIncrementalSave('partial', false), isTrue);
      expect(needsIncrementalSave('none', true), isTrue);
    });

    test('the raw seats of the signed file answer', () {
      final sigs = readSignaturesRaw(_signedPdf());
      expect(sigs.length, 1);
      expect(sigs.first['byteRange'], [0, 20, 80, 20]);
    });

    test('the incremental save appends: the original bytes never '
        'move, /Prev walks the chain', () {
      final src = _signedPdf();
      final out = stampSaveInfo(src, "D:20261212170000+01'00'");
      expect(out.length, greaterThan(src.length));
      expect(out.sublist(0, src.length), src);
      final text = latin1.decode(out);
      expect(text.contains('/Prev'), isTrue);
      /* the /Prev points at the xref of the original */
      final startxref = RegExp(r'startxref\n(\d+)\n%%EOF')
          .firstMatch(latin1.decode(src))!;
      expect(text.contains('/Prev ${startxref.group(1)}'), isTrue);
    });

    test('the second /ID regenerates at every save, the first keeps '
        'the identity of the original', () {
      final src = _signedPdf();
      final a = stampSaveInfo(src, "D:20261212170000+01'00'");
      final b = stampSaveInfo(src, "D:20261212180000+01'00'");
      final idsA = _idsOf(a);
      final idsB = _idsOf(b);
      final original = _idsOf(src);
      expect(idsA.last[0], original.first[0]);
      expect(idsB.last[0], original.first[0]);
      expect(idsA.last[1], isNot(idsB.last[1]));
    });
  });
}


/* Lot 424: the quick access buttons read 45 px, the history sits right
   of the print and the disabled buttons answer the hover like the
   others; the name of the document runs until 45 px before the search
   box.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor/ui/titlebar/doc_name_badge.dart';
import 'package:lestang_outils/pdf_editor/ui/titlebar/qat_buttons.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

class _FakeActions implements PdfEditorActions {
  final calls = <String>[];

  @override
  void undoMark() => calls.add('undo');

  @override
  void redoMark() => calls.add('redo');

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

PdfEditorViewState _state({String name = 'rapport-283.pdf', bool modified = false}) =>
    PdfEditorViewState(
      busy: false,
      hasDocument: true,
      documentPath: '/tmp/$name',
      pageCount: 3,
      selectedCount: 0,
      marksCount: 0,
      recentPaths: ['/tmp/$name'],
      canMakeDefault: false,
      searchOpen: false,
      outlineOpen: false,
      railOpen: false,
      viewMode: 0,
      formatVisible: false,
      dpi: 150,
      quality: 90,
      activeTool: 'select',
      docName: name,
      modified: modified,
      zoomPercent: 100,
      currentPage: 1,
      fileSizeLabel: '1.0 Mo',
      isProtected: false,
      interfaceLang: 'fr',
    );

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  const icons = [
    Icons.folder_open_outlined,
    Icons.save_outlined,
    Icons.print_outlined,
    Icons.undo,
    Icons.redo,
  ];

  testWidgets('the quick access buttons read 45 px of width', (tester) async {
    final tr = Translator('fr');
    await tester.pumpWidget(_host(QatButtons(
      translator: tr,
      palette: editorPalette(false),
      actions: _FakeActions(),
      canUndo: true,
      canRedo: true,
    )));

    for (final icon in icons) {
      final seat = tester.getSize(find.byType(QatButton).at(icons.indexOf(icon)));
      expect(seat.width, kQatButtonWidth);
      expect(seat.height, kQatButtonHeight);
      expect(find.byIcon(icon), findsOneWidget);
    }
  });

  testWidgets('the history sits right of the print', (tester) async {
    final tr = Translator('fr');
    await tester.pumpWidget(_host(QatButtons(
      translator: tr,
      palette: editorPalette(false),
      actions: _FakeActions(),
      canUndo: true,
      canRedo: true,
    )));

    double x(IconData icon) => tester.getCenter(find.byIcon(icon)).dx;
    expect(x(Icons.folder_open_outlined), lessThan(x(Icons.save_outlined)));
    expect(x(Icons.save_outlined), lessThan(x(Icons.print_outlined)));
    expect(x(Icons.print_outlined), lessThan(x(Icons.undo)));
    expect(x(Icons.undo), lessThan(x(Icons.redo)));
  });

  testWidgets('a disabled button answers the hover like the others',
      (tester) async {
    final tr = Translator('fr');
    final palette = editorPalette(false);
    await tester.pumpWidget(_host(QatButtons(
      translator: tr,
      palette: palette,
      actions: _FakeActions(),
      /* lot 424: no history, the pair sleeps */
      canUndo: false,
      canRedo: false,
    )));

    Finder seat(IconData icon) => find
        .ancestor(of: find.byIcon(icon), matching: find.byType(DecoratedBox))
        .first;

    BoxDecoration deco(IconData icon) =>
        tester.widget<DecoratedBox>(seat(icon)).decoration as BoxDecoration;

    expect(deco(Icons.undo).color, Colors.transparent);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byIcon(Icons.undo)));
    await tester.pumpAndSettle();
    expect(deco(Icons.undo).color, palette.hover);

    /* the pointer leaves, the wash leaves */
    await mouse.moveTo(const Offset(1, 1));
    await tester.pumpAndSettle();
    expect(deco(Icons.undo).color, Colors.transparent);
  });

  testWidgets('the name of the document stops 45 px before the search',
      (tester) async {
    final tr = Translator('fr');
    await tester.pumpWidget(_host(SizedBox(
      width: 300,
      child: DocNameBadge(
        translator: tr,
        palette: editorPalette(false),
        state: _state(name: 'un-nom-de-document-vraiment-tres-long.pdf'),
      ),
    )));

    final text = tester.getRect(find.byType(Text));
    /* lot 424: the 45 px the search box keeps, and the room the name
       really used */
    expect(text.right, lessThanOrEqualTo(300 - kDocNameGap + 0.5));
    expect(text.width, greaterThan(200));
  });
}

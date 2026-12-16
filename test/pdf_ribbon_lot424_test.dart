/* Lot 424: the Expand button rides the middle of the tabs and lost its
   chevron, and a ribbon that came for one visit folds at its next
   click, the gesture of Word.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/pdf_ribbon.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_model.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_tab_strip.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

class _FakeActions implements PdfEditorActions {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

PdfEditorViewState _state() => const PdfEditorViewState(
      busy: false,
      hasDocument: true,
      documentPath: '/tmp/rapport-283.pdf',
      pageCount: 3,
      selectedCount: 0,
      marksCount: 0,
      recentPaths: ['/tmp/rapport-283.pdf'],
      canMakeDefault: false,
      searchOpen: false,
      outlineOpen: false,
      railOpen: false,
      viewMode: 0,
      formatVisible: false,
      dpi: 150,
      quality: 90,
      activeTool: 'select',
      docName: 'rapport-283.pdf',
      modified: false,
      zoomPercent: 100,
      currentPage: 1,
      fileSizeLabel: '1.0 Mo',
      isProtected: false,
      interfaceLang: 'fr',
    );

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('the Expand button rides the tabs and carries no chevron',
      (tester) async {
    final tr = Translator('fr');
    tester.view.physicalSize = const Size(1200, 400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_host(RibbonTabStrip(
      translator: tr,
      palette: editorPalette(false),
      tab: PdfRibbonTab.home,
      formatVisible: false,
      fileOpen: false,
      onSelectTab: (_) {},
      onOpenFile: () {},
      collapsed: true,
      onToggle: () {},
    )));

    final label = find.text(tr.t('pdf-ribbon-expand'));
    expect(label, findsOneWidget);
    /* lot 424: the word alone, the chevron left the button */
    expect(find.byIcon(Icons.expand_more), findsNothing);

    /* the middle of the button sits on the middle of the tabs, not on
       the floor of the strip */
    final seat = tester.getCenter(label);
    final tab = tester.getCenter(find.text(tr.t('home')));
    expect((seat.dy - tab.dy).abs(), lessThan(1.5));

    /* and it keeps the height of the Reply button of the threads */
    final frame = tester.getSize(
        find.ancestor(of: label, matching: find.byType(Container)).first);
    expect(frame.height, kRibbonExpandHeight);
  });

  testWidgets('a ribbon that came for one visit folds at its next click',
      (tester) async {
    final tr = Translator('fr');
    var folded = 0;

    await tester.pumpWidget(_host(PdfRibbon(
      translator: tr,
      dark: false,
      state: _state(),
      actions: _FakeActions(),
      tab: PdfRibbonTab.home,
      onSelectTab: (_) {},
      onOpenFile: () {},
      fileOpen: false,
      transient: true,
      onFold: () => folded++,
    )));

    expect(find.text(tr.t('pdf-group-clipboard')), findsOneWidget);
    await tester.tap(find.text(tr.t('pdf-group-clipboard')));
    await tester.pump();
    expect(folded, 1);
  });

  testWidgets('a pinned ribbon ignores the click of its body',
      (tester) async {
    final tr = Translator('fr');
    var folded = 0;

    await tester.pumpWidget(_host(PdfRibbon(
      translator: tr,
      dark: false,
      state: _state(),
      actions: _FakeActions(),
      tab: PdfRibbonTab.home,
      onSelectTab: (_) {},
      onOpenFile: () {},
      fileOpen: false,
      onFold: () => folded++,
    )));

    await tester.tap(find.text(tr.t('pdf-group-clipboard')));
    await tester.pump();
    expect(folded, 0);
  });
}

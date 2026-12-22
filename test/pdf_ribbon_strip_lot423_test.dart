/* Lot 550: the double click reads an injected clock, so this test no
   longer depends on the real time of a loaded macOS runner.
   Lot 423: the row of the ribbon tabs folds the strip on a double
   click, the Deplier button of the right end brings it back and
   only shows while the strip is folded. The row reads Affichage
   after the rename, Protéger right after it.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_model.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_tab_strip.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('a double click folds the strip, Deplier brings it back',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final tr = Translator('fr');
    var open = true;
    var fakeNow = DateTime.utc(2026);

    await tester.pumpWidget(_host(StatefulBuilder(
      builder: (context, setLocal) => RibbonTabStrip(
        translator: tr,
        palette: editorPalette(false),
        tab: PdfRibbonTab.home,
        formatVisible: false,
        fileOpen: false,
        onSelectTab: (_) {},
        onOpenFile: () {},
        collapsed: !open,
        onToggle: () => setLocal(() => open = !open),
        now: () => fakeNow,
      ),
    )));

    /* the strip is open, the Deplier button owns no seat */
    expect(find.text(tr.t('pdf-ribbon-expand')), findsNothing);

    /* the double click of a tab folds the strip */
    await tester.tap(find.text(tr.t('home')));
    fakeNow = fakeNow.add(const Duration(milliseconds: 60));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.text(tr.t('home')));
    await tester.pumpAndSettle();
    expect(open, isFalse);
    expect(find.text(tr.t('pdf-ribbon-expand')), findsOneWidget);

    /* the button of the right end brings the strip back, then it
       leaves the row */
    await tester.tap(find.text(tr.t('pdf-ribbon-expand')));
    await tester.pumpAndSettle();
    expect(open, isTrue);
    expect(find.text(tr.t('pdf-ribbon-expand')), findsNothing);
  });

  testWidgets('the row reads Affichage then Protéger', (tester) async {
    tester.view.physicalSize = const Size(1400, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final tr = Translator('fr');

    await tester.pumpWidget(_host(RibbonTabStrip(
      translator: tr,
      palette: editorPalette(false),
      tab: PdfRibbonTab.view,
      formatVisible: false,
      fileOpen: false,
      onSelectTab: (_) {},
      onOpenFile: () {},
    )));

    expect(find.text(tr.t('pdf-tab-protect')), findsOneWidget);
    final view = tester.getTopLeft(find.text(tr.t('pdf-tab-view'))).dx;
    final protect = tester.getTopLeft(find.text(tr.t('pdf-tab-protect'))).dx;
    final organize = tester.getTopLeft(find.text(tr.t('pdf-tab-organize'))).dx;
    /* lot 423: the Protect tab walks right after View ( renamed
       Affichage ), before the Organize tab */
    expect(view < protect, isTrue);
    expect(protect < organize, isTrue);
  });
}

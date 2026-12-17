/* Lot 436: the finitions of the chrome that Olivier asked for in one
   walk: the caret of the empty search box and the line of its words,
   the bottom titles of the categories of the ribbon, the pastille of
   the modified badge ( bold, framed in kRedPrimary, centred ), the
   digits of the status bar and the badges of the family.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/home/home_tab.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_category_widget.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_model.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_style.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/number_field.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/status_badge.dart';
import 'package:lestang_outils/pdf_editor/ui/titlebar/doc_name_badge.dart';
import 'package:lestang_outils/pdf_editor/ui/titlebar/title_search_box.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

class _FakeActions implements PdfEditorActions {
  final calls = <String>[];
  @override
  void toggleSearch() => calls.add('search');
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

PdfEditorViewState _state({bool modified = true}) => PdfEditorViewState(
      busy: false,
      hasDocument: true,
      documentPath: '/tmp/contrat.pdf',
      pageCount: 3,
      selectedCount: 0,
      marksCount: 0,
      recentPaths: const [],
      canMakeDefault: false,
      searchOpen: false,
      outlineOpen: false,
      railOpen: false,
      viewMode: 0,
      formatVisible: false,
      dpi: 150,
      quality: 90,
      activeTool: 'select',
      docName: 'contrat.pdf',
      modified: modified,
      zoomPercent: 100,
      currentPage: 1,
      fileSizeLabel: '2.4 Mo',
      isProtected: false,
      interfaceLang: 'fr',
    );

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  /* --------------------------------------------- the search box */

  testWidgets('the box of the bar carries a caret before any letter',
      (tester) async {
    await tester.pumpWidget(_host(Center(
      child: SizedBox(
        width: 240,
        child: TitleSearchBox(
          translator: Translator('fr'),
          palette: editorPalette(false),
          actions: _FakeActions(),
        ),
      ),
    )));
    final field = tester.widget<TextField>(find.byType(TextField));
    /* the caret reads its own height, never the line of a strut that an
       empty text answers with nothing ( Olivier tapped an empty box and
       waited for a bar that only came with the first letter ) */
    expect(field.cursorHeight, kTitleSearchCaret);
    expect(field.cursorHeight, greaterThan(0));
    expect(field.cursorWidth, kTitleSearchCaretWidth);
    /* lot 455: the strut of the lot 439 rides again: the probe of
       the 454 read a bare digit and answered zero on the machine
       of Olivier ( his words read low there ), the strut seats
       every line on the same forced box, the caret keeps its own
       cursorHeight and the empty field keeps its bar */
    expect(field.strutStyle, isNotNull);
    expect(field.strutStyle!.forceStrutHeight, isTrue);
    expect(field.strutStyle!.height, kInkCenteredHeight);
    /* the line of the words puts its caps on the middle of the frame */
    expect(field.style?.height, kInkCenteredHeight);
  });

  testWidgets('the invite and the letters share the line of the frame',
      (tester) async {
    await tester.pumpWidget(_host(Center(
      child: SizedBox(
        width: 600,
        child: TitleSearchBox(
          translator: Translator('fr'),
          palette: editorPalette(false),
          actions: _FakeActions(),
        ),
      ),
    )));
    /* the invite left its three dots in lot 430, it never comes back */
    expect(find.text('Rechercher dans le document'), findsOneWidget);
    expect(find.text('Rechercher dans le document...'), findsNothing);
    /* the frame of 24 px keeps the words on its middle */
    final frame = tester.getRect(find.byType(TitleSearchBox));
    expect(frame.height, kTitleSearchHeight);
  });

  /* --------------------------------------------- the modified badge */

  testWidgets('the badge of the name is framed, bold and centred',
      (tester) async {
    await tester.pumpWidget(_host(Center(
      child: SizedBox(
        width: 320,
        child: DocNameBadge(
          translator: Translator('fr'),
          palette: editorPalette(false),
          state: _state(),
        ),
      ),
    )));
    final label = find.text('Modifié');
    expect(label, findsOneWidget);
    final text = tester.widget<Text>(label);
    /* the words read 10 px ( kFsMicro, the micro step of the charte )
       and semibold 600, on a line whose caps sit on the middle of the
       pastille */
    expect(text.style?.fontSize, kFsMicro);
    expect(text.style?.fontWeight, FontWeight.w600);
    expect(text.style?.height, kInkCenteredHeight);
    final box = tester
        .widgetList<Container>(find.descendant(
            of: find.byType(DocNameBadge), matching: find.byType(Container)))
        .firstWhere((c) =>
            c.decoration is BoxDecoration &&
            (c.decoration! as BoxDecoration).border != null);
    final row = tester.widget<Row>(find.descendant(
        of: find.byWidget(box), matching: find.byType(Row)));
    expect(row.crossAxisAlignment, CrossAxisAlignment.center);
    final deco = box.decoration! as BoxDecoration;
    expect((deco.border! as Border).top.color, kRedPrimary);
    expect((deco.border! as Border).top.width, 1);
    /* the pastille reads a height, not a stack of paddings */
    expect(tester.getSize(find.byWidget(box)).height, kDocBadgeHeight);
  });

  /* --------------------------------------------- the categories */

  Widget categoryOf(RibbonCategorySpec spec, Translator tr, bool last) =>
      RibbonCategoryWidget(
        category: spec,
        mode: RibbonCategoryMode.normal,
        last: last,
        translator: tr,
        palette: editorPalette(false),
        state: _state(),
        actions: _FakeActions(),
      );

  testWidgets('the titles of the categories sit at the bottom, centred',
      (tester) async {
    final tr = Translator('fr');
    final spec = homeTabSpec();
    await tester.pumpWidget(_host(Center(
      child: SizedBox(
        height: kRibbonHeight,
        width: 900,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            categoryOf(spec.categories[0], tr, false),
            categoryOf(spec.categories[1], tr, false),
            categoryOf(spec.categories[2], tr, true),
          ],
        ),
      ),
    )));
    final first = tester.getRect(find.text(tr.t('pdf-group-clipboard')));
    final second = tester.getRect(find.text(tr.t('pdf-group-tools')));
    final third = tester.getRect(find.text(tr.t('pdf-group-annotate')));
    /* one line of titles for the whole strip, whatever the tools above
       them ( the old road stacked the title 3 px under the tools, so a
       tall group carried its title lower than a compact one ) */
    expect((first.bottom - second.bottom).abs(), lessThan(0.5));
    expect((first.bottom - third.bottom).abs(), lessThan(0.5));
    /* the titles sit at the BOTTOM of their group, and every title
       reads CENTRED on its group, so the row of titles answers one
       horizontal alignment ( Olivier read it as unaligned ) */
    final groups = find.byType(RibbonCategoryWidget);
    for (var i = 0; i < 3; i++) {
      final group = tester.getRect(groups.at(i));
      final label = [first, second, third][i];
      expect(label.center.dy, greaterThan(group.center.dy));
      expect(label.center.dx, closeTo(group.center.dx, 0.5));
    }
    expect(tester.widget<Text>(find.text(tr.t('pdf-group-clipboard'))).textAlign,
        TextAlign.center);
  });

  /* --------------------------------------------- the status bar */

  testWidgets('the digits of the page field read the line of the ink',
      (tester) async {
    await tester.pumpWidget(_host(Center(
      child: StatusNumberField(
        palette: editorPalette(false),
        width: 34,
        value: '1',
        min: 1,
        max: 9,
        onApply: (_) {},
      ),
    )));
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.textAlign, TextAlign.center);
    expect(field.style?.fontSize, kFsCaption);
    expect(field.style?.fontWeight, FontWeight.w600);
    expect(field.style?.height, kInkCenteredHeight);
    /* the frame keeps its 28 px, the box of the words keeps its 32 */
    expect(tester.getSize(find.byType(StatusNumberField)).height,
        kStatusFieldH);
    expect(tester.getSize(find.byType(EditableText)).width, 32);
  });

  testWidgets('a badge of the bar reads bold, framed and centred',
      (tester) async {
    await tester.pumpWidget(_host(Center(
      child: StatusBadge(
        icon: Icons.lock,
        label: 'Protégé',
        palette: editorPalette(false),
        tone: kRedPrimary,
        fill: editorPalette(false).accentSoft,
      ),
    )));
    final text = tester.widget<Text>(find.text('Protégé'));
    expect(text.style?.fontWeight, FontWeight.w600);
    expect(text.style?.height, kInkCenteredHeight);
    final box = tester
        .widgetList<Container>(find.descendant(
            of: find.byType(StatusBadge), matching: find.byType(Container)))
        .first;
    final deco = box.decoration! as BoxDecoration;
    expect((deco.border! as Border).top.color, kRedPrimary);
    expect(tester.getSize(find.byWidget(box)).height, kStatusBadgeH);
  });
}

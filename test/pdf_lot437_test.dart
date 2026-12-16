/* Lot 437: the shared modules of the chrome and the last finitions
   Olivier asked for on the screenshots of Acrobat: the ONE badge of
   the app ( shared/ink_badge.dart: semibold 600, a 1 px frame in the
   tone of the family, the words centred on both axes, the compact M
   of a document tab ) and the ONE search field ( shared/search_field.dart:
   the invite and the words on one line, the caret of the empty active
   box, the frame colour of the comments box ), the digits of the
   status bar centred on both axes by construction, the reply flow of
   the comments panel ( the Reply button hides while its composer
   reads five lines ), the centred initials of the avatars and the
   stronger bands of the stage shadow.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show RenderBox, RenderEditable, RenderObject;
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/model/comment_threads.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/ui/doctabs/doc_tabs.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/comment_thread_view.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/comments_panel.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/ink_badge.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/search_field.dart';
import 'package:lestang_outils/pdf_editor/ui/shell/stage_shadow.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/number_field.dart';
import 'package:lestang_outils/pdf_editor/ui/titlebar/title_search_box.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

class _FakeActions implements PdfEditorActions {
  final calls = <String>[];
  @override
  void toggleSearch() => calls.add('search');
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Widget _host(Widget child) =>
    MaterialApp(home: Scaffold(body: SizedBox(width: 452, child: child)));

/* lot 441: the editable of a field sits under the composition
   callbacks of the input connection ( the render object of the
   EditableText widget is the callback, the editable walks under
   it ) */
RenderEditable editableOf(WidgetTester tester) {
  final root =
      tester.renderObject<RenderObject>(find.byType(EditableText));
  RenderEditable? found;
  void walk(RenderObject o) {
    if (found != null) return;
    if (o is RenderEditable) {
      found = o;
      return;
    }
    o.visitChildren(walk);
  }
  walk(root);
  return found!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /* ------------------------------------------- the shared badge */

  test('the compact word of a badge: the first letter when the script '
      'carries a case, a bullet otherwise', () {
    expect(badgeShortLabel('Modifié'), 'M');
    expect(badgeShortLabel('modified'), 'M');
    expect(badgeShortLabel('изменён'), 'И');
    expect(badgeShortLabel('Τροποποιημένο'), 'Τ');
    expect(badgeShortLabel('修改'), '•');
    expect(badgeShortLabel('معدّل'), '•');
    expect(badgeShortLabel(''), '•');
  });

  testWidgets('the shared badge: semibold, framed, centred on both axes',
      (tester) async {
    final p = editorPalette(false);
    await tester.pumpWidget(_host(Center(
      child: InkBadge(
        label: 'Modifié',
        short: 'M',
        tone: kRedPrimary,
        fill: p.accentSoft,
        ink: p.accent,
      ),
    )));
    /* the compact word rides the pill, the tooltip keeps the sentence */
    expect(find.text('M'), findsOneWidget);
    expect(tester.widget<Tooltip>(find.byType(Tooltip)).message, 'Modifié');
    final text = tester.widget<Text>(find.text('M'));
    expect(text.style?.fontWeight, FontWeight.w600);
    expect(text.style?.fontWeight, kBadgeWeight);
    expect(text.style?.height, kInkCenteredHeight);
    expect(text.style?.fontSize, kFsMicro);
    final box = tester
        .widgetList<Container>(find.descendant(
            of: find.byType(InkBadge), matching: find.byType(Container)))
        .firstWhere((c) =>
            c.decoration is BoxDecoration &&
            (c.decoration! as BoxDecoration).border != null);
    final deco = box.decoration! as BoxDecoration;
    expect((deco.border! as Border).top.color, kRedPrimary);
    expect((deco.border! as Border).top.width, 1);
    final boxRect = tester.getRect(find.byWidget(box));
    expect(boxRect.height, 18);
    final row = tester.widget<Row>(find.descendant(
        of: find.byWidget(box), matching: find.byType(Row)));
    expect(row.crossAxisAlignment, CrossAxisAlignment.center);
    /* the words sit on the middle of the pill on both axes */
    final textRect = tester.getRect(find.text('M'));
    expect((textRect.center.dy - boxRect.center.dy).abs(), lessThan(0.5));
    expect((textRect.center.dx - boxRect.center.dx).abs(), lessThan(0.5));
  });

  testWidgets('the tab wears the compact M of the modified badge',
      (tester) async {
    final tr = Translator('fr');
    await tester.pumpWidget(_host(DocTabs(
      translator: tr,
      dark: false,
      docs: const [DocTabData('/a.pdf', 'a.pdf', modified: true)],
      active: 0,
      onSelect: (_) {},
      onClose: (_) {},
      onAdd: () {},
    )));
    final badge = tester.widget<InkBadge>(find.descendant(
        of: find.byType(DocTabs), matching: find.byType(InkBadge)));
    expect(badge.short, 'M');
    expect(badge.label, tr.t('pdf-v2-badge-modified'));
    expect(badge.tone, kRedPrimary);
    expect(find.text('M'), findsOneWidget);
    expect(find.text(tr.t('pdf-v2-badge-modified')), findsNothing);
  });

  /* ---------------------------------------- the shared search field */

  testWidgets('the shared field: one line for the invite and the words, '
      'a caret for the empty box, the frame colour of the caller',
      (tester) async {
    final ctl = TextEditingController();
    final focus = FocusNode();
    var frameTaps = 0;
    const border = Color(0xFF6B7280);
    await tester.pumpWidget(_host(Center(
      child: SizedBox(
        width: 600,
        child: EditorSearchField(
          controller: ctl,
          focusNode: focus,
          hint: 'Rechercher dans les commentaires',
          fill: Colors.white,
          border: border,
          ink: Colors.black,
          muted: Colors.grey,
          onFrameTap: () => frameTaps++,
        ),
      ),
    )));
    /* the frame wears the colour the caller passes */
    final frame = tester
        .widgetList<Container>(find.descendant(
            of: find.byType(EditorSearchField),
            matching: find.byType(Container)))
        .firstWhere((c) =>
            c.decoration is BoxDecoration &&
            (c.decoration! as BoxDecoration).border != null);
    final deco = frame.decoration! as BoxDecoration;
    expect((deco.border! as Border).top.color, border);
    /* lot 441: the invite rides inside the field: the hint and the
       words share the very baseline of the editable */
    final hintBox = tester.renderObject<RenderBox>(
        find.text('Rechercher dans les commentaires'));
    final editable = editableOf(tester);
    double base(RenderBox b) => b
        .localToGlobal(
            Offset(0, b.getDistanceToBaseline(TextBaseline.alphabetic)!))
        .dy;
    expect((base(hintBox) - base(editable)).abs(), lessThan(0.5));
    final field = tester.widget<TextField>(find.byType(TextField));
    /* lot 440: the words ride the very path of the invite, no strut
       sits their baseline low */
    expect(field.strutStyle, isNull);
    /* lot 438: the line box of the words reads the ink-centred
       height of the charter */
    expect(field.style?.height, closeTo(kInkCenteredHeight, 0.001));
    expect(field.cursorHeight, kSearchCaretDefault);
    expect(field.cursorHeight, greaterThan(0));
    /* a tap on the frame wakes the field: the caret blinks in an
       empty box */
    await tester.tapAt(
        tester.getTopLeft(find.byType(EditorSearchField)) +
            const Offset(3, 12));
    await tester.pump();
    expect(frameTaps, 1);
    expect(focus.hasFocus, isTrue);
    expect(ctl.text.isEmpty, isTrue);
  });

  testWidgets('the box of the bar walks the shared field, with the frame '
      'colour of the comments box', (tester) async {
    final tr = Translator('fr');
    final p = editorPalette(false);
    final focus = FocusNode();
    final actions = _FakeActions();
    await tester.pumpWidget(_host(Center(
      child: SizedBox(
        width: 600,
        child: TitleSearchBox(
          translator: tr,
          palette: p,
          actions: actions,
          focusNode: focus,
          width: 600,
        ),
      ),
    )));
    /* the frame of the bar reads the frame of the comments search box */
    final frame = tester
        .widgetList<Container>(find.descendant(
            of: find.byType(TitleSearchBox),
            matching: find.byType(Container)))
        .firstWhere((c) =>
            c.decoration is BoxDecoration &&
            (c.decoration! as BoxDecoration).border != null);
    final deco = frame.decoration! as BoxDecoration;
    expect((deco.border! as Border).top.color, threadButtonBorder(false, p));
    /* lot 441: the invite rides inside the field: the words centre in
       the frame, the hint shares their very baseline */
    final box = tester.getRect(find.byType(TitleSearchBox));
    expect(box.height, kTitleSearchHeight);
    final words = tester.getRect(find.byType(EditableText));
    expect((words.center.dy - box.center.dy).abs(), lessThan(0.5));
    final hintBox = tester.renderObject<RenderBox>(
        find.text('Rechercher dans le document'));
    final editable = editableOf(tester);
    double base(RenderBox b) => b
        .localToGlobal(
            Offset(0, b.getDistanceToBaseline(TextBaseline.alphabetic)!))
        .dy;
    expect((base(hintBox) - base(editable)).abs(), lessThan(0.5));
    /* the caret of the empty active box reads its own height */
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.cursorHeight, kTitleSearchCaret);
    /* lot 440: no strut on the words of the title search either */
    expect(field.strutStyle, isNull);
    /* a tap on the frame wakes the search and the field itself */
    await tester.tapAt(
        tester.getTopLeft(find.byType(TitleSearchBox)) + const Offset(3, 12));
    await tester.pump();
    expect(actions.calls, contains('search'));
    expect(focus.hasFocus, isTrue);
  });

  /* --------------------------------------------- the status bar */

  testWidgets('the digits of the status field fill the inner box and sit '
      'on its middle, on both axes', (tester) async {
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
    final field = tester.getRect(find.byType(StatusNumberField));
    expect(field.width, 34);
    expect(field.height, kStatusFieldH);
    final words = tester.getRect(find.byType(EditableText));
    expect(words.width, closeTo(32, 0.5));
    expect((words.center.dx - field.center.dx).abs(), lessThan(0.5));
    expect((words.center.dy - field.center.dy).abs(), lessThan(0.5));
    final tf = tester.widget<TextField>(find.byType(TextField));
    /* lot 440: the digits ride the bare line box of their style */
    expect(tf.strutStyle, isNull);
    expect(tf.style?.height, kInkCenteredHeight);
  });

  /* ------------------------------------------- the comments panel */

  testWidgets('the panel: the shared search box, the centred filter '
      'labels, the reply flow, the centred avatar', (tester) async {
    final tr = Translator('fr');
    final p = editorPalette(false);
    final s = CommentThreadsStore(author: 'Olivier');
    final t = s.openOrCreate(
        markUid: 1,
        kind: PdfThreadKind.highlight,
        color: 0xffdc2626,
        page: 3,
        quote: 'trente (30) jours',
        now: DateTime(2026, 12, 15, 9, 40));
    s.sendRoot(t.id, 'Le client a déjà accepté trente jours.');
    final sent = <List<dynamic>>[];
    await tester.pumpWidget(_host(CommentThreadsPanel(
      dark: false,
      translator: tr,
      threads: s.threads,
      selfAuthor: 'Olivier',
      hasDocument: true,
      actions: CommentPanelActions(
        onReply: (threadId, messageId, text) =>
            sent.add([threadId, messageId, text]),
      ),
    )));
    /* the search box of the panel IS the shared field, with the frame
       colour of the comments */
    final search =
        tester.widget<EditorSearchField>(find.byType(EditorSearchField));
    expect(search.border, threadButtonBorder(false, p));
    expect(search.hint, 'Rechercher dans les commentaires');
    /* the labels of the three filters sit on the middle of their
       frames ( Statut, Auteur, Page ) */
    final menus = find
        .byWidgetPredicate((w) => w is PopupMenuButton)
        .evaluate()
        .where((e) => find
            .descendant(
                of: find.byWidget(e.widget),
                matching: find.byIcon(Icons.keyboard_arrow_down_outlined))
            .evaluate()
            .isNotEmpty)
        .toList();
    expect(menus.length, 3);
    for (final e in menus) {
      final menuRect = tester.getRect(find.byWidget(e.widget));
      final label = find.descendant(
          of: find.byWidget(e.widget), matching: find.byType(Text));
      expect(label, findsOneWidget);
      final labelRect = tester.getRect(label);
      expect((labelRect.center.dy - menuRect.center.dy).abs(), lessThan(0.5),
          reason: 'the filter label is not centred in its frame');
    }
    /* the initials of the avatar sit on the middle of the circle */
    final avatar = find.descendant(
        of: find.byType(CommentThreadView),
        matching: find.byWidgetPredicate((w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).shape == BoxShape.circle));
    expect(avatar, findsOneWidget);
    final avatarRect = tester.getRect(avatar);
    expect(avatarRect.width, 21);
    final initials = tester.getRect(find.text('OL'));
    expect((initials.center.dy - avatarRect.center.dy).abs(), lessThan(0.5));
    expect((initials.center.dx - avatarRect.center.dx).abs(), lessThan(0.5));
    /* the reply flow: the Reply button hides while its composer is
       open, the composer reads a fixed height of five lines */
    expect(find.text(tr.t('pdf-thread-reply')), findsOneWidget);
    await tester.tap(find.text(tr.t('pdf-thread-reply')));
    await tester.pump();
    expect(find.text(tr.t('pdf-thread-reply')), findsNothing);
    final composer = find.byWidgetPredicate(
        (w) => w is SizedBox && w.height == kComposerLines * kComposerLineH + 10);
    expect(composer, findsOneWidget);
    expect(tester.getRect(composer).height, kComposerLines * kComposerLineH + 10);
    /* Enregistrer walks the words and brings the button back */
    await tester.enterText(
        find.widgetWithText(TextField, tr.t('pdf-thread-reply-hint')),
        'les mots de la reponse');
    await tester.tap(find.text(tr.t('pdf-thread-save')));
    await tester.pump();
    expect(sent, [
      [t.id, t.root.id, 'les mots de la reponse']
    ]);
    expect(find.text(tr.t('pdf-thread-reply')), findsOneWidget);
    /* Annuler brings it back too */
    await tester.tap(find.text(tr.t('pdf-thread-reply')));
    await tester.pump();
    expect(find.text(tr.t('pdf-thread-reply')), findsNothing);
    await tester.tap(find.text(tr.t('pdf-thread-cancel')));
    await tester.pump();
    expect(find.text(tr.t('pdf-thread-reply')), findsOneWidget);
    expect(sent.length, 1);
  });

  /* --------------------------------------------- the stage shadow */

  testWidgets('the shadow band of the stage reads at a glance and ignores '
      'the pointer', (tester) async {
    await tester.pumpWidget(_host(const Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: 400,
        child: StageShadow(top: true, dark: false),
      ),
    )));
    final band = tester.getRect(find.byType(StageShadow));
    expect(band.height, kStageShadowHeight);
    expect(
        find.descendant(
            of: find.byType(StageShadow), matching: find.byType(IgnorePointer)),
        findsOneWidget);
    final deco = tester.widget<DecoratedBox>(find.descendant(
        of: find.byType(StageShadow), matching: find.byType(DecoratedBox)));
    final gradient =
        (deco.decoration as BoxDecoration).gradient! as LinearGradient;
    expect(gradient.colors.first.alpha, greaterThanOrEqualTo(0.2));
    expect(gradient.colors.last.alpha, 0);
    final line = tester.widget<ColoredBox>(find.descendant(
        of: find.byType(StageShadow), matching: find.byType(ColoredBox)));
    expect(line.color.alpha, greaterThanOrEqualTo(0.3));
  });
}

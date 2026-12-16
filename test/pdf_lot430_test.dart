/* Lot 430: the seven asks of Olivier after the lot 428, one test per
   walk: the frame of the search box centred in the title bar and the
   invite centred in that frame ( the words read as the invite of a
   field, the shared module of the long labels, no three dots ), the
   badge of the modified document right AFTER the name, the field of
   the status bar at 28 px with its digits centred both ways, the
   invite of the comment panel without its dots, and the ONE table of
   the chords ( model/editor_shortcuts.dart ) that carries the
   keyboard of the window, Ctrl on Windows and Cmd on the Mac.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/editor_shortcuts.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor/ui/doctabs/doc_tabs.dart' show tabStepForKey;
import 'package:lestang_outils/pdf_editor/ui/rail/comments_panel.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/search_field.dart'
    show EditorSearchField;
import 'package:lestang_outils/pdf_editor/ui/statusbar/number_field.dart'
    show StatusNumberField, kStatusFieldH;
import 'package:lestang_outils/pdf_editor/ui/titlebar/doc_name_badge.dart'
    show DocNameBadge, kDocNameGap;
import 'package:lestang_outils/pdf_editor/ui/titlebar/title_search_box.dart'
    show TitleSearchBox, kTitleSearchHeight;
import 'package:lestang_outils/shared/palette_editor.dart';

class _FakeActions implements PdfEditorActions {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

PdfEditorViewState _state({String? name = 'rapport.pdf', bool modified = true}) =>
    PdfEditorViewState(
      busy: false,
      hasDocument: true,
      documentPath: '/a.pdf',
      pageCount: 3,
      selectedCount: 0,
      marksCount: 0,
      recentPaths: const [],
      canMakeDefault: false,
      searchOpen: false,
      outlineOpen: false,
      railOpen: false,
      viewMode: 1,
      formatVisible: false,
      dpi: 150,
      quality: 90,
      activeTool: 'select',
      docName: name,
      modified: modified,
      zoomPercent: 100,
      currentPage: 1,
      fileSizeLabel: '1 Ko',
      isProtected: false,
      interfaceLang: 'fr',
    );

EditorCommand? _q(
  LogicalKeyboardKey key, {
  bool ctrl = false,
  bool shift = false,
  bool alt = false,
  bool meta = false,
  bool isMac = false,
}) =>
    commandOf(key,
        ctrl: ctrl, shift: shift, alt: alt, meta: meta, isMac: isMac);

void main() {
  /* ------------------------------------- the ONE table of the chords */

  test('no exact chord answers two commands', () {
    /* the loose chords ( the keys of the hand ) answer whatever the
       modifiers do, they are compared apart: two of them on the same
       key would be a real conflict */
    final exact = <String, EditorCommand>{};
    final loose = <int, EditorCommand>{};
    for (final entry in kEditorShortcuts.entries) {
      for (final c in entry.value) {
        if (c.loose) {
          expect(loose.containsKey(c.key.keyId), isFalse,
              reason: '${c.key.debugName} answers both ${loose[c.key.keyId]}'
                  ' and ${entry.key}');
          loose[c.key.keyId] = entry.key;
          continue;
        }
        final sig = '${c.key.keyId}/${c.ctrl}/${c.shift}/${c.alt}';
        expect(exact.containsKey(sig), isFalse,
            reason: '$sig answers both ${exact[sig]} and ${entry.key}');
        exact[sig] = entry.key;
      }
    }
    /* the loose keys answer whatever the modifiers do, so the table
       reads its rows in order: the exact chords of the strip ( the
       Ctrl+PageUp of the tab walk ) sit BEFORE the loose page walk
       they share their key with, and the first answer wins */
    expect(
        kEditorShortcuts.keys.toList().indexOf(EditorCommand.prevTab) <
            kEditorShortcuts.keys.toList().indexOf(EditorCommand.prevPage),
        isTrue);
  });

  test('Ctrl on Windows, Cmd on the Mac, Ctrl still read there', () {
    expect(_q(LogicalKeyboardKey.keyF, ctrl: true), EditorCommand.find);
    expect(_q(LogicalKeyboardKey.keyF, meta: true, isMac: true),
        EditorCommand.find);
    /* the hand that came from the other system keeps its gesture */
    expect(_q(LogicalKeyboardKey.keyF, ctrl: true, isMac: true),
        EditorCommand.find);
    /* a chord never answers without its primary modifier */
    expect(_q(LogicalKeyboardKey.keyF), isNull);
    /* and a stray shift never answers the plain key */
    expect(_q(LogicalKeyboardKey.keyS, ctrl: true), EditorCommand.save);
    expect(_q(LogicalKeyboardKey.keyS, ctrl: true, shift: true),
        EditorCommand.saveAs);
    expect(_q(LogicalKeyboardKey.keyZ, ctrl: true, shift: true),
        EditorCommand.redo);
    expect(_q(LogicalKeyboardKey.keyO), isNull);
  });

  test('the tab walk keeps its keys, Ctrl+PageUp never steps a page', () {
    expect(_q(LogicalKeyboardKey.pageDown, ctrl: true), EditorCommand.nextTab);
    expect(_q(LogicalKeyboardKey.pageUp, ctrl: true), EditorCommand.prevTab);
    expect(_q(LogicalKeyboardKey.tab, ctrl: true), EditorCommand.nextTab);
    expect(_q(LogicalKeyboardKey.tab, ctrl: true, shift: true),
        EditorCommand.prevTab);
    /* the walk of the strip answers the step, the Shift+PageUp of the
       lot 428 still answers nothing at all */
    expect(
        tabStepForKey(LogicalKeyboardKey.pageDown,
            ctrl: true, shift: false, docCount: 3),
        1);
    expect(
        tabStepForKey(LogicalKeyboardKey.pageUp,
            ctrl: true, shift: false, docCount: 3),
        -1);
    expect(
        tabStepForKey(LogicalKeyboardKey.pageUp,
            ctrl: true, shift: true, docCount: 3),
        isNull);
    expect(
        tabStepForKey(LogicalKeyboardKey.pageDown,
            ctrl: true, shift: false, docCount: 1),
        isNull);
  });

  test('the words of a chord come from the chord itself', () {
    expect(chordLabel(EditorCommand.save), contains('Ctrl'));
    expect(chordLabel(EditorCommand.save, isMac: true), startsWith('Cmd'));
    expect(chordLabel(EditorCommand.saveAs), contains('Maj'));
    expect(chordLabel(EditorCommand.find, isMac: true), 'Cmd+F');
    expect(chordLabel(EditorCommand.find), 'Ctrl+F');
  });

  /* ------------------------------------------ the box of the search */

  testWidgets('the frame of the box is centred, the invite on its middle',
      (tester) async {
    await tester.pumpWidget(_host(Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        key: const ValueKey('bar'),
        height: 40,
        width: 400,
        child: Row(children: [
          Expanded(
            child: TitleSearchBox(
              translator: Translator('fr'),
              palette: editorPalette(false),
              actions: _FakeActions(),
            ),
          ),
        ]),
      ),
    )));
    final bar = tester.getRect(find.byKey(const ValueKey('bar')));
    final box = tester.getRect(find.byType(TitleSearchBox));
    expect(box.height, kTitleSearchHeight);
    /* the bar of 40 centres the frame: ( 40 - 24 ) / 2 = 8 px above
       and 8 below, the two seats of the air of the frame */
    expect((box.center.dy - bar.center.dy).abs(), lessThan(0.5));
    expect(box.top - bar.top, closeTo((40 - kTitleSearchHeight) / 2, 0.5));
    expect(bar.bottom - box.bottom,
        closeTo((40 - kTitleSearchHeight) / 2, 0.5));
    /* lot 441: the invite rides INSIDE the field, the decorator sits
       it on the very baseline of the words, and the line of the words
       keeps the middle of the frame ( the screenshot of Olivier read
       the words 5 px low ) */
    final words = tester.getRect(find.byType(EditableText));
    expect((words.center.dy - box.center.dy).abs(), lessThan(1.0));
    /* the invite NAMES the field, it never trails off: the SOURCE of
       the field is read, not the drawn line ( the font of the tests
       is wider than the font of the platform, the invite may wear its
       marker in a narrow box while the words of the user read whole ) */
    final label = translateIn('fr', 'pdf-tb-search');
    expect(label, 'Rechercher dans le document');
    expect(
        tester
            .widget<EditorSearchField>(find.byType(EditorSearchField))
            .hint,
        label);
  });

  /* ----------------------------------------------- the modified badge */

  testWidgets('the badge rides right after the name, not at the far right',
      (tester) async {
    await tester.pumpWidget(_host(Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        key: const ValueKey('bar'),
        height: 40,
        width: 700,
        child: Row(children: [
          Expanded(
            child: DocNameBadge(
              translator: Translator('fr'),
              palette: editorPalette(false),
              state: _state(),
            ),
          ),
          const SizedBox(width: 200),
        ]),
      ),
    )));
    final bar = tester.getRect(find.byKey(const ValueKey('bar')));
    final name = tester.getRect(find.text('rapport.pdf'));
    final badge = tester.getRect(find.text(translateIn('fr', 'pdf-tb-modified')));
    /* 13 px from the name to its first letter: the 6 px of air of the
       cluster, the 1 px frame of the pastille ( lot 436 ) and its 6 px
       of padding ( the box of the badge starts at 6, its words at 13 ),
       whatever the room of the bar */
    expect(badge.left - name.right, closeTo(13, 0.6));
    /* the room the search box keeps in front of the name stays the
       last word of the cluster, the badge never crosses it */
    expect(bar.right - badge.right, greaterThan(kDocNameGap));
    expect(name.left - bar.left, closeTo(10, 0.6));
  });

  testWidgets('a saved document carries no badge', (tester) async {
    await tester.pumpWidget(_host(Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        height: 40,
        width: 700,
        child: DocNameBadge(
          translator: Translator('fr'),
          palette: editorPalette(false),
          state: _state(modified: false),
        ),
      ),
    )));
    expect(find.text(translateIn('fr', 'pdf-tb-modified')), findsNothing);
    expect(find.text('rapport.pdf'), findsOneWidget);
  });

  /* ------------------------------------------------ the status bar */

  testWidgets('the field of the status bar reads 28 px, its digits centred',
      (tester) async {
    await tester.pumpWidget(_host(Center(
      child: SizedBox(
        key: const ValueKey('statusbar'),
        height: 45,
        width: 300,
        child: Center(
          child: StatusNumberField(
            palette: editorPalette(false),
            width: 34,
            value: '1',
            min: 1,
            max: 9,
            onApply: (_) {},
          ),
        ),
      ),
    )));
    expect(kStatusFieldH, 28);
    final bar = tester.getRect(find.byKey(const ValueKey('statusbar')));
    final frame = tester.getRect(find.byType(StatusNumberField));
    expect(frame.height, 28);
    /* the frame sits on the middle of the bar */
    expect((frame.center.dy - bar.center.dy).abs(), lessThan(0.5));
    /* the field spans the frame, the digits sit on its middle both
       ways ( the screenshot read them left of the frame, then high ) */
    final digits = tester.getRect(find.byType(EditableText));
    expect(digits.width, 32);
    expect((digits.center.dx - frame.center.dx).abs(), lessThan(0.01));
    expect((digits.center.dy - frame.center.dy).abs(), lessThan(0.01));
    expect(tester.widget<TextField>(find.byType(TextField)).textAlign,
        TextAlign.center);
  });

  /* ------------------------------------------ the comment search */

  testWidgets('the invite of the comment panel reads without the dots',
      (tester) async {
    await tester.pumpWidget(_host(SizedBox(
      width: 320,
      height: 420,
      child: CommentsPanel(
        dark: false,
        translator: Translator('fr'),
        rows: const [],
        onOpen: (_, _) {},
      ),
    )));
    final label = translateIn('fr', 'pdf-v2-comments-search');
    expect(label, 'Rechercher dans les commentaires');
    /* lot 441: the invite rides inside the field, like the box of the
       search, and the SOURCE of the field names the search without the
       three dots ( the font of the tests is wider than the font of the
       platform, the drawn line may wear the marker ) */
    expect(
        tester
            .widget<EditorSearchField>(find.byType(EditorSearchField))
            .hint,
        label);
  });
}

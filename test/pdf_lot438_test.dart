/* Lot 438: the two repairs of the ONE search field of the editor,
   both born on the real machine of Olivier. The words of the
   comments box lost their input at the FIRST letter: the invite
   kept the first slot of the stack, the words the second, and
   Flutter rebuilt the words from scratch when the invite walked
   out, the element, the connection and the caret died with it.
   The caret of the box of the title bar never showed: the focus
   hid the invite, the same swap ate the words. The suite walks the
   regression: the words keep their ELEMENT, their connection and
   their focus when the invite walks out, the second letter lands
   without a new tap, and the line of the words reads the
   ink-centred height of the charter.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/search_field.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the words keep their element and their input when the '
      'invite walks out: the second letter lands without a new tap',
      (tester) async {
    final ctl = TextEditingController();
    final focus = FocusNode();
    await tester.pumpWidget(_host(Center(
      child: SizedBox(
        width: 600,
        child: EditorSearchField(
          controller: ctl,
          focusNode: focus,
          hint: 'Rechercher dans les commentaires',
          fill: Colors.white,
          border: Colors.grey,
          ink: Colors.black,
          muted: Colors.grey,
        ),
      ),
    )));
    /* the line of the words reads the ink-centred height of the
       charter; lot 455: the strut of the lot 439 rides again, the
       words of the machine of Olivier read low without it */
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.style?.height, kInkCenteredHeight);
    expect(field.strutStyle, isNotNull);
    expect(field.strutStyle!.forceStrutHeight, isTrue);
    expect(field.strutStyle!.height, kInkCenteredHeight);
    /* the user taps the box itself ( the line is 11.8 px tall,
       a blind offset rides under it ), the caret wakes */
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    final wordsBefore = tester.element(find.byType(EditableText));
    /* the FIRST letter walks the invite out: the words keep their
       element, their connection and their focus */
    await tester.enterText(find.byType(TextField), 'a');
    await tester.pump();
    /* lot 441: the invite walks out with the fade of the decorator */
    await tester.pump(const Duration(milliseconds: 500));
    expect(ctl.text, 'a');
    expect(find.text('Rechercher dans les commentaires'), findsNothing);
    expect(tester.element(find.byType(EditableText)), same(wordsBefore));
    expect(focus.hasFocus, isTrue);
    /* the SECOND letter lands without a new tap: the input stayed
       alive, the caret never died at the first letter */
    await tester.enterText(find.byType(TextField), 'ab');
    await tester.pump();
    expect(ctl.text, 'ab');
    expect(focus.hasFocus, isTrue);
  });

  testWidgets('the box of the bar: the caret survives the focus that '
      'hides the invite', (tester) async {
    final tr = Translator('fr');
    final ctl = TextEditingController();
    final focus = FocusNode();
    final actions = _FakeActions();
    await tester.pumpWidget(_host(Center(
      child: SizedBox(
        width: 600,
        child: TitleSearchBox(
          translator: tr,
          palette: editorPalette(false),
          actions: actions,
          controller: ctl,
          focusNode: focus,
          width: 600,
        ),
      ),
    )));
    final wordsBefore = tester.element(find.byType(EditableText));
    /* the tap of the frame wakes the search AND the field: the focus
       hides the invite ( hideHintOnFocus ), the words keep their
       element and their focus, the caret blinks alone in the empty
       box */
    await tester.tapAt(
        tester.getTopLeft(find.byType(TitleSearchBox)) + const Offset(3, 12));
    await tester.pump();
    expect(actions.calls, contains('search'));
    expect(find.text('Rechercher dans le document'), findsNothing);
    expect(focus.hasFocus, isTrue);
    expect(tester.element(find.byType(EditableText)), same(wordsBefore));
    /* the words land without a new tap */
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pump();
    expect(ctl.text, 'abc');
    expect(focus.hasFocus, isTrue);
  });
}

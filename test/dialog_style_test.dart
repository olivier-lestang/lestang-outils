/* Lot 365: the tests of the dialog theme pieces. The tokens pin the
   mockup ( the barrier wash, the corners, the two gaps ), the theme
   reads the palette and the house sizes, the action buttons wear
   the bold weight. The title and content paddings walk the
   constants ( DialogThemeData carries them nowhere here ), so the
   test pins the constants.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor_v2/ui/dialogs/dialog_theme.dart';
import 'package:lestang_outils/pdf_editor_v2/ui/editor_style.dart';

void main() {
  test('the tokens of the template match the mockup', () {
    expect(kDialogBarrier, const Color(0x730F1616));
    expect(kDialogRadius, 10.0);
    expect(kDialogWidth, 400.0);
    expect(kDialogGapTitle, 12.0);
    expect(kDialogGapActions, 16.0);
  });

  test('the light dialog theme reads the mockup rules', () {
    final theme = lestangDialogTheme(false, editorPalette(false));
    expect(theme.backgroundColor, Colors.white);
    expect(theme.titleTextStyle!.color, Colors.black);
    expect(theme.titleTextStyle!.fontSize, kFsBodyStrong);
    expect(theme.titleTextStyle!.fontWeight, FontWeight.w700);
    expect(theme.contentTextStyle!.color, Colors.black);
    expect(theme.contentTextStyle!.fontSize, kFsBody);
    expect(kDialogTitlePadding, const EdgeInsets.fromLTRB(20, 18, 20, 0));
    expect(kDialogContentPadding,
        const EdgeInsets.fromLTRB(20, kDialogGapTitle, 20, 0));
    expect(theme.actionsPadding,
        const EdgeInsets.fromLTRB(20, kDialogGapActions, 20, 14));
    final shape = theme.shape! as OutlinedBorder;
    expect(shape.side, BorderSide.none);
  });

  test('the dark dialog theme walks the white text', () {
    final theme = lestangDialogTheme(true, editorPalette(true));
    expect(theme.backgroundColor, const Color(0xFF232A34));
    expect(theme.titleTextStyle!.color, Colors.white);
    expect(theme.contentTextStyle!.color, Colors.white);
  });

  test('the action buttons wear the bold weight', () {
    final text = lestangTextButtonTheme(false, editorPalette(false))
        .style!
        .textStyle!
        .resolve(const <WidgetState>{})!;
    final filled = lestangFilledButtonTheme().style!.textStyle!
        .resolve(const <WidgetState>{})!;
    expect(text.fontSize, kFsLabel);
    expect(text.fontWeight, FontWeight.w700);
    expect(filled.fontSize, kFsLabel);
    expect(filled.fontWeight, FontWeight.w700);
  });

  test('the snack and the sheet read the mockup', () {
    final snack = lestangSnackTheme();
    expect(snack.behavior, SnackBarBehavior.floating);
    expect(snack.backgroundColor, const Color(0xFF1F2937));
    expect(snack.contentTextStyle!.color, Colors.white);
    expect(snack.actionTextColor, Colors.white);
    final sheet = lestangSheetTheme(editorPalette(false));
    expect(sheet.backgroundColor, Colors.white);
    expect(sheet.showDragHandle, isTrue);
  });
}

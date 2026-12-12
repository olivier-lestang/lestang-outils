/* Lot 365: the theme pieces of the dialog template, the HTML mockup
   of the dialog boxes walked to Dart. The theme of main.dart reads
   these pieces for the two windows of the app, the accent of the
   buttons walks the seed of the window: the red of the editor role,
   the blue of the tools. The boxes keep the wash of the mockup (
   the barrier, every helper passes it to showDialog ), the ten pixel
   corners, the black text of the light brightness ( the white of the
   dark one ) and the bold weight of the action buttons. The title
   and content paddings stay out of the theme ( DialogThemeData does
   not carry them here ), the helpers pass them to every AlertDialog.
   Lot 367: the file walks to the shared views/dialogs/ layer, the
   dialog boxes are common to the two windows of the app.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/style.dart';

import '../palette.dart';

/// The dress of the AlertDialog of the template: the chrome of the
/// palette, the black title and message of the light brightness (
/// the white of the dark one ), the house sizes and the bold weight
/// of the action button.
DialogThemeData lestangDialogTheme(bool dark, Palette p) =>
    DialogThemeData(
      backgroundColor: p.chrome,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kDialogRadius)),
      titleTextStyle: ts(kFsBodyStrong,
          weight: FontWeight.w700,
          color: dark ? Colors.white : Colors.black),
      contentTextStyle:
          ts(kFsBody, color: dark ? Colors.white : Colors.black),
      actionsPadding:
          const EdgeInsets.fromLTRB(20, kDialogGapActions, 20, 14),
    );

/// The title padding of every box of the template: twenty pixels on
/// the sides, eighteen on top.
const EdgeInsets kDialogTitlePadding = EdgeInsets.fromLTRB(20, 18, 20, 0);

/// The content padding of every box: the twelve pixel gap of the
/// mockup sits between the title and the message.
const EdgeInsets kDialogContentPadding =
    EdgeInsets.fromLTRB(20, kDialogGapTitle, 20, 0);

/// Lot 366: the flat red of the primary action of the mockup. The
/// filled buttons of the helper boxes pin it ( the ColorScheme of
/// the theme would paint them with the M3 tone of the seed, a
/// brown-red, not the flat red of the sketch ). The constant walks
/// the editor accent: the helpers never leave the editor window.
const Color kDialogPrimary = Color(kEditorAccentSeed);

/// Lot 366: the primary action button of the template, the one
/// widget every box and the backstage read: the flat red of the
/// mockup, white words, the bold label of the filled theme. The
/// disabled seat keeps the Material grey ( the OK of the input
/// box sleeps while the field reads empty ).
FilledButton lestangPrimaryButton(
        {required VoidCallback? onPressed, required Widget child}) =>
    FilledButton(
      style: FilledButton.styleFrom(
          backgroundColor: kDialogPrimary,
          foregroundColor: Colors.white),
      onPressed: onPressed,
      child: child,
    );

/// The toast of the mockup: a floating dark box, a white text, a
/// white action.
SnackBarThemeData lestangSnackTheme() => const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Color(0xFF1F2937),
      contentTextStyle: TextStyle(fontSize: kFsLabel, color: Colors.white),
      actionTextColor: Colors.white,
    );

/// The modal sheet of the mockup: the chrome of the palette, the
/// fourteen pixel corners of the top edge, the drag handle of
/// Material.
BottomSheetThemeData lestangSheetTheme(Palette p) => BottomSheetThemeData(
      backgroundColor: p.chrome,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(14))),
    );

/// The bold weight of the mockup on every action button of the
/// boxes ( OK, Close, Cancel, the confirm row ). Lot 366: the
/// secondary action reads the ink of the mockup, black on the
/// light chrome, white on the dark one, never the M3 tone of the
/// seed ( the brown of the gone file box ); the hover walks the
/// neutral wash of the palette, the press one step stronger, the
/// splash walks out. This SDK folds hover, highlight and splash
/// into the single overlay of the style ( state by state ), the
/// styleFrom of the older SDK had one seat per state.
TextButtonThemeData lestangTextButtonTheme(bool dark, Palette p) =>
    TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: ts(kFsLabel, weight: FontWeight.w700),
          foregroundColor: dark ? Colors.white : Colors.black,
          splashFactory: NoSplash.splashFactory,
        ).copyWith(
          overlayColor: WidgetStateProperty<Color?>.fromMap(
            <WidgetState, Color?>{
              WidgetState.hovered: p.hover,
              WidgetState.pressed: p.borderStrong,
            },
          ),
        ));

/// The bold weight of the mockup on the filled action button.
FilledButtonThemeData lestangFilledButtonTheme() => FilledButtonThemeData(
    style: FilledButton.styleFrom(
        textStyle: ts(kFsLabel, weight: FontWeight.w700)));

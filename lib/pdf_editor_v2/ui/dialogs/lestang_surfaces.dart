/* Lot 365: the surfaces of the template: the modal sheet with its
   bold rows, the ephemeral toast, the persistent banner. The colors
   and the corners walk the theme of main.dart, these helpers only
   wire the Material pieces.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';

import '../editor_style.dart';

/// One row of the modal sheet.
class LestangSheetAction {
  const LestangSheetAction({
    required this.label,
    this.icon,
    this.danger = false,
    this.onAction,
  });

  /// The label of the row, bold as the mockup asks.
  final String label;

  /// The icon of the row, none when null.
  final IconData? icon;

  /// The danger row reads the error red of the theme.
  final bool danger;

  /// The callback of the row, the sheet closes first.
  final VoidCallback? onAction;
}

/// The modal sheet of the mockup: bold rows, a danger row in the
/// error red of the theme, a centered bold Cancel at the bottom.
Future<void> showLestangSheet(
  BuildContext context,
  Translator t, {
  required List<LestangSheetAction> actions,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    barrierColor: kDialogBarrier,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final a in actions)
            ListTile(
              leading: a.icon == null ? null : Icon(a.icon),
              title: Text(
                a.label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color:
                      a.danger ? Theme.of(sheet).colorScheme.error : null,
                ),
              ),
              onTap: () {
                Navigator.of(sheet).pop();
                a.onAction?.call();
              },
            ),
          const Divider(height: 1),
          ListTile(
            title: Center(
              child: Text(
                t('cancel'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            onTap: () => Navigator.of(sheet).pop(),
          ),
        ],
      ),
    ),
  );
}

/// The ephemeral toast of the mockup: a short message, an optional
/// bold action, the 3500 ms of the mockup.
void showLestangSnack(
  BuildContext context, {
  required String message,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      duration: const Duration(milliseconds: 3500),
      content: Text(message),
      action: actionLabel == null
          ? null
          : SnackBarAction(
              label: actionLabel,
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                onAction?.call();
              },
            ),
    ),
  );
}

/// The persistent banner of the mockup: a message, an action button
/// and the Close button, the banner stays until the user closes it (
/// ScaffoldMessenger.of(context).clearMaterialBanners() clears every
/// banner of the window ).
void showLestangBanner(
  BuildContext context,
  Translator t, {
  required String message,
  required String actionLabel,
  required VoidCallback onAction,
}) {
  ScaffoldMessenger.of(context).showMaterialBanner(
    MaterialBanner(
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentMaterialBanner();
            onAction();
          },
          child: Text(actionLabel),
        ),
        TextButton(
          onPressed: () =>
              ScaffoldMessenger.of(context).hideCurrentMaterialBanner(),
          child: Text(t('close')),
        ),
      ],
    ),
  );
}

/* Lot 490: the modal gate of the PDF engine start. The single
   flight owns the work; this widget only reads its future, so the
   barrier cannot start a second pool and disappears when that same
   future lands. The indeterminate ring follows the HTML mockup:
   the flat charter red on the palette grey track, with no percent
   invented when the worker exposes none.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/shared/dialogs/dialog_theme.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// Blocks the editor while [future] is running, without owning a
/// Navigator route: completing the future removes the barrier and no
/// route can leak when the screen is disposed.
class ClientStartGate<T> extends StatelessWidget {
  const ClientStartGate({
    super.key,
    required this.future,
    required this.translator,
    required this.dark,
    required this.child,
  });

  final Future<T?>? future;
  final Translator translator;
  final bool dark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T?>(
      future: future,
      builder: (context, snapshot) {
        final starting =
            snapshot.connectionState == ConnectionState.waiting;
        return Stack(
          children: [
            child,
            if (starting) ...[
              const Positioned.fill(
                child: AbsorbPointer(
                  absorbing: true,
                  child: ModalBarrier(
                    dismissible: false,
                    color: kDialogBarrier,
                  ),
                ),
              ),
              Positioned.fill(
                child: Center(
                  child: ClientStartDialog(
                    translator: translator,
                    dark: dark,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The startup box of the mockup. There is deliberately no Cancel
/// action: the engine start is not cancellable through this gate.
class ClientStartDialog extends StatelessWidget {
  const ClientStartDialog({
    super.key,
    required this.translator,
    required this.dark,
  });

  final Translator translator;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(dark);
    return AlertDialog(
      backgroundColor: p.chrome,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kDialogRadius)),
      titlePadding: kDialogTitlePadding,
      contentPadding: kDialogContentPadding.copyWith(bottom: 20),
      title: Text(
        translator('pdf-start-title'),
        style: ts(kFsBodyStrong,
            weight: FontWeight.w700,
            color: dark ? Colors.white : Colors.black),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                color: kRedPrimary,
                backgroundColor: p.border,
                strokeWidth: 3,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            translator('pdf-start-loading'),
            textAlign: TextAlign.center,
            style: ts(kFsBody, color: p.muted),
          ),
        ],
      ),
    );
  }
}

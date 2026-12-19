/* Lot 490: the modal gate of the PDF engine start. Lot 491: the
   same route-less barrier serves every busy walk of the editor, so
   the status bar never needs a second spinner. The single flight
   owns the start; this widget only reads its future and the busy
   flag, without starting a second pool or owning a Navigator route.
   The indeterminate ring follows the HTML mockup: the flat charter
   red on the palette grey track, with no percent invented when the
   worker exposes none.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/shared/dialogs/progress_dialog.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// Blocks the editor while [future] is starting or while [busy] is
/// true. Completing the future or clearing the flag removes the
/// barrier; no route can leak when the screen is disposed.
class ClientStartGate<T> extends StatelessWidget {
  const ClientStartGate({
    super.key,
    required this.future,
    required this.translator,
    required this.dark,
    required this.child,
    this.busy = false,
    this.busyTitle,
    this.busyMessage,
    this.busyDialog,
    this.progress,
    this.onCancel,
  });

  final Future<T?>? future;
  final Translator translator;
  final bool dark;
  final Widget child;
  final bool busy;
  final String? busyTitle;
  final String? busyMessage;

  /// An optional measured dialog for a busy walk. The engine start keeps its
  /// own indeterminate box, and the historical shared box remains the default.
  final Widget? busyDialog;

  /// A real rate for a busy walk, never for the engine start.
  final ValueNotifier<double>? progress;

  /// Optional cancellation for a busy walk. The start deliberately
  /// ignores it because the engine start is not cancellable here.
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T?>(
      future: future,
      builder: (context, snapshot) {
        final starting =
            snapshot.connectionState == ConnectionState.waiting;
        final active = starting || busy;
        final dialog = starting
            ? ClientStartDialog(translator: translator, dark: dark)
            : busyDialog ??
                SharedProgressDialog(
                  translator: translator,
                  palette: editorPalette(dark),
                  title: busyTitle ?? translator('pdf-status-busy'),
                  message: busyMessage,
                  progress: progress,
                  onCancel: onCancel,
                  color: kRedPrimary,
                );
        return Stack(
          children: [
            child,
            if (active) ...[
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
                child: Center(child: dialog),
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
  Widget build(BuildContext context) => SharedProgressDialog(
        translator: translator,
        palette: editorPalette(dark),
        title: translator('pdf-start-title'),
        message: translator('pdf-start-loading'),
        color: kRedPrimary,
      );
}

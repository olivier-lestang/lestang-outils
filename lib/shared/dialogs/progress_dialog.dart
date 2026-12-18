/* Lot 491: the shared progress box used by modal gates. The caller
   owns the work and the barrier; this widget only draws the box. A
   null progress notifier means that no real rate exists, so the ring
   is indeterminate. A notifier walks the linear bar and its percent;
   the digits follow the display language. Cancel is optional and is
   shown only when the caller supplies a real cancellation callback.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/numerals.dart';
import 'package:lestang_outils/core/style.dart';

import '../palette.dart';
import 'dialog_theme.dart';

/// The progress box of a route-less modal gate. The palette and the
/// ink are supplied by the window, so the PDF editor keeps the flat
/// red of its HTML mockup instead of the Material theme accent.
class SharedProgressDialog extends StatelessWidget {
  const SharedProgressDialog({
    super.key,
    required this.translator,
    required this.palette,
    required this.title,
    this.message,
    this.progress,
    this.onCancel,
    this.color,
  });

  final Translator translator;
  final Palette palette;
  final String title;
  final String? message;

  /// A real rate, null when the work exposes none.
  final ValueNotifier<double>? progress;

  /// Null keeps the box without actions; a callback adds Cancel.
  final VoidCallback? onCancel;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? kDialogPrimary;
    return AlertDialog(
      backgroundColor: palette.chrome,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kDialogRadius)),
      titlePadding: kDialogTitlePadding,
      contentPadding: kDialogContentPadding.copyWith(bottom: 20),
      title: Text(
        title,
        style: ts(kFsBodyStrong,
            weight: FontWeight.w700, color: palette.ink),
      ),
      content: progress == null
          ? _circularBody(ink)
          : _linearBody(ink),
      actionsAlignment: MainAxisAlignment.center,
      actions: onCancel == null
          ? null
          : [
              TextButton(
                onPressed: onCancel,
                child: Text(translator('cancel')),
              ),
            ],
    );
  }

  Widget _circularBody(Color ink) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                color: ink,
                backgroundColor: palette.border,
                strokeWidth: 3,
              ),
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 12),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: ts(kFsBody, color: palette.muted),
            ),
          ],
        ],
      );

  Widget _linearBody(Color ink) => AnimatedBuilder(
        animation: progress!,
        builder: (context, _) {
          final value = progress!.value.clamp(0.0, 1.0).toDouble();
          final percent =
              formatInt((value * 100).round(), translator.language);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (message != null) ...[
                Text(message!),
                const SizedBox(height: 12),
              ],
              LinearProgressIndicator(
                value: value,
                color: ink,
                backgroundColor: palette.border,
              ),
              const SizedBox(height: 8),
              Text(
                '$percent %',
                style: numeralStyle(
                    fontSize: kFsCaption, color: palette.muted),
              ),
            ],
          );
        },
      );
}

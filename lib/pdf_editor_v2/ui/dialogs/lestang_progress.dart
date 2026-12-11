/* Lot 365: the progress boxes of the template. The caller opens the
   box, the work runs, the caller closes the route when the work
   ends. The notifier drives the determinate bar and its percent (
   the mockup shows 45 % ), a null notifier walks the indeterminate
   bar. The Cancel action answers false, the barrier stays silent (
   the box does not close on an outside tap ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';

import '../editor_style.dart';
import 'dialog_theme.dart';

/// The determinate ( notifier ) or indeterminate ( null notifier )
/// progress box. Returns false when the user cancels, null when the
/// box closes. The caller closes the route with
/// Navigator.of(context, rootNavigator: true).pop() when the work
/// ends: the answer of this helper never says true.
Future<bool?> showLestangProgress(
  BuildContext context,
  Translator t, {
  required String title,
  required String message,
  ValueNotifier<double>? progress,
}) async {
  return showDialog<bool>(
    context: context,
    barrierColor: kDialogBarrier,
    barrierDismissible: false,
    builder: (dialog) => AlertDialog(
      titlePadding: kDialogTitlePadding,
      contentPadding: kDialogContentPadding,
      title: Text(title),
      content: _ProgressBody(progress: progress, message: message),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(false),
          child: Text(t('cancel')),
        ),
      ],
    ),
  );
}

/// The body of the progress box: the message, the bar, the percent
/// of the determinate walk.
class _ProgressBody extends StatelessWidget {
  const _ProgressBody({required this.progress, required this.message});

  final ValueNotifier<double>? progress;
  final String message;

  @override
  Widget build(BuildContext context) {
    final notifier = progress;
    if (notifier == null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message),
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
      );
    }
    return AnimatedBuilder(
      animation: notifier,
      builder: (context, _) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message),
          const SizedBox(height: 12),
          LinearProgressIndicator(
              value: notifier.value.clamp(0.0, 1.0).toDouble()),
          const SizedBox(height: 8),
          Text('${(notifier.value * 100).round()} %',
              style: ts(kFsCaption, color: Colors.grey)),
        ],
      ),
    );
  }
}

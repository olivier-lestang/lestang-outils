/* Lot 508: the route-less realign progress box. The caller owns the tracker
   and the notifier; this widget only renders measured global and per-worker
   snapshots. Cancellation is latched locally so a second tap cannot start a
   second cancellation while the pool is still stopping its workers.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/numerals.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_progress.dart';
import 'package:lestang_outils/shared/dialogs/dialog_theme.dart';
import 'package:lestang_outils/shared/palette.dart' show Palette;
import 'package:lestang_outils/shared/palette_editor.dart';

/// The measured progress of one realign walk. The notifier is disposed by the
/// screen that owns the walk, never by this dialog.
class RealignProgressDialog extends StatefulWidget {
  const RealignProgressDialog({
    super.key,
    required this.translator,
    required this.dark,
    required this.progress,
    required this.onCancel,
  });

  final Translator translator;
  final bool dark;
  final ValueNotifier<OcrRealignProgressSnapshot> progress;
  final VoidCallback onCancel;

  @override
  State<RealignProgressDialog> createState() =>
      _RealignProgressDialogState();
}

class _RealignProgressDialogState extends State<RealignProgressDialog> {
  bool _cancelling = false;

  void _cancel() {
    if (_cancelling) return;
    setState(() => _cancelling = true);
    widget.onCancel();
  }

  String _number(int value) =>
      formatInt(value, widget.translator.language);

  String _percent(double value) {
    final clamped = value.clamp(0.0, 1.0);
    return formatInt((clamped * 100).round(), widget.translator.language);
  }

  String _pagesLabel(OcrRealignProgressSnapshot snapshot) =>
      widget.translator('pdf-realign-pages')
          .replaceFirst('{processed}', _number(snapshot.processedPages))
          .replaceFirst('{total}', _number(snapshot.totalPages));

  String _workerLabel(OcrRealignWorkerSnapshot worker) =>
      widget.translator('pdf-realign-worker')
          .replaceFirst('{worker}', _number(worker.workerId))
          .replaceFirst('{page}', _number(worker.pageId));

  @override
  Widget build(BuildContext context) {
    final palette = editorPalette(widget.dark);
    return PopScope<void>(
      canPop: false,
      child: AlertDialog(
        backgroundColor: palette.chrome,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kDialogRadius)),
        titlePadding: kDialogTitlePadding,
        contentPadding: kDialogContentPadding.copyWith(bottom: 20),
        title: Text(
          widget.translator('pdf-ribbon-realign'),
          style: ts(kFsBodyStrong,
              weight: FontWeight.w700, color: palette.ink),
        ),
        content: SizedBox(
          width: 520,
          child: AnimatedBuilder(
            animation: widget.progress,
            builder: (context, _) {
              final snapshot = widget.progress.value;
              final fraction = snapshot.fraction.clamp(0.0, 1.0).toDouble();
              final workers = snapshot.workers;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _pagesLabel(snapshot),
                    style: ts(kFsBody, color: palette.ink),
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: fraction,
                    color: kRedPrimary,
                    backgroundColor: palette.border,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_percent(fraction)} %',
                    style: numeralStyle(
                        fontSize: kFsCaption, color: palette.muted),
                  ),
                  if (workers.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 240),
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            for (final worker in workers)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _workerProgress(worker, palette),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: _cancelling ? null : _cancel,
            child: Text(widget.translator('cancel')),
          ),
        ],
      ),
    );
  }

  Widget _workerProgress(OcrRealignWorkerSnapshot worker, Palette palette) {
    final fraction = worker.fraction.clamp(0.0, 1.0).toDouble();
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _workerLabel(worker),
                style: ts(kFsCaption, color: palette.ink),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${_percent(fraction)} %',
              style: numeralStyle(
                  fontSize: kFsCaption, color: palette.muted),
            ),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: fraction,
          color: kRedPrimary,
          backgroundColor: palette.border,
        ),
      ],
    );
  }
}

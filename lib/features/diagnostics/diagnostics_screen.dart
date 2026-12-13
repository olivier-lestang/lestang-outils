/* DiagnosticsScreen ( lot 224 ): the dialog that hands the state
   of the PDF editor to the user in one glance. The trust panel (
   lot 187 ) speaks about one document, this one speaks about the
   app itself: the platform, the display language, the sandboxed
   worker and its incidents, the open documents and the tail of
   the security log ( lot 218 ). The copy button hands the whole
   snapshot to the support, the debug runs print it too ( the
   release stays silent ). No engine in the model, the widget
   stays dumb.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import 'package:lestang_outils/core/style.dart'
import 'package:lestang_outils/shared/dialogs/dialog_theme.dart';
    show kFsBody, kFsLabel, kUserTextFallbackFamilies;

import 'diagnostics_model.dart';

/// The diagnostics dialog: [translator] labels the rows in the
/// language of the interface, [snapshot] carries the values.
class DiagnosticsDialog extends StatelessWidget {
  const DiagnosticsDialog({
    super.key,
    required this.translator,
    required this.snapshot,
  });

  final String Function(String key) translator;
  final DiagnosticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final t = translator;
    /* lot 224: the design log of the run, the debug alone. The
       snapshot prints as one block, the release never writes */
    if (kDebugMode) {
      debugPrint('lot 224 diagnostics\n${formatDiagnostics(snapshot, t)}');
    }
    return AlertDialog(
      titlePadding: kDialogTitlePadding,
      contentPadding: kDialogContentPadding,
      title: Text(t('pdf-diag-title')),
      content: SizedBox(
        width: 480,
        child: ListView(
          shrinkWrap: true,
          children: [
            _row(t('pdf-diag-platform'), snapshot.platform),
            _row(t('pdf-diag-language'), snapshot.language),
            _row(t('pdf-diag-worker'), _workerLabel(t)),
            _row(t('pdf-diag-incidents'), '${snapshot.incidentCount}'),
            _row(t('pdf-diag-documents'), '${snapshot.documentCount}'),
            const Divider(),
            _row(t('pdf-diag-log'), snapshot.logPath ?? '-'),
            if (snapshot.logLines.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  t('pdf-diag-log-empty'),
                  style: const TextStyle(
                    fontSize: kFsBody,
                    color: Colors.grey,
                    fontFamilyFallback: kUserTextFallbackFamilies,
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(top: 4),
                /* lot 219: the log copies like every text of the
                   panel, the fallback families walk the paths of
                   the documents of the whole world */
                child: SelectableText(
                  snapshot.logLines.join('\n'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontFamilyFallback: kUserTextFallbackFamilies,
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => _copy(context),
          child: Text(t('copy')),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t('pdf-default-close')),
        ),
      ],
    );
  }

  String _workerLabel(String Function(String) t) {
    final state = snapshot.workerState == WorkerState.running
        ? t('pdf-diag-state-active')
        : snapshot.workerState == WorkerState.fallback
            ? t('pdf-diag-state-crashed')
            : t('pdf-diag-state-stopped');
    final pid =
        snapshot.workerPid == null ? '' : ', pid ${snapshot.workerPid}';
    return '$state$pid';
  }

  /* lot 224: the copy hands the whole snapshot to the support,
     the snackbar of the core says it landed */
  void _copy(BuildContext context) {
    final t = translator;
    Clipboard.setData(
        ClipboardData(text: formatDiagnostics(snapshot, t)));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t('copy-ok'))),
    );
  }

  /* lot 219: the rows read the same layout as the trust panel,
     a grey label, a selectable value */
  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: kFsLabel,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(
                fontSize: kFsBody,
                fontFamilyFallback: kUserTextFallbackFamilies,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

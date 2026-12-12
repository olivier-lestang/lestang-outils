/* Lot 256: the third column of the backstage: the details of the
   picked recent ( size, modified date, folder ) and the Open
   button, the current document answers when nothing is picked. */
// SPDX-License-Identifier: MIT.

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/features/pdf_reading/domain/recent_files.dart';
import '../../model/pdf_editor_state.dart';
import 'package:lestang_outils/views/dialogs/dialog_theme.dart';

/// The details column of the backstage: [path] is the picked
/// recent, null reads the current document instead.
Widget recentDetails(
  Translator t,
  PdfEditorViewState s, {
  required String? path,
  required VoidCallback? onOpen,
}) {
  final shown = path ?? s.documentPath;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(t('pdf-file-details'),
            style: const TextStyle(
                fontSize: kFsHeading, fontWeight: FontWeight.w600)),
      ),
      Expanded(
        child: shown == null
            ? Center(
                child: Text(t('pdf-pages-open'),
                    style: const TextStyle(
                        fontSize: kFsBody, color: Colors.grey)))
            : _DetailBody(t: t, path: shown, onOpen: onOpen),
      ),
    ],
  );
}

class _DetailBody extends StatelessWidget {
  const _DetailBody(
      {required this.t, required this.path, required this.onOpen});

  final Translator t;
  final String path;
  final VoidCallback? onOpen;

  /* A local stat is cheap: the FutureBuilder walks again when the
     parent rebuilds ( a selection change or a busy toggle ), the
     folder read stays on the UI thread a microsecond. */
  Future<FileStat?> _statOf(String file) async {
    try {
      return await File(file).stat();
    } catch (_) {
      return null;
    }
  }

  String _sizeLabel(int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024.0;
    if (kb < 1024) return '${kb.toStringAsFixed(0)} KB';
    final mb = kb / 1024.0;
    if (mb < 1024) return '${mb.toStringAsFixed(1)} MB';
    return '${(mb / 1024.0).toStringAsFixed(1)} GB';
  }

  String _dateLabel(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} '
        '${two(d.hour)}:${two(d.minute)}';
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: kFsMicro, color: Colors.grey)),
          Text(value, style: const TextStyle(fontSize: kFsBody)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<FileStat?>(
      future: _statOf(path),
      builder: (context, snap) {
        final stat = snap.data;
        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            _row(t('pdf-file-document'), recentLabel(path)),
            if (stat != null) _row(t('pdf-file-size'), _sizeLabel(stat.size)),
            if (stat != null)
              _row(t('pdf-file-modified'), _dateLabel(stat.modified)),
            _row(t('pdf-file-folder'), File(path).parent.path),
            if (onOpen != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                /* lot 366: the open action reads the template button
                   ( lestangPrimaryButton, the flat red of the mockup ),
                   the raw FilledButton painted the brown M3 tone of
                   the seed; the pdf icon walks out, the words read
                   alone */
                child: lestangPrimaryButton(
                  onPressed: onOpen,
                  child: Text(t('open')),
                ),
              ),
          ],
        );
      },
    );
  }
}

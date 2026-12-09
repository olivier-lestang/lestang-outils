/* Lot 256: the second column of the backstage: the recent
   documents, the newest first. A tap picks the file ( the details
   column answers ), the stage list keeps the removal button. */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/features/pdf_reading/domain/recent_files.dart';
import '../../model/pdf_editor_state.dart';

/// The recent documents of the backstage ( [onSelect] picks one
/// for the details column ).
Widget recentDocuments(
  Translator t,
  PdfEditorViewState s, {
  required String? selected,
  required ValueChanged<String> onSelect,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(t('pdf-recent-title'),
            style: const TextStyle(
                fontSize: kFsHeading, fontWeight: FontWeight.w600)),
      ),
      Expanded(
        child: s.recentPaths.isEmpty
            ? const SizedBox.shrink()
            : ListView.builder(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                itemCount: s.recentPaths.length,
                itemBuilder: (context, i) {
                  final p = s.recentPaths[i];
                  return ListTile(
                    selected: p == selected,
                    leading: const Icon(Icons.picture_as_pdf),
                    title: Text(recentLabel(p)),
                    subtitle: Text(p,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: kFsMicro, color: Colors.grey)),
                    onTap: s.busy ? null : () => onSelect(p),
                  );
                },
              ),
      ),
    ],
  );
}

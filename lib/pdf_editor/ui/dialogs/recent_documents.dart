/* Lot 256: the second column of the backstage: the recent
   documents, the newest first. A tap picks the file ( the details
   column answers ), the trailing button of lot 346 walks a stale
   entry out of the list. */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/features/pdf_reading/domain/recent_files.dart';
import '../../model/pdf_editor_state.dart';

/// The recent documents of the backstage ( [onSelect] picks one
/// for the details column, [onRemove] drops one from the list ).
Widget recentDocuments(
  Translator t,
  PdfEditorViewState s, {
  required String? selected,
  required ValueChanged<String> onSelect,
  required ValueChanged<String> onRemove,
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
                    /* lot 346: the file may sit on a dead path, the
                       button walks the ghost out of the recents */
                    trailing: IconButton(
                      tooltip: t('delete'),
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => onRemove(p),
                    ),
                    onTap: s.busy ? null : () => onSelect(p),
                  );
                },
              ),
      ),
    ],
  );
}

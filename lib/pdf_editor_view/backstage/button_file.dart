/* Lot 256: the File menu of the editor ( the backstage of Office
   and Foxit ). It covers the whole stage below the tab row, the
   status bar of the shell stays visible under it: the first column
   carries the entries ( New, Open, Save, Save as, Print, Share,
   Optimize PDF, Settings ), the second the recent documents, the
   third the details of the picked recent ( the details fold away
   on a narrow window ). Every entry lives in its own folder with
   the logic it owns. */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import '../pdf_editor_actions.dart';
import '../pdf_editor_state.dart';
import '../pdf_view_log.dart';
import 'new/new_document.dart';
import 'open/open_button.dart';
import 'open/recent_details.dart';
import 'open/recent_documents.dart';
import 'optimize/optimize_document.dart';
import 'print/print_document.dart';
import 'save/save_button.dart';
import 'save_as/save_as_button.dart';
import 'settings/settings_button.dart';
import 'share/share_document.dart';

/// The backstage: covers the stage, closes on the entry the user
/// picks ( Settings keeps it open under its dialog ).
class ButtonFile extends StatefulWidget {
  const ButtonFile({
    super.key,
    required this.translator,
    required this.dark,
    required this.state,
    required this.actions,
    required this.onClose,
  });

  final Translator translator;
  final bool dark;
  final PdfEditorViewState state;
  final PdfEditorActions actions;
  final VoidCallback onClose;

  @override
  State<ButtonFile> createState() => _ButtonFileState();
}

class _ButtonFileState extends State<ButtonFile> {
  /// The recent document the details column reads ( null: the
  /// current document answers instead ).
  String? _pickedRecent;

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    final s = widget.state;
    final a = widget.actions;
    void close() {
      pdfViewLog('backstage closes');
      widget.onClose();
    }
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 16, 8),
            child: Row(children: [
              Text(t('pdf-onglet-fichier'),
                  style: const TextStyle(
                      fontSize: kFsHeading, fontWeight: FontWeight.w600)),
              const Spacer(),
              IconButton(
                tooltip: t('pdf-file-retour'),
                icon: const Icon(Icons.close),
                onPressed: close,
              ),
            ]),
          ),
          Expanded(
            child: LayoutBuilder(builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: wide ? 300 : 240,
                    child: ListView(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      children: [
                        buildNewButton(t, s, a, close),
                        buildOpenButton(t, s, a, close),
                        buildSaveButton(t, s, a, close),
                        buildSaveAsButton(t, s, a, close),
                        buildPrintButton(t, s, a, close),
                        buildShareButton(t, s, a, close),
                        buildOptimizeButton(t, s, a, close),
                        buildSettingsButton(context, t, s, a),
                      ],
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: recentDocuments(t, s,
                        selected: _pickedRecent,
                        onSelect: (p) =>
                            setState(() => _pickedRecent = p)),
                  ),
                  if (wide) ...[
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: recentDetails(t, s,
                          path: _pickedRecent,
                          onOpen: _pickedRecent == null || s.busy
                              ? null
                              : () {
                                  close();
                                  a.openPath(_pickedRecent!);
                                }),
                    ),
                  ],
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

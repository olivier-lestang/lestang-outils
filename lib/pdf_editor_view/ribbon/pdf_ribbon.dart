/* Lot 256: the ribbon of the editor. The tabs sit above ( File,
   Home, Insert, Comment, Protect, Organize, Convert, Format ),
   the strip below wears the temporary glass of the block template
   ( the same Material the zoom bar wears ). File opens the
   backstage: the tab highlights while the backstage covers the
   stage. Format lives only while a zoomed page holds an active
   tool or a selected mark. */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/views/glass_card.dart';
import '../pdf_editor_actions.dart';
import '../pdf_editor_state.dart';
import '../pdf_view_log.dart';
import 'ribbon_comment.dart';
import 'ribbon_convert.dart';
import 'ribbon_format.dart';
import 'ribbon_home.dart';
import 'ribbon_insert.dart';
import 'ribbon_organize.dart';
import 'ribbon_protect.dart';

/// The tabs that own a strip ( File opens the backstage instead ).
enum PdfRibbonTab { home, insert, comment, protect, organize, convert, format }

/// A ribbon button: the label of [labelKey], the icon of [icon],
/// asleep while [enabled] is false. [filled] draws the main action
/// of the tab.
Widget ribbonButton(
  Translator t, {
  required IconData icon,
  required String labelKey,
  required VoidCallback onTap,
  bool filled = false,
  bool enabled = true,
}) {
  final label = Text(t(labelKey));
  return filled
      ? FilledButton.icon(
          onPressed: enabled ? onTap : null,
          icon: Icon(icon),
          label: label,
        )
      : OutlinedButton.icon(
          onPressed: enabled ? onTap : null,
          icon: Icon(icon),
          label: label,
        );
}

/// The tab row and the strip of the selected tab.
class PdfRibbon extends StatelessWidget {
  const PdfRibbon({
    super.key,
    required this.translator,
    required this.dark,
    required this.state,
    required this.actions,
    required this.tab,
    required this.onSelectTab,
    required this.onOpenFile,
    required this.fileOpen,
  });

  final Translator translator;
  final bool dark;
  final PdfEditorViewState state;
  final PdfEditorActions actions;
  final PdfRibbonTab tab;

  /// The tab the user picked.
  final ValueChanged<PdfRibbonTab> onSelectTab;

  /// File pressed: the backstage opens.
  final VoidCallback onOpenFile;

  /// True while the backstage covers the stage ( the File tab
  /// highlights then ).
  final bool fileOpen;

  @override
  Widget build(BuildContext context) {
    final t = translator;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            _tabLabel(t('pdf-onglet-fichier'), fileOpen, () {
              pdfViewLog('file tab: backstage');
              onOpenFile();
            }),
            for (final entry in PdfRibbonTab.values)
              if (entry != PdfRibbonTab.format || state.formatVisible)
                _tabLabel(t(entry.labelKey), entry == tab, () {
                  pdfViewLog('tab ${entry.name}');
                  onSelectTab(entry);
                }),
          ]),
        ),
        const SizedBox(height: 6),
        Material(
          color: glassFillStrong(dark),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: glassBorder(dark)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: _strip(),
          ),
        ),
      ],
    );
  }

  Widget _tabLabel(String label, bool selected, VoidCallback onTap) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: selected ? null : Colors.grey,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        minimumSize: const Size(0, 34),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: kFsLabel)),
          const SizedBox(height: 2),
          Container(
            height: 3,
            width: 26,
            decoration: BoxDecoration(
              color: selected ? null : Colors.transparent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _strip() {
    final t = translator;
    final s = state;
    final a = actions;
    switch (tab) {
      case PdfRibbonTab.home:
        return ribbonHome(t, s, a);
      case PdfRibbonTab.insert:
        return ribbonInsert(t, s, a);
      case PdfRibbonTab.comment:
        return ribbonComment(t, s, a);
      case PdfRibbonTab.protect:
        return ribbonProtect(t, s, a);
      case PdfRibbonTab.organize:
        return ribbonOrganize(t, s, a);
      case PdfRibbonTab.convert:
        return ribbonConvert(t, s, a);
      case PdfRibbonTab.format:
        return ribbonFormat(t, s, a);
    }
  }
}

extension on PdfRibbonTab {
  String get labelKey {
    switch (this) {
      case PdfRibbonTab.home:
        return 'accueil';
      case PdfRibbonTab.insert:
        return 'pdf-onglet-insertion';
      case PdfRibbonTab.comment:
        return 'pdf-onglet-commentaire';
      case PdfRibbonTab.protect:
        return 'pdf-onglet-proteger';
      case PdfRibbonTab.organize:
        return 'pdf-onglet-organiser';
      case PdfRibbonTab.convert:
        return 'pdf-onglet-convertir';
      case PdfRibbonTab.format:
        return 'pdf-onglet-format';
    }
  }
}

/* Lot 283: the tab strip of the ribbon, the mockup's underline
   tabs ( no frame ): File first ( it opens the backstage ), then
   the tabs that own a strip, Format only while the state says so.
   The active tab wears the accent underline. The taps are logged
   in design-debug.log, debug runs alone.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor_v2/pdf_view_log.dart';
import 'ribbon_model.dart';
import '../editor_style.dart';
import 'ribbon_style.dart';

/// The row of tabs above the strip.
class RibbonTabStrip extends StatelessWidget {
  const RibbonTabStrip({
    super.key,
    required this.translator,
    required this.palette,
    required this.tab,
    required this.formatVisible,
    required this.fileOpen,
    required this.onSelectTab,
    required this.onOpenFile,
  });

  final Translator translator;
  final EditorPalette palette;
  final PdfRibbonTab tab;
  final bool formatVisible;
  final bool fileOpen;
  final ValueChanged<PdfRibbonTab> onSelectTab;
  final VoidCallback onOpenFile;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      height: kRibbonTabStripHeight,
      color: p.strip,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _tab(translator('pdf-onglet-fichier'), fileOpen, () {
              pdfViewLog('file tab: backstage');
              onOpenFile();
            }, p),
            for (final entry in PdfRibbonTab.values)
              if (entry != PdfRibbonTab.format || formatVisible)
                _tab(translator(entry.labelKey), entry == tab, () {
                  pdfViewLog('tab ${entry.name}');
                  onSelectTab(entry);
                }, p),
          ],
        ),
      ),
    );
  }

  Widget _tab(String label, bool active, VoidCallback onTap, EditorPalette p) {
    return _StripTab(
        label: label, active: active, onTap: onTap, palette: p);
  }
}

/// One tab of the strip ( lot 294 ): the hover tints the tab like
/// the mockup, the active tab keeps its accent underline.
class _StripTab extends StatefulWidget {
  const _StripTab({
    required this.label,
    required this.active,
    required this.onTap,
    required this.palette,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final EditorPalette palette;

  @override
  State<_StripTab> createState() => _StripTabState();
}

class _StripTabState extends State<_StripTab> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final active = widget.active;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
        child: Container(
          height: 31,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: active
                ? p.chrome
                : _hover
                    ? p.accentSoft
                    : null,
            border: Border(
              bottom: BorderSide(
                color: active ? p.accent : Colors.transparent,
                width: 2.5,
              ),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            widget.label,
            style: tsScaled(context, kFsLabel,
                weight: active ? FontWeight.w600 : FontWeight.normal,
                color: active ? p.accent : p.text2),
          ),
        ),
      ),
    );
  }
}

/// The glossary key of a tab's label.
extension RibbonTabLabel on PdfRibbonTab {
  String get labelKey {
    switch (this) {
      case PdfRibbonTab.home:
        return 'accueil';
      case PdfRibbonTab.insert:
        return 'pdf-onglet-insertion';
      case PdfRibbonTab.comment:
        return 'pdf-onglet-commentaire';
      case PdfRibbonTab.view:
        return 'pdf-onglet-vue';
      case PdfRibbonTab.organize:
        return 'pdf-onglet-organiser';
      case PdfRibbonTab.convert:
        return 'pdf-onglet-convertir';
      case PdfRibbonTab.format:
        return 'pdf-onglet-format';
    }
  }
}

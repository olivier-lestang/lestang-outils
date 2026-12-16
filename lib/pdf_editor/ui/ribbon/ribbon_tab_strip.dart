/* Lot 283: the tab strip of the ribbon, the mockup's underline
   tabs ( no frame ): File first ( it opens the backstage ), then
   the tabs that own a strip, Format only while the state says so.
   The active tab wears the accent frame on its four sides ( lot
   423 ). A double click on any tab folds the strip, the Expand
   button sits at the right end of the row while the strip is
   folded and leaves the scene once it is open. The taps are
   logged in design-debug.log, debug runs alone.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'ribbon_model.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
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
    this.collapsed = false,
    this.onToggle,
  });

  final Translator translator;
  final Palette palette;
  final PdfRibbonTab tab;
  final bool formatVisible;
  final bool fileOpen;
  final ValueChanged<PdfRibbonTab> onSelectTab;
  final VoidCallback onOpenFile;

  /// Lot 423: the strip is folded, the row shows the Expand button.
  final bool collapsed;

  /// Lot 423: folds and unfolds the strip ( double click, button,
  /// Ctrl+F1 ).
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      height: kRibbonTabStripHeight,
      color: p.strip,
      padding: const EdgeInsets.only(left: 8, right: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _tab(translator('pdf-tab-file'), fileOpen, () {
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
          ),
          /* lot 423: the Expand button, at the right end of the row,
             only while the strip is folded */
          if (collapsed) ...[
            const SizedBox(width: 8),
            _expand(context, p),
          ],
        ],
      ),
    );
  }

  Widget _tab(String label, bool active, VoidCallback onTap, Palette p) {
    return _StripTab(
      label: label,
      active: active,
      onTap: onTap,
      palette: p,
      onDoubleTap: onToggle,
    );
  }

  /// Lot 423: the Expand button, the size and the frame of the
  /// Reply button of the comment threads ( 19 px, 10 px w600, a
  /// kGray500 frame, radius 5 ), the chevron points to the strip
  /// that comes back under the row.
  Widget _expand(BuildContext context, Palette p) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(5),
        child: Container(
          height: 19,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: p.chrome,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: kGray500, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                translator('pdf-ribbon-expand'),
                style: tsScaled(context, 10,
                    weight: FontWeight.w600, color: p.text2),
              ),
              const SizedBox(width: 3),
              Icon(Icons.expand_more, size: 11, color: p.text2),
            ],
          ),
        ),
      ),
    );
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
    this.onDoubleTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final Palette palette;

  /// Lot 423: folds or unfolds the strip.
  final VoidCallback? onDoubleTap;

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
        onDoubleTap: widget.onDoubleTap,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
        child: Container(
          height: kRibbonTabHeight,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: active
                ? p.chrome
                : _hover
                    ? p.accentSoft
                    : null,
            /* lot 423: the active tab wears the red frame on its
               four sides, the mockup kept the underline alone */
            border: Border.all(
              color: active ? p.accent : Colors.transparent,
              width: 1.5,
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
        return 'home';
      case PdfRibbonTab.insert:
        return 'pdf-tab-insert';
      case PdfRibbonTab.comment:
        return 'pdf-tab-comment';
      case PdfRibbonTab.view:
        return 'pdf-tab-view';
      case PdfRibbonTab.protect:
        return 'pdf-tab-protect';
      case PdfRibbonTab.organize:
        return 'pdf-tab-organize';
      case PdfRibbonTab.convert:
        return 'pdf-tab-convert';
      case PdfRibbonTab.format:
        return 'pdf-tab-format';
    }
  }
}

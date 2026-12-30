/* Lot 283: the tab strip of the ribbon, the mockup's underline
   tabs ( no frame ): File first ( it opens the backstage ), then
   the tabs that own a strip, Format only while the state says so.
   Lot 425: the words of every tab ride in 600, the ACTIVE tab
   wears the kRedPrimary seat of the charte with the kGray0 words
   and NO frame ( Olivier asked the frame away ), the other tabs
   keep the black ink of the charte ( kBlack900, or the near-white
   of the dark chrome ). A double click on any tab folds the strip, the Expand
   button sits at the right end of the row while the strip is
   folded and leaves the scene once it is open; lot 424 centres it
   on the middle of the tabs and drops its chevron, the word alone
   says what it does. The taps are logged in design-debug.log,
   debug runs alone.
    */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'ribbon_model.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'ribbon_style.dart';
import 'key_tip_badge.dart';

/// Lot 424: the height of the Expand button ( the size of the Reply
/// button of the comment threads ) and the inset that puts its
/// middle on the middle of the tabs: the row hangs on the bottom of
/// the strip, the tabs stand 31 px high, the button 19.
const double kRibbonExpandHeight = 19;
const double _expandInset = (kRibbonTabHeight - kRibbonExpandHeight) / 2;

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
    this.now = DateTime.now,
    this.keyTips = const <String, String>{},
    this.selectedKeyTipTarget,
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

  /// Lot 550: injected clock for the double-click window, so widget
  /// tests do not depend on the real time of a loaded runner.
  final DateTime Function() now;

  /// Lot 633: tab id -> Alt letter, and the arrow-key selection.
  final Map<String, String> keyTips;
  final String? selectedKeyTipTarget;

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
                  _tab('tab:file', translator('pdf-tab-file'), fileOpen, () {
                    pdfViewLog('file tab: backstage');
                    onOpenFile();
                  }, p),
                  for (final entry in PdfRibbonTab.values)
                    if (entry != PdfRibbonTab.format || formatVisible)
                      _tab('tab:${entry.name}', translator(entry.labelKey),
                          entry == tab, () {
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
            /* lot 424: the button rides the middle of the tabs, not
               their floor */
            Padding(
              padding: const EdgeInsets.only(bottom: _expandInset),
              child: _expand(context, p),
            ),
          ],
        ],
      ),
    );
  }

  Widget _tab(String id, String label, bool active,
      VoidCallback onTap, Palette p) {
    return _StripTab(
      label: label,
      active: active,
      onTap: onTap,
      palette: p,
      onDoubleTap: onToggle,
      now: now,
      keyTip: keyTips[id],
      keyTipSelected: selectedKeyTipTarget == id,
    );
  }

  /// Lot 423: the Expand button, the size and the frame of the
  /// Reply button of the comment threads ( 19 px, 10 px w600, a
  /// kGray500 frame, radius 5 ). Lot 424: the chevron left, the
  /// word alone, and the hover of the button answers like the other
  /// buttons of the bar.
  Widget _expand(BuildContext context, Palette p) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(5),
        hoverColor: p.hover,
        child: Container(
          height: kRibbonExpandHeight,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.chrome,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: kGray500, width: 1),
          ),
          child: Text(
            translator('pdf-ribbon-expand'),
            style: tsScaled(context, 10,
                weight: FontWeight.w600, color: p.text2),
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
    required this.now,
    this.keyTip,
    this.keyTipSelected = false,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final Palette palette;

  /// Lot 423: folds or unfolds the strip.
  final VoidCallback? onDoubleTap;

  final DateTime Function() now;

  final String? keyTip;
  final bool keyTipSelected;

  @override
  State<_StripTab> createState() => _StripTabState();
}

class _StripTabState extends State<_StripTab> {
  bool _hover = false;

  /// Lot 423: the double click is read by hand. A GestureDetector
  /// that waits for the double tap of the platform holds the FIRST
  /// tap 300 ms in the arena, and the tabs of a ribbon switch at
  /// once: the single tap answers here, a second tap inside the
  /// window folds the strip.
  DateTime? _lastTap;

  static const _doubleWindow = Duration(milliseconds: 350);

  void _tap() {
    final current = widget.now();
    final last = _lastTap;
    final isDouble = last != null && current.difference(last) < _doubleWindow;
    _lastTap = isDouble ? null : current;
    widget.onTap();
    if (isDouble) widget.onDoubleTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final active = widget.active;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: InkWell(
        onTap: _tap,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
        child: Container(
          height: kRibbonTabHeight,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            /* lot 425: the active tab is the red seat of the charte,
               the others keep the strip and answer the hover */
            color: active
                ? kRedPrimary
                : _hover
                    ? p.accentSoft
                    : null,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(6)),
            /* lot 425: no frame at all, the border stays transparent
               so a tab never changes size when it becomes active */
            border: Border.all(color: Colors.transparent, width: 1),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                /* lot 425: the words of the tabs ride in 600, white on
                   the red seat, the black of the charte elsewhere */
                style: tsScaled(context, kFsLabel,
                    weight: FontWeight.w600,
                    color: active ? kGray0 : p.ink),
              ),
              if (widget.keyTip != null) ...[
                const SizedBox(width: 5),
                KeyTipBadge(
                  letter: widget.keyTip!,
                  palette: p,
                  selected: widget.keyTipSelected,
                ),
              ],
            ],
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

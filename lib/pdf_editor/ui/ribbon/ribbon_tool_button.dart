/* Lot 283: the tool button of the ribbon, the mockup's rbtn: the
   big icon-over-label button with its full-height hover block,
   the slim stacked row of undo/redo, the split button with its
   chevron half, and the icon-only squares of the compact modes.
   Lot 425: the words of the buttons carry the ink of the charte (
   kBlack900 in light, the near-white of the dark chrome ), the
   muted tone is kept for the buttons that SLEEP alone: a greyed
   "Definir par defaut" says why it does nothing, a black one says
   it answers.
    */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/style.dart';
import 'ribbon_model.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'ribbon_style.dart';
import 'key_tip_badge.dart';

/// The IconData of a mockup icon name, a plain circle when the
/// name is unknown ( the model is data, the widget owns the icon
/// font ).
IconData ribbonIcon(String name) {
  switch (name) {
    case 'undo':
      return Icons.undo;
    case 'redo':
      return Icons.redo;
    case 'scissors':
      return Icons.content_cut;
    case 'copy':
      return Icons.content_copy;
    case 'paste':
      return Icons.content_paste;
    case 'hand':
      return Icons.pan_tool_outlined;
    case 'cursor':
      return Icons.near_me_outlined;
    case 'comment':
      return Icons.mode_comment_outlined;
    case 'highlight':
      return Icons.highlight;
    case 'note':
      return Icons.sticky_note_2_outlined;
    case 'textbox':
      return Icons.text_fields;
    case 'rotateL':
      return Icons.rotate_left;
    case 'rotateR':
      return Icons.rotate_right;
    case 'deletePage':
      return Icons.delete_outline;
    case 'extractPage':
      return Icons.open_in_new;
    case 'insertPage':
      return Icons.note_add_outlined;
    case 'blankPage':
      return Icons.insert_drive_file_outlined;
    case 'image':
      return Icons.image_outlined;
    case 'stamp':
      return Icons.approval_outlined;
    case 'pageLabels':
      return Icons.format_list_numbered;
    case 'headerFooter':
      return Icons.article_outlined;
    case 'textField':
      return Icons.input;
    case 'checkboxField':
      return Icons.check_box_outline_blank;
    case 'dropdownField':
      return Icons.arrow_drop_down_circle_outlined;
    case 'signatureField':
      return Icons.draw_outlined;
    case 'watermark':
      return Icons.water_drop_outlined;
    case 'redact':
      return Icons.visibility_off_outlined;
    case 'guideLines':
      return Icons.straighten;
    case 'underline':
      return Icons.format_underlined;
    case 'strike':
      return Icons.format_strikethrough;
    case 'replaceText':
      return Icons.find_replace;
    case 'rectShape':
      return Icons.rectangle_outlined;
    case 'ellipse':
      return Icons.circle_outlined;
    case 'line':
      return Icons.timeline;
    case 'arrow':
      return Icons.north_east;
    case 'pencil':
      return Icons.edit;
    case 'eraser':
      return Icons.backspace_outlined;
    case 'download':
      return Icons.download;
    case 'lock':
      return Icons.lock_outline;
    case 'movePage':
      return Icons.open_with;
    case 'duplicatePage':
      return Icons.filter_none;
    case 'cropPage':
      return Icons.crop;
    case 'split':
      return Icons.call_split;
    case 'merge':
      return Icons.merge;
    case 'bookmark':
      return Icons.bookmark_outline;
    case 'list':
      return Icons.list;
    case 'compress':
      return Icons.compress;
    case 'ocr':
      return Icons.document_scanner_outlined;
    case 'ocrLangs':
      return Icons.language;
    case 'realign':
      return Icons.align_horizontal_center;
    case 'defFmt':
      return Icons.push_pin_outlined;
    /* lot 347: the icons of the format categories of the selected
       mark ( the object, the font, the paragraph, the align ) */
    case 'borderColor':
      return Icons.border_color;
    case 'fillColor':
      return Icons.format_color_fill;

    /* lot 353: the opacity steps of the selected mark */
    case 'opacity':
      return Icons.opacity;
    case 'rotateObjL':
      return Icons.rotate_90_degrees_ccw_outlined;
    case 'rotateObj':
      return Icons.rotate_90_degrees_cw_outlined;
    case 'bold':
      return Icons.format_bold;
    case 'italic':
      return Icons.format_italic;
    case 'lineSpacing':
      return Icons.format_line_spacing;
    case 'alignL':
      return Icons.format_align_left;
    case 'alignC':
      return Icons.format_align_center;
    case 'alignR':
      return Icons.format_align_right;
    case 'search':
      return Icons.search;
    case 'replace':
      return Icons.find_replace_outlined;
    case 'ruler':
      return Icons.rule;
    case 'focus':
      return Icons.center_focus_strong_outlined;
    case 'page1':
      return Icons.looks_one;
    case 'page2':
      return Icons.looks_two;
    case 'pageC':
      return Icons.reorder;
    case 'railV':
      return Icons.view_sidebar_outlined;
    case 'zoomIn':
      return Icons.zoom_in;
    case 'zoomOut':
      return Icons.zoom_out;
    case 'fitWidth':
      return Icons.swap_horiz;
    case 'fitPage':
      return Icons.fit_screen;
    case 'sun':
      return Icons.light_mode_outlined;
    case 'moon':
      return Icons.dark_mode_outlined;
    case 'gear':
      return Icons.settings_outlined;
    default:
      return Icons.circle_outlined;
  }
}

/// One ribbon button. [selected] marks the active tool of the
/// stage ( the mockup's railon ), [enabled] sleeps the tap.
class RibbonToolButton extends StatefulWidget {
  const RibbonToolButton({
    super.key,
    required this.spec,
    required this.mode,
    required this.label,
    required this.palette,
    required this.enabled,
    required this.selected,
    required this.onTap,
    this.keyTip,
    this.keyTipSelected = false,
  });

  final RibbonButtonSpec spec;
  final RibbonCategoryMode mode;
  final String label;
  final Palette palette;
  final bool enabled;
  final bool selected;
  final VoidCallback? onTap;

  /// Lot 633: the Alt badge and the arrow-key selection, null when
  /// the key tips are hidden.
  final String? keyTip;
  final bool keyTipSelected;

  @override
  State<RibbonToolButton> createState() => _RibbonToolButtonState();
}

class _RibbonToolButtonState extends State<RibbonToolButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final mode = widget.mode;
    final compact = mode == RibbonCategoryMode.compact ||
        mode == RibbonCategoryMode.compact2;
    if (!compact && widget.spec.kind == RibbonButtonKind.stack) {
      return _withBadge(_stackButton(p));
    }
    final iconSize = mode == RibbonCategoryMode.compact2
        ? kRibbonIconSizeCompact2
        : compact
            ? kRibbonIconSizeCompact
            : kRibbonIconSize;
    final side = mode == RibbonCategoryMode.compact2
        ? 22.0
        : compact
            ? 34.0
            : kRibbonBigButtonWidth;
    final block = _hover || widget.selected;
    /* lot 293: the big button wraps like the mockup: its width
       follows the label between the A4-ish minimum and a cap,
       instead of the fixed square */
    final child = compact
        ? SizedBox(
            width: side,
            height: side,
            child: _face(p, compact, iconSize, block))
        : ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: kRibbonBigButtonWidth,
              maxWidth: kRibbonBigButtonWidth + 40,
              minHeight: kRibbonButtonHoverHeight,
            ),
            child: _face(p, compact, iconSize, block));
    final button = MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      /* lot 294: the tooltip only when the label is not shown ( the
         compact modes ); when label and tooltip are the same string
         the tooltip stays hidden */
      child: !compact && widget.spec.kind != RibbonButtonKind.stack
          ? _splitOrFace(child, compact)
          : Tooltip(
              message: widget.label,
              child: _splitOrFace(child, compact)),
    );
    return _withBadge(button);
  }

  Widget _withBadge(Widget child) {
    final letter = widget.keyTip;
    if (letter == null) return child;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: 0,
          right: 0,
          child: KeyTipBadge(
            letter: letter,
            palette: widget.palette,
            selected: widget.keyTipSelected,
          ),
        ),
      ],
    );
  }

  Widget _splitOrFace(Widget child, bool compact) {
    final p = widget.palette;
    return widget.spec.kind == RibbonButtonKind.split && !compact
          ? Row(mainAxisSize: MainAxisSize.min, children: [
              child,
              SizedBox(
                width: kRibbonChevronWidth,
                height: kRibbonButtonHoverHeight,
                child: InkWell(
                  onTap: widget.enabled ? widget.onTap : null,
                  borderRadius: BorderRadius.circular(6),
                  child: Icon(
                      Icons.arrow_drop_down,
                      size: 16,
                      color: widget.enabled
                          ? p.muted
                          : p.muted.withValues(alpha: .5))
                ),
              ),
            ])
          : child;
  }

  /// The face of the button: the tap, the hover block and the icon
  /// ( over the label in big mode ).
  Widget _face(Palette p, bool compact,
      double iconSize, bool block) {
    /* lot 425: the ink of the running words, the muted tone alone
       for the buttons that sleep */
    final color = widget.enabled
        ? (widget.selected ? p.accent : p.ink)
        : p.muted;
    return InkWell(
      onTap: widget.enabled ? widget.onTap : null,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        /* lot 294: the border is always there, transparent at rest:
           the hover block then changes color only, never size, the
           buttons to the right never shift */
        padding: compact
            ? null
            : const EdgeInsets.fromLTRB(4, 8, 4, 2),
        decoration: BoxDecoration(
          color:
              block && widget.enabled ? p.accentSoft : Colors.transparent,
          border: Border.all(
              color: block && widget.enabled
                  ? p.accentBorder
                  : Colors.transparent),
          borderRadius: BorderRadius.circular(6),
        ),
        child: compact
            ? Icon(ribbonIcon(widget.spec.icon),
                size: iconSize, color: color)
            : Column(
                /* lot 294: the gabarit, the icon zone is a fixed
                   square aligned at the top of the button, the icon
                   centered in it, the first label line of every
                   button on the same row */
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  SizedBox(
                    width: kRibbonIconZone,
                    height: kRibbonIconZone,
                    child: Center(
                      child: Icon(ribbonIcon(widget.spec.icon),
                          size: iconSize, color: color),
                    ),
                  ),
                  const SizedBox(height: 3),
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                        maxWidth: kRibbonBigButtonWidth - 8),
                    child: Text(
                      widget.label,
                      maxLines: 2,
                      softWrap: true,
                      textAlign: TextAlign.center,
                      style: tsScaled(context, kFsCaption, color: color),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  /// The slim horizontal row of the undo/redo stack.
  Widget _stackButton(Palette p) {
    return SizedBox(
      width: 92,
      height: 34, /* lot 294: 2x34 + 6 = 74, the big button height */
      child: InkWell(
        onTap: widget.enabled ? widget.onTap : null,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          /* the border is always there, transparent at rest ( lot
             294 ): the hover never changes the size of the button */
          decoration: BoxDecoration(
            color: _hover && widget.enabled
                ? p.accentSoft
                : Colors.transparent,
            border: Border.all(
                color: _hover && widget.enabled
                    ? p.accentBorder
                    : Colors.transparent),
            borderRadius: BorderRadius.circular(6),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(children: [
            Icon(ribbonIcon(widget.spec.icon),
                size: 16,
                color: widget.enabled ? p.ink : p.muted),
            const SizedBox(width: 6),
            Flexible(
              child: Text(widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(kFsCaption,
                      color: widget.enabled ? p.ink : p.muted)),
            ),
          ]),
        ),
      ),
    );
  }
}

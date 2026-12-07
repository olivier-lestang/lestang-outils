/* Lot 284: the tool chip of the status bar, leftmost cluster of
   the mockup's footer: the icon and the name of the active mark
   tool. Pure display, the tool itself is picked in the ribbon.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import '../ribbon/ribbon_tool_button.dart';
import '../ribbon/ribbon_style.dart';

/// The icon name of [toolName] ( PdfMarkTool.select.name ... ).
String toolIconOf(String toolName) {
  switch (toolName) {
    case 'select':
      return 'cursor';
    case 'hand':
      return 'hand';
    case 'text':
      return 'textbox';
    case 'rect':
      return 'rectShape';
    case 'ellipse':
      return 'ellipse';
    case 'line':
      return 'line';
    case 'arrow':
      return 'arrow';
    case 'highlight':
      return 'highlight';
    case 'freehand':
      return 'pencil';
    case 'redact':
      return 'redact';
    default:
      return 'cursor';
  }
}

/// The glossary key of the label of [toolName].
String toolLabelKeyOf(String toolName) {
  switch (toolName) {
    case 'select':
      return 'pdf-pages-outil-selection';
    case 'hand':
      return 'pdf-pages-outil-main';
    case 'text':
      return 'pdf-pages-outil-texte';
    case 'rect':
      return 'pdf-pages-outil-rectangle';
    case 'ellipse':
      return 'pdf-pages-outil-ellipse';
    case 'line':
      return 'pdf-pages-outil-ligne';
    case 'arrow':
      return 'pdf-pages-outil-fleche';
    case 'highlight':
      return 'pdf-pages-outil-surlignage';
    case 'freehand':
      return 'pdf-pages-outil-crayon';
    case 'redact':
      return 'pdf-pages-outil-caviardage';
    default:
      return 'pdf-pages-outil-selection';
  }
}

/// The chip of the active tool in the status bar.
class ToolChip extends StatelessWidget {
  const ToolChip({
    super.key,
    required this.translator,
    required this.palette,
    required this.activeTool,
  });

  final Translator translator;
  final RibbonPalette palette;
  final String activeTool;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(ribbonIcon(toolIconOf(activeTool)),
          size: 14, color: palette.accent),
      const SizedBox(width: 5),
      Text(translator(toolLabelKeyOf(activeTool)),
          style: ts(kFsMicro, color: palette.text2)),
    ]);
  }
}

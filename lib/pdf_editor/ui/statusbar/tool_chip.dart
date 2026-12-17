/* Lot 284: the tool chip of the status bar, leftmost cluster of
   the mockup's footer: the icon and the name of the active mark
   tool. Pure display, the tool itself is picked in the ribbon.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import '../ribbon/ribbon_tool_button.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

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
      return 'pdf-pages-tool-selection';
    case 'hand':
      /* lot 450: the hand reads its own label, the freehand is
         the pencil of the drawing tools */
      return 'pdf-pages-tool-hand';
    case 'text':
      /* lot 310: the tool id stays 'text' on the wire, the label
         answers the typewriter of the readers */
      return 'pdf-ribbon-typewriter';
    case 'rect':
      return 'pdf-pages-tool-rectangle';
    case 'ellipse':
      return 'pdf-pages-tool-ellipse';
    case 'line':
      return 'pdf-pages-tool-line';
    case 'arrow':
      return 'pdf-pages-tool-arrow';
    case 'highlight':
      return 'pdf-pages-tool-highlight';
    case 'freehand':
      return 'pdf-pages-tool-pencil';
    case 'redact':
      return 'pdf-pages-tool-redaction';
    default:
      return 'pdf-pages-tool-selection';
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
  final Palette palette;
  final String activeTool;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(ribbonIcon(toolIconOf(activeTool)),
          size: kStatusIcon, color: palette.accent),
      const SizedBox(width: 5),
      Text(translator(toolLabelKeyOf(activeTool)),
          style: statusText(palette)),
    ]);
  }
}

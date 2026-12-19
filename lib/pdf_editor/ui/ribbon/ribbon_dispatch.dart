/* Lot 283: the dispatch of the ribbon buttons, pure: which action
   a button id triggers and when it sleeps. The view never opens a
   file nor touches a worker, it calls the PdfEditorActions behind
   it. Lot 334: EVERY button rides the single runCommand door,
   the screen owns the command table behind it and logs the ids
   it does not own yet in design-debug.log ( debug runs alone ),
   so a maquette button is never a dead silent tap.
   SPDX-License-Identifier: MIT. */

import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';

/// The mockup button id of the active [toolName] of the editor
/// state ( PdfMarkTool.select.name ... ), null when the tool has
/// no ribbon button. Pure.
String? toolButtonOf(String toolName) {
  switch (toolName) {
    case 'select':
      return 'b_select';
    case 'hand':
      return 'b_hand';
    case 'text':
      return 'b_textbox';
    case 'rect':
      return 'b_rect';
    case 'ellipse':
      return 'b_ellipse';
    case 'line':
      return 'b_line';
    case 'arrow':
      return 'b_arrow';
    case 'highlight':
      return 'b_highlight';
    case 'freehand':
      return 'b_pencil';
    case 'redact':
      return 'b_markRedact';
    default:
      return null;
  }
}

/// True while [id] can be tapped: the document commands sleep
/// without a document or while a worker runs, the mark commands
/// need marks, the undo pair reads the stacks of the state (
/// lot 318 ), the view commands only need the app alive.
bool ribbonEnabled(String id, PdfEditorViewState s) {
  if (s.busy) return false;
  switch (id) {
    case 'b_undo':
    case 'b_redo':
      /* lot 318: the undo and the redo read the real stacks of
         the state ( the marks AND the page operations ), the
         buttons sleep when the history holds nothing */
      return id == 'b_undo' ? s.canUndo : s.canRedo;
    case 'b_cut':
    case 'b_copy':
    case 'b_paste':
      /* Lot 302: the clipboard buttons answer as soon as a
         document lives: the tiles the rail selected win over the
         mark of the stage ( lot 299 ), the walk answers both
         kinds whatever the active tool. The old gate slept the
         buttons under the plain select tool, the copy of a
         thumbnail answered nothing. */
      return s.hasDocument;
    case 'b_selectComments':
      return s.hasDocument && s.formatVisible;
    case 'b_find':
    case 'b_themeLight':
    case 'b_themeDark':
    case 'b_themeSystem':
      return true;
    /* lot 347: the Format commands of the selected mark: the
       kind of the selection gates them, b_setDefault answers
       both kinds, the object buttons want an object, the font,
       paragraph and align buttons want a text */
    case 'b_setDefault':
      return s.formatSelKind != 'none';
    /* lot 353: the opacity button answers both kinds of the
       selection, the gate keeps it quiet without a mark */
    case 'b_opacity':
      return s.formatSelKind != 'none';

    case 'b_objRotate':
    case 'b_objRotateL':
      return s.formatSelKind == 'object';
    case 'b_borderColor':
    case 'b_fillColor':
      return s.formatSelKind == 'object';
    case 'b_bold':
    case 'b_italic':
    case 'b_lineSpacing':
    case 'b_alignL':
    case 'b_alignC':
    case 'b_alignR':
      return s.formatSelKind == 'text';
  }
  const docCommands = {
    'b_hand', 'b_select', 'b_highlight', 'b_note', 'b_textbox',
    'b_rotateL', 'b_rotateR', 'b_deletePage', 'b_extractPage',
    'b_insertFromFile', 'b_blankPage', 'b_insertClipboard',
    'b_imageFromFile', 'b_imagePage', 'b_imageClipboard', 'b_stamp', 'b_pageNumber',
    'b_addHeader', 'b_addFooter', 'b_textField', 'b_checkboxField',
    'b_dropdownField', 'b_signatureField', 'b_watermark',
    'b_markRedact', 'b_guideLines', 'b_underline', 'b_strike',
    'b_replaceText', 'b_rect', 'b_ellipse', 'b_line', 'b_arrow',
    'b_pencil', 'b_eraser', 'b_commentList', 'b_exportComments',
    'b_password', 'b_insertPage', 'b_movePage', 'b_duplicatePage',
    'b_cropPage', 'b_split', 'b_merge', 'b_addBookmark',
    'b_bookmarkPanel', 'b_toJpg', 'b_compress', 'b_ocr', 'b_ocrLangs',
    'b_realign', 'b_replace', 'b_rulers', 'b_focus',
    'b_layoutSingle', 'b_layoutTwo', 'b_layoutContinuous', 'b_railV',
    'b_zoomIn', 'b_zoomOut', 'b_fitWidth', 'b_fitPage',
  };
  if (docCommands.contains(id)) return s.hasDocument;
  return true;
}

/// The tap handler of [id], null while [ribbonEnabled] sleeps
/// it. Lot 334: every button of the ribbon rides the single
/// runCommand door, the screen owns the command table, the ids
/// it does not own yet ( b_password, b_stamp ) log themselves.
void Function()? ribbonHandler(
    String id, PdfEditorActions a, PdfEditorViewState s) {
  if (!ribbonEnabled(id, s)) return null;
  return () => a.runCommand(id);
}

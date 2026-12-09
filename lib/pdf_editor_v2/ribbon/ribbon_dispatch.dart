/* Lot 283: the dispatch of the ribbon buttons, pure: which action
   a button id triggers and when it sleeps. The view never opens a
   file nor touches a worker, it calls the PdfEditorActions behind
   it; the commands the editor does not own yet travel the single
   runCommand door and the screen logs them in design-debug.log
   ( debug runs alone ), so a maquette button is never a dead
   silent tap. SPDX-License-Identifier: MIT. */

import 'package:lestang_outils/pdf_editor_v2/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_v2/pdf_editor_state.dart';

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
  }
  const docCommands = {
    'b_hand', 'b_select', 'b_highlight', 'b_note', 'b_textbox',
    'b_rotateL', 'b_rotateR', 'b_deletePage', 'b_extractPage',
    'b_insertFromFile', 'b_blankPage', 'b_insertClipboard',
    'b_imageFromFile', 'b_imageClipboard', 'b_stamp', 'b_pageNumber',
    'b_addHeader', 'b_addFooter', 'b_textField', 'b_checkboxField',
    'b_dropdownField', 'b_signatureField', 'b_watermark',
    'b_markRedact', 'b_guideLines', 'b_underline', 'b_strike',
    'b_replaceText', 'b_rect', 'b_ellipse', 'b_line', 'b_arrow',
    'b_pencil', 'b_eraser', 'b_commentList', 'b_exportComments',
    'b_password', 'b_insertPage', 'b_movePage', 'b_duplicatePage',
    'b_cropPage', 'b_split', 'b_merge', 'b_addBookmark',
    'b_bookmarkPanel', 'b_toJpg', 'b_compress', 'b_ocr',
    'b_setDefault', 'b_replace', 'b_rulers', 'b_focus',
    'b_layoutSingle', 'b_layoutTwo', 'b_layoutContinuous', 'b_railV',
    'b_zoomIn', 'b_zoomOut', 'b_fitWidth', 'b_fitPage',
  };
  if (docCommands.contains(id)) return s.hasDocument;
  return true;
}

/// The tap handler of [id], null while [ribbonEnabled] sleeps it.
/// The known commands of the editor answer their own method, the
/// rest travel runCommand with a stable command string.
void Function()? ribbonHandler(
    String id, PdfEditorActions a, PdfEditorViewState s) {
  if (!ribbonEnabled(id, s)) return null;
  switch (id) {
    case 'b_undo':
      return a.undoMark;
    case 'b_redo':
      return a.redoMark;
    case 'b_find':
      return a.toggleSearch;
    case 'b_blankPage':
    case 'b_insertPage':
      return () => a.insertBlank();
    case 'b_insertFromFile':
      return () => a.insertPdf();
    case 'b_toJpg':
      return () => a.exportJpeg();
    case 'b_compress':
      return () => a.exportCompressed();
    case 'b_railV':
      return a.toggleRail;
  }
  return () => a.runCommand(id);
}

<<<LESTANG-FILE:lib/pdf_editor_v2/ribbon/home/undo_button.dart>>>
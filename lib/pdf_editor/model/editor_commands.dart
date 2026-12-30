/* Lot 630: every command id the editor answers, in ONE table.

   The ribbon and the backstage send command ids as strings through
   the runCommand door, and the screen owns the switch that executes
   them. This file owns the LIST of the ids: the screen logs an
   unknown id against it, and the contract test of lot 630 walks the
   switch of runCommand against this table, so a button id can never
   part from the table it is declared in.

   The table is pure data: no Flutter import, the tests walk it
   without a binding.
    */

/// The command ids the editor answers, as sent by the ribbon and the
/// backstage. Add an id here when a button sends a new command, and
/// remove it when the command leaves.
const Set<String> kEditorCommandIds = <String>{
  'b_hand',
  'b_select',
  'b_textbox',
  'b_note',
  'b_rect',
  'b_ellipse',
  'b_line',
  'b_arrow',
  'b_highlight',
  'b_pencil',
  'b_markRedact',
  'b_eraser',
  'b_reloadFreed',
  'b_bookmarkPanel',
  'b_commentList',
  'b_layoutSingle',
  'b_layoutTwo',
  'b_layoutContinuous',
  'b_zoomIn',
  'b_zoomOut',
  'b_fitWidth',
  'b_fitPage',
  'b_objRotate',
  'b_objRotateL',
  'b_opacity',
  'b_lineSpacing',
  'b_alignL',
  'b_alignC',
  'b_alignR',
  'b_borderColor',
  'b_fillColor',
  'b_bold',
  'b_italic',
  'b_setDefault',
  'b_themeLight',
  'b_themeDark',
  'b_themeSystem',
  'b_rotateL',
  'b_rotateR',
  'b_deletePage',
  'b_duplicatePage',
  'b_extractPage',
  'b_copy',
  'b_cut',
  'b_paste',
  'b_undo',
  'b_redo',
  'b_find',
  'b_blankPage',
  'b_insertPage',
  'b_insertFromFile',
  'b_imagePage',
  'b_imageFromFile',
  'b_toJpg',
  'b_compress',
  'b_railV',
  'b_ocr',
  'b_realign',
  'b_ocrLangs',
  'layer:front',
  'layer:forward',
  'layer:backward',
  'layer:back',
  'layer:rename',
  'layer:visibility',
  'layer:lock',
};

/// True when [command] is a known editor command id.
bool isEditorCommand(String command) => kEditorCommandIds.contains(command);

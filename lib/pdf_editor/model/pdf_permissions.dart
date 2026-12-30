/* Lot 472: what a document lets the editor do, and where the answer
   comes from. ISO 32000 gives TWO sources, and they ADD UP:

   - the /P of the /Encrypt dictionary ( ISO 32000-1, table 22 ), a
     bit field of nine permissions. The OWNER password lifts every
     one of them ( 7.6.3.4: an application that opens with the owner
     password grants the full access ), the USER password wears them;
   - the certification signature ( the /Perms /DocMDP of the catalog,
     ISO 32000-2 12.8.2.2 ), which NO password lifts: P 1 forbids
     every change, P 2 allows the form fields, the page templates and
     the signatures, P 3 adds the annotations.

   Both were read and listed since the lot 367, and neither was ever
   APPLIED: the panel said "modification: denied" and the ribbon
   modified, which made the application more permissive than the
   readers of reference. This file holds the model, the two gates
   ( the commands of the ribbon and the save ) read it.
    */

import 'package:lestang_outils/features/pdf_crypt/domain/pdf_crypt.dart';

/// The l10n keys of the eight /P permissions, in the order of
/// [kPermissionBits] ( the panel and the gates share them ).
const List<String> kPermissionKeys = [
  'pdf-crypt-p-print',
  'pdf-crypt-p-modify',
  'pdf-crypt-p-copy',
  'pdf-crypt-p-annot',
  'pdf-crypt-p-fill',
  'pdf-crypt-p-extract',
  'pdf-crypt-p-assemble',
  'pdf-crypt-p-hqprint',
];

/// The permissions of one open document.
class EditorPermissions {
  const EditorPermissions({
    required this.canPrint,
    required this.canModify,
    required this.canCopy,
    required this.canAnnotate,
    required this.canFillForms,
    required this.canExtract,
    required this.canAssemble,
    required this.canHqPrint,
    required this.owner,
    required this.docMdp,
  });

  /// A plain file, or a file whose /P grants everything: every
  /// command answers ( the editor still refuses what it cannot do ).
  const EditorPermissions.free()
      : canPrint = true,
        canModify = true,
        canCopy = true,
        canAnnotate = true,
        canFillForms = true,
        canExtract = true,
        canAssemble = true,
        canHqPrint = true,
        owner = false,
        docMdp = 0;

  /// /P bit 3: print.
  final bool canPrint;

  /// /P bit 4: modify the contents ( ISO 32000-1: "by operations
  /// other than those controlled by bits 6, 9 and 11" ).
  final bool canModify;

  /// /P bit 5: copy the text and the graphics out of the document.
  final bool canCopy;

  /// /P bit 6: add and change the annotations, and fill the fields.
  final bool canAnnotate;

  /// /P bit 9: fill the existing form fields, even when bit 6 is
  /// clear.
  final bool canFillForms;

  /// /P bit 10: extract the text and the graphics for the tools of
  /// accessibility.
  final bool canExtract;

  /// /P bit 11: insert, rotate and delete the pages, build the
  /// bookmarks and the thumbnails.
  final bool canAssemble;

  /// /P bit 12: print in high resolution.
  final bool canHqPrint;

  /// The owner password opened the file: the /P bits no longer
  /// restrict ( the certification still does ).
  final bool owner;

  /// The /P of the certification signature: 0 when the file carries
  /// none, 1 no change, 2 the forms and the signatures, 3 the
  /// annotations too.
  final int docMdp;

  /// A certification signature locks the document.
  bool get certified => docMdp != 0;
}

/// The commands of the ribbon that ADD or CHANGE an annotation ( the
/// tools of the marks, and the format of the mark the panel carries ).
const List<String> kAnnotateCommands = [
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
  /* lot 473: the audit of the ribbon found annotation tools that
     rode the permissions unasked: the stamp, and the text markup
     tools of the comment tab */
  'b_stamp',
  'b_imageFromFile',
  'b_strike',
  'b_underline',
  'b_replaceText',
];

/// The panel commands that reorder annotations. They are not ribbon
/// button ids, so they stay out of the ribbon audit lists while the
/// same annotation permission gate applies to them.
const List<String> kLayerCommands = [
  'layer:front',
  'layer:forward',
  'layer:backward',
  'layer:back',
  'layer:rename',
  'layer:visibility',
  'layer:lock',
];

/// The commands that CHANGE the contents of the document ( /P bit 4 )
/// and are neither an annotation nor a page operation.
const List<String> kModifyCommands = [
  'b_compress',
  'b_ocr',
  /* lot 510: realign rewrites the page pixels in a temporary working PDF. */
  'b_realign',
  'b_cut',
  'b_paste',
  /* lot 473: the page furniture, the crop, the images inserted into
     the page, the form fields and the protection dialog all rewrite
     the document: ISO 32000-1 bit 4 of /P covers them, and so does
     a certification of any level. Signing a statement is NOT here:
     ISO 32000-2 12.8.2.2 lets P 2 and P 3 sign, and this editor
     carries no sign command today, only the field that holds a
     signature */
  'b_watermark',
  'b_pageNumber',
  'b_addHeader',
  'b_addFooter',
  'b_cropPage',
  'b_imageClipboard',
  'b_insertClipboard',
  'b_textField',
  'b_checkboxField',
  'b_dropdownField',
  'b_signatureField',
  'b_password',
];

/// The commands that ASSEMBLE the document ( /P bit 11 ): the pages
/// go in, turn and leave, exactly what the ISO names.
const List<String> kAssembleCommands = [
  'b_deletePage',
  'b_duplicatePage',
  'b_rotateL',
  'b_rotateR',
  'b_blankPage',
  'b_insertPage',
  'b_insertFromFile',
  'b_imagePage',
  'b_extractPage',
  /* lot 473: the ISO names the bookmarks in the bit 11 itself, and a
     page that moves is an assembly like the page that leaves */
  'b_movePage',
  'b_addBookmark',
];

/// The commands that take the contents OUT of the document ( /P bit
/// 10, and bit 5 for the text and the graphics ).
const List<String> kExtractCommands = [
  'b_toJpg',
];

/// The commands that read the text out ( /P bit 5 ).
const List<String> kCopyCommands = [
  'b_copy',
];

/// The commands of the ribbon that change NOTHING in the document:
/// the tools of the view, the panels, the appearance of the
/// application, the searches, and the exports that only READ the
/// file. The list is explicit on purpose: the model stays permissive
/// for a command it does not know ( a reader must never refuse a
/// button it did not think about ), so every free command is NAMED
/// here, and test/pdf_ribbon_permissions_test.dart refuses a ribbon
/// command that is in no list at all.
const List<String> kFreeRibbonCommands = [
  'b_hand',
  'b_select',
  'b_zoomIn',
  'b_zoomOut',
  'b_fitPage',
  'b_fitWidth',
  'b_focus',
  'b_layoutContinuous',
  'b_layoutSingle',
  'b_layoutTwo',
  'b_railV',
  'b_rulers',
  'b_themeDark',
  'b_themeLight',
  'b_themeSystem',
  'b_bookmarkPanel',
  'b_commentList',
  'b_selectComments',
  'b_find',
  'b_replace',
  'b_guideLines',
  'b_ocrLangs',
  'b_setDefault',
  /* the history of the editor: an undo replays the state of the
     marks, it asks nothing of the file, and a save that would change
     a locked document still answers its refusal at the save */
  'b_undo',
  'b_redo',
  /* they WRITE another file, they never change this one */
  'b_merge',
  'b_split',
  'b_exportComments',
];

/// The groups the gates read, in the order the audit walks them: a
/// command belongs to ONE group, the most specific permission it
/// needs.
const List<List<String>> kPermissionCommandGroups = [
  kAnnotateCommands,
  kModifyCommands,
  kAssembleCommands,
  kExtractCommands,
  kCopyCommands,
];

/// The l10n key of the permission that REFUSES [command], null when
/// the command answers. A command the lists never name is free: the
/// reader must never refuse a button it did not think about.
String? permissionRefusalKeyOf(EditorPermissions p, String command) {
  if (kAssembleCommands.contains(command) && !p.canAssemble) {
    return 'pdf-crypt-p-assemble';
  }
  if ((kAnnotateCommands.contains(command) ||
      kLayerCommands.contains(command)) &&
      !p.canAnnotate) {
    return 'pdf-crypt-p-annot';
  }
  if (kModifyCommands.contains(command) && !p.canModify) {
    return 'pdf-crypt-p-modify';
  }
  if (kExtractCommands.contains(command) && !p.canExtract) {
    return 'pdf-crypt-p-extract';
  }
  if (kCopyCommands.contains(command) && !p.canCopy) {
    return 'pdf-crypt-p-copy';
  }
  return null;
}

/// The l10n key of the permission that REFUSES a save of [marks] new
/// annotations and [content] changed contents, null when the save
/// answers. A save with nothing to write answers too, whatever the
/// document allows.
String? saveRefusalKeyOf(EditorPermissions p,
    {required bool content, required bool marks}) {
  if (!content && !marks) return null;
  /* P 1 forbids every change, annotations included, and the ISO
     names the modifications it forbids with the bit 4 of /P */
  if (p.docMdp == 1) return 'pdf-crypt-p-modify';
  if (content && !p.canModify) return 'pdf-crypt-p-modify';
  if (marks && !p.canAnnotate) return 'pdf-crypt-p-annot';
  return null;
}

/// The permissions of one open document: the /P bits of the
/// crypt report ( the EFFECTIVE /P, the /Perms proof when it decodes,
/// lot 367 ), the owner password that lifts them, and the level of
/// the certification signature.
EditorPermissions editorPermissionsOf({
  Map<String, dynamic>? crypt,
  int docMdp = 0,
}) {
  final granted = <String>{};
  if (crypt == null) {
    /* no /Encrypt at all: the file grants everything */
    granted.addAll(kPermissionKeys);
  } else {
    final g = crypt['permsGranted'];
    if (g is List) {
      for (final k in g) {
        if (k is String) granted.add(k);
      }
    }
  }
  /* the owner password opens the document without the /P
     restrictions ( ISO 32000-1, 7.6.3.4 ) */
  final owner = crypt != null && crypt['ownerValid'] == true;
  var canPrint = granted.contains('pdf-crypt-p-print');
  var canModify = granted.contains('pdf-crypt-p-modify');
  var canCopy = granted.contains('pdf-crypt-p-copy');
  var canAnnotate = granted.contains('pdf-crypt-p-annot');
  var canFillForms = granted.contains('pdf-crypt-p-fill');
  var canExtract = granted.contains('pdf-crypt-p-extract');
  var canAssemble = granted.contains('pdf-crypt-p-assemble');
  var canHqPrint = granted.contains('pdf-crypt-p-hqprint');
  if (owner) {
    canPrint = true;
    canModify = true;
    canCopy = true;
    canAnnotate = true;
    canFillForms = true;
    canExtract = true;
    canAssemble = true;
    canHqPrint = true;
  }
  /* the certification is a signature, not a password: it keeps its
     word whatever opened the file ( ISO 32000-2, 12.8.2.2 ) */
  if (docMdp == 1) {
    /* P 1: no change at all, not even a field or an annotation */
    canModify = false;
    canAnnotate = false;
    canFillForms = false;
    canAssemble = false;
  } else if (docMdp == 2) {
    /* P 2: the fields, the page templates and the signatures */
    canModify = false;
    canAnnotate = false;
    canAssemble = false;
  } else if (docMdp == 3) {
    /* P 3: the annotations come back, the contents do not */
    canModify = false;
    canAssemble = false;
  }
  return EditorPermissions(
    canPrint: canPrint,
    canModify: canModify,
    canCopy: canCopy,
    canAnnotate: canAnnotate,
    canFillForms: canFillForms,
    canExtract: canExtract,
    canAssemble: canAssemble,
    canHqPrint: canHqPrint,
    owner: owner,
    docMdp: docMdp,
  );
}

/* Lot 287: the pure editing state of the marks overlay: add, undo,
   redo, erase at a point, move the selected mark, edit its text.
   Every new mark is stamped with its standard metadata ( author,
   creation and modification dates, ISO 32000-1 ) so the save can
   write them into the file. No widget, no io: the screen keeps one
   store per open document and the tests walk every operation.
   The store, its undo operations and the drag/clipboard helpers live in
   part files that share this library so the private ops stay encapsulated.
    */

import 'dart:math' as math;

import 'package:lestang_outils/pdf_editor/model/mark_runs.dart'
    show PdfMarkRun, PdfRunStyleDelta, normalizeRuns, runsMergedIntoText,
        runsStyledInRange;
import 'package:lestang_outils/pdf_editor/model/pdf_annot_meta.dart'
    show pdfAnnotDateTz;
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart';
import 'package:lestang_outils/pdf_editor/model/layer_order.dart';
import 'package:lestang_outils/pdf_editor/model/pages_store.dart'
    show PageRef;

part 'marks_store_model.dart';
part 'marks_store_ops.dart';

/// The color the highlight tool wears.
const int kHighlightColor = 0xffffff00;

/* Lot 426: the wording of the undoable walks, the glossary keys
   the list of the history of the title bar translates at the
   display. The store names its ops alone, the model never paints
   a word: the keys live here so the next command of the ribbon
   finds its wording beside the walk that lands it. */

/// The wording of a paste ( "Coller" ).
const String kOpPaste = 'pdf-ribbon-paste';

/// The wording of a drop, of a cut and of an erasure ( "Supprimer" ).
const String kOpDelete = 'delete';

/// The wording of a move and of a resize ( "Déplacer" ).
const String kOpMove = 'move';

/// The wording of an edit of the words of a mark ( "Écrire" ).
const String kOpText = 'pdf-pages-write';

/// The wording of a birth of an object ( "Annotation" ).
const String kOpDraw = 'pdf-pages-annotations';

/// The wording of the birth of a text box ( "Zone de texte" ).
const String kOpTextBox = 'pdf-ribbon-text-box';

/// The wording of the four styles of the run bar.
const String kOpBold = 'pdf-v2-style-bold';
const String kOpItalic = 'pdf-v2-style-italic';
const String kOpUnderline = 'pdf-v2-style-underline';
const String kOpStrike = 'pdf-v2-style-strike';

/// The wording of a colour, of a fill, of a rotation, of an
/// opacity, of an alignment and of a line spacing.
const String kOpColor = 'pdf-v2-style-color';
const String kOpFill = 'pdf-ribbon-fill-color';
const String kOpRotate = 'pdf-ribbon-object-rotate';
const String kOpOpacity = 'pdf-ribbon-opacity';
const String kOpAlign = 'pdf-group-align';
const String kOpSpacing = 'pdf-ribbon-line-spacing';

/// The wording of a layer reordering ( one undo step ).
const String kOpLayer = 'pdf-layers-reorder';

/* Lot 428: the wording of the PAGE walks of the rail. They never
   land on the stack of the marks, they land on the unified history
   of the document ( DocHistory ), and the old road pushed them
   with no label at all: every page operation read "Annuler 2" in
   the chevron of the title bar, the exact complaint Olivier made
   twice ( he had copied and pasted PAGES from the rail, the steps
   of the marks answered their own words, those of the pages
   answered nothing ). The keys are the ones the ribbon already
   wears, the glossary translates them like the others. */

/// The wording of the drop of the selected pages ( "Supprimer la
/// page" ).
const String kOpPageDelete = 'pdf-ribbon-delete-page';

/// The wording of a quarter turn of the selected pages ( "Pivoter" ).
const String kOpPageRotate = 'pdf-pages-rotate';

/// The wording of the drag that moves a page ( "Déplacer" ).
const String kOpPageMove = 'pdf-ribbon-move-page';

/// The wording of a copy of a page, of a duplicate of the selection
/// ( "Dupliquer" ).
const String kOpPageDuplicate = 'pdf-ribbon-duplicate-page';

/// The wording of the extraction of the selected pages ( "Extraire" ).
const String kOpPageExtract = 'pdf-ribbon-extract-pages';

/// The wording of an inserted blank page ( "Page blanche" ).
const String kOpPageBlank = 'pdf-pages-blank-page';

/// The wording of an inserted document ( "Insérer un PDF" ).
const String kOpPageInsert = 'pdf-pages-insert-pdf';


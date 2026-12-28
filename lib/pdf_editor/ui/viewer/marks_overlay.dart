/* Lot 287: the drawing layer of the v2 viewer, above the rendered
   page. The active ribbon tool draws here ( text, shapes, line,
   arrow, highlight, freehand, redact ), the eraser removes what
   the tap hits, the select tool picks and moves the marks. The pan
   handlers stay null in the plain select mode so the page keeps
   scrolling under the finger.
   Lot 295: the stage factor runs from PDF points to pixels ( it
   was inverted, a drawn box landed small and near the top left
   corner and the hit test missed it ), the drawing tools wear
   the precise cross of the mouse, the text tool drags a
   transparent box and asks its words inside, the hover of a mark
   shows its author, and the selection counts inside the page.
   The private interaction state and the painter live in part files that
   share this library: the public widget and constants keep their existing
   imports while the implementation remains encapsulated.
    */

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lestang_outils/pdf_editor/model/comment_threads.dart'
    show threadKindOfMark;
import 'package:flutter/gestures.dart' show PointerHoverEvent;
import 'package:flutter/services.dart' show HardwareKeyboard;
import 'package:lestang_outils/core/l10n.dart' show Translator;
import 'package:lestang_outils/pdf_editor/model/mark_runs.dart'
    show PdfRunStyleDelta, runsStyleInRange;
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';

import 'package:lestang_outils/shared/palette_editor.dart';
import 'package:lestang_outils/pdf_editor/model/marks_store.dart';

part 'marks_overlay_state.dart';
part 'marks_overlay_painter.dart';

/// The default box of a text mark the plain tap drops, in PDF
/// points ( a drag draws its own box ).
const double kTextMarkDefaultW = 220.0;

/// The default height of the box of the plain tap.
const double kTextMarkDefaultH = 28.0;

/// The width the author tip asks for, stage pixels.
const double kAuthorTipW = 150.0;

/// Lot 316: the swatches of the colour ask of the format bar, the
/// palette of the annotation tools.
const List<int> kTextStyleColors = [
  0xffdc2626,
  0xff2563eb,
  0xff16a34a,
  0xffea580c,
  0xff7c3aed,
  0xff111827,
];

/// The height of the format bar of the inline editor, stage pixels.
const double kFormatBarH = 30.0;

/// The interactive marks layer of one page.
class MarksOverlay extends StatefulWidget {
  const MarksOverlay({
    super.key,
    required this.page,
    required this.pdfW,
    required this.pdfH,
    required this.tool,
    required this.marks,
    required this.selected,
    required this.onAdd,
    required this.onEraseAt,
    required this.onSelect,
    required this.onMoveSelected,
    required this.onTextAt,
    required this.onEditText,
    required this.onResizeSelected,
    required this.onRotateSelected,
    required this.onCommitText,
    required this.onAddComment,
    this.onOpenThread,
    required this.onGestureStart,
    required this.onGestureEnd,
    required this.translator,
    this.multi = const {},
    this.onToggleSelect,
    this.textEditing = false,
    this.textSelect = false,
    this.onStyleText,
  });

  final int page;
  final double pdfW;
  final double pdfH;
  final String tool;
  final List<PdfMarkModel> marks;

  /// The index of the selected mark INSIDE [marks] ( the list of
  /// the page ), -1 when none: the store owns the global index.
  final int selected;

  /// Lot 300: the local indices of the Ctrl-selected marks of the
  /// page, the painter frames them ( the primary mark keeps the
  /// grab handles ).
  final Set<int> multi;

  /// Lot 300: the Ctrl tap of a mark toggles it in the Ctrl
  /// selection, null when the screen has no store behind.
  final ValueChanged<int>? onToggleSelect;

  final void Function(PdfMarkModel) onAdd;
  final void Function(double, double) onEraseAt;
  final void Function(int) onSelect;
  final void Function(double, double) onMoveSelected;

  /// Lot 298: the store brackets a drag: one snapshot at the
  /// grab, one undo op at the release ( the whole gesture lands
  /// on the stack, never one entry per pixel ).
  final VoidCallback onGestureStart;
  final VoidCallback onGestureEnd;

  /// Asks the words of a text mark inside a box ( PDF points, the
  /// drag passes its box, the plain tap the default box ).
  final void Function(double x, double y, double w, double h) onTextAt;
  final void Function() onEditText;

  /// Lot 298: replaces the geometry of the selected mark while a
  /// grab handle drags ( PDF points, the freehand scales its ink ).
  final void Function(double x, double y, double w, double h,
      List<double> points) onResizeSelected;

  /// Lot 340: replaces the angle of the rotation handle of the
  /// selected framed mark ( whole degrees 0..359, the drag snaps
  /// to the multiples of 90 ), the store owns the undo op of the
  /// whole gesture.
  final ValueChanged<int> onRotateSelected;

  /// Lot 298: commits the words of the inline editor of the
  /// selected text mark, an empty answer drops the mark.
  final ValueChanged<String> onCommitText;

  /// Lot 298, lot 347: opens the comment entry of the selected
  /// mark ( the double tap of any object that is not an upright
  /// text box, the words walk into the comments panel ).
  final VoidCallback onAddComment;

  /// Lot 419: opens or creates the comment thread of the selected
  /// mark ( the double tap of the objects that carry one: the
  /// highlight, the shapes and the rest ), null when the screen
  /// wires no thread.
  final VoidCallback? onOpenThread;

  /// Lot 298: true while the selected text mark takes its words
  /// inline: the box carries its caret, Enter or a click away
  /// commits.
  final bool textEditing;

  /// Lot 401: the page carries the words of the OCR, the select
  /// tool wears the beam of the text over the stage.
  final bool textSelect;

  /// Lot 316: the glossary of the tooltips of the format bar.
  final Translator translator;

  /// Lot 316: styles a range of the words of the inline editor (
  /// the format bar above the box ): the words of the editor walk
  /// along, the covered fragments split at the boundaries. Null
  /// hides the bar.
  final void Function(int start, int end, String text,
      PdfRunStyleDelta delta)? onStyleText;

  @override
  State<MarksOverlay> createState() => _MarksOverlayState();
}


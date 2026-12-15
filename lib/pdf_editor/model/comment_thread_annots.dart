/* Lot 420: the comment threads of the editor written INSIDE the
   file, the way the readers of the trade do it ( Acrobat, Foxit,
   PDF-XChange ). The root of a thread rides the annotation of its
   object: its /Contents, its /T author, its /CreationDate and its
   /M, the review state of ISO 32000-1 12.5.6.5 through
   /StateModel /Review and /State, the lock through bit 8 of /F.
   Every reply is its own /Text annotation whose /IRT points at the
   object of the message it answers and whose /RT names the
   relation ( 12.5.6.2, a reply R ), so every reader of the trade
   shows the tree the panel shows. The words of a text box keep
   their own /Contents ( a box IS its comment ), the private
   /LThread carries the words of the thread root and its marking;
   the standard keys say everything the other editors read, the
   private one keeps the round trip of the app complete. A file
   commented elsewhere opens with its threads: the roots are the
   markups that carry words ( or the private root ), the replies
   are the annotations whose /IRT answers a seat of the page.
   No widget rides along: the reader of the seats lives in the
   stamper, the facts cross the isolate of the opening as plain
   maps ( the task at the foot of this file ), the rules land here
   pure and the tests walk every one of them.
   SPDX-License-Identifier: MIT. */

import 'dart:typed_data';

import 'package:lestang_outils/pdf_editor/model/comment_threads.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart' show readSeatNotes;

/// The side of the note icon of a reply, in points ( the square the
/// readers drop at the corner of the object they answer ).
const double kThreadNoteSide = 18;

/// The state model the review states of the messages belong to
/// ( ISO 32000-1, 12.5.6.5, the Review model ).
const String kPdfReviewStateModel = 'Review';

/// The /State of one review state, null for a message that was
/// never judged ( the standard warns nothing, a plain comment ).
String? pdfReviewStateName(PdfReviewState? s) => switch (s) {
      null => null,
      PdfReviewState.none => 'None',
      PdfReviewState.accepted => 'Accepted',
      PdfReviewState.rejected => 'Rejected',
      PdfReviewState.cancelled => 'Cancelled',
      PdfReviewState.completed => 'Completed',
    };

/// The review state back from the /State of a file: the states of
/// the Marked model ( Marked, Unmarked ) and the words the trade
/// writes for a comment nobody judged answer null, the readers of
/// the other editors never land a verdict of their own.
PdfReviewState? pdfReviewStateOf(String? name) {
  switch (name) {
    case 'None':
      return PdfReviewState.none;
    case 'Accepted':
      return PdfReviewState.accepted;
    case 'Rejected':
      return PdfReviewState.rejected;
    case 'Cancelled':
      return PdfReviewState.cancelled;
    case 'Completed':
      return PdfReviewState.completed;
    default:
      return null;
  }
}

/// The colour of one mark ( 0xAARRGGBB ) as the /C array of the
/// file, 0..1 per channel ( the copy of annotRgb of the marks, the
/// module stays free of the annots of the overlay ).
List<double> pdfThreadRgb(int color) => [
      ((color >> 16) & 0xff) / 255.0,
      ((color >> 8) & 0xff) / 255.0,
      (color & 0xff) / 255.0,
    ];

/// The mark colour back from a /C array, null when the file
/// carries none ( the readers keep their default then ).
int? pdfThreadColorOf(List<double>? c) {
  if (c == null || c.length != 3) return null;
  int ch(double v) => (v.clamp(0.0, 1.0) * 255).round();
  return 0xff000000 | (ch(c[0]) << 16) | (ch(c[1]) << 8) | ch(c[2]);
}

/// The subtype of the annotation of one kind of thread: the three
/// of the mockup ( the highlight, the sticky note, the text box )
/// and the three shapes.
PdfAnnotSubtype pdfThreadRootSubtype(PdfThreadKind kind) {
  switch (kind) {
    case PdfThreadKind.highlight:
      return PdfAnnotSubtype.highlight;
    case PdfThreadKind.note:
      return PdfAnnotSubtype.text;
    case PdfThreadKind.textbox:
      return PdfAnnotSubtype.freeText;
    case PdfThreadKind.rect:
      return PdfAnnotSubtype.square;
    case PdfThreadKind.ellipse:
      return PdfAnnotSubtype.circle;
    case PdfThreadKind.line:
      return PdfAnnotSubtype.line;
  }
}

/// The kind of thread one /Subtype carries, null for the markups
/// the panel never opens a thread on.
PdfThreadKind? pdfThreadKindOfSubtype(String subtype) {
  switch (subtype) {
    case 'Highlight':
      return PdfThreadKind.highlight;
    case 'Text':
      return PdfThreadKind.note;
    case 'FreeText':
      return PdfThreadKind.textbox;
    case 'Square':
      return PdfThreadKind.rect;
    case 'Circle':
      return PdfThreadKind.ellipse;
    case 'Line':
      return PdfThreadKind.line;
    default:
      return null;
  }
}

/// True when the annotation of the root keeps the words of its OWN
/// object in /Contents ( the text box, whose text IS its comment ):
/// the words of the thread then ride the private /LThread /Root and
/// never overwrite the box.
bool pdfThreadKeepsContents(PdfThreadKind kind) =>
    kind == PdfThreadKind.textbox;

/// The unique name /NM of one message of one thread: stable inside
/// a save, unique in the file, the keys of the replies resolve on
/// it ( a name is what /IRT cannot carry across the numbers of the
/// update ).
String pdfThreadMessageNm(int threadId, int messageId) =>
    'LsThr-$threadId-$messageId';

/// The note icon of a reply: the square of [kThreadNoteSide] points
/// at the upper left corner of the object it answers, the place the
/// readers of the trade drop their own ( [rect] is the user space
/// /Rect [ left bottom right top ] of the root ).
List<double> pdfThreadNoteRect(List<double> rect) {
  final l = rect[0] < rect[2] ? rect[0] : rect[2];
  final t = rect[1] > rect[3] ? rect[1] : rect[3];
  return [l, t - kThreadNoteSide, l + kThreadNoteSide, t];
}

/// The keys the root message of a thread adds to the annotation of
/// its object. Null when the thread carries neither words nor reply
/// ( a ghost annotation never lands in the file ).
class PdfThreadRoot {
  const PdfThreadRoot({
    required this.nm,
    required this.text,
    required this.inContents,
    required this.state,
    required this.locked,
    required this.marked,
  });

  /// The /NM of the root annotation, the replies answer it.
  final String nm;

  /// The words of the root message.
  final String text;

  /// True when the words ride the /Contents of the annotation ( the
  /// markups without words of their own ), false when the private
  /// /LThread /Root carries them ( the text box ).
  final bool inContents;

  /// The /State of the root message, null when nobody judged it.
  final String? state;

  /// True while the message reads only ( bit 8 of /F ).
  final bool locked;

  /// True while the message wears its marking.
  final bool marked;
}

/// The keys of the root of [t], null when the thread carries no
/// words and no reply.
PdfThreadRoot? pdfThreadRootOf(PdfCommentThread t) {
  final root = t.root;
  if (root.text.trim().isEmpty && root.replies.isEmpty) return null;
  return PdfThreadRoot(
    nm: pdfThreadMessageNm(t.id, root.id),
    text: root.text,
    inContents: !pdfThreadKeepsContents(t.kind),
    state: pdfReviewStateName(root.status),
    locked: root.locked,
    marked: root.marked,
  );
}

/// One reply of a thread: its own /Text annotation, the note icon
/// at the corner of the object it answers, its words and its dates,
/// the review state of the standard, the lock and the marking, and
/// the /IRT of the message it answers ( [parentNm] ).
PdfAnnot _replyAnnot(
  PdfCommentThread t,
  PdfCommentMessage m, {
  required List<double> icon,
  required String parentNm,
  String? subject,
}) =>
    PdfAnnot(
      subtype: PdfAnnotSubtype.text,
      page: t.page,
      rect: icon,
      contents: m.text,
      author: m.author.isEmpty ? null : m.author,
      created: m.created.isEmpty ? null : m.created,
      modified: m.modified ?? (m.created.isEmpty ? null : m.created),
      nm: pdfThreadMessageNm(t.id, m.id),
      color: pdfThreadRgb(t.color),
      flags: 4 | (m.locked ? 128 : 0),
      stateModel: m.status == null ? null : kPdfReviewStateModel,
      state: pdfReviewStateName(m.status),
      subj: subject,
      parentNm: parentNm,
      replyType: 'R',
    );

/// The annotations of the replies of [t], the tree written the way
/// the readers read it: every message answers the object of its own
/// parent, the levels nest at will. [rect] is the user space /Rect
/// of the root annotation ( the icon of the replies lands at its
/// corner ), [subject] the /Subj label of the tool.
List<PdfAnnot> pdfThreadReplyAnnots(
  PdfCommentThread t, {
  required List<double> rect,
  String? subject,
}) {
  final icon = pdfThreadNoteRect(rect);
  final out = <PdfAnnot>[];
  void walk(PdfCommentMessage m, String parentNm) {
    for (final r in m.replies) {
      final nm = pdfThreadMessageNm(t.id, r.id);
      out.add(_replyAnnot(t, r,
          icon: icon, parentNm: parentNm, subject: subject));
      walk(r, nm);
    }
  }

  walk(t.root, pdfThreadMessageNm(t.id, t.root.id));
  return out;
}

/// The annotations of a thread that owns NO object of the page ( a
/// sticky note another editor wrote, its replies ): the root is a
/// /Text annotation at [rect] ( the user space box of its pin ) and
/// the replies follow it. Null when the thread carries no words.
List<PdfAnnot> pdfNoteThreadAnnots(
  PdfCommentThread t, {
  required List<double> rect,
  String? subject,
}) {
  final root = pdfThreadRootOf(t);
  if (root == null) return const [];
  final note = PdfAnnot(
    subtype: PdfAnnotSubtype.text,
    page: t.page,
    rect: [rect[0], rect[1], rect[0] + kThreadNoteSide,
        rect[1] + kThreadNoteSide],
    contents: root.text,
    author: t.root.author.isEmpty ? null : t.root.author,
    created: t.root.created.isEmpty ? null : t.root.created,
    modified: t.root.modified ?? (t.root.created.isEmpty ? null : t.root.created),
    nm: root.nm,
    color: pdfThreadRgb(t.color),
    flags: 4 | (root.locked ? 128 : 0),
    stateModel: root.state == null ? null : kPdfReviewStateModel,
    state: root.state,
    subj: subject,
    hasThread: true,
    threadMarked: root.marked,
  );
  return [
    note,
    ...pdfThreadReplyAnnots(t, rect: note.rect, subject: subject),
  ];
}

/// One message of a thread rebuilt from the seats of a file.
PdfCommentMessage _messageOf(PdfSeatNote n, List<PdfCommentMessage> kids) =>
    PdfCommentMessage(
      /* the store renumbers the messages it seats ( restore ), the
         id here only groups the branch */
      id: n.seat,
      author: n.author,
      created: n.created,
      modified: n.modified.isEmpty ? null : n.modified,
      /* the words of the message: the private root of the save
         first, the /Contents of the markup otherwise; the /Contents
         of a TEXT BOX is its own text, never the words of its
         thread ( the private root answers those, even empty ) */
      text: n.threadRoot ??
          (n.hasThread && n.subtype == 'FreeText' ? '' : n.contents),
      status: pdfReviewStateOf(n.state),
      locked: n.locked,
      marked: n.marked,
      replies: kids,
    );

/// The threads one file carries, rebuilt from the seats of its
/// /Annots arrays ( the maps of readSeatNotes ): the roots are the
/// markups that carry words, the private /LThread of the save, or a
/// reply; the replies nest on the /IRT chain, the levels at will.
/// [markUids] answers the uid the opening gave the mark of a seat (
/// the thread follows its object ), a root without a markup ( a
/// sticky note ) answers -1. [origins] is the low corner of the box
/// of every page, the pin of a note walks back into the display
/// frame of the editor.
List<PdfCommentThread> threadsFromSeatNotes(
  List<PdfSeatNote> notes, {
  Map<int, int> markUids = const {},
  List<List<double>> origins = const [],
}) {
  final bySeat = <int, PdfSeatNote>{};
  for (final n in notes) {
    bySeat[n.seat] = n;
  }
  final replies = <int, List<PdfSeatNote>>{};
  final roots = <PdfSeatNote>[];
  for (final n in notes) {
    final p = n.parent;
    if (p != null && bySeat.containsKey(p)) {
      (replies[p] ??= []).add(n);
    } else {
      roots.add(n);
    }
  }
  /* the isolation annots of a viewport ( /Popup, /Widget ) never
     open a thread: a root is a markup, a note, or the private
     root of the save */
  PdfCommentMessage build(PdfSeatNote n) {
    final kids = <PdfCommentMessage>[
      for (final r in replies[n.seat] ?? const <PdfSeatNote>[]) build(r),
    ];
    return _messageOf(n, kids);
  }

  final out = <PdfCommentThread>[];
  for (final n in roots) {
    final kind = pdfThreadKindOfSubtype(n.subtype);
    if (kind == null) continue;
    final kids = replies[n.seat] ?? const <PdfSeatNote>[];
    final words = n.contents.trim().isNotEmpty ||
        (n.threadRoot ?? '').trim().isNotEmpty;
    /* the words of a text box are its OWN text, never the words of
       a thread: the box opens a thread only when the save marked
       it ( the private root ) or when a reply answers it */
    if (!n.hasThread && kids.isEmpty &&
        (pdfThreadKeepsContents(kind) || !words)) {
      continue;
    }
    /* the markers of a review ( /StateModel /Marked on a bare
       /Text, the guard of the lot 352 ) are not comments: no
       thread opens on one, a /Review comment of the trade does */
    if (kind == PdfThreadKind.note && !n.hasThread && kids.isEmpty &&
        n.stateModel == 'Marked') {
      continue;
    }
    final ox = n.page - 1 < origins.length && origins[n.page - 1].isNotEmpty
        ? origins[n.page - 1][0]
        : 0.0;
    final oy = n.page - 1 < origins.length && origins[n.page - 1].length > 1
        ? origins[n.page - 1][1]
        : 0.0;
    out.add(PdfCommentThread(
      /* the store renumbers the thread it seats ( restore ) */
      id: n.seat,
      markUid: markUids[n.seat] ?? -1,
      kind: kind,
      color: pdfThreadColorOf(n.color) ?? 0xffdc2626,
      page: n.page,
      pin: kind == PdfThreadKind.note
          ? [n.rect[0] - ox, n.rect[1] - oy]
          : null,
      root: build(n),
    ));
  }
  return out;
}

/// The rules the screen reads without walking the model: a thread
/// lands in the file when it carries words or a reply ( the empty
/// root of a composer that was never sent never writes a ghost ).
bool threadWorthSaving(PdfCommentThread t) =>
    t.root.text.trim().isNotEmpty || t.root.replies.isNotEmpty;


/* Lot 420: the seats of the /Annots arrays in the isolate of the
   opening: the reader of the stamper walks them, the maps carry
   them back to the window ( the shape of PdfSeatNote.toMap ). */
List<Map<String, dynamic>> readThreadNotesTask(Uint8List src) =>
    [for (final n in readSeatNotes(src)) n.toMap()];

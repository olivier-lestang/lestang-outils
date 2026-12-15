/* Lot 420: the comment threads written INSIDE the file. The tests
   walk the standard keys the readers of the trade read ( /Contents,
   /T, /M, /CreationDate, /NM, the review states of ISO 32000-1
   12.5.6.5, the /IRT and /RT chain of 12.5.6.2 ), the private
   /LThread of the roots, the real round trip of the stamper on a
   fixture file, and the rebuild of the threads from the seats of a
   file another editor commented.
   SPDX-License-Identifier: MIT. */

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/model/comment_thread_annots.dart';
import 'package:lestang_outils/pdf_editor/model/comment_threads.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_mark_annots.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart'
    show readSeatNotes, stampAnnots;

/* A one page file with a classic cross reference and NO
   annotation: the comments of the save write the first seats of
   its page. */
Uint8List _page() {
  final bodies = <int, String>{
    1: '<< /Type /Catalog /Pages 2 0 R >>',
    2: '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    3: '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] '
        '/Contents 4 0 R >>',
    4: '<< /Length 3 >>\nstream\nBT\nendstream',
  };
  var out = '%PDF-1.4\n';
  final offsets = <int, int>{};
  for (final e in bodies.entries) {
    offsets[e.key] = out.length;
    out += '${e.key} 0 obj\n${e.value}\nendobj\n';
  }
  final xrefAt = out.length;
  out += 'xref\n0 5\n0000000000 65535 f \n';
  for (var n = 1; n <= bodies.length; n++) {
    out += '${offsets[n]!.toString().padLeft(10, '0')} 00000 n \n';
  }
  out += 'trailer\n<< /Size 5 /Root 1 0 R >>\n';
  out += 'startxref\n$xrefAt\n%%EOF\n';
  return Uint8List.fromList(latin1.encode(out));
}

const _msgAuthor = 'Olivier';

PdfCommentMessage _msg(
  int id,
  String text, {
  PdfReviewState? status,
  bool locked = false,
  bool marked = false,
  List<PdfCommentMessage> replies = const [],
}) =>
    PdfCommentMessage(
      id: id,
      author: _msgAuthor,
      created: 'D:20261215103000+01\'00\'',
      text: text,
      status: status,
      locked: locked,
      marked: marked,
      replies: replies,
    );

PdfCommentThread _thread({
  int id = 1,
  int markUid = 7,
  PdfThreadKind kind = PdfThreadKind.highlight,
  int page = 1,
  List<double>? pin,
  PdfCommentMessage? root,
}) =>
    PdfCommentThread(
      id: id,
      markUid: markUid,
      kind: kind,
      color: 0xffdc2626,
      page: page,
      pin: pin,
      root: root ?? _msg(1, 'Bonjour'),
    );

void main() {
  test('the review states speak the names of the standard', () {
    expect(pdfReviewStateName(null), isNull);
    expect(pdfReviewStateName(PdfReviewState.none), 'None');
    expect(pdfReviewStateName(PdfReviewState.accepted), 'Accepted');
    expect(pdfReviewStateName(PdfReviewState.rejected), 'Rejected');
    expect(pdfReviewStateName(PdfReviewState.cancelled), 'Cancelled');
    expect(pdfReviewStateName(PdfReviewState.completed), 'Completed');
    /* the walk back answers every state, the words of the wild
       writers land nowhere */
    for (final s in PdfReviewState.values) {
      expect(pdfReviewStateOf(pdfReviewStateName(s)), s);
    }
    expect(pdfReviewStateOf('Marked'), isNull);
    expect(pdfReviewStateOf('Unmarked'), isNull);
    expect(pdfReviewStateOf(null), isNull);
  });

  test('a thread without words writes no root, a reply seats it', () {
    final empty = _thread(root: _msg(1, '   '));
    expect(pdfThreadRootOf(empty), isNull);
    /* a status alone never writes a ghost annotation: the thread
       of a composer nobody sent stays out of the file */
    final judged = _thread(root: _msg(1, '', status: PdfReviewState.accepted));
    expect(pdfThreadRootOf(judged), isNull);
    /* a reply seats the root even when its own words stay empty */
    final answered = _thread(root: _msg(1, '', replies: [_msg(2, 'Merci')]));
    final root = pdfThreadRootOf(answered);
    expect(root, isNotNull);
    expect(root!.nm, pdfThreadMessageNm(1, 1));
    expect(root.state, isNull);
    expect(root.locked, false);
    /* the words of the markups ride the /Contents of the object,
       the ones of the text box ride the private /LThread ( the
       box IS its own comment ) */
    expect(root.inContents, true);
    final box = pdfThreadRootOf(_thread(kind: PdfThreadKind.textbox));
    expect(box, isNotNull);
    expect(box!.inContents, false);
    expect(box.text, 'Bonjour');
  });

  test('a reply writes its /IRT and its /RT', () {
    const a = PdfAnnot(
      subtype: PdfAnnotSubtype.text,
      page: 1,
      rect: [10, 80, 28, 98],
      contents: 'Merci',
      nm: 'LsThr-1-2',
      parentNm: 'LsThr-1-1',
      replyType: 'R',
    );
    final body = annotObjectToPdf(a, pageNum: 1, apNum: 9, irtNum: 42);
    expect(body.contains(' /IRT 42 0 R /RT /R'), true);
    expect(body.contains(' /NM (LsThr-1-2)'), true);
    expect(body.contains(' /Subtype /Text'), true);
    /* a root answers no /IRT, the reader shows it alone */
    final root = annotObjectToPdf(
      const PdfAnnot(
        subtype: PdfAnnotSubtype.highlight,
        page: 1,
        rect: [10, 20, 110, 40],
        contents: 'Bonjour',
      ),
      pageNum: 1,
    );
    expect(root.contains('/IRT'), false);
    expect(root.contains('/RT'), false);
  });

  test('the root of a thread writes the state and the private root', () {
    const a = PdfAnnot(
      subtype: PdfAnnotSubtype.freeText,
      page: 1,
      rect: [10, 20, 210, 60],
      contents: 'Le texte de la boite',
      nm: 'LsThr-2-1',
      flags: 132,
      stateModel: 'Review',
      state: 'Accepted',
      hasThread: true,
      threadRoot: 'La remarque',
      threadMarked: true,
    );
    final body = annotObjectToPdf(a, pageNum: 1);
    expect(body.contains(' /F 132 '), true);
    expect(body.contains(' /StateModel /Review /State /Accepted'), true);
    expect(
        body.contains(' /LThread << /Root (La remarque) /Marked true >>'),
        true);
    /* the words of the object stay in /Contents, the thread keeps
       its own in the private root */
    expect(body.contains(' /Contents (Le texte de la boite)'), true);
  });

  test('the seat of a message survives the map of the isolate', () {
    const n = PdfSeatNote(
      seat: 12,
      page: 2,
      subtype: 'Highlight',
      rect: [10, 20, 110, 40],
      parent: 11,
      contents: 'Bonjour',
      author: _msgAuthor,
      created: 'D:20261215103000+01\'00\'',
      modified: 'D:20261215113000+01\'00\'',
      nm: 'LsThr-1-1',
      color: [0.86, 0.15, 0.15],
      stateModel: 'Review',
      state: 'Accepted',
      locked: true,
      marked: true,
      hasThread: true,
      threadRoot: 'La remarque',
      replyType: 'R',
    );
    final back = PdfSeatNote.fromMap(n.toMap())!;
    expect(back.seat, 12);
    expect(back.page, 2);
    expect(back.subtype, 'Highlight');
    expect(back.rect, [10, 20, 110, 40]);
    expect(back.parent, 11);
    expect(back.contents, 'Bonjour');
    expect(back.modified, n.modified);
    expect(back.nm, 'LsThr-1-1');
    expect(back.color, [0.86, 0.15, 0.15]);
    expect(back.state, 'Accepted');
    expect(back.locked, true);
    expect(back.marked, true);
    expect(back.hasThread, true);
    expect(back.threadRoot, 'La remarque');
    expect(back.replyType, 'R');
    /* a broken shape refuses instead of crashing the opening */
    expect(PdfSeatNote.fromMap(const {'s': 1}), isNull);
  });

  test('the annotation of a thread keeps its new keys on the voyage', () {
    const a = PdfAnnot(
      subtype: PdfAnnotSubtype.square,
      page: 1,
      rect: [10, 20, 110, 40],
      contents: 'Bonjour',
      parentNm: 'LsThr-1-1',
      replyType: 'R',
      hasThread: true,
      threadRoot: 'La remarque',
      threadMarked: true,
    );
    final back = PdfAnnot.fromMap(a.toMap())!;
    expect(back.parentNm, 'LsThr-1-1');
    expect(back.replyType, 'R');
    expect(back.hasThread, true);
    expect(back.threadRoot, 'La remarque');
    expect(back.threadMarked, true);
    /* an annotation of the old days answers its defaults */
    final plain = PdfAnnot.fromMap(
        const PdfAnnot(
          subtype: PdfAnnotSubtype.square,
          page: 1,
          rect: [10, 20, 110, 40],
        ).toMap())!;
    expect(plain.hasThread, false);
    expect(plain.parentNm, isNull);
    expect(plain.threadMarked, false);
  });

  test('a reply of a thread never becomes a mark of the stage', () {
    const reply = PdfAnnot(
      subtype: PdfAnnotSubtype.text,
      page: 1,
      rect: [10, 80, 28, 98],
      contents: 'Merci',
      parentNm: 'LsThr-1-1',
      replyType: 'R',
    );
    expect(markFromAnnot(reply, pageH: 100), isNull);
    /* a sticky note of another editor carries no /IRT, it opens
       its own thread ( the note kind of the panel ) */
    const note = PdfAnnot(
      subtype: PdfAnnotSubtype.text,
      page: 1,
      rect: [10, 80, 28, 98],
      contents: 'Une note collante',
    );
    expect(markFromAnnot(note, pageH: 100), isNull);
  });

  test('the save writes the root, its replies and its states', () {
    final t = _thread(
      root: _msg(1, 'Bonjour', status: PdfReviewState.accepted,
          replies: [
            _msg(2, 'Merci', replies: [
              _msg(3, 'De rien', locked: true),
            ]),
          ]),
    );
    const mark = PdfMarkModel(
      type: PdfMarkType.highlight,
      page: 1,
      x: 10,
      y: 20,
      w: 100,
      h: 20,
      uid: 7,
    );
    final annots = annotsFromMarks(
      [mark],
      [
        [200, 100],
      ],
      author: _msgAuthor,
      now: DateTime.utc(2026, 12, 15, 10, 30),
      subjectOf: (_) => 'Surlignage',
      threads: [t],
    );
    /* the object, the two replies, every message its own /Text */
    expect(annots.length, 3);
    final root = annots.firstWhere((a) => a.replyType == null);
    expect(root.subtype, PdfAnnotSubtype.highlight);
    expect(root.nm, pdfThreadMessageNm(1, 1));
    expect(root.stateModel, 'Review');
    expect(root.state, 'Accepted');
    expect(root.hasThread, true);
    final replies = annots.where((a) => a.replyType == 'R').toList();
    expect(replies.length, 2);
    /* the first answer points at the root, the second at its
       parent answer, the levels nest at will */
    expect(replies[0].parentNm, root.nm);
    expect(replies[0].contents, 'Merci');
    expect(replies[1].parentNm, replies[0].nm);
    expect(replies[1].contents, 'De rien');
    expect(replies[1].flags & 128, 128);
    expect(replies[1].stateModel, isNull);
  });

  test('the round trip of the stamper rebuilds the tree', () {
    final t = _thread(
      root: _msg(1, 'Bonjour', replies: [
        _msg(2, 'Merci', replies: [
          _msg(3, 'De rien'),
        ]),
      ]),
    );
    const mark = PdfMarkModel(
      type: PdfMarkType.highlight,
      page: 1,
      x: 10,
      y: 20,
      w: 100,
      h: 20,
      uid: 7,
    );
    final src = _page();
    final annots = annotsFromMarks(
      [mark],
      [
        [200, 100],
      ],
      author: _msgAuthor,
      subjectOf: (_) => 'Surlignage',
      threads: [t],
    );
    final out = stampAnnots(src, annots);
    expect(out.sublist(0, src.length), src);
    final tail = latin1.decode(out.sublist(src.length));
    expect(tail.contains('/IRT'), true);
    expect(tail.contains('/RT /R'), true);
    expect(tail.contains('/LThread'), true);
    expect(tail.contains('/NM (LsThr-1-1)'), true);
    final seats = readSeatNotes(out);
    expect(seats.length, 3);
    final rootSeat = seats.firstWhere((n) => n.parent == null);
    final threads = threadsFromSeatNotes(seats,
        markUids: {rootSeat.seat: 7}, origins: const [
          [0, 0],
        ]);
    expect(threads.length, 1);
    final back = threads.first;
    expect(back.markUid, 7);
    expect(back.kind, PdfThreadKind.highlight);
    expect(back.page, 1);
    expect(back.color, 0xffdc2626);
    expect(back.root.text, 'Bonjour');
    expect(back.root.replies.length, 1);
    expect(back.root.replies[0].text, 'Merci');
    expect(back.root.replies[0].replies[0].text, 'De rien');
    expect(back.root.count, 3);
  });

  test('a text box keeps its own words and its thread apart', () {
    final t = _thread(
      id: 2,
      kind: PdfThreadKind.textbox,
      markUid: 9,
      root: _msg(1, 'La remarque', status: PdfReviewState.rejected),
    );
    const mark = PdfMarkModel(
      type: PdfMarkType.typewriter,
      page: 1,
      x: 10,
      y: 20,
      w: 100,
      h: 40,
      text: 'Le texte de la boite',
      uid: 9,
    );
    final src = _page();
    final annots = annotsFromMarks(
      [mark],
      [
        [200, 100],
      ],
      author: _msgAuthor,
      threads: [t],
    );
    expect(annots.length, 1);
    expect(annots.first.contents, 'Le texte de la boite');
    expect(annots.first.threadRoot, 'La remarque');
    final out = stampAnnots(src, annots);
    final seats = readSeatNotes(out);
    final threads =
        threadsFromSeatNotes(seats, markUids: {seats.first.seat: 9});
    expect(threads.length, 1);
    /* the words of the thread never overwrite the words of the
       box, the private root answers them */
    expect(threads.first.root.text, 'La remarque');
    expect(threads.first.root.status, PdfReviewState.rejected);
    expect(threads.first.kind, PdfThreadKind.textbox);
  });

  test('the sticky note of another editor opens its own thread', () {
    const note = PdfSeatNote(
      seat: 30,
      page: 1,
      subtype: 'Text',
      rect: [50, 60, 68, 78],
      contents: 'Relire ce passage',
      author: 'Camille',
      created: 'D:20261214090000+01\'00\'',
      nm: 'note-1',
      color: [1, 0.8, 0],
    );
    const answer = PdfSeatNote(
      seat: 31,
      page: 1,
      subtype: 'Text',
      rect: [50, 60, 68, 78],
      parent: 30,
      contents: 'Fait',
      author: _msgAuthor,
      replyType: 'R',
    );
    final threads = threadsFromSeatNotes(
      const [note, answer],
      origins: const [
        [0, 0],
      ],
    );
    expect(threads.length, 1);
    final t = threads.first;
    /* no object of the page carries it, the pin seats it */
    expect(t.markUid, -1);
    expect(t.kind, PdfThreadKind.note);
    expect(t.pin, [50, 60]);
    expect(t.root.text, 'Relire ce passage');
    expect(t.root.author, 'Camille');
    expect(t.root.replies.first.text, 'Fait');
  });

  test('a thread without words and without a reply never lands', () {
    final empty = _thread(root: _msg(1, ''));
    expect(threadWorthSaving(empty), false);
    final answered = _thread(root: _msg(1, '', replies: [_msg(2, 'Merci')]));
    expect(threadWorthSaving(answered), true);
    final annots = annotsFromMarks(
      const [],
      [
        [200, 100],
      ],
      threads: [empty],
    );
    expect(annots, isEmpty);
  });

  test('the store seats the threads of a file and keeps its notes', () {
    final store = CommentThreadsStore(author: _msgAuthor);
    store.restore([
      _thread(markUid: 7),
      _thread(id: 2, markUid: -1, kind: PdfThreadKind.note, pin: [
        50,
        60,
      ], root: _msg(1, 'Une note collante')),
    ]);
    expect(store.threads.length, 2);
    /* the store numbers the threads and the messages its own way */
    expect(store.threads[0].id, isNot(store.threads[1].id));
    expect(store.threads[0].root.id, isNot(store.threads[1].root.id));
    /* the object walked away, its thread with it; the note of the
       file keeps its seat */
    expect(store.pruneOrphans(const []), 1);
    expect(store.threads.length, 1);
    expect(store.threads.first.markUid, -1);
  });
}

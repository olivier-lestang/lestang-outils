/* Lot 582: the pdf_comment family walks one file. Every original
   file keeps its header, its tests and its assertions
   verbatim below; its top-level declarations walk the
   top level of this file ( the lesson of the lot 581: a
   const demoted to a local of a closure reddens the
   analyze ), a colliding name walks the prefix of the
   original lot of its file. The ceiling pin of the
   living comment walks here too (2 sources, 311-582).
   SPDX-License-Identifier: MIT. */

import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/model/comment_thread_annots.dart';
import 'package:lestang_outils/pdf_editor/model/comment_threads.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_mark_annots.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart' show readSeatNotes, stampAnnots;
import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/marks_store.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/comment_thread_view.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/comments_panel.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/side_rail.dart';

// original file: pdf_comment_thread_pdf_test.dart ( declarations hoisted, lot 582 )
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

// original file: pdf_comment_threads_test.dart ( declarations hoisted, lot 582 )
Widget _host(Widget child) => MaterialApp(
    home: Scaffold(body: SizedBox(width: 452, child: child)));

void main() {
  group('pdf comment thread pdf', () {
    // original file: pdf_comment_thread_pdf_test.dart
    /* Lot 420: the comment threads written INSIDE the file. The tests
       walk the standard keys the readers of the trade read ( /Contents,
       /T, /M, /CreationDate, /NM, the review states of ISO 32000-1
       12.5.6.5, the /IRT and /RT chain of 12.5.6.2 ), the private
       /LThread of the roots, the real round trip of the stamper on a
       fixture file, and the rebuild of the threads from the seats of a
       file another editor commented.
       SPDX-License-Identifier: MIT. */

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
  });

  group('pdf comment threads', () {
    // original file: pdf_comment_threads_test.dart
    /* Lot 419: the comment threads of the editor, the mockup as its
       own model: one thread rides one annotation object through the
       uid the mark store stamps, the messages nest at every level,
       the review states walk the standard of the annotations ( a
       message is born without a verdict, its pill reads Statut )
       and the lock owns the words. The pure walks pin every rule of
       the store and its filters, the widget walks read the panel:
       the pill of a born thread, the reply composer, the fold and
       the Nouveau commentaire button.
       SPDX-License-Identifier: MIT. */

    TestWidgetsFlutterBinding.ensureInitialized();

    test('the thread kind of every mark, null for the rest', () {
      expect(threadKindOfMark(PdfMarkType.highlight),
          PdfThreadKind.highlight);
      expect(threadKindOfMark(PdfMarkType.typewriter),
          PdfThreadKind.textbox);
      expect(threadKindOfMark(PdfMarkType.rect), PdfThreadKind.rect);
      expect(threadKindOfMark(PdfMarkType.ellipse), PdfThreadKind.ellipse);
      expect(threadKindOfMark(PdfMarkType.line), PdfThreadKind.line);
      expect(threadKindOfMark(PdfMarkType.arrow), isNull);
      expect(threadKindOfMark(PdfMarkType.freehand), isNull);
      expect(threadKindOfMark(PdfMarkType.redact), isNull);
      expect(threadKindOfMark(PdfMarkType.stamp), isNull);
    });

    test('the glossary keys of the kinds and the states', () {
      expect(pdfThreadKindKey(PdfThreadKind.highlight),
          'pdf-pages-tool-highlight');
      expect(pdfThreadKindKey(PdfThreadKind.rect),
          'pdf-pages-tool-rectangle');
      expect(pdfThreadKindKey(PdfThreadKind.note),
          'pdf-thread-kind-note');
      expect(pdfReviewStateKey(PdfReviewState.none),
          'pdf-thread-status-none');
      expect(pdfReviewStateKey(PdfReviewState.completed),
          'pdf-thread-status-completed');
    });

    test('the search folds the accents away, the CJK stands', () {
      expect(commentSearchFold('Café'), 'cafe');
      expect(commentSearchFold('e\u0301cole'), 'ecole');
      expect(commentSearchFold(' ÀÉÎÖÜ'), ' aeiou');
      /* the ae, the eth, the thorn and the sharp s stay whole, the
         o with a stroke folds to its letter */
      expect(commentSearchFold('Ætre'), 'ætre');
      expect(commentSearchFold('Øre'), 'ore');
      expect(commentSearchFold('Straße'), 'straße');
      expect(commentSearchFold('你好'), '你好');
    });

    test('the date label reads the PDF date of the marks', () {
      expect(pdfThreadDateLabel("D:20261215094000+01'00'"),
          '15/12/2026 09:40');
      expect(pdfThreadDateLabel('D:20261215094000'), '15/12/2026 09:40');
      expect(pdfThreadDateLabel('D:20261215'), 'D:20261215');
      expect(pdfThreadDateLabel(''), '');
    });

    test('the initials and the colour of the avatar', () {
      expect(threadInitials('Olivier Lestang'), 'OL');
      expect(threadInitials('Chloe'), 'CH');
      expect(threadInitials('A B C'), 'AB');
      expect(threadInitials('  '), '?');
      expect(threadAvatarColor('Marie'), threadAvatarColor('Marie'));
      expect(threadAvatarColor('Marie'), isNot(threadAvatarColor('Olivier')));
    });

    test('one object owns one thread, the second ask walks its own',
        () {
      final s = CommentThreadsStore(author: ' Olivier ');
      final a = s.openOrCreate(
          markUid: 4,
          kind: PdfThreadKind.highlight,
          color: 0xffdc2626,
          page: 3,
          quote: 'trente (30) jours',
          now: DateTime(2026, 12, 15, 9, 40));
      final b = s.openOrCreate(
          markUid: 4,
          kind: PdfThreadKind.highlight,
          color: 0xffdc2626,
          page: 3,
          now: DateTime(2026, 12, 15, 9, 41));
      expect(b.id, a.id);
      expect(s.threads, hasLength(1));
      expect(s.threadOfMark(4)!.id, a.id);
      expect(s.threadOfMark(5), isNull);
      expect(a.root.author, 'Olivier');
      expect(a.root.status, isNull);
      expect(a.root.text, isEmpty);
      expect(a.quote, 'trente (30) jours');
      expect(a.page, 3);
    });

    test('sendRoot refuses the empty words, no mdate at the birth',
        () {
      final s = CommentThreadsStore(author: 'Olivier');
      final t = s.openOrCreate(
          markUid: 1,
          kind: PdfThreadKind.rect,
          color: 0xff2563eb,
          page: 2,
          pin: const [120, 80],
          now: DateTime(2026, 12, 15, 9, 40));
      expect(s.sendRoot(t.id, '   '), isFalse);
      expect(s.sendRoot(99, 'des mots'), isFalse);
      expect(s.sendRoot(t.id, ' les mots de la racine '), isTrue);
      final root = s.threads.single.root;
      expect(root.text, 'les mots de la racine');
      expect(root.modified, isNull);
      expect(pdfThreadDateLabel(root.created), '15/12/2026 09:40');
    });

    test('cancelRoot drops the empty thread, keeps the written one',
        () {
      final s = CommentThreadsStore(author: 'Olivier');
      final t = s.openOrCreate(
          markUid: 1,
          kind: PdfThreadKind.note,
          color: 0xff16a34a,
          page: 1,
          now: DateTime(2026, 12, 15, 9, 40));
      s.cancelRoot(t.id);
      expect(s.threads, isEmpty);
      final u = s.openOrCreate(
          markUid: 2,
          kind: PdfThreadKind.note,
          color: 0xff16a34a,
          page: 1,
          now: DateTime(2026, 12, 15, 9, 41));
      s.sendRoot(u.id, 'des mots');
      s.cancelRoot(u.id);
      expect(s.threads, hasLength(1));
    });

    test('the replies nest at every level', () {
      final s = CommentThreadsStore(author: 'Olivier');
      final t = s.openOrCreate(
          markUid: 1,
          kind: PdfThreadKind.highlight,
          color: 0xffdc2626,
          page: 3,
          now: DateTime(2026, 12, 15, 9, 40));
      s.sendRoot(t.id, 'la racine');
      final r1 = s.reply(t.id, 'la premiere reponse',
          now: DateTime(2026, 12, 15, 9, 50))!;
      final r2 = s.reply(t.id, 'la reponse imbriquee', messageId: r1.id,
          now: DateTime(2026, 12, 15, 9, 55))!;
      expect(s.reply(t.id, '   '), isNull);
      expect(s.reply(t.id, 'des mots', messageId: 99), isNull);
      final root = s.threads.single.root;
      expect(root.count, 3);
      /* the store rebuilds its thread, the snapshot of the caller
         keeps the words it was handed */
      expect(t.messageCount, 1);
      expect(root.replies.single.id, r1.id);
      expect(root.replies.single.replies.single.id, r2.id);
      expect(r2.status, isNull);
      expect(r2.author, 'Olivier');
    });

    test('the edit walks the mdate, the lock owns the words', () {
      final s = CommentThreadsStore(author: 'Olivier');
      final t = s.openOrCreate(
          markUid: 1,
          kind: PdfThreadKind.textbox,
          color: 0xffdc2626,
          page: 1,
          now: DateTime(2026, 12, 15, 9, 40));
      s.sendRoot(t.id, 'les mots');
      s.toggleLock(t.id, t.root.id);
      expect(s.editMessage(t.id, t.root.id, 'reecrit'), isFalse);
      expect(s.setStatus(t.id, t.root.id, PdfReviewState.accepted),
          isFalse);
      expect(s.toggleMarked(t.id, t.root.id), isTrue);
      s.toggleLock(t.id, t.root.id);
      expect(s.editMessage(t.id, t.root.id, '  '), isFalse);
      expect(s.editMessage(t.id, t.root.id, 'les mots'), isFalse);
      expect(s.editMessage(t.id, t.root.id, 'les mots reecrits',
          now: DateTime(2026, 12, 15, 10, 5)), isTrue);
      final m = s.threads.single.root;
      expect(m.text, 'les mots reecrits');
      final mod = m.modified;
      if (mod == null) {
        fail('the edit never walked its mdate');
      }
      expect(pdfThreadDateLabel(mod), '15/12/2026 10:05');
      expect(m.locked, isFalse);
      expect(m.marked, isTrue);
    });

    test('the review states land and stay on the message', () {
      final s = CommentThreadsStore(author: 'Olivier');
      final t = s.openOrCreate(
          markUid: 1,
          kind: PdfThreadKind.highlight,
          color: 0xffdc2626,
          page: 1,
          now: DateTime(2026, 12, 15, 9, 40));
      s.sendRoot(t.id, 'les mots');
      expect(s.threads.single.root.status, isNull);
      expect(
          s.setStatus(t.id, t.root.id, PdfReviewState.none), isTrue);
      expect(s.threads.single.root.status, PdfReviewState.none);
      expect(
          s.setStatus(t.id, t.root.id, PdfReviewState.none), isFalse);
      expect(
          s.setStatus(t.id, t.root.id, PdfReviewState.accepted), isTrue);
      expect(s.threads.single.root.status, PdfReviewState.accepted);
      expect(s.setStatus(99, t.root.id, PdfReviewState.none), isFalse);
    });

    test('the fold walks in and out, the thread keeps its words', () {
      final s = CommentThreadsStore(author: 'Olivier');
      final t = s.openOrCreate(
          markUid: 1,
          kind: PdfThreadKind.line,
          color: 0xffdc2626,
          page: 1,
          now: DateTime(2026, 12, 15, 9, 40));
      s.sendRoot(t.id, 'les mots');
      s.reply(t.id, 'une reponse');
      s.toggleCollapse(t.id);
      expect(s.threads.single.collapsed, isTrue);
      expect(s.threads.single.messageCount, 2);
      s.toggleCollapse(t.id);
      expect(s.threads.single.collapsed, isFalse);
    });

    test('the erasure of the object walks its thread away', () {
      final s = CommentThreadsStore(author: 'Olivier');
      for (final uid in const [1, 2, 3]) {
        final t = s.openOrCreate(
            markUid: uid,
            kind: PdfThreadKind.rect,
            color: 0xffdc2626,
            page: 1,
            now: DateTime(2026, 12, 15, 9, 40));
        s.sendRoot(t.id, 'les mots de $uid');
      }
      s.removeThreadOfMark(2);
      expect(s.threads, hasLength(2));
      expect(s.pruneOrphans(const [1, 3]), 0);
      expect(s.pruneOrphans(const [1, 9, 3]), 0);
      expect(s.pruneOrphans(const [9]), 2);
      expect(s.threads, isEmpty);
    });

    test('the filters walk the query, the author, the status, the page',
        () {
      final s = CommentThreadsStore(author: 'Olivier');
      final t1 = s.openOrCreate(
          markUid: 1,
          kind: PdfThreadKind.highlight,
          color: 0xffdc2626,
          page: 3,
          quote: 'Chaque partie peut resilier',
          now: DateTime(2026, 12, 15, 9, 40));
      s.sendRoot(t1.id, 'Café de la négociation');
      final t2 = s.openOrCreate(
          markUid: 2,
          kind: PdfThreadKind.rect,
          color: 0xff2563eb,
          page: 5,
          author: 'Marie',
          now: DateTime(2026, 12, 15, 9, 50));
      s.sendRoot(t2.id, 'Secret');
      s.setStatus(t2.id, t2.root.id, PdfReviewState.accepted);
      final ts = s.threads;
      expect(filterCommentThreads(ts), hasLength(2));
      expect(filterCommentThreads(ts, query: 'CAFE'),
          hasLength(1));
      expect(filterCommentThreads(ts, query: 'négoci').single.id, t1.id);
      expect(filterCommentThreads(ts, query: 'chaque'),
          hasLength(1));
      expect(filterCommentThreads(ts, query: 'secret'),
          hasLength(1));
      expect(filterCommentThreads(ts, query: 'zzz'), isEmpty);
      expect(filterCommentThreads(ts, author: 'Marie'),
          hasLength(1));
      expect(filterCommentThreads(ts, author: 'Marie').single.id,
          t2.id);
      expect(
          filterCommentThreads(ts,
              status: PdfThreadStatusFilter.accepted),
          hasLength(1));
      expect(
          filterCommentThreads(ts, status: PdfThreadStatusFilter.none),
          hasLength(1));
      expect(
          filterCommentThreads(ts,
              status: PdfThreadStatusFilter.cancelled),
          isEmpty);
      expect(filterCommentThreads(ts, page: 5), hasLength(1));
      expect(filterCommentThreads(ts, page: 3).single.id, t1.id);
      expect(filterCommentThreads(ts, page: 9), isEmpty);
      expect(commentThreadAuthors(ts), ['Olivier', 'Marie']);
    });

    test('the born thread answers the A examiner filter', () {
      final s = CommentThreadsStore(author: 'Olivier');
      final t = s.openOrCreate(
          markUid: 1,
          kind: PdfThreadKind.highlight,
          color: 0xffdc2626,
          page: 1,
          now: DateTime(2026, 12, 15, 9, 40));
      expect(t.root.status, isNull);
      expect(
          filterCommentThreads(s.threads,
              status: PdfThreadStatusFilter.none),
          hasLength(1));
      s.setStatus(t.id, t.root.id, PdfReviewState.none);
      expect(
          filterCommentThreads(s.threads,
              status: PdfThreadStatusFilter.none),
          hasLength(1));
    });

    test('the store stamps the uid, the anchor never walks away', () {
      final s = MarksStore();
      expect(const PdfMarkModel(type: PdfMarkType.rect, page: 1).uid, -1);
      expect(const PdfMarkModel(type: PdfMarkType.rect, page: 1).withUid(7).uid,
          7);
      s.add(const PdfMarkModel(type: PdfMarkType.rect, page: 1, x: 10));
      final a = s.marks.single;
      expect(a.uid, 1);
      s.add(const PdfMarkModel(type: PdfMarkType.ellipse, page: 1));
      expect(s.marks[1].uid, 2);
      /* the undo walks the mark away, the redo lands the very same
         object back, the thread keeps its anchor */
      expect(s.undo(), isTrue);
      expect(s.marks.single.uid, a.uid);
      expect(s.redo(), isTrue);
      expect(s.marks[1].uid, 2);
      /* the paste lands a fresh object, its thread is its own */
      final clip = s.copySelection();
      if (clip == null) {
        fail('the selection walked out without its clip');
      }
      expect(s.paste(clip), isTrue);
      expect(s.marks[2].uid, 3);
      /* the import stamps too, the threads of a third party live */
      final i = MarksStore();
      i.seedImported(
          const [PdfMarkModel(type: PdfMarkType.highlight, page: 2)],
          const [5]);
      expect(i.marks.single.uid, 1);
      /* the page walk keeps the anchor of every mark */
      i.remapPages(const {2: 3});
      expect(i.marks.single.uid, 1);
      expect(i.marks.single.page, 3);
    });

    test('the rail strides of the four panels', () {
      expect(kRailPanelWidth(RailPanel.thumbnails), 220.0);
      expect(kRailPanelWidth(RailPanel.bookmarks), 260.0);
      expect(kRailPanelWidth(RailPanel.comments), 452.0);
      expect(kRailPanelWidth(RailPanel.redact), 260.0);
      expect(kRailResizeW, 6.0);
    });

    testWidgets('the pill of a born thread reads Statut, the reply composer answers',
        (tester) async {
      final tr = Translator('fr');
      final s = CommentThreadsStore(author: 'Olivier');
      final t = s.openOrCreate(
          markUid: 1,
          kind: PdfThreadKind.highlight,
          color: 0xffdc2626,
          page: 3,
          quote: 'trente (30) jours',
          now: DateTime(2026, 12, 15, 9, 40));
      s.sendRoot(t.id, 'Le client a déjà accepté trente jours.');
      final sent = <List<dynamic>>[];
      final actions = CommentPanelActions(
        onReply: (threadId, messageId, text) =>
            sent.add([threadId, messageId, text]),
      );
      await tester.pumpWidget(_host(CommentThreadsPanel(
        dark: false,
        translator: tr,
        threads: s.threads,
        selfAuthor: 'Olivier',
        hasDocument: true,
        actions: actions,
      )));
      /* the pill of the born thread reads Statut inside the view (
         the filter bar wears the same word ) */
      final pill = find.descendant(
          of: find.byType(CommentThreadView),
          matching: find.text(tr.t('pdf-thread-status')));
      expect(pill, findsOneWidget);
      expect(find.text('Le client a déjà accepté trente jours.'),
          findsOneWidget);
      expect(find.text('trente (30) jours'), findsOneWidget);
      /* the reply opens its composer, the save walks the words */
      await tester.tap(find.text(tr.t('pdf-thread-reply')));
      await tester.pump();
      await tester.enterText(
          find.widgetWithText(
              TextField, tr.t('pdf-thread-reply-hint')),
          'les mots de la reponse');
      await tester.tap(find.text(tr.t('pdf-thread-save')));
      await tester.pump();
      expect(sent, [
        [t.id, t.root.id, 'les mots de la reponse']
      ]);
    });

    testWidgets('the chevron folds the thread, the wheel answers the panel',
        (tester) async {
      final tr = Translator('fr');
      final s = CommentThreadsStore(author: 'Olivier');
      final t = s.openOrCreate(
          markUid: 1,
          kind: PdfThreadKind.rect,
          color: 0xffdc2626,
          page: 1,
          now: DateTime(2026, 12, 15, 9, 40));
      s.sendRoot(t.id, 'les mots');
      final folds = <int>[];
      final actions =
          CommentPanelActions(onToggleCollapse: (id) => folds.add(id));
      await tester.pumpWidget(_host(CommentThreadsPanel(
        dark: false,
        translator: tr,
        threads: s.threads,
        selfAuthor: 'Olivier',
        hasDocument: true,
        actions: actions,
      )));
      await tester.tap(find.byIcon(Icons.expand_more));
      await tester.pump();
      expect(folds, [t.id]);
    });

    testWidgets('the Nouveau commentaire button answers the document',
        (tester) async {
      final tr = Translator('fr');
      final s = CommentThreadsStore(author: 'Olivier');
      final t = s.openOrCreate(
          markUid: 1,
          kind: PdfThreadKind.line,
          color: 0xffdc2626,
          page: 1,
          now: DateTime(2026, 12, 15, 9, 40));
      s.sendRoot(t.id, 'les mots');
      final news = <String>[];
      await tester.pumpWidget(_host(CommentThreadsPanel(
        dark: false,
        translator: tr,
        threads: s.threads,
        selfAuthor: 'Olivier',
        hasDocument: true,
        actions: CommentPanelActions(onNewComment: () => news.add('new')),
      )));
      await tester.tap(find.text(tr.t('pdf-thread-new')));
      await tester.pump();
      expect(news, ['new']);
      /* the empty stage never answers the button */
      await tester.pumpWidget(_host(CommentThreadsPanel(
        dark: false,
        translator: tr,
        threads: s.threads,
        selfAuthor: 'Olivier',
        hasDocument: false,
        actions: CommentPanelActions(onNewComment: () => news.add('new')),
      )));
      await tester.tap(find.text(tr.t('pdf-thread-new')));
      await tester.pump();
      expect(news, ['new']);
      expect(find.text(tr.t('pdf-thread-new')), findsOneWidget);
    });

    test('the tree stops at the third level, an answer lands beside',
        () {
      final s = CommentThreadsStore(author: 'Olivier');
      final t = s.openOrCreate(
          markUid: 1,
          kind: PdfThreadKind.highlight,
          color: 0xffdc2626,
          page: 2,
          now: DateTime(2026, 12, 15, 9, 40));
      s.sendRoot(t.id, 'la racine');
      final r1 = s.reply(t.id, 'la premiere')!;
      final r2 =
          s.reply(t.id, 'la reponse de la reponse', messageId: r1.id)!;
      expect(kCommentMaxDepth, 2);
      /* the answer of a third level message lands on the second one,
         beside the message it answered, never one level deeper */
      final r3 = s.reply(t.id, 'une autre reponse', messageId: r2.id)!;
      final root = s.threads.single.root;
      expect(root.replies.single.find(r3.id), isNotNull);
      expect(root.replies.single.find(r3.id)!.replies, isEmpty);
      expect(root.replies.single.replies.map((m) => m.id), [r2.id, r3.id]);
      /* and the walk never grows past that third level */
      final r4 = s.reply(t.id, 'encore une', messageId: r3.id)!;
      expect(r4.replies, isEmpty);
      expect(s.threads.single.root.replies.single.replies, hasLength(3));
    });

    test('the Supprimer walks a message and the replies under it', () {
      final s = CommentThreadsStore(author: 'Olivier');
      final t = s.openOrCreate(
          markUid: 1,
          kind: PdfThreadKind.note,
          color: 0xff16a34a,
          page: 1,
          now: DateTime(2026, 12, 15, 9, 40));
      s.sendRoot(t.id, 'la racine');
      final r1 = s.reply(t.id, 'la premiere')!;
      s.reply(t.id, 'la deuxieme');
      final deep = s.reply(t.id, 'sous la premiere', messageId: r1.id)!;
      expect(s.threads.single.messageCount, 4);
      /* the branch of the first reply walks away with its own reply */
      expect(s.removeMessage(t.id, r1.id), isTrue);
      expect(s.threads.single.messageCount, 2);
      expect(s.threads.single.root.find(r1.id), isNull);
      expect(s.threads.single.root.find(deep.id), isNull);
      /* nothing to walk out: an unknown message, an unknown thread */
      expect(s.removeMessage(t.id, 99), isFalse);
      expect(s.removeMessage(99, 1), isFalse);
      /* the root takes the whole thread away */
      expect(s.removeMessage(t.id, s.threads.single.root.id), isTrue);
      expect(s.threads, isEmpty);
    });

    testWidgets('a reply stands ONCE under its message', (tester) async {
      final tr = Translator('fr');
      final s = CommentThreadsStore(author: 'Olivier');
      final t = s.openOrCreate(
          markUid: 1,
          kind: PdfThreadKind.highlight,
          color: 0xffdc2626,
          page: 2,
          quote: 'trente jours',
          now: DateTime(2026, 12, 15, 9, 40));
      s.sendRoot(t.id, 'la racine');
      s.reply(t.id, 'la reponse unique');
      await tester.pumpWidget(_host(CommentThreadsPanel(
        dark: false,
        translator: tr,
        threads: s.threads,
        selfAuthor: 'Olivier',
        hasDocument: true,
      )));
      /* lot 421 mounted the replies twice ( the card drew them and the
         branch drew them again ): one reply, one block */
      expect(find.text('la reponse unique'), findsOneWidget);
      expect(find.text(tr.t('pdf-thread-reply')), findsNWidgets(2));
    });

    testWidgets('the four buttons of a head ride one row', (tester) async {
      final tr = Translator('fr');
      final s = CommentThreadsStore(author: 'Olivier');
      final t = s.openOrCreate(
          markUid: 1,
          kind: PdfThreadKind.rect,
          color: 0xffdc2626,
          page: 1,
          now: DateTime(2026, 12, 15, 9, 40));
      s.sendRoot(t.id, 'les mots');
      await tester.pumpWidget(_host(CommentThreadsPanel(
        dark: false,
        translator: tr,
        threads: s.threads,
        selfAuthor: 'Olivier',
        hasDocument: true,
      )));
      /* the filter of the panel speaks Statut too: the walk reads the
         head of the thread alone */
      final card = find.byType(CommentThreadView);
      Finder of(Finder f) => find.descendant(of: card, matching: f);
      final lock = tester.getCenter(of(find.byIcon(Icons.lock_open_outlined)));
      final mark = tester.getCenter(of(find.byIcon(Icons.check)));
      final status =
          tester.getCenter(of(find.text(tr.t('pdf-thread-status'))));
      final wheel =
          tester.getCenter(of(find.byIcon(Icons.settings_outlined)));
      /* lot 422: one row, the buttons to the right of the time, in the
         order of the mockup: lock, marking, status, settings */
      expect(mark.dy, lock.dy);
      expect(status.dy, lock.dy);
      expect(wheel.dy, lock.dy);
      expect(lock.dx, lessThan(mark.dx));
      expect(mark.dx, lessThan(status.dx));
      expect(status.dx, lessThan(wheel.dx));
      /* the time sits at the left of the lock, on that same row ( the
         baseline box of the name and the time is a hair off the centre
         of the buttons, two pixels of slack; the date read is the one
         of the root, the composer stamps its own clock ) */
      final date = pdfThreadDateLabel(s.threads.single.root.created);
      final time = tester.getCenter(of(find.text(date)));
      expect(time.dy, closeTo(lock.dy, 2));
      expect(time.dx, lessThan(lock.dx));
    });

    testWidgets('the wheel walks the message and its replies away',
        (tester) async {
      final tr = Translator('fr');
      final s = CommentThreadsStore(author: 'Olivier');
      final t = s.openOrCreate(
          markUid: 1,
          kind: PdfThreadKind.highlight,
          color: 0xffdc2626,
          page: 2,
          now: DateTime(2026, 12, 15, 9, 40));
      s.sendRoot(t.id, 'la racine');
      s.reply(t.id, 'la reponse');
      final gone = <List<int>>[];
      await tester.pumpWidget(_host(CommentThreadsPanel(
        dark: false,
        translator: tr,
        threads: s.threads,
        selfAuthor: 'Olivier',
        hasDocument: true,
        actions: CommentPanelActions(
            onDeleteMessage: (id, mid) => gone.add([id, mid])),
      )));
      /* the wheel stands on every message, the gear of the reply
         carries its own id */
      expect(find.byIcon(Icons.settings_outlined), findsNWidgets(2));
      await tester.tap(find.byIcon(Icons.settings_outlined).last);
      await tester.pumpAndSettle();
      expect(find.text(tr.t('delete')), findsOneWidget);
      await tester.tap(find.text(tr.t('delete')));
      await tester.pumpAndSettle();
      expect(gone, hasLength(1));
      expect(gone.single.first, t.id);
      expect(gone.single.last, s.threads.single.root.replies.single.id);
    });

    testWidgets('the empty stage speaks its message', (tester) async {
      final tr = Translator('fr');
      await tester.pumpWidget(_host(CommentThreadsPanel(
        dark: false,
        translator: tr,
        threads: const [],
        selfAuthor: 'Olivier',
        hasDocument: false,
      )));
      expect(find.text(tr.t('pdf-v2-comments-none')), findsOneWidget);
    });
  });
}

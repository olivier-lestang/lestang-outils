/* Lot 419: the comment threads of the document, the mockup as its
   own model: a thread rides one annotation object of the page (
   the highlight, the note, the text box, and the drawing shapes
   rectangle, ellipse and line ), it inherits the type, the
   colour, the page and the quoted words of its object, and its
   messages nest at every level. A message is born WITHOUT a
   review state ( the pill answers "Statut" until a choice lands
   ), the states walk the standard review states of the
   annotations ( ISO 32000-1, 12.5.6.5 ): None reads "A examiner",
   Accepted, Rejected, Cancelled and Completed. One object owns
   at most ONE thread, the double tap of the stage walks the
   thread it already carries instead of writing a twin. The
   anchor is the uid of the mark ( lot 419 ): the uid rides the
   mark through every edit, the thread follows its object across
   the moves, the style walks and the page turns, and the erasure
   of the object walks the thread away with it. Pure Dart, no
   widget and no io, the tests walk every rule.
   SPDX-License-Identifier: MIT. */

import 'package:lestang_outils/pdf_editor/model/pdf_annot_meta.dart'
    show pdfAnnotDateTz;
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart'
    show PdfMarkType;

/// The kinds of objects that carry a thread: the three of the
/// mockup ( the highlight, the note, the text box ) and the three
/// drawing shapes. The note answers no tool of the app yet, the
/// kind waits in the model the way the mockup wrote it.
enum PdfThreadKind { highlight, note, textbox, rect, ellipse, line }

/// The thread kind a mark carries, null when the mark owns no
/// thread ( the arrow, the freehand, the stamp and the rest ).
PdfThreadKind? threadKindOfMark(PdfMarkType type) {
  switch (type) {
    case PdfMarkType.highlight:
      return PdfThreadKind.highlight;
    case PdfMarkType.typewriter:
      return PdfThreadKind.textbox;
    case PdfMarkType.rect:
      return PdfThreadKind.rect;
    case PdfMarkType.ellipse:
      return PdfThreadKind.ellipse;
    case PdfMarkType.line:
      return PdfThreadKind.line;
    default:
      return null;
  }
}

/// The glossary key of the label of one kind.
String pdfThreadKindKey(PdfThreadKind kind) {
  switch (kind) {
    case PdfThreadKind.highlight:
      return 'pdf-pages-tool-highlight';
    case PdfThreadKind.note:
      return 'pdf-thread-kind-note';
    case PdfThreadKind.textbox:
      return 'pdf-thread-kind-textbox';
    case PdfThreadKind.rect:
      return 'pdf-pages-tool-rectangle';
    case PdfThreadKind.ellipse:
      return 'pdf-pages-tool-ellipse';
    case PdfThreadKind.line:
      return 'pdf-pages-tool-line';
  }
}

/* The review states of the annotations ( ISO 32000-1, 12.5.6.5 ):
   [none] reads "A examiner", the message was looked at but no
   verdict landed yet; a message BORN without a state answers a
   null status, its pill keeps the word "Statut" until a choice
   walks in, then the state ( none included ) stays on it. */
enum PdfReviewState { none, accepted, rejected, cancelled, completed }

/// The glossary key of the label of one state.
String pdfReviewStateKey(PdfReviewState state) =>
    'pdf-thread-status-${state.name}';

/// One message of a thread: the words, the author, the dates, the
/// review state, the lock and the marking of the mockup. The
/// replies nest at every level, the store rebuilds the branches it
/// walks, the message itself never mutates.
class PdfCommentMessage {
  const PdfCommentMessage({
    required this.id,
    required this.author,
    required this.created,
    this.modified,
    required this.text,
    this.status,
    this.locked = false,
    this.marked = false,
    this.replies = const [],
  });

  /// The id of the message inside its store.
  final int id;

  /// The author of the words.
  final String author;

  /// The writing date ( the PDF date of the marks, UTC offset in ).
  final String created;

  /// The date of the last edit, null until the words walk.
  final String? modified;

  /// The words, rendered the way they were written.
  final String text;

  /// The review state, null when no choice landed yet.
  final PdfReviewState? status;

  /// True while the message reads only.
  final bool locked;

  /// True while the message wears its marking.
  final bool marked;

  /// The nested replies.
  final List<PdfCommentMessage> replies;

  /// The message and every reply under it, itself included.
  int get count => 1 +
      replies.fold(0, (n, r) => n + r.count);

  /// The message of [id] inside this branch, null when absent.
  PdfCommentMessage? find(int id) {
    if (this.id == id) return this;
    for (final r in replies) {
      final hit = r.find(id);
      if (hit != null) return hit;
    }
    return null;
  }
}

/// One thread: the anchor on the mark ( its uid, lot 419 ), what
/// the thread inherits of its object ( the kind, the colour, the
/// page, the quoted words of a highlight, the pin of a note or a
/// shape ), the fold state of the mockup and the root message.
class PdfCommentThread {
  const PdfCommentThread({
    required this.id,
    required this.markUid,
    required this.kind,
    required this.color,
    required this.page,
    this.quote,
    this.pin,
    this.collapsed = false,
    required this.root,
  });

  /// The id of the thread inside its store.
  final int id;

  /// The uid of the anchored mark: one object owns at most one
  /// thread, the uid rides the mark through every edit. Lot 420:
  /// -1 for a thread that owns no object of the page ( the sticky
  /// note another editor wrote, which the file carries as a /Text
  /// annotation of its own ), the pin then seats it.
  final int markUid;

  /// The kind of the anchored object, the header wears its label.
  final PdfThreadKind kind;

  /// The colour of the anchored object, 0xRRGGBB.
  final int color;

  /// The 1-based page of the anchored object.
  final int page;

  /// The quoted words of the document under a highlight, null for
  /// the kinds that anchor on a point.
  final String? quote;

  /// The anchor point of a note or a shape, PDF points of the
  /// displayed page, null for the highlight.
  final List<double>? pin;

  /// True while the fold keeps only the first message on stage.
  final bool collapsed;

  /// The root message, the thread dies with its words.
  final PdfCommentMessage root;

  /// The root message and every nested reply.
  int get messageCount => root.count;
}

/// The status the filter bar asks: [all] answers everything,
/// [none] answers the threads whose root reads "A examiner" (
/// the born-without-a-verdict state included ).
enum PdfThreadStatusFilter { all, none, accepted, rejected, cancelled, completed }

/* The base letters of the accented Latin-1 block, indexed by the
   code point minus 0xC0: '-' keeps its letter ( the ae, the eth,
   the thorn, the sharp s and the two signs stay whole ). */
const String _latinFold =
    'AAAAAA-CEEEEIIII-NOOOOO-OUUUUY--aaaaaa-ceeeeiiii-nooooo-ouuuuy-y';

/// Folds [s] for the search of the threads: the combining marks
/// walk off ( the decomposed accents ), the Latin-1 accents fold
/// to their base letter, then everything lowercases. The other
/// scripts ( the CJK, the Arabic, the Cyrillic ) match as they
/// stand.
String commentSearchFold(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    if (r >= 0x300 && r <= 0x36f) continue;
    if (r >= 0xc0 && r <= 0xff) {
      final f = _latinFold[r - 0xc0];
      if (f != '-') {
        b.write(f);
        continue;
      }
    }
    b.writeCharCode(r);
  }
  return b.toString().toLowerCase();
}

/// The threads that answer the filter bar: the query folds the
/// accents away and walks the words, the authors and the label of
/// every message, the author filter reads the root, the status
/// filter reads the review state of the root ( the born threads
/// answer [PdfThreadStatusFilter.none] ), the page filter reads
/// the anchor. A blank query and an empty author match all.
List<PdfCommentThread> filterCommentThreads(
  List<PdfCommentThread> threads, {
  String query = '',
  String author = '',
  PdfThreadStatusFilter status = PdfThreadStatusFilter.all,
  int page = 0,
}) {
  final q = commentSearchFold(query.trim());
  final a = author.trim();
  return [
    for (final t in threads)
      if ((page == 0 || t.page == page) &&
          (a.isEmpty || t.root.author == a) &&
          _statusMatches(t.root.status, status) &&
          (q.isEmpty || _threadFolds(t).contains(q)))
        t,
  ];
}

bool _statusMatches(PdfReviewState? status, PdfThreadStatusFilter filter) {
  switch (filter) {
    case PdfThreadStatusFilter.all:
      return true;
    case PdfThreadStatusFilter.none:
      return status == null || status == PdfReviewState.none;
    case PdfThreadStatusFilter.accepted:
      return status == PdfReviewState.accepted;
    case PdfThreadStatusFilter.rejected:
      return status == PdfReviewState.rejected;
    case PdfThreadStatusFilter.cancelled:
      return status == PdfReviewState.cancelled;
    case PdfThreadStatusFilter.completed:
      return status == PdfReviewState.completed;
  }
}

String _threadFolds(PdfCommentThread t) {
  final b = StringBuffer();
  void walk(PdfCommentMessage m) {
    b.write(m.text);
    b.write(' ');
    b.write(m.author);
    b.write(' ');
    if (t.quote != null) b.write(t.quote);
    for (final r in m.replies) {
      walk(r);
    }
  }

  walk(t.root);
  return commentSearchFold(b.toString());
}

/// The authors of the roots of [threads], the order they appear
/// in, the fold bar offers them.
List<String> commentThreadAuthors(List<PdfCommentThread> threads) => [
      for (var i = 0; i < threads.length; i++)
        if (!_hasAuthor(threads, threads[i].root.author, i))
          threads[i].root.author,
    ];

bool _hasAuthor(List<PdfCommentThread> ts, String author, int before) {
  for (var i = 0; i < before; i++) {
    if (ts[i].root.author == author) return true;
  }
  return false;
}

/// The date of a PDF annotation as the threads print it:
/// 15/12/2026 10:05. The stored date walks the local time of the
/// machine ( the UTC offset rides along ), the label reads the
/// same instant the marks print.
String pdfThreadDateLabel(String pdfDate) {
  final d = pdfDate.startsWith('D:') ? pdfDate.substring(2) : pdfDate;
  if (d.length < 12) return pdfDate;
  final y = d.substring(0, 4), mo = d.substring(4, 6), da = d.substring(6, 8);
  final hh = d.substring(8, 10), mm = d.substring(10, 12);
  return '$da/$mo/$y $hh:$mm';
}

/// The initials of the avatar of one author: the first letters of
/// its first two words, '?' when the author stays empty.
String threadInitials(String author) {
  final parts = author
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    final w = parts[0];
    return w.substring(0, w.length >= 2 ? 2 : 1).toUpperCase();
  }
  return (parts[0][0] + parts[1][0]).toUpperCase();
}

/// The colour of the avatar of one author: the name folds to its
/// letters, the sum walks one of the six seats of the palette, two
/// authors of the same name always read the same colour.
int threadAvatarColor(String author) {
  const seats = [
    0xffdc2626, 0xff2563eb, 0xff16a34a,
    0xffea580c, 0xff7c3aed, 0xff0f766e,
  ];
  var sum = 0;
  for (final r in commentSearchFold(author).runes) {
    sum += r;
  }
  return seats[sum % seats.length];
}

/// Lot 422: the deepest level of a thread: the root ( 0 ), its
/// replies ( 1 ) and the replies of a reply ( 2 ). An answer asked
/// under a message of the third level lands beside it, the
/// nesting never goes deeper ( the mockup stops there, the branches
/// stay readable at 452 px ).
const int kCommentMaxDepth = 2;

/// The bundle of the walks of the panel: the screen binds the
/// store of the active document, the panel calls the walks, the
/// tests record them. Every field answers null when the screen
/// wires nothing ( the empty stage ).
class CommentPanelActions {
  const CommentPanelActions({
    this.onNewComment,
    this.onLocate,
    this.onSendRoot,
    this.onCancelRoot,
    this.onReply,
    this.onEditMessage,
    this.onSetStatus,
    this.onToggleLock,
    this.onToggleMarked,
    this.onToggleCollapse,
    this.onDeleteMessage,
  });

  /// Opens or creates the thread of the selected object.
  final void Function()? onNewComment;

  /// Walks the stage to the anchored object of a thread.
  final void Function(PdfCommentThread thread)? onLocate;

  /// Sends the words of the composer of the root.
  final void Function(int threadId, String text)? onSendRoot;

  /// Drops the thread while its root stays empty ( the escape of
  /// the composer ).
  final void Function(int threadId)? onCancelRoot;

  /// Answers one message with the words of the reply composer.
  final void Function(int threadId, int messageId, String text)? onReply;

  /// Rewrites the words of one message ( the lock refuses ).
  final void Function(int threadId, int messageId, String text)?
      onEditMessage;

  /// Lands the review state of one message.
  final void Function(int threadId, int messageId, PdfReviewState state)?
      onSetStatus;

  /// Walks the lock of one message in and out.
  final void Function(int threadId, int messageId)? onToggleLock;

  /// Walks the marking of one message in and out.
  final void Function(int threadId, int messageId)? onToggleMarked;

  /// Folds and unfolds a thread.
  final void Function(int threadId)? onToggleCollapse;

  /// Lot 422: drops one message and every reply under it; the root
  /// walks its whole thread away.
  final void Function(int threadId, int messageId)? onDeleteMessage;
}

/// The threads of ONE document, the way the marks own their
/// store: the screen keeps one per open tab, the panel reads its
/// list and the store owns every walk. Pure Dart, the tests walk
/// every rule of the mockup.
class CommentThreadsStore {
  CommentThreadsStore({this.author = ''});

  /// The author of every new message.
  String author;

  int _threadSeq = 0;
  int _msgSeq = 0;
  final List<PdfCommentThread> _threads = [];

  /// The store tells the screen every walk, the digest of the
  /// rail rebuilds on it.
  void Function()? onChange;

  /// Every thread, oldest first.
  List<PdfCommentThread> get threads => List.unmodifiable(_threads);

  /// The thread anchored on the mark [markUid], null when the
  /// object owns none.
  PdfCommentThread? threadOfMark(int markUid) {
    for (final t in _threads) {
      if (t.markUid == markUid) return t;
    }
    return null;
  }

  /// The thread of [id], null when absent.
  PdfCommentThread? threadOf(int id) {
    for (final t in _threads) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// Opens the thread of the mark or creates its empty root: the
  /// thread inherits the kind, the colour and the page of its
  /// object, the quoted words of a highlight or the pin of a note
  /// or a shape. One object owns at most one thread, the second
  /// ask walks the thread the first one wrote, never a twin. The
  /// root is born empty and without a state, the composer owns
  /// its words.
  PdfCommentThread openOrCreate({
    required int markUid,
    required PdfThreadKind kind,
    required int color,
    required int page,
    String? quote,
    List<double>? pin,
    String? author,
    DateTime? now,
  }) {
    final seated = threadOfMark(markUid);
    if (seated != null) return seated;
    final n = now ?? DateTime.now();
    final t = PdfCommentThread(
      id: ++_threadSeq,
      markUid: markUid,
      kind: kind,
      color: color,
      page: page,
      quote: quote,
      pin: pin,
      root: PdfCommentMessage(
        id: ++_msgSeq,
        author: (author ?? this.author).trim(),
        created: pdfAnnotDateTz(n),
        text: '',
      ),
    );
    _threads.add(t);
    _bump();
    return t;
  }

  /// Sends the words of the composer of the root: an empty answer
  /// refuses, the thread never dies on its own words.
  bool sendRoot(int threadId, String text, {DateTime? now}) {
    final words = text.trim();
    if (words.isEmpty) return false;
    final i = _index(threadId);
    if (i < 0) return false;
    final t = _threads[i];
    _threads[i] = _threadWithRoot(
        t, _msgWithText(t.root, words, now: now));
    _bump();
    return true;
  }

  /// Drops the thread while its root stays empty: the escape of
  /// the composer never leaves a ghost thread behind.
  void cancelRoot(int threadId) {
    final i = _index(threadId);
    if (i < 0) return;
    if (_threads[i].root.text.isNotEmpty) return;
    _threads.removeAt(i);
    _bump();
  }

  /// Answers one message with the words of the reply composer:
  /// [messageId] seats the reply under a message of the tree, a
  /// null seats it under the root. Lot 422: the tree stops at the
  /// third level ( the root, its replies, the replies of a reply );
  /// an answer asked under a message of that third level lands BESIDE
  /// it, on the second level, never one level deeper.
  PdfCommentMessage? reply(int threadId, String text,
      {int? messageId, String? author, DateTime? now}) {
    final words = text.trim();
    if (words.isEmpty) return null;
    final i = _index(threadId);
    if (i < 0) return null;
    final t = _threads[i];
    final seat = messageId == null ? t.root : t.root.find(messageId);
    if (seat == null) return null;
    /* lot 422: three levels, the answer of a third level message
       lands on the second one ( the walk climbs until the seat of
       the answer holds the second level ) */
    var parent = seat;
    var level = _depthOf(t.root, parent.id);
    while (level >= kCommentMaxDepth) {
      final up = _parentOf(t.root, parent.id);
      if (up == null) break;
      parent = up;
      level = _depthOf(t.root, parent.id);
    }
    final fresh = PdfCommentMessage(
      id: ++_msgSeq,
      author: (author ?? this.author).trim(),
      created: pdfAnnotDateTz(now ?? DateTime.now()),
      text: words,
    );
    _threads[i] = _threadWithRoot(
        t, _mapMsg(t.root, parent.id, (m) => _msgWithReplies(m, fresh)));
    _bump();
    return fresh;
  }

  /// Rewrites the words of one message and walks its modification
  /// date: a locked message refuses, the lock owns the words.
  bool editMessage(int threadId, int messageId, String text,
      {DateTime? now}) {
    final i = _index(threadId);
    if (i < 0) return false;
    final t = _threads[i];
    final m = t.root.find(messageId);
    if (m == null || m.locked) return false;
    final words = text.trim();
    if (words.isEmpty || words == m.text) return false;
    _threads[i] = _threadWithRoot(
        t,
        _mapMsg(t.root, messageId,
            (x) => _msgWithText(x, words, now: now ?? DateTime.now())));
    _bump();
    return true;
  }

  /// Lands the review state of one message ( "A examiner" walks
  /// the born-without-a-verdict threads back to the None of the
  /// standard ): a locked message refuses.
  bool setStatus(int threadId, int messageId, PdfReviewState state) {
    final i = _index(threadId);
    if (i < 0) return false;
    final t = _threads[i];
    final m = t.root.find(messageId);
    if (m == null || m.locked) return false;
    if (m.status == state) return false;
    _threads[i] = _threadWithRoot(
        t, _mapMsg(t.root, messageId, (x) => _msgWithStatus(x, state)));
    _bump();
    return true;
  }

  /// Walks the lock of one message in and out: a locked message
  /// reads only, its words and its state stay.
  bool toggleLock(int threadId, int messageId) {
    final i = _index(threadId);
    if (i < 0) return false;
    final t = _threads[i];
    if (t.root.find(messageId) == null) return false;
    _threads[i] = _threadWithRoot(
        t, _mapMsg(t.root, messageId, (m) => _msgWithLock(m, !m.locked)));
    _bump();
    return true;
  }

  /// Walks the marking of one message in and out.
  bool toggleMarked(int threadId, int messageId) {
    final i = _index(threadId);
    if (i < 0) return false;
    final t = _threads[i];
    if (t.root.find(messageId) == null) return false;
    _threads[i] = _threadWithRoot(
        t, _mapMsg(t.root, messageId, (m) => _msgWithMark(m, !m.marked)));
    _bump();
    return true;
  }

  /// Folds and unfolds a thread: the fold keeps only the first
  /// message on stage.
  void toggleCollapse(int threadId) {
    final i = _index(threadId);
    if (i < 0) return;
    final t = _threads[i];
    _threads[i] = PdfCommentThread(
      id: t.id,
      markUid: t.markUid,
      kind: t.kind,
      color: t.color,
      page: t.page,
      quote: t.quote,
      pin: t.pin,
      collapsed: !t.collapsed,
      root: t.root,
    );
    _bump();
  }

  /// Lot 422: drops one message and every reply under it. The root
  /// takes its whole thread away ( a thread without its root is no
  /// thread ), a reply takes its branch alone. Answers true when
  /// something walked out.
  bool removeMessage(int threadId, int messageId) {
    final i = _index(threadId);
    if (i < 0) return false;
    final t = _threads[i];
    if (t.root.find(messageId) == null) return false;
    if (t.root.id == messageId) {
      _threads.removeAt(i);
      _bump();
      return true;
    }
    _threads[i] = _threadWithRoot(t, _withoutMsg(t.root, messageId));
    _bump();
    return true;
  }

  /// Drops the thread anchored on [markUid] ( the object walked
  /// away ).
  void removeThreadOfMark(int markUid) {
    final before = _threads.length;
    _threads.removeWhere((t) => t.markUid == markUid);
    if (_threads.length != before) _bump();
  }

  /// Drops every thread whose anchor walked away ( the erasure of
  /// the object, the undo of its birth ): the marks answer their
  /// live uids, the threads of the seats that stay keep theirs.
  /// Answers how many threads walked out.
  int pruneOrphans(Iterable<int> liveMarkUids) {
    final live = liveMarkUids.toSet();
    final before = _threads.length;
    /* lot 420: the threads without an object of the page ( the
       notes of another editor, markUid -1 ) never lose their
       anchor, their seat is the annotation of the file */
    _threads.removeWhere((t) => t.markUid >= 0 && !live.contains(t.markUid));
    final gone = before - _threads.length;
    if (gone > 0) _bump();
    return gone;
  }

  /// Seats the threads the file carried at its opening ( lot 420 ):
  /// the store numbers them the way it numbers its own, the replies
  /// keep the nesting the file wrote, nothing bumps twice.
  void restore(List<PdfCommentThread> imported) {
    if (imported.isEmpty) return;
    PdfCommentMessage renumber(PdfCommentMessage m) => PdfCommentMessage(
          id: ++_msgSeq,
          author: m.author,
          created: m.created,
          modified: m.modified,
          text: m.text,
          status: m.status,
          locked: m.locked,
          marked: m.marked,
          replies: [for (final r in m.replies) renumber(r)],
        );
    for (final t in imported) {
      _threads.add(PdfCommentThread(
        id: ++_threadSeq,
        markUid: t.markUid,
        kind: t.kind,
        color: t.color,
        page: t.page,
        quote: t.quote,
        pin: t.pin,
        collapsed: t.collapsed,
        root: renumber(t.root),
      ));
    }
    _bump();
  }

  /// The level of one message inside a branch: the root reads 0, its
  /// replies 1, the reply of a reply 2. Answers -1 when absent ( the
  /// store never walks a message it does not own ).
  static int _depthOf(PdfCommentMessage m, int id, [int level = 0]) {
    if (m.id == id) return level;
    for (final r in m.replies) {
      final hit = _depthOf(r, id, level + 1);
      if (hit >= 0) return hit;
    }
    return -1;
  }

  /// The message one message answers, null for the root and for a
  /// message the branch never carried.
  static PdfCommentMessage? _parentOf(PdfCommentMessage m, int id) {
    for (final r in m.replies) {
      if (r.id == id) return m;
      final hit = _parentOf(r, id);
      if (hit != null) return hit;
    }
    return null;
  }

  /// The branch without one message and its replies.
  static PdfCommentMessage _withoutMsg(PdfCommentMessage m, int id) =>
      PdfCommentMessage(
        id: m.id,
        author: m.author,
        created: m.created,
        modified: m.modified,
        text: m.text,
        status: m.status,
        locked: m.locked,
        marked: m.marked,
        replies: [
          for (final r in m.replies)
            if (r.id != id) _withoutMsg(r, id),
        ],
      );

  int _index(int threadId) {
    for (var i = 0; i < _threads.length; i++) {
      if (_threads[i].id == threadId) return i;
    }
    return -1;
  }

  void _bump() => onChange?.call();

  static PdfCommentThread _threadWithRoot(
          PdfCommentThread t, PdfCommentMessage root) =>
      PdfCommentThread(
        id: t.id,
        markUid: t.markUid,
        kind: t.kind,
        color: t.color,
        page: t.page,
        quote: t.quote,
        pin: t.pin,
        collapsed: t.collapsed,
        root: root,
      );

  static PdfCommentMessage _mapMsg(PdfCommentMessage m, int id,
      PdfCommentMessage Function(PdfCommentMessage) walk) {
    if (m.id == id) return walk(m);
    return PdfCommentMessage(
      id: m.id,
      author: m.author,
      created: m.created,
      modified: m.modified,
      text: m.text,
      status: m.status,
      locked: m.locked,
      marked: m.marked,
      replies: [for (final r in m.replies) _mapMsg(r, id, walk)],
    );
  }

  static PdfCommentMessage _msgWithReplies(
          PdfCommentMessage m, PdfCommentMessage fresh) =>
      PdfCommentMessage(
        id: m.id,
        author: m.author,
        created: m.created,
        modified: m.modified,
        text: m.text,
        status: m.status,
        locked: m.locked,
        marked: m.marked,
        replies: [...m.replies, fresh],
      );

  static PdfCommentMessage _msgWithText(PdfCommentMessage m, String text,
          {DateTime? now}) =>
      PdfCommentMessage(
        id: m.id,
        author: m.author,
        created: m.created,
        modified: m.text.isEmpty
            ? m.modified
            : pdfAnnotDateTz(now ?? DateTime.now()),
        text: text,
        status: m.status,
        locked: m.locked,
        marked: m.marked,
        replies: m.replies,
      );

  static PdfCommentMessage _msgWithStatus(PdfCommentMessage m, PdfReviewState s) =>
      PdfCommentMessage(
        id: m.id,
        author: m.author,
        created: m.created,
        modified: m.modified,
        text: m.text,
        status: s,
        locked: m.locked,
        marked: m.marked,
        replies: m.replies,
      );

  static PdfCommentMessage _msgWithLock(PdfCommentMessage m, bool locked) =>
      PdfCommentMessage(
        id: m.id,
        author: m.author,
        created: m.created,
        modified: m.modified,
        text: m.text,
        status: m.status,
        locked: locked,
        marked: m.marked,
        replies: m.replies,
      );

  static PdfCommentMessage _msgWithMark(PdfCommentMessage m, bool marked) =>
      PdfCommentMessage(
        id: m.id,
        author: m.author,
        created: m.created,
        modified: m.modified,
        text: m.text,
        status: m.status,
        locked: m.locked,
        marked: marked,
        replies: m.replies,
      );
}

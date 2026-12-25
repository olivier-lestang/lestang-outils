/* The client of the confined render worker ( lot 181 ): the app spawns the
   same executable as a confined child process ( os_sandbox ) and
   talks to it through the in/ out/ folders of the working
   directory. The lot 186 adds the reading calls: the text search,
   the outline and the links, parsed by the pure domain of
   pdf_reading, and the invert flag of the render ( night mode ).
   The lot 187 adds the docinfo call ( the trust panel ).
   The lot 191 hardens the channel: a random 128 bit session token
   rides in every file name and every response, the working folder
   is locked to the current user before the child starts, a
   watchdog checks the confinement of the child every three seconds
   and kills it on a violation ( onViolation ), a child that simply
   died respawns quietly ( onDied, lot 206 ), the spawn itself is
   fail closed ( SandboxedProcess refuses to start a child without
   confinement ).
   Lot 199: the folder is the render worker of the PDF editor, the
   name "sandbox" was confusing ( the confinement itself is the
   shared module core/os_sandbox, it also serves the network
   worker of the internet tools ).
   Lot 206ter: the poll of the answers walks with the work ( fast
   while calls wait, slow once idle ), the machine sleeps with the
   app.
   Lot 229: the binary channel. The tiles stop riding the answers
   as base64: the bytes land raw in a sidecar file the JSON
   answer names, the parent reads them with no encode and no
   decode, a quarter of the bytes of every answer dies with the
   base64. The reader wakes on the events of the out/ folder (
   the native change notifications of the platform ), the poll
   of the lot 206ter stays the safety net of a missed event alone:
   an idle client wakes nothing, a busy one reads its answers in
   twenty milliseconds like before.
   Lot 230: the pool. The client becomes a facade over a pool of
   two to three confined workers ( the pure size and routing
   decisions live in pdf_pool_policy.dart ): the front shard owns
   the page on stage and the reads of the user, the shards behind
   hold their own copy of the document and serve the thumbnails
   of the rail, so pdfium keeps its one thread per document
   without the rail queueing behind the stage. Every shard keeps
   its own sandbox, its own session, its own working folder. A
   shard that dies comes back ALONE: the facade respawns it
   behind the policy of the lot 218, re-opens its documents with
   the passwords it remembers and the user never sees the seam,
   the front shard that gives up its respawns still surfaces
   onDied so the screen walks its proven heavy road.
    */
/* Lot 235: the text call. The full text of one page with the
   rect of every character rides the channel, the selection
   layer of the reader reads it.
    */
/* Lot 598: the tiles of macOS ride the native channel. The render
   asks of the facade walk the macos_worker door of lot 597 on macOS:
   the ObjC++ channel owns the PowerBox bookmark and the supervised
   XPC job of the documents service, the answer is the bitmap of the
   pinned pdfium, with the validated page, dpi and annotations
   params. A refusal of the channel is a refusal: no shard and no
   in-process render walk behind it.
    */
/* Lot 599: the opening secret of a password-open document rides the
   tile ask, the supervised job opens the document itself, so the
   confined pool renders no tile on macOS anymore.
    */
/* Lot 600: the structure reads ride the native channel. The outline
   and the links of a document walk the same macos_worker door with
   the kind of the read and the stored secret of the document; the
   confined pool keeps the READS the channel does not serve yet (
   text, search, docinfo, signatures ) on macOS, a refusal of the
   channel stays a refusal: no shard read walks behind it.
    */
/* Lot 601: the page text rides the native channel too. The text of
   one page with the rect of every character walks the same read
   door with the page of the ask; the confined pool keeps the reads
   the channel does not serve yet ( search, docinfo, signatures )
   on macOS, a refusal stays a refusal.
    */
/* Lot 602: the search rides the native channel too. The hits of the
   folded query with their code unit ranges and merged rects walk
   the same read door with the query of the ask; the confined pool
   keeps the reads the channel does not serve yet ( docinfo,
   signatures ) on macOS, a refusal stays a refusal.
    */
/* Lot 603: the trust scan rides the native channel too. The metadata,
   the dangerous markers and the crypt report of the file walk the
   same read door with the docinfo kind; the confined pool keeps the
   reads the channel does not serve yet ( signatures ) on macOS, a
   refusal stays a refusal.
    */
/* Lot 605: the signatures ride the native channel too. The verdicts
   of the raw /Sig dictionaries with the trusted fingerprints of the
   ask walk the same read door with the signatures kind; the confined
   pool answers no read on macOS anymore, a refusal stays a refusal.
    */
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kDebugMode;

import 'package:lestang_outils/core/design_log.dart';
import 'package:lestang_outils/core/disk.dart';
import 'package:lestang_outils/core/machine_profile.dart';
import 'package:lestang_outils/core/memory.dart'
    show systemMemory, memoryLabel;
import 'package:lestang_outils/core/os_sandbox/os_sandbox.dart';
import 'package:lestang_outils/core/os_sandbox/sandbox_lifecycle.dart';
import 'package:lestang_outils/core/os_sandbox/src/macos_worker_client.dart';
import 'package:lestang_outils/core/power.dart';
import 'package:lestang_outils/core/security_log.dart'
    show securityLog;
import 'package:lestang_outils/core/workers.dart' show AppWorkers;
import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart';
import 'package:lestang_outils/features/pdf_signature/pdf_signature.dart';

import 'pdf_pool_policy.dart';
import 'pdf_tile_cache.dart';
import 'pdf_worker_protocol.dart';
import 'open_secret.dart' show writeOpenSecret;
import 'render_stats.dart';
import 'respawn_policy.dart';

import 'worker_timeouts.dart';
import 'package:lestang_outils/core/worker_death.dart'
    show bundleLogTail;

/* lot 206trezecier: the debug log of the render channel, the
   suggestion of the run: the confined worker cannot write outside
   its working folder, the PARENT owns the log alone. Every line
   carries its clock and lands next to the executable of the debug
   run ( the build folder of the project ), the release never
   writes. The log tells exactly which link of the chain dies: the
   send, the answer, the timeout, the landed tile */
void renderDebugLog(String line) {
  if (!kDebugMode) return;
  try {
    final exe = File(Platform.resolvedExecutable).parent.path;
    File('$exe/render-debug.log').writeAsStringSync(
        '${DateTime.now().toIso8601String()} $line\n',
        mode: FileMode.append);
  } catch (_) {
    /* a read only build folder never breaks the app */
  }
}

/* lot 354: the refused copy of a document answers its reason by
   the code of the system: a file another program holds ( 32 on
   Windows ), a permission the account does not own ( 5, EACCES ),
   a path that left the disk ( 2, 3, ENOENT ), a network disk
   that stays silent ( 53, 64, 67, 121 ). The unknown keeps the
   honest 'copy' of the lot 206quatorzecier. */
String copyRefusalOf(Object error) {
  final code = error is FileSystemException
      ? error.osError?.errorCode
      : null;
  switch (code) {
    case 32:
      return 'locked';
    case 5:
    case 13:
      return 'denied';
    case 2:
    case 3:
    case 4:
      return 'gone';
    case 53:
    case 64:
    case 67:
    case 121:
      return 'unreachable';
    default:
      return 'copy';
  }
}

/* lot 354: the write test of the ORIGINAL file, the worker reads
   its sandbox copy alone: the handle opens for a write and closes
   at once, no byte moves, and one retry answers the transient
   hold of a pass of the antivirus. A file that answers false
   wears the read only badge of the status bar. */
Future<bool> fileWritable(String path) async {
  try {
    if (!File(path).existsSync()) return false;
  } catch (_) {
    return false;
  }
  for (var i = 0; i < 2; i++) {
    try {
      final handle = await File(path).open(mode: FileMode.write);
      await handle.close();
      return true;
    } catch (e) {
      if (i > 0) {
        renderDebugLog('write test refused ( '
            '${copyRefusalOf(e)} ): $path');
        return false;
      }
      await Future<void>.delayed(
          const Duration(milliseconds: 200));
    }
  }
  return false;
}

/* Lot 598: the native tile route of macOS. The macos_worker channel of
   lot 597 serves the full upright page at a given dpi, with or without
   the baked annotations of the file. Lot 609: the CROP rides the same
   door, the visible road of the stage ( ADR 0017 ) asks the rect of the
   window in display points, the rotation and the inversion stay the
   two shapes the door refuses: the helpers stay pure so the suite
   walks them without a platform. */
bool nativeTileRouteFits(
    {required int rotation, required bool invert, List<double>? crop}) {
  return rotation == 0 && !invert;
}

/// The dpi of a native tile ask: the pool renders scale 1.0 at 72 dpi,
/// the channel walks the same points per pixel and the accepted
/// range of the service clamps it.
int nativeTileDpiOf(double scale) {
  final dpi = (scale * 72.0).round();
  if (dpi < 10) return 10;
  if (dpi > 1200) return 1200;
  return dpi;
}

/// The integrity of a channel bitmap: the header names the dimensions of
/// the answer and the exact size of its payload, a truncated or hostile
/// bitmap never reaches the tile cache.
bool nativeTileBitmapOk(Uint8List bytes, int widthPx, int heightPx) {
  if (bytes.length < 54 || bytes[0] != 0x42 || bytes[1] != 0x4D) return false;
  int header32(int offset) => bytes[offset] |
      (bytes[offset + 1] << 8) |
      (bytes[offset + 2] << 16) |
      (bytes[offset + 3] << 24);
  final w = header32(18);
  final h = header32(22);
  if (w < 1 || h < 1 || w != widthPx || h != heightPx) return false;
  final rowBytes = ((w * 3 + 3) ~/ 4) * 4;
  return bytes.length == 54 + rowBytes * h;
}

/* Lot 609: the bottom-up 24-bit bitmap of the native channel lifts
   into the top-down BGRA buffer the stage paints: one pass, the
   alpha rides at 255, the padding of every row of the format walks
   the read. Pure, the test suite walks it without a platform. */
Uint8List bgraFromBmp24(Uint8List bmp, int widthPx, int heightPx) {
  final rowBytes = ((widthPx * 3 + 3) ~/ 4) * 4;
  final out = Uint8List(widthPx * heightPx * 4);
  var o = 0;
  for (var y = heightPx - 1; y >= 0; y--) {
    var s = 54 + y * rowBytes;
    for (var x = 0; x < widthPx; x++) {
      out[o] = bmp[s];
      out[o + 1] = bmp[s + 1];
      out[o + 2] = bmp[s + 2];
      out[o + 3] = 0xFF;
      o += 4;
      s += 3;
    }
  }
  return out;
}

/// Lot 600: the shape check of a native read answer. The ok signal, the
/// kind the answer names and the structure list must all answer, a
/// mismatch with the ask or any other shape is an honest refusal (null),
/// never a guessed structure.
List<dynamic>? nativeReadStructureOf(Map<String, dynamic> raw, String kind) {
  if (raw['ok'] is! bool || raw['ok'] != true) return null;
  if (raw['kind'] != kind) return null;
  final structure = raw[kind];
  return structure is List ? structure : null;
}

/// Lot 601: the shape check of a native text answer. The ok signal, the
/// text kind, the text string and the rects list must all answer, any
/// other shape is an honest refusal ( null ), never a guessed text.
PageTextRaw? nativeReadTextOf(Map<String, dynamic> raw) {
  if (raw['ok'] is! bool || raw['ok'] != true) return null;
  if (raw['kind'] != 'text') return null;
  if (raw['text'] is! String) return null;
  if (raw['rects'] is! List) return null;
  return PageTextRaw.fromMap(raw);
}

/// Lot 602: the shape check of a native search answer. The ok signal,
/// the search kind and the hits list must all answer, every hit walks
/// the domain parse, any other shape is an honest refusal ( null ),
/// never a guessed hit list.
List<SearchHit>? nativeSearchOf(Map<String, dynamic> raw) {
  if (raw['ok'] is! bool || raw['ok'] != true) return null;
  if (raw['kind'] != 'search') return null;
  final hits = raw['hits'];
  if (hits is! List) return null;
  final out = <SearchHit>[];
  for (final h in hits) {
    if (h is Map<String, dynamic>) {
      final s = SearchHit.fromMap(h);
      if (s != null) out.add(s);
    }
  }
  return out;
}

/// Lot 603: the shape check of a native trust scan answer. The ok
/// signal, the docinfo kind and the info map must all answer, every
/// other shape is an honest refusal ( null ), never a guessed scan.
Map<String, dynamic>? nativeDocInfoOf(Map<String, dynamic> raw) {
  if (raw['ok'] is! bool || raw['ok'] != true) return null;
  if (raw['kind'] != 'docinfo') return null;
  final info = raw['info'];
  if (info is! Map<String, dynamic>) return null;
  return info;
}

/// Lot 611: the shape check of a native open answer. The ok signal,
/// the pages kind, the page count and the size of every page must all
/// answer, any other shape is an honest refusal ( null ), never a
/// guessed document.
WorkerDoc? nativeOpenDocOf(Map<String, dynamic> raw, String path) {
  if (raw['ok'] is! bool || raw['ok'] != true) return null;
  if (raw['kind'] != 'pages') return null;
  final pages = raw['pages'];
  if (pages is! int || pages < 0) return null;
  final doc = WorkerDoc.fromMap(<String, dynamic>{
    'path': path,
    'pages': pages,
    'sizes': raw['sizes'],
    'crypt': raw['crypt'],
  });
  if (doc == null || doc.sizes.length != pages) return null;
  return doc;
}

/// Lot 605: the shape check of a native signatures answer. The ok
/// signal, the signatures kind and the verdict list must all answer,
/// every other shape is an honest refusal ( null ), never a guessed
/// list.
List<PdfSignatureInfo>? nativeSignaturesOf(Map<String, dynamic> raw) {
  if (raw['ok'] is! bool || raw['ok'] != true) return null;
  if (raw['kind'] != 'signatures') return null;
  final list = raw['signatures'];
  if (list is! List) return null;
  final out = <PdfSignatureInfo>[];
  for (final e in list) {
    if (e is Map<String, dynamic>) {
      final s = PdfSignatureInfo.fromMap(e);
      if (s != null) out.add(s);
    }
  }
  return out;
}

class _PdfWorkerShard {
  _PdfWorkerShard._(this.process, this.workDir, this.token) {
    Directory('$workDir/in').createSync(recursive: true);
    Directory('$workDir/out').createSync(recursive: true);
  }

  final SandboxedProcess process;
  final String workDir;

  /// The session token of the lot 191: 16 random bytes as hex, it
  /// rides in every file name and is validated in every response.
  final String token;
  int _id = 0;
  int _copyId = 0;
  /* lot 416: the last heartbeat of the sandbox, refreshed by the
     watchdog once a minute ( the sweep of a later pool reads it ) */
  DateTime _aliveAt = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? _timer;
  Timer? _watchdog;

  /* lot 229: the reader of the answers wakes on the events of the
     out/ folder, the poll of the lot 206ter stays the safety net
     of a missed event ( it walks only while calls wait ). A
     refused watch walks the old poll alone, the channel never
     depends on the notifications of one platform. */
  StreamSubscription<FileSystemEvent>? _watch;
  Timer? _safety;
  Timer? _debugRelay;
  bool _watchOk = false;
  bool _passQueued = false;
  /* lot 245: the idle sleep of the shard, the facade walks it */
  bool _idleSleep = false;

  /* lot 206dixseptier: how far the relay read the log of the
     worker, the next pass picks up the new lines */
  int _workerLogLen = 0;
  /* lot 206dixneufier: the same cursor for the two logs of the
     runner of the child, the milestones of the cpp and the stderr
     of the process */
  int _cppLogLen = 0;
  int _errLogLen = 0;
  /* lot 206ter: the poll walks with the work, a dead client never
     wakes again */
  bool _fast = false;
  bool _dead = false;
  /* lot 206vingtdeuxier: the watchdog logs the full confinement
     of the child once per client, the SID of its AppContainer
     rides beside the SDDL of the working folder and the log of
     the run compares the ACE of the DACL with the principal of
     the token */
  bool _confinedLogged = false;
  final Map<int, Completer<Map<String, dynamic>>> _pending = {};

  /// The requests in flight ( lot 230 ): the routing of the pool
  /// reads it to pick its calmest shard for the rail.
  int get pendingCount => _pending.length;

  /// True when the shard holds its copy of the document ( lot
  /// 230 ): the routing never sends a render to a shard that
  /// never opened the file.
  bool hasDoc(String path) => _copies.containsKey(path);

  /// The copies of the opened PDFs ( lot 204 ): the key is the
  /// original path the caller knows, the value the copy inside the
  /// working folder the worker reads. The confinement container of
  /// the worker reads no other user path, the parent hands every
  /// document over as a copy and the worker never learns the
  /// original location.
  final Map<String, String> _copies = {};

  /// Called when the watchdog sees the child leave its confinement
  /// ( lot 191 ): the client is already dead, the caller respawns.
  void Function(String message)? onViolation;

  /// Called when the watchdog sees the child die ( lot 206 ): a
  /// dead worker ( the memory cap of its job, a crash ) is no
  /// escape, the client dies quietly and the caller respawns
  /// without alarming the user.
  void Function()? onDied;

  /// Spawns the worker inside the OS sandbox of the platform. Throws
  /// when no confinement is available ( lot 191, fail closed ): the
  /// caller falls back to the in-process render.
  static Future<_PdfWorkerShard> start() async {
    /* lot 204: the working folder lives inside the profile folder
       of the confinement container, the only place of the user
       profile the child reaches ( the system temp is not one );
       without the container the spawn fails closed and the caller
       falls back to the in-process render */
    /* lot 206quatorzecier: the folder of the container tells its
       story first: a null answer means the channel or the profile
       refused, the spawn below fails closed and every page renders
       in the parent, the run reads it here instead of guessing */
    final container = await containerWorkDir();
    if (container == null) {
      /* lot 206quinzecier: the refusal of the channel rides the log
         with its message, the stage and the code of the native call
         tell the leg that broke */
      renderDebugLog('client start: no container folder '
          '( ${containerWorkDirFailure ?? 'unknown refusal'} ), '
          'the spawn fails closed');
    }
    final basePath = container ?? Directory.systemTemp.path;
    final workDir = await Directory(basePath).createTemp('lestang-render-');
    renderDebugLog('client start: workDir=${workDir.path}');
  /* lot 416: the stamp of a live run, read by the sweep of the next
     pool: a folder without a fresh one belongs to a run that died */
  markSandboxAlive(workDir.path);
    final token = newSessionToken();
    /* lot 191: the working folder is locked to the current user,
       SYSTEM and Administrators before the child starts, a low
       integrity process of another app cannot plant files in it */
    final hardened = await hardenSandboxDir(workDir.path);
    /* lot 206vingtetunier: the hardening tells the run whether the
       DACL of the working folder answered: a false means the child
       may not write a single log inside it and the inherited pipe
       alone carries its words */
    renderDebugLog('client start: hardened=$hardened');
    /* lot 206vingtdeuxier: the SDDL of the working folder answers
       whether the ACE of the container stands in the REAL
       descriptor: the run of the 206vingtetunier saw the child
       refused at the write of its own folder ( code 5 ) while the
       hardening said success, the DACL of the folder here and
       the SID of the token of the child ( the watchdog logs it
       once ) name the broken leg without a guess */
    final acl = await readDirAcl(workDir.path);
    renderDebugLog('client start: acl=${acl ?? 'unreadable'}');
    final profile = SandboxProfile.forCurrent(
        workDir: workDir.path, readDirs: [Directory.current.path]);
    final exe = Platform.resolvedExecutable;
    final proc = await SandboxedProcess.start(
        profile, exe, ['--pdf-worker', workDir.path, token]);
    /* lot 206quatorzecier: a spawn that lands tells its pid, a run
       with a pid and no answer says the child dies at startup */
    renderDebugLog('client start: worker spawned '
        'pid=${proc.pid ?? proc.process?.pid}');
    final client = _PdfWorkerShard._(proc, workDir.path, token);
    /* lot 206ter: the poll of the answers walks with the work: fast
       while calls wait, slow once idle, a laptop sleeps with the
       app. Lot 229: the watch on the out/ folder takes the lead, a
       refused watch falls back on the poll alone */
    client._startWatch();
    /* lot 229: the relay of the worker log walks its own slow
       debug-only timer, an idle client never scans a folder again */
    if (kDebugMode) {
      client._debugRelay = Timer.periodic(
          const Duration(seconds: 2), (_) => client._relayWorkerLog());
    }
    /* lot 191: the watchdog walks the confinement of the child;
       lot 206 shortens the walk to three seconds: a worker that
       dies mid tile comes back before the tiles give up */
    client._watchdog = Timer.periodic(
        const Duration(seconds: 3), (_) => client._checkConfined());
    return client;
  }

  /* lot 206ter: the poll of the answers runs at 20 ms only while
     calls wait, it slows to half a second once the last answer
     landed: the empty scan of an idle worker wakes the machine
     twenty five times less often, the energy of the laptop stays
     with the work */
  void _schedule() {
    if (_dead || _idleSleep) return;
    if (_watchOk) {
      /* lot 229: the watch carries the answers, the poll stays the
         safety net of a missed event: it walks ONLY while calls
         wait, an idle client wakes nothing but the watchdog */
      final want = _pending.isNotEmpty;
      if (want == (_safety?.isActive ?? false)) return;
      _safety?.cancel();
      _safety = null;
      if (want) {
        _safety = Timer.periodic(
            const Duration(milliseconds: 500), (_) => _poll());
      }
      return;
    }
    /* lot 206ter: the poll of the answers runs at 20 ms only while
       calls wait, it slows to half a second once the last answer
       landed: the empty scan of an idle worker wakes the machine
       twenty five times less often, the energy of the laptop stays
       with the work */
    final wantFast = _pending.isNotEmpty;
    if (_timer != null && wantFast == _fast) return;
    _timer?.cancel();
    _fast = wantFast;
    _timer = Timer.periodic(
        Duration(milliseconds: wantFast ? 20 : 500), (_) => _poll());
  }

  /* lot 229: the watch on the out/ folder. The events ride the
     native change notifications of every platform (
     ReadDirectoryChangesW, inotify, FSEvents ), the pass lands
     twenty milliseconds after the first event of a burst: a
     response file is created before its bytes, the debounce gives
     the writer the time to flush and one pass reads the whole
     burst */
  void _startWatch() {
    try {
      _watch = Directory('$workDir/out').watch().listen(
          (_) => _wake(),
          onError: (Object e) => _watchDown(e));
      _watchOk = true;
      renderDebugLog('client start: out watch ok');
    } catch (e) {
      _watchDown(e);
    }
  }

  /* lot 229: a watch that dies never breaks the channel: the
     legacy poll of the lot 206ter walks alone again */
  void _watchDown(Object e) {
    _watchOk = false;
    _watch?.cancel();
    _watch = null;
    renderDebugLog('out watch down: $e, the poll alone carries '
        'the answers');
    _schedule();
  }

  /* lot 245: the idle sleep of the shard: the poll of the answers
     stops and the watchdog slows to thirty seconds, the watch of
     the folder keeps walking ( a late answer still lands, the
     security never sleeps entirely ) */
  void setIdleSleep(bool v) {
    if (_dead || _idleSleep == v) return;
    _idleSleep = v;
    _timer?.cancel();
    _timer = null;
    _safety?.cancel();
    _safety = null;
    _watchdog?.cancel();
    _watchdog = Timer.periodic(
        Duration(seconds: v ? 30 : 3), (_) => _checkConfined());
    if (!v) _schedule();
  }

  /* lot 229: one pass per burst of events, the twenty milliseconds
     debounce keeps the latency of the old poll without its wake */
  void _wake() {
    if (_dead || !_watchOk) return;
    if (_passQueued) return;
    _passQueued = true;
    Timer(const Duration(milliseconds: 20), () {
      _passQueued = false;
      if (_dead) return;
      _poll();
    });
  }

  void _poll() {
    final out = Directory('$workDir/out');
    List<File> files;
    try {
      files = out.listSync().whereType<File>().toList();
    } catch (_) {
      return;
    }
    final prefix = 'res-$token-';
    for (final f in files) {
      try {
        /* lot 191: only the responses of this session are read, a
           planted file is dropped without a look */
        final name = f.path.split(RegExp(r'[\\/]')).last;
        if (!name.startsWith(prefix)) {
          f.deleteSync();
          continue;
        }
        /* lot 229: the sidecar payloads of this session wait for
           their JSON answer, the answer reads and deletes them
           both; a payload whose answer never lands leaves with the
           working folder */
        if (!name.endsWith('.json')) continue;
        final r = parseResponse(f.readAsStringSync());
        f.deleteSync();
        if (r == null || r['token'] != token) continue;
        final id = r['id'];
        if (id is int) {
          /* lot 229: a binary answer names its sidecar file, the
             parent reads the raw bytes with no decode, both files
             leave together */
          if (r['bin'] is String) {
            final p = File('${out.path}/${payloadFileName(token, id)}');
            try {
              r['payload'] =
                  p.existsSync() ? p.readAsBytesSync() : null;
              p.deleteSync();
            } catch (_) {
              /* a payload that never landed answers its error */
              r['payload'] = null;
            }
          }
          /* lot 206trezecier: the answer lands in the debug log
             with the size of its payload ( the jpeg or the raw
             buffer ), a run without its answer tells the worker
             died or never saw the request */
          final p = r['payload'];
          renderDebugLog('answer id=$id ok=${r['ok']}'
              '${p is Uint8List ? ' bytes=${p.length}' : ''}');
          final c = _pending.remove(id);
          c?.complete(r);
        }
      } catch (_) {
        /* a half written response waits the next pass */
      }
    }
    /* lot 206ter: the poll walks with the work after every pass */
    _relayWorkerLog();
    _schedule();
  }

  /* lot 206dixseptier: the worker writes its story inside its
     working folder ( the confined child reaches nothing else ),
     the parent relays every new line of worker-debug.log to the
     debug log of the run: a worker that boots, sees its requests
     and answers tells each step, a worker that stays silent tells
     that its Dart never ran.
     Lot 206dixneufier: the runner of the child owns two logs of
     its own inside the same folder, worker-cpp.log carries the
     milestones of the cpp ( the engine that runs, the plugins
     that register, the pump that starts ) and worker-stderr.log
     carries the stderr of the whole process ( the words of the
     engine and of the Dart VM, the child of an AppContainer owns
     no console ), the parent relays the three files, each with
     its own cursor */
  int _relayFile(String name, String prefix, int from) {
    try {
      final f = File('$workDir/$name');
      if (!f.existsSync()) return from;
      final len = f.lengthSync();
      if (len <= from) return from;
      final raf = f.openSync();
      try {
        raf.setPositionSync(from);
        final bytes = raf.readSync(len - from);
        final text = utf8.decode(bytes, allowMalformed: true);
        for (final l in text.split('\n')) {
          if (l.trim().isNotEmpty) renderDebugLog('$prefix $l');
        }
      } finally {
        raf.closeSync();
      }
      return len;
    } catch (_) {
      /* the relay never breaks the poll */
      return from;
    }
  }

  void _relayWorkerLog() {
    if (!kDebugMode) return;
    _workerLogLen =
        _relayFile('worker-debug.log', 'worker|', _workerLogLen);
    _cppLogLen = _relayFile('worker-cpp.log', 'cpp|', _cppLogLen);
    _errLogLen = _relayFile('worker-stderr.log', 'err|', _errLogLen);
  }

  /// The watchdog of the lot 191: the child must stay inside its
  /// job. The wall itself comes in two shapes: since the lot
  /// 206quinquier the attribute list travels with the startup
  /// info and the child truly wears the AppContainer, and a
  /// container token walks at LOW integrity by design ( the runs
  /// read 0x1000, the banner of the debug log answers
  /// integrity=4096 appContainer=true ): the container is the
  /// wall, the low integrity level stays the spare wall of the
  /// builds without a container. A child inside the container
  /// passes whatever its integrity reads, a child without a
  /// container must stay low. A violation kills it, fails the
  /// pending calls and wakes onViolation.
  Future<void> _checkConfined() async {
    /* lot 416: the heartbeat. The watchdog already walks every three
       seconds ( thirty when the shard sleeps ), the stamp answers to
       the minute alone: a folder idle for half an hour still reads
       alive to the sweep of a pool that starts after it */
    final beat = DateTime.now();
    if (beat.difference(_aliveAt) >= const Duration(minutes: 1)) {
      _aliveAt = beat;
      markSandboxAlive(workDir);
    }
    final pid = process.pid;
    if (pid == null) return; /* spawned through Process.start */
    final r = await checkSpawnedConfined(pid);
    if (r == null) return;
    /* lot 206: a pid the system cannot open is a dead child, not an
       escape: the worker died ( the memory cap of its job killed it
       mid tile, a crash ), the client dies quietly and the caller
       respawns, the snackbar stays for the true violations alone */
    if (r['alive'] != true) {
      onDied?.call();
      await _die();
      return;
    }
    final inJob = r['inJob'] == true;
    final integrity = r['integrity'] is int ? r['integrity'] as int : 0;
    final appContainer = r['appContainer'];
    /* lot 218: the AppContainer token of the child walks at LOW
       integrity by design ( the runs read 0x1000, the banner of
       the debug log says integrity=4096 appContainer=true ), the
       container is the wall and the low integrity level stays
       the spare wall of the builds without a container */
    if (inJob && (appContainer == true || integrity <= 0x1000)) {
      /* lot 206vingtdeuxier: the first pass of the watchdog logs
         the full confinement once, the SID of the AppContainer
         of the child rides with it: the SDDL of the working
         folder ( client start: acl= ) and this SID name a
         mismatched ACE or a missing one, a write refused in the
         working folder ( code 5 ) reads its broken leg in the
         log instead of a guess */
      if (!_confinedLogged) {
        _confinedLogged = true;
        renderDebugLog('worker confined: inJob=$inJob '
            'integrity=$integrity appContainer=$appContainer '
            'containerSid=${r['containerSid'] ?? 'unknown'}');
      }
      return;
    }
    final msg = 'worker pid $pid out of confinement '
        '(inJob=$inJob integrity=$integrity appContainer=$appContainer)';
    onViolation?.call(msg);
    await _die();
  }

  Future<void> _die() async {
    /* lot 206ter: a dead client never wakes its poll again */
    _dead = true;
    _timer?.cancel();
    _watchdog?.cancel();
    /* lot 229: the watch and its safety net die with the client */
    _safety?.cancel();
    _debugRelay?.cancel();
    _watch?.cancel();
    _timer = null;
    _watchdog = null;
    _safety = null;
    _debugRelay = null;
    _watch = null;
    _copies.clear();
    for (final c in _pending.values) {
      c.complete({'ok': false, 'error': 'sandbox violation'});
    }
    _pending.clear();
    /* lot 493: the tail of the design log of the bundle joins the death
       report. The confined worker writes its markers there, next to the
       executable ( worker_death.dart ). render-debug.log is another file:
       the report never writes back into the log it reads. */
    final tail = bundleLogTail();
    if (tail.isNotEmpty) {
      renderDebugLog('worker death: the bundle log tail: $tail');
    }
    await process.kill();
    try {
      Directory(workDir).deleteSync(recursive: true);
    } catch (_) {}
  }

  Future<Map<String, dynamic>> _send(Map<String, dynamic> r,
      {Duration? timeout, String? secret}) {
    final id = ++_id;
    r['id'] = id;
    r['token'] = token;
    /* lot 229: the version of the channel rides every request, a
       worker from a mismatched build answers its error instead of
       a guess */
    r['v'] = channelProtocolVersion;
    /* lot 206trezecier: every render request lands in the debug
       log with its scale and its crop, the send and the answer
       pair by their id */
    /* lot 206quatorzecier: the open and the ping ride the log too,
       the story of a session reads end to end: a run without its
       open says the spawn died before the document, an open without
       its answer says the worker never saw the request */
    final b = StringBuffer('send id=$id cmd=${r['cmd']}');
    if (r['cmd'] == 'render') {
      b.write(' page=${r['page']} scale=${r['scale']}'
          ' crop=${r['crop']} raw=${r['raw']} pri=${r['pri']}'
          ' annots=${r['annots']}');
    }
    renderDebugLog(b.toString());
    final c = Completer<Map<String, dynamic>>();
    _pending[id] = c;
    /* lot 474: the password rides a sidecar of RAW bytes, never the JSON
       of the request. The channel writes its requests to the working
       folder, so a "pass" field kept the plaintext of the document on
       the disk, in a copy of the folder, in the page cache of the
       system. The writer wipes the buffer it encoded, the worker wipes
       the one it read and deletes the file. */
    final secretName = writeOpenSecret('$workDir/in', token, id, secret);
    if (secretName != null) r['passFile'] = secretName;
    File('$workDir/in/${requestFileName(token, id)}')
        .writeAsStringSync(encodeRequest(r));
    /* lot 206ter: a call that waits wakes the fast poll at once */
    _schedule();
    /* lot 370: the open/crypt rides its size aware timeout, the
       other requests keep the seventy seconds of lot 370 */
    return c.future.timeout(timeout ??
        requestTimeoutOf(r['cmd'] is String ? r['cmd'] as String : ''));
  }

  /// Copies one PDF into the working folder ( lot 204 ) and returns
  /// the path the worker reads, null when the file cannot be handed
  /// over. A document already copied keeps its copy, the worker
  /// reads the copy and never the original location.
  /* lot 354: the copy answers its refusal by the code of the
     system, the honest dialog of the screen picks its words */
  (String?, String) _ensureCopy(String path) {
    final existing = _copies[path];
    if (existing != null && File(existing).existsSync()) {
      return (existing, '');
    }
    try {
      final dir = Directory('$workDir/files')..createSync(recursive: true);
      final target = '${dir.path}/doc-${_copyId++}.pdf';
      final tCopy = DateTime.now();
      File(path).copySync(target);
      _copies[path] = target;
      /* lot 462: the copy of a giant file is a cost of its own, the
         run of the 17/12 read a 173 MB file copied blind before the
         parse and the core: the size and the time answer here */
      renderDebugLog('copy of the document: '
          '${(File(target).lengthSync() / 1048576).toStringAsFixed(1)} '
          'MB in ${DateTime.now().difference(tCopy).inMilliseconds} ms');
      return (target, '');
    } catch (e) {
      /* lot 206quatorzecier: a document the sandbox cannot hold
         tells the run why, lot 354: the code of the system names
         the reason */
      final refusal = copyRefusalOf(e);
      renderDebugLog(
          'copy of the document failed ( $refusal ): $e');
      return (null, refusal);
    }
  }

  /// Opens a PDF inside the sandbox, returns its document. The lot
  /// 204 hands the file over as a copy inside the working folder:
  /// the confined worker reads no path outside it. The lot 225
  /// rides the password of the encrypted files: the parent asked
  /// the user once, the worker hands the answer to pdfium, the
  /// password never lands in a log and the dialog stays in the
  /// parent ( the confined worker owns no keyboard ).
  Future<WorkerDoc?> open(String path,
      {String? password, void Function(String reason)? onRefused})
      async {
    /* lot 230: a dead shard answers at once, the sixty seconds
       timeout stays for the mute worker that still lives */
    if (_dead) {
      onRefused?.call('dead');
      return null;
    }
    final (workerPath, copyRefusal) = _ensureCopy(path);
    /* lot 206quatorzecier: a copy that never lands tells the run
       the working folder refused the document */
    if (workerPath == null) {
      /* lot 354: the refusal of the copy answers its reason, the
         honest dialog of the screen picks its words */
      renderDebugLog('open refused ( $copyRefusal ): the copy '
          'into the working folder failed');
      onRefused?.call(copyRefusal);
      return null;
    }
    /* lot 370: the size of the sandbox copy drives the open/crypt
       timeout ( seventy seconds plus one per ten megabytes ) */
    var openBytes = 0;
    try {
      openBytes = File(workerPath).lengthSync();
    } catch (_) {}
    try {
      final r = await _send({
        'cmd': 'open',
        'path': workerPath,
      },
          /* lot 474: the password rides its sidecar; null answers a file
             without a password and the worker walks its empty first
             attempt alone */
          secret: password,
          timeout: requestTimeoutOf('open', fileBytes: openBytes));
      if (r['ok'] != true) {
        /* lot 206quatorzecier: the open that the worker refuses
           tells its error, lot 353: the reason of the worker
           rides along, the parent asks its password dialog
           for a protected document alone */
        final reason = r['reason'];
        final why = reason is String ? reason : 'broken';
        /* lot 429: the reason 'password' is a PROBE, not a refusal:
           the worker answers "the core owns this open, pdfium was not
           asked" the first time it meets a protected file, and the
           parent asks its password dialog. The log says so. */
        renderDebugLog(why == 'password'
            ? 'open probe: a password is needed ($why)'
            : 'open refused: ${r['error']}');
        onRefused?.call(why);
        return null;
      }
      final doc = r['doc'];
      final w = doc is Map<String, dynamic> ? WorkerDoc.fromMap(doc) : null;
      /* lot 206quatorzecier: the open that lands tells its page
         count, a null doc in the answer walks the parent road */
      renderDebugLog('open done: ${w == null
          ? 'no doc in the answer'
          : '${w.pageCount} pages in the worker'}');
      if (w == null) onRefused?.call('broken');
      return w;
    } catch (e) {
      /* lot 206quatorzecier: an open that dies ( the timeout of a
         mute worker ) tells its reason */
      /* lot 370: a timeout on the open/crypt kills the worker for a
         respawn ( the walk respawns the dead shards alone, lot 230 )
         instead of waiting on a stuck child; the parent then falls
         back on the Dart twins of the crypt pass */
      if (e is TimeoutException) {
        renderDebugLog('open timeout ( '
            '${requestTimeoutOf('open', fileBytes: openBytes).inSeconds} '
            's ), killing the worker for a respawn');
        /* lot 462: the shard that dies of a timeout tells the pool,
           which respawns it on its backoff. Without the word the
           client kept _dead and every open answered 'dead' at once
           until the app was restarted ( the run of the 17/12 18:36:
           the two giant files of Foxit killed the front, then every
           file, Siemens - Original included, answered dead ) */
        onDied?.call();
        await _die();
      }
      renderDebugLog('open failed ( timeout or dead worker ): $e');
      onRefused?.call('timeout');
      /* lot 206dixhuitier: the state of the worker log tells the run
         whether the Dart of the child ever started: an absent log
         after a minute is a child that never ran its first line, a
         log with lines is a child stuck deeper */
      renderDebugLog('worker log: ${_workerLogState()}');
      return null;
    }
  }

  /* lot 206dixhuitier: the size of the log of the worker, absent
     when the Dart of the child never wrote its first line.
     Lot 206dixneufier: the three logs of the folder tell their
     state together, the dart log names a child that booted, the
     cpp log names a runner that reached its milestones, the err
     log carries the words of the engine */
  String _workerLogState() {
    String one(String name) {
      try {
        final f = File('$workDir/$name');
        if (!f.existsSync()) return 'absent';
        return '${f.lengthSync()} b';
      } catch (_) {
        return 'unknown';
      }
    }

    return 'dart ${one('worker-debug.log')}, '
        'cpp ${one('worker-cpp.log')}, err ${one('worker-stderr.log')}';
  }

  /// Renders one page to JPEG inside the sandbox, [rotation] is
  /// the number of quarter turns baked into the pixels ( lot 182 ),
  /// [invert] turns the pixels for the night mode ( lot 186 ),
  /// [crop] renders the visible area alone ( lot 206octier ): its
  /// rect in display points ( left, top, width, height, the axes
  /// already swapped by the rotation ), the tile stays the size
  /// of the viewport whatever the zoom says. [annotations] (
  /// lot 329 ) false asks the page without the baked
  /// annotations of the file, the editing view hides the
  /// originals behind its imported marks.
  Future<Uint8List?> renderJpeg(
      String path, int page, double scale,
      {int rotation = 0,
      bool invert = false,
      List<double>? crop,
      bool annotations = true,
      int pri = 0}) async {
    /* lot 230: a dead shard answers at once, the retries of the
       tile road cover the gap of the respawn */
    if (_dead) return null;
    final workerPath = _copies[path];
    if (workerPath == null) return null;
    try {
      final r = await _send(renderCmd(workerPath, page, scale,
          rot: rotation, invert: invert, crop: crop,
          annots: annotations, pri: pri));
      if (r['ok'] != true) {
        /* lot 206trezecier: the refused render ( the worker answered
           its error ) lands in the debug log */
        renderDebugLog('jpeg refused: ${r['error']}');
        return null;
      }
      /* lot 229: the bytes of the tile come raw from the sidecar
         file, no base64 walks the channel anymore */
      final j = r['payload'];
      return j is Uint8List ? j : null;
    } catch (_) {
      /* lot 206trezecier: a request that dies ( the timeout of a
         slow or dead worker ) lands in the debug log */
      renderDebugLog('jpeg failed ( timeout of 70 s or dead worker )');
      return null;
    }
  }

  /// Renders the crop of one page to RAW pixels inside the sandbox
  /// ( lot 206douzecier ): the worker answers the BGRA buffer of
  /// the visible area alone, no encode rides the answer, the tile
  /// lands in seconds even on the debug VM ( the pure Dart JPEG of
  /// a zoomed crop crossed the window of the client ). The base
  /// tiles keep the JPEG road of the lot 181: their small pages
  /// encode in seconds. Lot 609: the annotations flag rides the ask
  /// the way it rides the jpeg road, the stage hides the baked
  /// annotations behind the imported marks of the editor.
  Future<PdfRawTile?> renderRaw(String path, int page, double scale,
      {int rotation = 0, List<double>? crop, bool annotations = true,
      int pri = 0}) async {
    /* lot 230: a dead shard answers at once, the retries of the
       tile road cover the gap of the respawn */
    if (_dead) return null;
    final workerPath = _copies[path];
    if (workerPath == null) return null;
    try {
      final r = await _send(renderCmd(workerPath, page, scale,
          rot: rotation, crop: crop, raw: true,
          annots: annotations, pri: pri));
      if (r['ok'] != true) {
        /* lot 206trezecier: the refused raw render lands in the
           debug log with the error of the worker */
        renderDebugLog('raw refused: ${r['error']}');
        return null;
      }
      /* lot 229: the buffer comes raw from the sidecar file, no
         base64 walks the channel anymore */
      final p = r['payload'];
      final w = r['w'];
      final h = r['h'];
      if (p is! Uint8List || w is! int || h is! int) return null;
      /* lot 229: the integrity of the buffer: a truncated payload
         ( a worker that died mid write ) never reaches the gpu */
      if (p.length != w * h * 4) {
        renderDebugLog('raw refused: ${p.length} bytes for '
            '${w}x$h');
        return null;
      }
      return PdfRawTile(p, w, h);
    } catch (_) {
      /* lot 206trezecier: a raw request that dies ( the timeout of
         a dead worker ) lands in the debug log */
      renderDebugLog('raw failed ( timeout of 70 s or dead worker )');
      return null;
    }
  }

  /// Searches [query] in every page of the document ( lot 186 ):
  /// the hits carry their merged character rects in PDF page
  /// coordinates ( y up ).
  Future<List<SearchHit>> search(String path, String query) async {
    /* lot 230: a dead shard answers at once */
    if (_dead) return const [];
    final workerPath = _copies[path];
    if (workerPath == null) return const [];
    try {
      final r = await _send(searchCmd(workerPath, query));
      if (r['ok'] != true) return const [];
      final hits = r['hits'];
      if (hits is! List) return const [];
      final out = <SearchHit>[];
      for (final h in hits) {
        if (h is Map<String, dynamic>) {
          final s = SearchHit.fromMap(h);
          if (s != null) out.add(s);
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  /// The outline of the document ( lot 186 ), empty when it has none.
  /// The text of one page with the rect of every character ( lot
  /// 235 ): the selection layer of the reader reads it, the rects
  /// stay in PDF page coordinates ( y up ).
  Future<PageTextRaw?> text(String path, int page) async {
    /* lot 230: a dead shard answers at once */
    if (_dead) return null;
    final workerPath = _copies[path];
    if (workerPath == null) return null;
    try {
      final r = await _send(textCmd(workerPath, page));
      if (r['ok'] != true) return null;
      return PageTextRaw.fromMap(r);
    } catch (_) {
      return null;
    }
  }

  /// The signatures of the document ( lot 241 ): the worker reads
  /// the raw file in the sandbox and verifies the /Sig objects
  /// ( digest of the ByteRange, RSA of the CMS, chain, dates ).
  Future<List<PdfSignatureInfo>> signatures(String path,
      {List<String> trusted = const []}) async {
    if (_dead) return const [];
    final workerPath = _copies[path];
    if (workerPath == null) return const [];
    try {
      final r = await _send(signaturesCmd(workerPath, trusted));
      if (r['ok'] != true) return const [];
      final list = r['signatures'];
      if (list is! List) return const [];
      final out = <PdfSignatureInfo>[];
      for (final e in list) {
        if (e is Map<String, dynamic>) {
          final s = PdfSignatureInfo.fromMap(e);
          if (s != null) out.add(s);
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  /// The outline of the document ( lot 186 ), empty when it has none.
  Future<List<OutlineNode>> outline(String path) async {
    /* lot 230: a dead shard answers at once */
    if (_dead) return const [];
    final workerPath = _copies[path];
    if (workerPath == null) return const [];
    try {
      final r = await _send(outlineCmd(workerPath));
      if (r['ok'] != true) return const [];
      return outlineFromWorker(r['outline']);
    } catch (_) {
      return const [];
    }
  }

  /// The links of the document ( lot 186 ): rects in PDF page
  /// coordinates ( y up ), either an url or a destination page.
  Future<List<PageLink>> links(String path) async {
    /* lot 230: a dead shard answers at once */
    if (_dead) return const [];
    final workerPath = _copies[path];
    if (workerPath == null) return const [];
    try {
      final r = await _send(linksCmd(workerPath));
      if (r['ok'] != true) return const [];
      return linksFromWorker(r['links']);
    } catch (_) {
      return const [];
    }
  }

  /// The raw trust information of the document ( lot 187 ), the
  /// domain of pdf_docinfo parses the map.
  Future<Map<String, dynamic>?> docInfoRaw(String path) async {
    /* lot 230: a dead shard answers at once */
    if (_dead) return null;
    final workerPath = _copies[path];
    if (workerPath == null) return null;
    try {
      final r = await _send(docInfoCmd(workerPath));
      if (r['ok'] != true) return null;
      final m = r['info'];
      return m is Map<String, dynamic> ? m : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> closeDoc(String path) async {
    /* lot 204: the copy of the document leaves with the handle */
    final workerPath = _copies.remove(path);
    if (workerPath != null) {
      try {
        File(workerPath).deleteSync();
      } catch (_) {}
    }
    try {
      await _send({'cmd': 'close', 'path': workerPath ?? path});
    } catch (_) {}
  }

  Future<void> dispose() async {
    /* lot 229: a client that watches its folder owns no poll timer,
       the watch alone tells a live client */
    if (_timer == null &&
        _watchdog == null &&
        _watch == null &&
        _safety == null) {
      return;
    }
    await _die();
  }
}

/* lot 230: the facade of the pool. The screen talks to ONE client,
   the pool stays its implementation detail: the api keeps the
   shape of the client before ( the screen never learns the
   shards exist ). The page on stage ( pri 0 and pri 1 ) and every
   read of the user ( the search, the outline, the links, the
   trust panel ) walk the FRONT shard, their renders never queue
   behind a thumbnail; the rail ( pri 2 ) walks the calmest shard
   that holds the document, so the pool of processes answers what
   pdfium alone cannot: one thread per document, several
    documents and several renders at once.
    Lot 418: the shards behind open a document ON DEMAND. They used to
    open their own copy the moment the front landed the open: three
    copies of every document on the disk, three parses of pdfium, three
    crypt reports, for a rail that may never ask a single thumbnail. The
    shard the routing hands work opens the document itself, with the
    password the front kept, and the flights of the same document share
    one open.
    Lot 601: on macOS the asks the native channel serves ( the tiles
    since lot 598, the structure reads since lot 600, the page text
    since lot 601 ) never reach the pool, the shards answer the
    reads the channel does not serve yet.
    Lot 602: the search joins the served asks. Lot 603: the trust
    scan joins them too, the shards answer signatures alone on
    macOS. Lot 605: the signatures join them too, the shards answer
    no read on macOS. Lot 611: the open walks the native door too,
    the pool leaves macOS entirely, the shards of Windows and Linux
    answer the platform alone. */
class PdfRenderClient {
  PdfRenderClient._(this._shards);

  final List<_PdfWorkerShard> _shards;

  /// The shard of the page on stage and of the reads: index 0,
  /// the first spawned and the only one the spawn fails closed on.
  static const int _front = 0;

  /// Called when a shard leaves its confinement ( lot 191 ): the
  /// screen walks its proven road, it disposes the whole pool.
  void Function(String message)? onViolation;

  /// Called when the FRONT shard gave up its respawns ( lot 230 ):
  /// the screen walks its proven heavy road ( dispose, fallback ).
  /// The deaths the pool absorbs alone never wake it.
  void Function()? onDied;

  /// The registry of the open documents ( lot 230 ): every shard
  /// holds its own copy, the facade hands the passwords back to a
  /// respawned shard without asking the user twice ( the stance
  /// of the lot 225: the memory alone, nothing on the disk ).
  final Set<String> _openPaths = {};
  final Map<String, String> _passwords = {};

  /* lot 418: the lazy opens. The shards behind the front open a
     document the first time the routing hands them work, and the asks
     of the same document share one open: the rail sends ten thumbnails
     at once, the document opens once */
  final Map<int, Map<String, Future<bool>>> _lazyOpens = {};

  /// The tile cache of the pool ( lot 231 ): the tiles of the
  /// pages the user just saw stay in memory, the scroll back
  /// lands without a worker round trip. The budget walks the
  /// ram of the machine, the LRU keeps the newest tiles.
  TileLru? _tiles;

  /* lot 463: the queue of the tiles. At most one ask per shard walks
     at once and the highest priority leaves first, so the page on
     stage passes the thumbnails of the rail and the pages a travel
     crossed instead of queueing behind them.
     Lot 611: macOS owns no shard any more, the native channel answers
     the tile asks of the platform and the queue keeps its priority
     order with the lanes of a small pool, a queue of zero lanes would
     answer no ask at all. */
  late final _TileQueue _tileQueue =
      _TileQueue(_shards.isEmpty ? 2 : _shards.length);

  /* lot 231: the single flight of the tiles: the scroll asks the
     same page many times inside its debounce, the first flight
     owns the road and the callers behind it share its answer */
  final Map<String, Future<Uint8List?>> _jpegFlights = {};
  final Map<String, Future<PdfRawTile?>> _rawFlights = {};

  /// The page counts of the open documents ( lot 231 ): the
  /// prefetch of the neighbours reads them.
  final Map<String, int> _pageCounts = {};

  /* lot 242, lot 610: the power budgets of the session ( the
     profile of the machine alone ): the prefetch reads them */
  PowerBudgets _budgets = budgetsFor(MachineTier.standard, null, 2);

  /* lot 244: the memory watch of the pool: a timer reads the free
     ram of the machine every five seconds, a machine under
     pressure trims the tile cache at once */
  Timer? _memoryWatch;

  /* lot 230: the internal respawn. A shard that dies comes back
     alone behind the policy of the lot 218 ( the backoff walks
     1, 2, 4, 8 then 30 s ), the facade re-opens its documents,
     the user never sees the seam: the tiles of the page on stage
     retry behind their own clock and land once the shard lives */
  final Map<int, RespawnPolicy> _policies = {};
  final Set<int> _deadShards = {};

  /* lot 230: the shards that gave up their respawns stay out of
     the routing forever, the pool walks short behind them */
  final Set<int> _gaveUpShards = {};
  Timer? _respawnWalk;
  bool _disposed = false;
  bool _frontGaveUp = false;

  /* lot 245: the idle walk of the pool: no document open since
     five minutes and the poll of the answers sleeps */
  Timer? _idleWalk;
  /// The last sweep of the sandbox folders ( lot 430 ).
  DateTime? _lastSweep;
  /* Lot 611: the base folder of the sweep on macOS, the folder the
     spawn of the retired pool used to walk ( the container folder or
     the system temp ); the pool reads the parent of the workDir of
     its front shard instead. */
  String? _nativeSweepBase;
  bool _idleSleeping = false;
  DateTime _lastActivity = DateTime.now();

  /* lot 242: the budget of the tile cache moved to the pure
     machine_profile.dart ( tileBudgetFor ), the session reads
     its PowerBudgets in _budgets */

  /* lot 231: the key of a tile walks its full signature, the
     rotation, the invert, the scale at a thousandth and the
     crop: two asks of the same page share their tile */
  /* lot 329: the key of a tile walks its bare ask too, the
     bare pages of the editor and the annotated pages of the
     reader never share a bitmap */
  static String _tileKey(String path, int page, double scale,
      {int rotation = 0,
      bool invert = false,
      List<double>? crop,
      bool annotations = true}) {
    final c = crop == null
        ? 'full'
        : [for (final v in crop) v.toStringAsFixed(2)].join(',');
    return '$path|$page|$rotation|$invert|'
        '${(scale * 1000).round()}|$c|$annotations';
  }

  static Future<_PdfWorkerShard?> _tryStart(int i) async {
    try {
      return await _PdfWorkerShard.start();
    } catch (e) {
      renderDebugLog('pool: shard $i refused: $e');
      return null;
    }
  }

  /// Spawns the pool. The front shard spawns first and fails closed
  /// like the client before it ( lot 191 ): without a confinement
  /// the screen walks the in-process render and never learns the
  /// pool exists. The shards behind spawn in parallel, a refused
  /// one walks the pool short: the machine of two cores asks
  /// nothing it cannot hold and the front carries the tiles alone.
  static Future<PdfRenderClient> start() async {
    /* Lot 611: on macOS the pool is RETIRED. The open, the tiles and
       every read walk the supervised native channel ( the render
       since lot 598, the reads since lot 600, the open here ), so
       the start spawns no shard, copies no sandbox document and
       starts no sandbox-exec: the budgets, the tile cache, the
       memory watch and the idle walk stay, the folders of the runs
       that died keep their sweep. Windows and Linux keep their
       confined pool below. */
    if (Platform.isMacOS) {
      final ram = await machineRamMb();
      final tier = machineTierOf(ram, Platform.numberOfProcessors);
      final batt = await batteryInfo();
      final onBattery = batt != null
          ? !batt.charging
          : await powerSource() == PowerSource.battery;
      var budgets = budgetsFor(tier, ram,
          poolSizeFor(Platform.numberOfProcessors));
      if (onBattery && budgets.prefetch) {
        budgets = budgets.copyWith(prefetch: false);
      }
      final client = PdfRenderClient._(const []);
      client._budgets = budgets;
      client._tiles = TileLru(budgetBytes: budgets.tileBudgetBytes);
      client._nativeSweepBase =
          await containerWorkDir() ?? Directory.systemTemp.path;
      /* lot 416, lot 417, lot 430: the sweep of the folders of the
         runs that died keeps walking: the freshness of the stamp
         guards the live runs of the other workers ( image, OCR,
         network ), a folder without a fresh stamp belongs to a run
         that died. */
      unawaited(sweepDeadSandboxDirs(
        basePath: client._nativeSweepBase!,
        keep: const {},
        log: renderDebugLog,
      ));
      client._lastSweep = DateTime.now();
      renderDebugLog('pool start: macOS owns no shard any more, the '
          'native channel answers the PDF');
      renderDebugLog('machine profile: tier=$tier '
          'ram=${ram ?? 'null'}MB batt=${batt?.level} '
          'battery=$onBattery '
          'pool=0 tile=${budgets.tileBudgetBytes} '
          'prefetch=${budgets.prefetch}');
      client._startMemoryWatch();
      client._startIdleWalk();
      renderStats.update(
          poolSize: 0, tileBudgetBytes: budgets.tileBudgetBytes);
      return client;
    }
    final front = await _PdfWorkerShard.start();
    /* lot 242, lot 610: the profile of the machine decides the pool,
       the cache and the prefetch, a laptop on battery skips the
       prefetch whatever the profile says */
    final ram = await machineRamMb();
    final tier = machineTierOf(ram, Platform.numberOfProcessors);
    final batt = await batteryInfo();
    final onBattery = batt != null
        ? !batt.charging
        : await powerSource() == PowerSource.battery;
    var budgets = budgetsFor(tier, ram,
        poolSizeFor(Platform.numberOfProcessors));
    if (onBattery && budgets.prefetch) {
      budgets = budgets.copyWith(prefetch: false);
    }
    final size = budgets.poolSize;
    final shards = <_PdfWorkerShard>[front];
    if (size > 1) {
      final rest = [for (var i = 1; i < size; i++) _tryStart(i)];
      shards.addAll(
          (await Future.wait(rest)).whereType<_PdfWorkerShard>());
    }
    final client = PdfRenderClient._(shards);
    /* lot 293: the status bar counts the worker processes too, a
       pool of shards is as many workers as it holds */
    AppWorkers.processes += shards.length;
    /* lot 231 + 242: the budget of the tile cache walks the
       profile of the machine */
    client._budgets = budgets;
    client._tiles = TileLru(budgetBytes: budgets.tileBudgetBytes);
    for (var i = 0; i < shards.length; i++) {
      client._wire(shards[i], i);
    }
    /* lot 416: the folders of the runs that died are swept once, at the
       start of the pool, in the background: a killed run left its folder
       and the CLEAR copies of the documents of that run inside it ( the
       measurement of the 15/12: 181 folders, 460 copies, 5.8 GB ). The
       folders of the shards that just started are never touched, and a
       folder with a fresh stamp is a live run of another window.
        lot 417: the folders of the network worker ( lestang-net- ) ride
        the same sweep. */
    unawaited(sweepDeadSandboxDirs(
      basePath: Directory(shards.first.workDir).parent.path,
      keep: {for (final s in shards) s.workDir},
      log: renderDebugLog,
    ));
    /* lot 430: the sweep of the start counts as the sweep of the hour,
       the idle walk takes the next one an hour later */
    client._lastSweep = DateTime.now();
    renderDebugLog('pool start: ${shards.length} shard(s) for '
        '${Platform.numberOfProcessors} cores');
    renderDebugLog('pool: ${shards.length - 1} shard(s) behind, the '
        'document opens on demand');
    renderDebugLog('machine profile: tier=$tier '
        'ram=${ram ?? 'null'}MB batt=${batt?.level} '
        'battery=$onBattery '
        'pool=$size tile=${budgets.tileBudgetBytes} '
        'prefetch=${budgets.prefetch}');
    client._startMemoryWatch();
    client._startIdleWalk();
    renderStats.update(
        poolSize: shards.length,
        tileBudgetBytes: budgets.tileBudgetBytes);
    return client;
  }

  /* lot 244: the memory watch of the pool: every five seconds the
     free ram of the machine reads, a machine under pressure trims
     the tile cache at once, the design log tells every trim */
  void _startMemoryWatch() {
    _memoryWatch?.cancel();
    _memoryWatch = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_disposed) return;
      _checkMemory();
    });
  }

  void _checkMemory() {
    final m = systemMemory();
    renderStats.update(tilesBytes: _tiles?.totalBytes ?? 0);
    if (m == null) return;
    final want = tileBudgetUnderPressure(
        _budgets.tileBudgetBytes, m.availableBytes, m.totalBytes);
    final held = _tiles?.totalBytes ?? 0;
    if (want >= held) return;
    _tiles?.trimTo(want);
    designDebugLog('memory watch: '
        '${memoryLabel(m.availableBytes)} free, tile cache '
        '$held -> ${_tiles?.totalBytes ?? 0} bytes');
    renderStats.update(tilesBytes: _tiles?.totalBytes ?? 0);
  }

  /* lot 245: the idle walk: every thirty seconds the pool checks
     whether every document closed long ago; then the poll of the
     answers sleeps on every shard and the memory watch pauses,
     the machine rests with the app */
  void _startIdleWalk() {
    _idleWalk?.cancel();
    _idleWalk = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_disposed) return;
      _checkIdle();
      /* lot 430: the sweep is not bound to the start of the pool */
      _sweepIfDue();
      /* lot 247: the idle pool walks its disk too: the sandbox
         folders that crossed the cap prune their stale answers */
      if (_idleSleeping) unawaited(_diskWalk());
    });
  }

  /* lot 430: one sweep per hour, riding the idle walk of the lot 245:
     a session that lasts hours takes the folders of the runs that died
     meanwhile, so a killed run of this morning leaves without waiting
     the next start of the app ( and without leaning on its 30 minutes
     alone ). The folders of the live shards never leave, and the
     families of the sweep are the ones of kSandboxFolderPrefixes. */
  void _sweepIfDue() {
    final now = DateTime.now();
    final last = _lastSweep;
    if (last != null && now.difference(last) < const Duration(hours: 1)) {
      return;
    }
    _lastSweep = now;
    final String sweepBasePath = _shards.isNotEmpty
        ? Directory(_shards.first.workDir).parent.path
        : (_nativeSweepBase ?? Directory.systemTemp.path);
    unawaited(sweepDeadSandboxDirs(
      basePath: sweepBasePath,
      keep: {for (final s in _shards) s.workDir},
      log: renderDebugLog,
    ));
  }

  /* lot 247: the disk walk of the idle pool: the sandbox folders
     grow with the tiles, above the cap the stale answers prune
     and the security log keeps the event ( the prune walks the
     idle pool alone, a pending answer never dies ) */
  Future<void> _diskWalk() async {
    var total = 0;
    for (final s in _shards) {
      total += await dirSizeBytes(s.workDir);
    }
    renderStats.update(sandboxBytes: total);
    if (total <= kSandboxWarnBytes) return;
    var freed = 0;
    for (final s in _shards) {
      freed += await pruneStaleFiles(
          '${s.workDir}/out', const Duration(minutes: 10));
      freed += await pruneStaleFiles(
          '${s.workDir}/in', const Duration(minutes: 10));
    }
    final after = total - freed;
    securityLog('sandbox folders ${memoryLabel(total)} -> '
        '${memoryLabel(after < 0 ? 0 : after)}, pruned '
        '${memoryLabel(freed)} of stale answers');
    designDebugLog('disk walk: sandbox ${memoryLabel(total)}, '
        'pruned ${memoryLabel(freed)}');
    renderStats.update(sandboxBytes: after < 0 ? 0 : after);
  }

  void _checkIdle() {
    final due = idleSleepDue(
        anyOpen: _openPaths.isNotEmpty,
        lastActivity: _lastActivity,
        now: DateTime.now());
    if (due == _idleSleeping) return;
    _idleSleeping = due;
    for (final s in _shards) {
      s.setIdleSleep(due);
    }
    if (due) {
      _memoryWatch?.cancel();
      _memoryWatch = null;
    } else {
      _startMemoryWatch();
    }
    designDebugLog('idle walk: sleeping=$due '
        'open=${_openPaths.length}');
  }

  void _wire(_PdfWorkerShard s, int i) {
    s.onViolation = (m) => onViolation?.call(m);
    s.onDied = () => _shardDied(i);
  }

  /// The process of the front shard ( lot 230 ): the diagnostics
  /// of the run read the worker that owns the page on stage. Lot 611:
  /// macOS owns no shard any more, the retired pool answers the
  /// honest refusal of the getter, never a crash of an empty list.
  SandboxedProcess get process {
    if (_shards.isEmpty) {
      throw StateError('the macOS client owns no worker process');
    }
    return _shards[_front].process;
  }

  /// Opens a PDF on the FRONT shard, which answers the caller ( lot
  /// 230 ). The shards behind open their own copy on demand ( lot
  /// 418 ): a shard that refuses answers nothing, the routing skips
  /// it and the front carries the tiles alone until it comes back.
  /// Lot 611: on macOS the open rides the pages kind of the native
  /// read door instead, the pool owns no shard on the platform.
  Future<WorkerDoc?> open(String path,
      {String? password, void Function(String reason)? onRefused})
      async {
    /* lot 245: an open wakes the sleeping pool at once */
    _lastActivity = DateTime.now();
    if (_idleSleeping) {
      _idleSleeping = false;
      for (final s in _shards) {
        s.setIdleSleep(false);
      }
      _startMemoryWatch();
    }
    /* Lot 611: on macOS the open walks the native channel, the pages
       kind of the read role answers the page count, the sizes and
       the crypt report of the document; the confined pool answers
       the open of Windows and Linux below. */
    if (Platform.isMacOS) {
      final nativeDoc = await _openNative(path,
          password: password, onRefused: onRefused);
      if (nativeDoc == null) return null;
      _openPaths.add(path);
      _pageCounts[path] = nativeDoc.pageCount;
      if (password != null && password.isNotEmpty) {
        _passwords[path] = password;
      }
      return nativeDoc;
    }
    final w = await _shards[_front].open(path,
        password: password, onRefused: onRefused);
    if (w == null) return null;
    _openPaths.add(path);
    _pageCounts[path] = w.pageCount;
    if (password != null && password.isNotEmpty) {
      _passwords[path] = password;
    }
    /* lot 418: the shards behind open the document ON DEMAND, not
       here. The pool used to open its own copy on every shard the moment
       the front landed the open: three copies of the same file on the
       disk, three parses of pdfium, three crypt reports per open, for a
       rail that may never ask a thumbnail. The routing hands a shard its
       first work, the shard opens the document then, once.
       lot 429: the count of the shards says once per pool, at its
       start, not once per document ( 25 identical lines in one
       session ). */
    return w;
  }

  /* lot 230: the routing. The pure decision walks
     pdf_pool_policy.dart, the facade feeds it the live state of
     the pool. Nothing eligible ( the respawn of the front walks )
     answers the front: it fails its render at once, the retries
     of the tile road cover the gap. */
  int _shardFor(String path, int pri) {
    final pick = pickShard(
      front: _front,
      pri: pri,
      hasDoc: [for (final s in _shards) s.hasDoc(path)],
      dead: [
        for (var i = 0; i < _shards.length; i++)
          _deadShards.contains(i) || _gaveUpShards.contains(i)
      ],
      pending: [for (final s in _shards) s.pendingCount],
      /* lot 418: a live shard that does not hold the document may open
         it on demand, the routing may therefore send it work */
      able: [
        for (var i = 0; i < _shards.length; i++)
          !_deadShards.contains(i) && !_gaveUpShards.contains(i)
      ],
    );
    return pick >= 0 ? pick : _front;
  }

  /* lot 418: the lazy open of one shard. A shard that never opened the
     document holds neither the copy nor the handle, and its render
     answers null at once ( the guard of renderJpeg ); the routing may
     still hand it work, so it opens the document first, with the
     password the front kept ( the stance of the lot 225: the memory
     alone, nothing on the disk ). One flight per shard and document. */
  Future<bool> _ensureShardDoc(int i, String path) async {
    if (i < 0 || i >= _shards.length) return false;
    final s = _shards[i];
    if (s.hasDoc(path)) return true;
    if (_deadShards.contains(i) || _gaveUpShards.contains(i)) {
      return false;
    }
    final byPath =
        _lazyOpens.putIfAbsent(i, () => <String, Future<bool>>{});
    final flight = byPath[path];
    if (flight != null) return flight;
    final f = s.open(path, password: _passwords[path]).then((w) {
      if (w == null) {
        renderDebugLog('pool: shard $i refused the lazy open of the '
            'document, the front carries the work');
        return false;
      }
      /* the document closed while its open was in the air: the handle
         leaves at once, an open never outlives its tab */
      if (!_openPaths.contains(path)) {
        unawaited(s.closeDoc(path));
        return false;
      }
      renderDebugLog('pool: shard $i opened the document on demand');
      return true;
    });
    byPath[path] = f;
    unawaited(f.whenComplete(() {
      if (identical(byPath[path], f)) byPath.remove(path);
    }));
    return f;
  }

  /* lot 418: the shard of one render, its document opened first. A
     shard that cannot open it ( dead, refused ) leaves the work to the
     front, which holds the document: a hole in the rail is worse than
     a tile paid on the front. */
  Future<_PdfWorkerShard> _shardReady(int i, String path) async {
    if (await _ensureShardDoc(i, path)) return _shards[i];
    if (i != _front && await _ensureShardDoc(_front, path)) {
      return _shards[_front];
    }
    return _shards[i];
  }

  /// Renders one page to JPEG, the routing of the pool answers
  /// the shard ( the signature keeps the one of the client
  /// before, the screen never changes ).
  Future<Uint8List?> renderJpeg(
      String path, int page, double scale,
      {int rotation = 0,
      bool invert = false,
      List<double>? crop,
      bool annotations = true,
      int pri = 0}) async {
    /* lot 231: the cache answers the tile of a page the user
       just saw without a worker round trip, the single flight
       folds the asks of the same tile inside one request */
    final key = _tileKey(path, page, scale,
        rotation: rotation, invert: invert, crop: crop,
        annotations: annotations);
    final cached = _tiles?.get(key);
    if (cached != null) return Future.value(cached);
    final flight = _jpegFlights[key];
    if (flight != null) return flight;
    final f = _renderJpegSlow(path, page, scale,
        rotation: rotation, invert: invert, crop: crop,
        annotations: annotations, pri: pri, key: key);
    _jpegFlights[key] = f;
    unawaited(f.whenComplete(() => _jpegFlights.remove(key)));
    return f;
  }

  /* lot 231: the road behind the cache: the shard renders, the
     tile lands in the cache and the neighbours of the stage
     walk their prefetch behind it */
  Future<Uint8List?> _renderJpegSlow(String path, int page,
      double scale,
      {int rotation = 0,
      bool invert = false,
      List<double>? crop,
      bool annotations = true,
      int pri = 0,
      required String key}) async {
    /* lot 463: the ask takes its place in the queue of the tiles */
    final t = await _tileQueue.run<Uint8List?>(pri, () async {
      /* Lot 598: on macOS the tiles ride the native channel of lot 597.
         The ObjC++ door owns the PowerBox bookmark and the supervised
         XPC job, the answer is the bitmap of the pinned pdfium itself.
         A refusal is a refusal: no shard and no in-process render walk
         behind the channel. Lot 599: the opening secret of a
         password-open document rides the ask with the tile, the
         supervised job opens the document itself, so the confined pool
         renders no tile on macOS anymore; it keeps the reads the
         channel does not serve yet ( lot 600 walks the outline and
         the links to the native door, lot 601 walks the page text,
         lot 602 walks the search ). */
      if (Platform.isMacOS) {
        if (!nativeTileRouteFits(
            rotation: rotation, invert: invert, crop: crop)) {
          renderDebugLog('native tile refused: the ask carries a shape '
              'the channel route does not serve');
          return null;
        }
        return _renderJpegNative(path, page, scale,
            annotations: annotations, password: _passwords[path]);
      }
      final s = await _shardReady(_shardFor(path, pri), path);
      return s.renderJpeg(path, page, scale,
          rotation: rotation, invert: invert, crop: crop,
          annotations: annotations, pri: pri);
    });
    if (t != null) _tiles?.put(key, t);
    /* lot 231: the prefetch walks ONLY behind the page on stage
       ( pri 0, the whole page ): the neighbours ride at pri 1
       and never steal the road of the user */
    if (t != null && pri == 0 && crop == null && _budgets.prefetch) {
      final count = _pageCounts[path];
      if (count != null) {
        for (final n in prefetchNeighbours(page, count)) {
          final k = _tileKey(path, n, scale,
              rotation: rotation, invert: invert,
              annotations: annotations);
          if (_tiles?.get(k) != null) continue;
          if (_jpegFlights.containsKey(k)) continue;
          final f = _renderJpegSlow(path, n, scale,
              rotation: rotation, invert: invert,
              annotations: annotations, pri: 1, key: k);
          _jpegFlights[k] = f;
          unawaited(
              f.whenComplete(() => _jpegFlights.remove(k)));
        }
      }
    }
    return t;
  }

  /* Lot 598: the native channel tile of macOS. The ask walks the
     macos_worker door of lot 597 with the validated page, dpi and
     annotations params, the channel answers the bitmap bytes of the
     supervised render. The bytes are the plain 24-bit bitmap of the
     render core: the image cache of the framework decodes it natively,
     the OCR worker reads it through its auto-detect decoder and the
     image conversion core knows its header, no encode ever rides the
     route. The integrity check pins the header against the measured
     answer of the job, a hostile or truncated bitmap never reaches the
     tile cache. Lot 599: the stored secret of a password-open document
     rides the ask, the supervised job opens the document itself. */
  Future<Uint8List?> _renderJpegNative(String path, int page, double scale,
      {required bool annotations, String? password}) async {
    final dpi = nativeTileDpiOf(scale);
    final r = await renderPdfPage(MacosWorkerRenderRequest(
        path: path, page: page, dpi: dpi, annotations: annotations,
        password: password));
    if (!r.ok || r.bytes == null || r.bytes!.isEmpty) {
      renderDebugLog('native tile refused ( ${r.errorCode} ): ${r.message}');
      return null;
    }
    final bytes = Uint8List.fromList(r.bytes!);
    if (!nativeTileBitmapOk(bytes, r.widthPx, r.heightPx)) {
      renderDebugLog('native tile refused: the bitmap header does not '
          'match the measured answer ( ${bytes.length} bytes for '
          '${r.widthPx}x${r.heightPx} )');
      return null;
    }
    return bytes;
  }

  /* Lot 609: the native raw tile of macOS. The visible road of the
     stage ( ADR 0017 ) asks the crop of the window at the dpi of the
     physical scale: the ask rides the same channel door as the jpeg
     tiles of lot 598, the channel answers the bottom-up 24-bit bitmap
     of the pinned pdfium and the facade lifts it into the top-down
     BGRA buffer the stage paints. The integrity check pins the
     header against the measured answer of the job, a hostile or
     truncated bitmap never reaches the stage. A refusal of the
     channel is a refusal: no shard and no in-process render walk
     behind it, exactly like the jpeg door. */
  Future<PdfRawTile?> _renderRawNative(String path, int page,
      double scale,
      {required List<double>? crop, required bool annotations,
      String? password}) async {
    final dpi = nativeTileDpiOf(scale);
    final r = await renderPdfPage(MacosWorkerRenderRequest(
        path: path, page: page, dpi: dpi, annotations: annotations,
        crop: crop, password: password));
    if (!r.ok || r.bytes == null || r.bytes!.isEmpty) {
      renderDebugLog('native raw refused ( ${r.errorCode} ): '
          '${r.message}');
      return null;
    }
    final bytes = Uint8List.fromList(r.bytes!);
    if (!nativeTileBitmapOk(bytes, r.widthPx, r.heightPx)) {
      renderDebugLog('native raw refused: the bitmap header does not '
          'match the measured answer ( ${bytes.length} bytes for '
          '${r.widthPx}x${r.heightPx} )');
      return null;
    }
    return PdfRawTile(bgraFromBmp24(bytes, r.widthPx, r.heightPx),
        r.widthPx, r.heightPx);
  }

  /* Lot 600: the native channel structure read of macOS. The ask walks
     the macos_worker door with the kind of the read and the stored
     secret of the document, the answer walks the shape check then the
     pure parser of the domain. A refusal of the channel is a refusal:
     the honest answer of a read is the empty structure, exactly the
     one the confined pool answers when its own door refuses. */
  Future<List<T>> _readNative<T>(String path, String kind,
      List<T> Function(dynamic) parse) async {
    final r = await readPdfStructure(MacosWorkerReadRequest(
        path: path, kind: kind, password: _passwords[path]));
    final structure = nativeReadStructureOf(r.raw, kind);
    if (structure == null) {
      renderDebugLog('native read refused ( ${r.errorCode} ): '
          '${r.message}');
      return const [];
    }
    return parse(structure);
  }

  /* Lot 601: the native channel text read of macOS. The ask walks
     the same macos_worker door with the page of the read and the
     stored secret of the document, the answer walks the shape check
     then the pure parser of the domain. A refusal of the channel is
     a refusal: the honest answer of a text read is null, exactly
     the one the confined pool answers when its own door refuses. */
  Future<PageTextRaw?> _readTextNative(String path, int page) async {
    final r = await readPdfStructure(MacosWorkerReadRequest(
        path: path, kind: 'text', page: page,
        password: _passwords[path]));
    final text = nativeReadTextOf(r.raw);
    if (text == null) {
      renderDebugLog('native text refused ( ${r.errorCode} ): '
          '${r.message}');
      return null;
    }
    return text;
  }

  /* Lot 602: the native channel search of macOS. The ask walks the
     same macos_worker door with the query of the search and the
     stored secret of the document, the answer walks the shape check
     then the pure parser of the domain. A refusal of the channel is
     a refusal: the honest answer of a search is the empty hit list,
     exactly the one the confined pool answers when its own door
     refuses. */
  Future<List<SearchHit>> _searchNative(String path, String query) async {
    final r = await readPdfStructure(MacosWorkerReadRequest(
        path: path, kind: 'search', query: query,
        password: _passwords[path]));
    final hits = nativeSearchOf(r.raw);
    if (hits == null) {
      renderDebugLog('native search refused ( ${r.errorCode} ): '
          '${r.message}');
      return const [];
    }
    return hits;
  }

  /* Lot 603: the native channel trust scan of macOS. The ask walks
     the same macos_worker door with the stored secret of the
     document, the answer walks the shape check then the panel parses
     the map. A refusal of the channel is a refusal: the honest
     answer of the trust scan is the null the confined pool answers
     when its own door refuses. */
  Future<Map<String, dynamic>?> _docInfoNative(String path) async {
    final r = await readPdfStructure(MacosWorkerReadRequest(
        path: path, kind: 'docinfo',
        password: _passwords[path]));
    final info = nativeDocInfoOf(r.raw);
    if (info == null) {
      renderDebugLog('native docinfo refused ( ${r.errorCode} ): '
          '${r.message}');
      return null;
    }
    return info;
  }

  /* Lot 605: the native channel signatures of macOS. The ask walks
     the same macos_worker door with the trusted fingerprints of the
     verification panel, the answer walks the shape check then the
     panel parses the verdicts. A refusal of the channel is a
     refusal: the honest answer of the route is the empty list the
     raw walk of the file answers when it finds no signature. */
  Future<List<PdfSignatureInfo>> _signaturesNative(String path,
      {List<String> trusted = const []}) async {
    final r = await readPdfStructure(MacosWorkerReadRequest(
        path: path, kind: 'signatures',
        trusted: trusted.isEmpty ? null : trusted,
        password: _passwords[path]));
    final list = nativeSignaturesOf(r.raw);
    if (list == null) {
      renderDebugLog('native signatures refused ( ${r.errorCode} ): '
          '${r.message}');
      return const [];
    }
    return list;
  }

  /* Lot 611: the native channel open of macOS. The ask walks the
     pages kind of the read door with the secret of the document, the
     answer walks the shape check then the pure protocol parse. A
     refusal of the channel is a refusal: a locked document answers
     the honest password word the dialog of the screen reads, a
     broken file keeps its own, exactly the words the confined pool
     answers when its own door refuses. */
  Future<WorkerDoc?> _openNative(String path,
      {String? password, void Function(String reason)? onRefused}) async {
    final r = await readPdfStructure(MacosWorkerReadRequest(
        path: path, kind: 'pages',
        password: password != null && password.isNotEmpty
            ? password
            : null));
    if (!r.ok || r.kind != 'pages') {
      renderDebugLog('native open refused ( ${r.errorCode} ): '
          '${r.message}');
      onRefused?.call(
          r.errorCode == 'password_refused' ? 'password' : 'broken');
      return null;
    }
    final nativeDoc = nativeOpenDocOf(r.raw, path);
    if (nativeDoc == null) {
      renderDebugLog('native open refused: the pages answer does not '
          'walk its shape');
      onRefused?.call('broken');
      return null;
    }
    renderDebugLog('open done: ${nativeDoc.pageCount} pages in the '
        'native channel');
    return nativeDoc;
  }

  /// Renders one page to RAW BGRA pixels, the routing of the pool
  /// answers the shard. Lot 609: [annotations] rides the ask the
  /// way it rides the jpeg road ( the stage hides the baked
  /// annotations behind the imported marks of the editor ), and the
  /// raw road serves the CROP of the visible area: the stage tiles
  /// of ADR 0017 never ask the whole page anymore.
  Future<PdfRawTile?> renderRaw(String path, int page, double scale,
      {int rotation = 0, List<double>? crop, bool annotations = true,
      int pri = 0}) async {
    /* lot 231: the single flight folds the raw asks of the same
       tile inside one request, the zoom asks its crop many
       times inside its debounce. Lot 609: the crop rides the key,
       the cells of the visible grid ask different crops of the
       same page at once and each one owns its flight ( the key
       forgot the crop since lot 231, no caller ever asked two
       crops of one page before the visible road ). */
    final key = 'raw|${_tileKey(path, page, scale,
        rotation: rotation, crop: crop, annotations: annotations)}';
    final flight = _rawFlights[key];
    if (flight != null) return flight;
    final f = _renderRawSlow(path, page, scale,
        rotation: rotation, crop: crop, annotations: annotations,
        pri: pri);
    _rawFlights[key] = f;
    unawaited(f.whenComplete(() => _rawFlights.remove(key)));
    return f;
  }

  /* lot 231: the road behind the single flight. The raw tiles of
     the zoom never enter the jpeg cache: their life walks with
     the zoom alone, the budget of the gpu stays the business of
     the screen */
  Future<PdfRawTile?> _renderRawSlow(String path, int page,
      double scale,
      {int rotation = 0,
      List<double>? crop,
      bool annotations = true,
      int pri = 0}) async {
    final t = await _tileQueue.run<PdfRawTile?>(pri, () async {
      /* Lot 609: on macOS the raw tiles ride the native channel door
         like the jpeg tiles of lot 598, the crop of the visible area
         rides the ask with the dpi of the physical scale, the
         channel answers the bitmap of the pinned pdfium and the
         facade lifts it into the BGRA buffer the stage paints. A
         refusal is a refusal: no shard and no in-process render walk
         behind the channel. */
      if (Platform.isMacOS) {
        if (!nativeTileRouteFits(
            rotation: rotation, invert: false, crop: crop)) {
          renderDebugLog('native tile refused: the ask carries a shape '
              'the channel route does not serve');
          return null;
        }
        return _renderRawNative(path, page, scale,
            crop: crop, annotations: annotations,
            password: _passwords[path]);
      }
      final s = await _shardReady(_shardFor(path, pri), path);
      return s.renderRaw(path, page, scale,
          rotation: rotation, crop: crop,
          annotations: annotations, pri: pri);
    });
    /* lot 232: a giant answer never crossed the channel, the budget
       of the protocol capped the pixels. Lot 609: the ceiling walks
       out ( ADR 0017 ), the raw answers are born bounded by the
       window their crop names, the wall of 8192 pixels per side of
       the worker stays the last guard of a hostile or stale ask. */
    return t;
  }

  /// Searches [query] in every page of the document, the front
  /// shard answers off macOS ( the reads of the user never queue
  /// behind the rail, the worker walks them first inside its queue ).
  Future<List<SearchHit>> search(String path, String query) {
    /* Lot 602: on macOS the search rides the native channel door,
       the confined pool keeps the reads the channel does not serve
       yet. */
    if (Platform.isMacOS) {
      return _searchNative(path, query);
    }
    return _shards[_front].search(path, query);
  }
  /// The text of one page with its character rects ( lot 235 ),
  /// the front shard answers off macOS.
  Future<PageTextRaw?> text(String path, int page) {
    /* Lot 601: on macOS the page text rides the native channel door,
       the confined pool keeps the reads the channel does not serve
       yet. */
    if (Platform.isMacOS) {
      return _readTextNative(path, page);
    }
    return _shards[_front].text(path, page);
  }

  /// The signatures of the document ( lot 241 ): the native channel
  /// answers on macOS ( lot 605 ), the front shard answers in its
  /// sandbox off macOS.
  Future<List<PdfSignatureInfo>> signatures(String path,
      {List<String> trusted = const []}) {
    /* Lot 605: on macOS the signatures ride the native channel door,
       the confined pool answers no read on macOS anymore. */
    if (Platform.isMacOS) {
      return _signaturesNative(path, trusted: trusted);
    }
    return _shards[_front].signatures(path, trusted: trusted);
  }

  /// The outline of the document, the front shard answers off macOS.
  Future<List<OutlineNode>> outline(String path) {
    /* Lot 600: on macOS the outline rides the native channel door, the
       confined pool keeps the reads the channel does not serve yet. */
    if (Platform.isMacOS) {
      return _readNative(path, 'outline', outlineFromWorker);
    }
    return _shards[_front].outline(path);
  }

  /// The links of the document, the front shard answers off macOS.
  Future<List<PageLink>> links(String path) {
    /* Lot 600: on macOS the links ride the native channel door too,
       the same supervised read job names its own kind. */
    if (Platform.isMacOS) {
      return _readNative(path, 'links', linksFromWorker);
    }
    return _shards[_front].links(path);
  }

  /// The raw trust information of the document, the front shard
  /// answers off macOS.
  Future<Map<String, dynamic>?> docInfoRaw(String path) {
    /* Lot 603: on macOS the trust scan rides the native channel
       door, the confined pool keeps the reads the channel does not
       serve yet. */
    if (Platform.isMacOS) {
      return _docInfoNative(path);
    }
    return _shards[_front].docInfoRaw(path);
  }

  /// Closes the document on every shard: the copies of the pool
  /// leave with the handle.
  Future<void> closeDoc(String path) async {
    _lastActivity = DateTime.now();
    _openPaths.remove(path);
    _passwords.remove(path);
    _pageCounts.remove(path);
    /* lot 418: an open in the air lands on a closed document, the
       open itself drops the handle it just took ( see _ensureShardDoc ) */
    for (final byPath in _lazyOpens.values) {
      byPath.remove(path);
    }
    /* lot 231: the tiles of the document leave with the handle,
       the bytes of the cache stay with the living documents */
    _tiles?.removeWhere((k) => k.startsWith('$path|'));
    await Future.wait([for (final s in _shards) s.closeDoc(path)]);
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _respawnWalk?.cancel();
    _respawnWalk = null;
    _memoryWatch?.cancel();
    _idleWalk?.cancel();
    /* lot 231: the tiles and the flights of the pool leave with
       the client */
    _tiles?.clear();
    _jpegFlights.clear();
    _rawFlights.clear();
    _lazyOpens.clear();
    /* lot 463: the asks that never ran answer null, a tile of the
       closed pool never waits on a future nobody completes */
    _tileQueue.cancelAll();
    await Future.wait([for (final s in _shards) s.dispose()]);
    AppWorkers.processes -= _shards.length;
    if (AppWorkers.processes < 0) AppWorkers.processes = 0;
  }

  /* lot 230: one shard died ( the memory cap of its job, a crash,
     never an escape: the watchdog owns that road ). The shard
     respawns alone behind its policy, its documents come back
     with their passwords, the user never sees the seam. The
     front shard that GIVES UP surfaces onDied: the screen walks
     its proven heavy road ( dispose, fallback in-process ). */
  void _shardDied(int i) {
    if (_disposed) return;
    _deadShards.add(i);
    final policy = _policies.putIfAbsent(i, RespawnPolicy.new);
    policy.recordIncident(DateTime.now());
    renderDebugLog('pool: shard $i died, incidents of the window: '
        '${policy.incidentCount(DateTime.now())}');
    if (policy.gaveUp) {
      _deadShards.remove(i);
      _gaveUpShards.add(i);
      if (i == _front && !_frontGaveUp) {
        _frontGaveUp = true;
        onDied?.call();
      }
      return;
    }
    _respawnWalk ??= Timer.periodic(
        const Duration(seconds: 1), (_) => _respawnPass());
  }

  /* lot 230: the walk of the respawns, one tick per second while
     a dead shard waits its backoff: an idle pool owns no timer at
     all, the machine sleeps with the app */
  Future<void> _respawnPass() async {
    if (_disposed) return;
    for (final i in List<int>.of(_deadShards)) {
      final policy = _policies.putIfAbsent(i, RespawnPolicy.new);
      if (policy.waitBeforeNextSpawn(DateTime.now()) >
          Duration.zero) {
        continue;
      }
      try {
        final s = await _PdfWorkerShard.start();
        _wire(s, i);
        _shards[i] = s;
        _deadShards.remove(i);
        renderDebugLog('pool: shard $i respawned');
        /* lot 418: the front comes back with its documents ( the stage
           never asks for a document it does not hold ), the shards behind
           open theirs on demand, the rail pays the open once */
        if (i == _front) {
          for (final p in _openPaths) {
            final w = await s.open(p, password: _passwords[p]);
            if (w == null) {
              renderDebugLog('pool: shard $i refused the re-open '
                  'of its document');
            }
          }
        }
      } catch (e) {
        renderDebugLog('pool: respawn of shard $i failed: $e');
        policy.recordIncident(DateTime.now());
        if (policy.gaveUp) {
          _deadShards.remove(i);
          _gaveUpShards.add(i);
          if (i == _front && !_frontGaveUp) {
            _frontGaveUp = true;
            onDied?.call();
          }
        }
      }
    }
    if (_deadShards.isEmpty) {
      _respawnWalk?.cancel();
      _respawnWalk = null;
    }
  }
}

/* -------------------------------------------------------------- *
 *  lot 463: the queue of the tiles.                               *
 * -------------------------------------------------------------- */

/// One ask waiting for a slot of the pool ( lot 463 ): the priority
/// of its caller, the instant it arrived, the job it runs and the
/// word that frees its future when the pool leaves first.
class _TileAsk {
  _TileAsk(this.pri, this.since, this.start, this.cancel);

  final int pri;
  final DateTime since;
  final Future<void> Function() start;
  final void Function() cancel;
}

/// The queue of the tiles of the pool ( lot 463 ): at most [max]
/// asks walk at once, the highest priority leaves first, the order
/// of arrival breaks the ties. The run of the 17/12 asked 502 tiles
/// in one minute, the rail and the pages of a zoom together, and
/// every ask entered the pipe of a shard at once: the page on stage
/// waited behind all of them ( the log read 2.0 s for the page 37
/// and 7.2 s for the page 66 of the same travel ). The worker walks
/// its own pipe in order, no cancel reaches it: the queue orders
/// what enters that pipe.
class _TileQueue {
  _TileQueue(this.max);

  final int max;
  int _running = 0;
  int _waitedMs = 0;
  final List<_TileAsk> _waiting = [];

  /// Runs [job] behind the asks of a higher priority and answers its
  /// value. The asks that never ran answer null when the pool leaves.
  Future<T?> run<T>(int pri, Future<T?> Function() job) {
    final c = Completer<T?>();
    _waiting.insert(
        queueIndexFor([for (final a in _waiting) a.pri], pri),
        _TileAsk(pri, DateTime.now(), () async {
          try {
            c.complete(await job());
          } catch (e, s) {
            c.completeError(e, s);
          }
        }, () {
          if (!c.isCompleted) c.complete(null);
        }));
    _pump();
    return c.future;
  }

  void _pump() {
    while (_running < max && _waiting.isNotEmpty) {
      final ask = _waiting.removeAt(0);
      _running++;
      final wait = DateTime.now().difference(ask.since).inMilliseconds;
      if (wait >= 1000 && wait >= _waitedMs) {
        _waitedMs = wait;
        renderDebugLog('tile queue: an ask of pri ${ask.pri} waited '
            '$wait ms behind ${_waiting.length} queued');
      }
      unawaited(Future<void>.sync(ask.start).whenComplete(() {
        _running--;
        _pump();
      }));
    }
  }

  void cancelAll() {
    for (final a in _waiting) {
      a.cancel();
    }
    _waiting.clear();
  }
}

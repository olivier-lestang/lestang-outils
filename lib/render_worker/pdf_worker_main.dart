/* The main of the confined render worker ( lot 181 ): the same executable
   relaunched with --pdf-worker <workDir> parses and renders the PDF
   files inside the OS sandbox. The main process never runs pdfium on
   an untrusted file itself: a memory corruption in pdfium stays in
   the confined child, it cannot reach the memory, the files or the
   UI of the app.
   The lot 186 extends the protocol with the reading requests: the
   text search ( the hits with their character rects ), the outline
   and the links, all read by pdfium inside the sandbox, plus the
   invert flag of the render for the night mode.
   The lot 187 adds the docinfo request: the raw bytes of the file
   are scanned ( latin1 plus the inflated streams ) by the pure
   domain of pdf_docinfo. The lot 191 adds the session token: the
   worker reads only the request files that carry its own token and
   repeats the token in every response, a file planted in the
   working folder by another process is ignored.
   Lot 199: the folder is the render worker of the PDF editor, the
   name "sandbox" was confusing ( the confinement itself is the
   shared module core/os_sandbox, it also serves the network
   worker of the internet tools ).
   Lot 225: the open request carries the password of the document,
   pdfium asks its provider, the password never walks into a log
   or a file, it dies with the try.
   Lot 228, the JavaScript stance: pdfium never runs the scripts
   of a document and this worker never calls a form or a script
   API of the library. If a version of pdfrx ever ships a pdfium
   with a live JS engine, the exact pin of the pubspec stops the
   silent bump, the sandbox still holds the blast radius, and the
   trust panel keeps its warning.
   Lot 229, the binary channel: the tiles stop riding the answers
   as base64, the bytes land raw in a sidecar file the JSON answer
   names and the JSON stays small. The loop wakes on the events of
   the in/ folder ( the native change notifications of the
   platform ), the twenty milliseconds scan of the lots before
   stays the safety net alone: an idle worker wakes nothing, a
   laptop sleeps with the app.
   Lot 232, the pixel budget of the giant pages: a render of a
   page of dozens of megapixels ( a poster, a cad drawing ) asked
   a buffer no small machine holds, the clamp of the protocol
   walked the scale of the render down until the answer fitted.
   Lot 609: the ceiling walks out. The visible road of the stage
   asks crops the size of the window ( ADR 0017 ), the whole-page
   asks that remain compute their own fit scale before the ask,
   and the wall of 8192 pixels per side stays the only allocation
   guard of the raster.
    */
/* Lot 235: the text request. The worker answers the full text of
   one page with the rect of every character ( PDF page
   coordinates, y up ), the selection layer of the reader reads
   it.
    */
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart'
    show findHits, invertBgra, mergeRects;
import 'package:lestang_outils/features/pdf_docinfo/pdf_docinfo.dart'
    show scanDocInfo;
import 'package:lestang_outils/features/pdf_crypt/pdf_crypt.dart'
    show
        CryptScheme,
        EncryptInfo,
        PasswordCheck,
        cryptReport,
        parseEncrypt,
        checkPasswordOf,
        decryptPdfBytes,
        cryptSessionClearBytes,
        cryptDebugCompare,
        cryptDebugLog,
        nativePdfFilePass,
        nativeCryptResolved,
        adoptCryptSession,
        nativeCryptSessionResolved,
        openCryptSession;
/* lot 411: the type of the session, so the state of a decrypted copy can
   name it. The barrel keeps the domain surface, the worker imports the
   binding itself: this file is desktop only ( dart:io ). */
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives_native.dart'
    show CryptNativeSession, cryptCoreLastError;
import 'package:lestang_outils/pdf_format/pdf_pages_model.dart'
    show bgraToJpeg;
/* lot 408: the ciphertext leftovers of a crashed session live in the
   working folder, the sweep names a file the domain of the crypt knows
   and deletes it; the import is direct, the barrel of the feature stays
   free of dart:io for the web target */
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_leftovers.dart'
    show sweepCipherLeftovers;
import 'package:lestang_outils/render_worker/open_secret.dart'
    show readOpenSecret;
import 'package:lestang_outils/render_worker/pdf_skeleton.dart'
    show cryptMarkerOf, encryptObjectSkeleton, fragmentAround,
        kCryptMarkerTries, pdfSkeleton, scanWindow, scanWindowToXref;
import 'package:lestang_outils/render_worker/page_type_repair.dart'
    show repairPageTypeStrings;
import 'pdf_worker_protocol.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart';
import 'package:lestang_outils/features/pdf_signature/pdf_signature.dart';

/* Lot 353: the refusal of an open answers its reason. The
   skeleton of the refused copy says whether the file carries
   its /Encrypt ( the scan of the lot 187 on the window of
   the lot 250 ): a protected document answers 'password', a
   broken, exotic or truncated file answers 'broken'. */
/// The latin1 skeleton of the bytes of a refused file: the
/// bounded window of the lot 250, a giant file stops flooding
/// the memory of the worker.
///
/// Lot 460: the window reaches the cross-reference section, and
/// the /Encrypt object its dictionary names is read at its place
/// when the window stops before it. A 173 MiB file saved by Foxit
/// read 8 MiB + 64 KiB of itself and answered "not encrypted":
/// the dictionary of its xref stream sat before the compressed
/// entries of that stream, far outside the tail, so no password
/// dialog ever opened and pdfium was the only reader left.
String skeletonOf(String path, {void Function(String)? log}) =>
    skeletonOfBytes(File(path).readAsBytesSync(), path: path, log: log);

/// The skeleton of the bytes the caller already holds ( lot 462 ):
/// the open of a giant file reads its copy once, the repair and the
/// skeleton share those bytes, and the line of the wrapper names the
/// cost of the structure alone ( the marker of the lot 461 included ).
String skeletonOfBytes(List<int> all,
    {String path = '', void Function(String)? log}) {
  final tSkel = DateTime.now();
  final out = _skeletonOfBytes(all, path: path, log: log);
  log?.call('lot 462: the skeleton of $path took '
      '${DateTime.now().difference(tSkel).inMilliseconds} ms '
      '( ${all.length} bytes read, ${out.length} bytes of structure )');
  return out;
}

/// The walk itself ( the body of the lots 460 and 461 ): the window
/// reaches the cross-reference section, the marker counted from the
/// end answers when the window does not, the object of the reference
/// reads at its place.
String _skeletonOfBytes(List<int> all,
    {String path = '', void Function(String)? log}) {
  final window = scanWindowToXref(all);
  var skel = pdfSkeleton(latin1.decode(window), window);
  var enc = parseEncrypt(skel);
  /* lot 461: the crypt reference read where it lies, counted from the
     end of the file. The windows of the lots 250 and 460 still answered
     nothing on the 173 MiB files of Foxit: their trailer sits past every
     bounded read, so the pass climbs the last megabytes by slices, finds
     the `/Encrypt N G R` marker and reads the few kilobytes around it.
     The first candidate that parses a dictionary wins, a decoy of a
     summary never masks the real trailer. */
  if (enc == null) {
    for (var nth = 0; nth < kCryptMarkerTries; nth++) {
      final at = cryptMarkerOf(all, nth: nth);
      if (at == null) break;
      final piece = fragmentAround(all, at);
      final candidate = pdfSkeleton(latin1.decode(piece), piece);
      final e = parseEncrypt(candidate);
      if (e == null) continue;
      skel = candidate;
      enc = e;
      log?.call('lot 461: the crypt reference of $path sits '
          '${all.length - at} bytes before its end ( $nth )');
      break;
    }
  }
  if (enc != null && enc.dictResolved) return skel;
  final object = encryptObjectSkeleton(all, skel);
  return object == null ? skel : '$skel\n$object';
}

/// The reason of a refused open: a skeleton that carries its
/// /Encrypt answers 'password', anything else answers
/// 'broken', the tests walk the pure answer. Lot 373: a
/// certificate-locked handler ( Adobe.PPKLite / Adobe.PubSec )
/// has no password path, so the UI shows its own message
/// without the three useless password attempts.
/// Lot 414: that reason is 'certificate', not 'locked': 'locked' is
/// the reason of a COPY the system refused ( the sharing violation of
/// lot 354, code 32 ), and the two walked the same dialog title. A
/// certificate file therefore told the user it was "open in another
/// program", which the log of the 15/12 shows three times
/// ( design-debug.log: open refused by the worker ( locked ) on the
/// Siemens Adobe Certificate files ).
String openRefusalReasonOf(String skeleton) {
  try {
    if (!scanDocInfo(skeleton).encrypted) return 'broken';
    /* lot 373: a certificate-locked file has no password path,
       the /Filter of its /Encrypt says PPK or PUBSEC, lot 414:
       the reason is the certificate, never the sharing lock */
    final enc = parseEncrypt(skeleton);
    final f = enc == null ? '' : enc.filter.toUpperCase();
    if (f.contains('PPK') || f.contains('PUBSEC')) return 'certificate';
    /* lot 471: every other combination the core does not implement (
       /V 4 with a /CFM /None, a /V 3, a crypt filter nothing maps )
       answered 'password', and the box asked for a word that no word
       could ever satisfy: the three attempts of the dialog, then the
       final refusal. The scheme of the dictionary answers the truth */
    if (enc != null && enc.scheme == CryptScheme.unknown) {
      return 'unsupported';
    }
    return 'password';
  } catch (_) {
    return 'broken';
  }
}

/// lot 460: true when the refusal of pdfium names a password. The
/// message of pdfrx is 'No password supplied by PasswordProvider';
/// a broken file, a truncated one or a certificate lock say
/// nothing of the sort, and they keep their own reason.
bool pdfiumSaysPassword(Object error) =>
    '$error'.toLowerCase().contains('password');

/// lot 412: true when asking pdfium would only burn the seconds its
/// authentication stalls on a file it cannot open, an answer our core
/// already holds. Two cases, and no other:
///
///  - a standard /Encrypt our reader resolves whose user password is NOT
///    empty, with no password supplied: pdfium fails the very same way,
///    only later, so the refusal rides at once and the dialog of the
///    password opens with it;
///  - an AES-GCM file whose password DOES validate: the file pass of the
///    core opens it, pdfium has no AES-GCM ( ISO/TS 32003 ) and only
///    stalls before refusing.
///
/// A certificate lock, an unresolved /Encrypt, an empty user password and
/// an unknown scheme keep their attempt of pdfium: the core has nothing
/// better to say about them.
bool pdfiumHopeless(Map<String, dynamic>? crypt, String? pass) {
  if (crypt == null) return false;
  if (crypt['dictResolved'] == false) return false;
  if (crypt['certificateLocked'] == true) return false;
  final scheme = crypt['scheme'];
  if (scheme is! String || scheme == 'unknown') return false;
  final pw = pass ?? '';
  final valid = crypt['userValid'] == true || crypt['ownerValid'] == true;
  if (!valid) return pw.isEmpty && crypt['userEmpty'] != true;
  return scheme == 'aesGcm';
}

/// lot 412: the sentinel that carries an open past the pdfium attempt when
/// [pdfiumHopeless] already holds the answer. Its text is the error the
/// refusal reports, the parent never shows it ( the reason of the refusal
/// is what the box reads ).
class _PdfiumSkipped implements Exception {
  const _PdfiumSkipped(this.why);

  final String why;

  @override
  String toString() => why;
}

/// The state of a sandbox copy decrypted in place ( the lots 367-411 ):
/// the /Encrypt entry, the PATH of the ciphertext ( the copy renamed to
/// `<chemin>.cipher` before the rewrite, read only when a signature check
/// runs ) and the owner of the file key.
///
/// lot 411: [session] is the core that holds the key, and [fk] stays null
/// when it is: the Dart heap carries the name of a key, never the key.
/// A runner that carries no session ( the lots before ) fills [fk] as
/// before and every path keeps working.
class WorkerEncState {
  WorkerEncState(this.enc, this.cipherPath,
      {this.fk, this.session, this.crypt});

  final EncryptInfo enc;
  final String cipherPath;
  final Uint8List? fk;
  final CryptNativeSession? session;

  /// lot 412: the report of the CIPHERTEXT this state came from. The copy
  /// on the disk carries no /Encrypt any more once the pass rewrote it, so
  /// its own skeleton answers "unprotected": the report read before the
  /// rewrite rides every later open of that copy.
  final Map<String, dynamic>? crypt;

  /// Releases the key of the core, when the core holds it.
  void close() {
    session?.close();
  }
}

/// One outline node as the JSON map the parent parses.
Map<String, dynamic> outlineNodeToMap(PdfOutlineNode n) => {
      'title': n.title,
      'page': n.dest?.pageNumber ?? 1,
      'children': [for (final c in n.children) outlineNodeToMap(c)],
    };

/* lot 206octier: the render of one sub-region of the page, the
   architecture of the mature readers: the rect walks in display
   points, the scale of the zoom maps it into the pixels of the
   full page, and pdfrx answers the pixels of the crop alone (
   its fullWidth keeps the scale ). The clamp of the lot 205 stays:
   a giant zoom never crosses the sane buffer. No dart:math here,
   two ifs keep the min and the floor of every edge.
   Lot 206nonier: pdfrx 3.2.0 names its rendered image PdfImage (
   the PdfPageImage of the old docs does not exist ), the answer
   of render is a Future<PdfImage?>. */
Future<PdfImage?> _renderCrop(PdfPage p, List<double> pts, double scale,
    bool swap,
    {PdfAnnotationRenderingMode annotationRenderingMode =
        PdfAnnotationRenderingMode.annotationAndForms}) async {
  final dispW = swap ? p.height : p.width;
  final dispH = swap ? p.width : p.height;
  var vs = scale;
  if (dispW > 0 && 8192 / dispW < vs) vs = 8192 / dispW;
  if (dispH > 0 && 8192 / dispH < vs) vs = 8192 / dispH;
  if (vs <= 0) return null;
  final fw = (dispW * vs).round();
  final fh = (dispH * vs).round();
  if (fw < 1 || fh < 1) return null;
  var x = (pts[0] * vs).round();
  var y = (pts[1] * vs).round();
  var w = (pts[2] * vs).round();
  var h = (pts[3] * vs).round();
  if (x < 0) x = 0;
  if (x > fw - 1) x = fw - 1;
  if (y < 0) y = 0;
  if (y > fh - 1) y = fh - 1;
  if (w < 1) w = 1;
  if (w > fw - x) w = fw - x;
  if (h < 1) h = 1;
  if (h > fh - y) h = fh - y;
  return p.render(
      x: x,
      y: y,
      width: w,
      height: h,
      fullWidth: fw.toDouble(),
      fullHeight: fh.toDouble(),
      annotationRenderingMode: annotationRenderingMode);
}

/* lot 217 ( R2 ): inflateStreams left with the inflated scan. The
   skeleton of the file now walks in pdf_skeleton.dart, the worker
   scans the structural text alone and the content streams never
   reach the inflating ( a false /JS inside a base64 payload died
   with them ). */

/// Reads the requests of the in/ folder, answers in out/, forever.
Future<void> runPdfWorker(List<String> args) async {
  final workDir = args.length > 1 && args.first == '--pdf-worker'
      ? args[1]
      : '';
  /* lot 191: the session token comes with the working directory */
  final token = args.length > 2 ? args[2] : '';
  if (workDir.isEmpty) {
    stderr.writeln('usage: --pdf-worker <workDir> [token]');
    exit(64);
  }
  /* lot 206dixseptier: the confined worker cannot write outside its
     working folder, but its story lives INSIDE it: every step of
     the boot and of the loop lands in worker-debug.log at the root
     of the workDir, and the parent relays the lines to its own
     debug log, a mute child tells its silence instead of costing a
     guess */
  File? workerDebugLog;
  void wlog(String line) {
    try {
      workerDebugLog ??= File('$workDir/worker-debug.log');
      workerDebugLog!.writeAsStringSync(
          '${DateTime.now().toIso8601String()} $line\n',
          mode: FileMode.append);
    } catch (_) {
      /* the log never breaks the worker */
    }
  }

  wlog('worker up token=$token');
  /* lot 404: in a DEBUG build the cipher pass confronts the two copies it
     can produce ( the C++ core of the runner and the Dart twin ) and logs
     the first offset that differs. The lot 391 compared the REFUSALS
     alone: a file the core cleared with its own reading ( a row of the
     fresh table pointing elsewhere, a stream taken for metadata ) went out
     unseen and the twin's suite never saw it. A release build leaves the
     flag false and pays no second pass. */
  var cryptDebugBuild = false;
  assert(() {
    cryptDebugBuild = true;
    return true;
  }());
  cryptDebugCompare = cryptDebugBuild;
  cryptDebugLog = cryptDebugBuild ? wlog : null;
  /* lot 406: the panel answers native ?? Dart, and a symbol that never
     resolved is INVISIBLE: the app is slower and nobody knows why. One
     line at start tells which core walks ( the same rule as the OCR
     worker, whose refusal is loud ). */
  wlog('crypt native: ${nativeCryptResolved()}');
  /* lot 411: the session of the core keeps the file key, so the log says
     whether this runner carries it. A runner of the lots before answers
     false here and the worker keeps the key in Dart, as it always did. */
  wlog('crypt session: ${nativeCryptSessionResolved()}');
  /* lot 206dixseptier: the init of pdfium rides the log too, a hang
     or a throw of the native loader reads here */
  await pdfrxFlutterInitialize();
  wlog('pdfium ready');
  final docs = <String, PdfDocument>{};
  /* lot 372: for a decrypted-in-place sandbox copy, the original
     ciphertext plus the /Encrypt and the file key, so the
     signatures command can verify the CMS against the ORIGINAL
     ( the /ByteRange digest covers the ciphertext, only the
     /Contents strings are decrypted, see verify_encrypted.dart ) */
  /* lot 405: the third field is the PATH of the ciphertext ( the sandbox
     copy renamed to <path>.cipher before the in-place rewrite ), not its
     bytes: the signature check of an encrypted file needs the ciphertext,
     but only at the rare moment it runs, so the worker no longer holds a
     second whole document in the heap. */
  final encState = <String, WorkerEncState>{};
  final inDir = Directory('$workDir/in');
  final outDir = Directory('$workDir/out');
  /* lot 206vingttroisier: a worker that cannot create its folders
     dies LOUD and FAST. The unhandled exception of the run of the
     206vingtdeuxier killed the root isolate alone, the engine
     kept pumping a zombie and the parent waited the whole minute
     for an answer that no isolate could write. The refusal rides
     the stderr ( the inherited pipe of the spawn carries it to
     the debug log of the parent ) and the process exits at once,
     the watchdog reads the death on its next pass. */
  try {
    inDir.createSync(recursive: true);
    outDir.createSync(recursive: true);
  } catch (e) {
    // ignore: avoid_print
    print('worker folders refused: $e');
    exit(1);
  }
  wlog('folders ready');
  /* lot 408: a ciphertext nobody names holds the encrypted content of a
     document on the disk for nothing. A crash, a watchdog restart or a
     session killed by the end of the machine leaves '<path>.cipher' next
     to the clear copies; the sweep drops them BEFORE the first request,
     when no state of this run exists to miss them. A document whose own
     name ends in .cipher loses that copy only, it still opens ( see the
     comment of crypt_leftovers.dart ). */
  try {
    final swept = sweepCipherLeftovers(Directory(workDir));
    if (swept > 0) {
      wlog('lot 408: $swept chiffres orphelins effaces du dossier de travail');
    }
  } catch (e) {
    wlog('lot 408: le balayage des chiffres a echoue ( $e )');
  }

  Future<Map<String, dynamic>> handle(Map<String, dynamic> r) async {
    /* lot 229: the version of the channel rides every request, a
       parent from a newer build reads its error instead of a
       silent mismatch ( the pair ships inside one binary, the
       number tells a mixed run in the log ) */
    final v = r['v'];
    if (v is int && v > channelProtocolVersion) {
      return {'ok': false, 'error': 'protocol version'};
    }
    final cmd = r['cmd'];
    if (cmd == 'ping') return {'ok': true, 'pong': true};
    if (cmd == 'open') {
      final path = r['path'];
      if (path is! String) return {'ok': false, 'error': 'no path'};
      /* lot 225: the password of an encrypted file rides the open
         request, the worker never asks the user, the parent owns
         the dialog and the retries */
      final pass = r['pass'];
      /* lot 474: the password rides a sidecar of raw bytes, read and
         deleted here, its buffer wiped. The legacy 'pass' field of an
         older parent stays read, and nothing of either walks a log. */
      final secret = readOpenSecret(r, inDir.path);
      /* lot 255: a foreign producer can write the /Type of a page
         as a literal string ( PDF-XChange 11 does on its annotated
         pages ): pdfium rejects the whole dictionary, the page
         answers the default size and never renders. The copy of
         the sandbox rides the repair BEFORE the open, the file of
         the user never changes, and a page that reads right the
         first time asks no retry and no stale cache */
      /* lot 462: the bytes of the copy are read ONCE. The repair and
         the skeleton walked two reads of the same file: on the 173 MB
         files of Foxit that is 346 MB through the heap of a child
         confined to its job, before the parse and the core */
      final tRead = DateTime.now();
      var all = File(path).readAsBytesSync();
      final repaired = repairPageTypeStrings(all);
      if (repaired != null) {
        File(path).writeAsBytesSync(repaired);
        all = repaired;
        wlog('lot 255: the page types of $path read repaired');
      }
      wlog('lot 462: the read of $path took '
          '${DateTime.now().difference(tRead).inMilliseconds} ms '
          '( ${(all.length / 1048576).toStringAsFixed(1)} MB )');
      /* lot 367: the crypt report rides the open answer, computed
         on the skeleton BEFORE a decrypted copy rewrites it */
      Map<String, dynamic>? crypt;
      String? skel;
      /* lot 413: the /Encrypt of the skeleton is parsed ONCE and its
         password checked ONCE. The report cost four checks ( the user
         entry twice, the owner entry, then the file key again ) and
         the refusal below two more, and each of them is a whole
         algorithm 2.B on an R6 or an AES-GCM file: a second of AES at
         every open. The report and the paths below share this one. */
      EncryptInfo? encOpen;
      PasswordCheck? checkOpen;
      final pwOpen = secret ?? (pass is String ? pass : '');
      final tReport = DateTime.now();
      try {
        skel = skeletonOfBytes(all, path: path, log: wlog);
        encOpen = parseEncrypt(skel);
        final e = encOpen;
        if (e != null) {
          final check = checkPasswordOf(e, pwOpen);
          checkOpen = check;
          crypt = cryptReport(e, pwOpen, check);
          /* lot 368: a signed file answers it; the signature covers
             the encrypted original, not a decrypted copy */
          crypt['signed'] = skel.contains('/ByteRange');
          final schemeRead = crypt['scheme'];
          wlog('lot 413: the report of $path took '
              '${DateTime.now().difference(tReport).inMilliseconds} ms '
              '( $schemeRead, one check )');
        }
      } catch (_) {
        crypt = null;
      }
      /* lot 412: the copy of a file this worker already decrypted carries
         no /Encrypt any more, so its own skeleton answers "unprotected":
         the report of the ciphertext it came from rides every later open
         of that copy ( the AES-GCM file of the 15/12 read "Non protégé"
         on its second open ). */
      crypt ??= encState[path]?.crypt;
      /* lot 412: some opens are a dead end pdfium walks anyway, and the
         walk is slow: 7.2 s for a probe without a password, 5.8 s with
         the right one, 55 ms on the copy once cleared ( measured on the
         AES-GCM file of the 15/12 ). [pdfiumHopeless] names them. */
      final hopeless = pdfiumHopeless(crypt, pass is String ? pass : null);
      if (hopeless) {
        wlog('lot 412: pdfium is not asked for $path ( '
            '${crypt?['scheme']} ), the core answers instead');
      }
      final t0 = DateTime.now();
      /* lot 434: every path that answers an open now answers the same
         shape, and the measure of the core path ( lot 413 ) rides it.
         The three paths that walk the core ( the memory pass of the
         lot 433, the file pass of the lot 405, the bytes pass of the
         lot 367 ) return early, and the line that measured them sat
         AFTER their return: on this machine the only durations the log
         ever carried were the ones of the opens that FAILED. */
      Map<String, dynamic> answerOpen(
          PdfDocument doc, DateTime since, String how) {
        docs[path] = doc;
        wlog('lot 413: the core path of $path answered in '
            '${DateTime.now().difference(since).inMilliseconds} ms '
            '( $how )');
        return {
          'ok': true,
          'doc': WorkerDoc(path, doc.pages.length, [
            for (final p in doc.pages) [p.width, p.height],
          ], crypt: crypt).toMap(),
        };
      }

      try {
        if (hopeless) {
          throw const _PdfiumSkipped(
              'the core owns this open, pdfium was not asked');
        }
        final doc = await PdfDocument.openFile(path,
            passwordProvider: pwOpen.isNotEmpty
                ? createSimplePasswordProvider(pwOpen)
                : null);
        docs[path] = doc;
        wlog('lot 412: pdfium answered $path in '
            '${DateTime.now().difference(t0).inMilliseconds} ms');
        /* the password validates the /U and /O entries of the
           report but never rides the answer */
        return {
          'ok': true,
          'doc': WorkerDoc(path, doc.pages.length, [
              for (final p in doc.pages) [p.width, p.height],
            ], crypt: crypt).toMap(),
        };
      } catch (e) {
        if (e is! _PdfiumSkipped) {
          wlog('lot 412: pdfium refused $path after '
              '${DateTime.now().difference(t0).inMilliseconds} ms ( $e )');
        }
        /* lot 367: an encrypted file whose password validates ( or whose
           user password is empty ) that pdfium still refuses: the
           sandbox copy is decrypted in place by the crypt panel and the
           open retries on the clear copy. The file of the user never
           changes, only the sandbox copy walks here. lot 390: the list
           of schemes the note used to carry is gone, and rightly so: no
           scheme reads differently here, every stream of every one of
           them goes through the per-object key of algorithm 3.1 since
           the lot 381 ( the reading that kept an AES-256 file out of
           the derivation is dead, so it has no branch to describe ). */
        if (skel != null) {
          final tCore = DateTime.now();
          var opens = false;
          try {
            /* lot 413: the dictionary and the check of the report above
               answer here, no second parse and no second 2.B */
            final enc = encOpen;
            final pw = pwOpen;
            final check = checkOpen;
            opens = check != null && (check.userOk || check.ownerOk);
            /* lot 411: the SESSION of the core derives the file key from
               the password and KEEPS it. The isolate holds a handle, never
               a key: the derivation of the lots 369-405 that answered the
               key to Dart is now the account of a password, not a secret
               the heap carries for the whole session.
               A runner that carries no session ( a build of the lots
               before, the CI runner, the web target ) answers null here
               and the worker keeps fileKeyOf, exactly as it did. */
            /* lot 413: a password the check already refused opens no
               session, the core would walk the very same 2.B to answer
               null, and the key of the check is the one below */
            final fk = check?.fileKey;
            /* lot 432: the check above emptied the dictionary and walked
               2.B, so its file key IS the key of the session. Adopting it
               pays the derivation once; the password stays for a key the
               check left empty and for a core older than this lot. */
            final session = (enc != null && opens)
                ? (adoptCryptSession(enc, fk) ?? openCryptSession(enc, pw))
                : null;
            /* lot 494: the report says whether the OS really locked the
               pages of the key, not only that the core asked for it. */
            if (crypt != null && session != null) {
              crypt['keyLocked'] = session.keyLocked;
            }
            if (opens && session == null) {
              /* lot 431: the core names the exception it trapped, if any: a
                 refused argument and a thrown std::string used to read the
                 same from here */
              final why = cryptCoreLastError();
              if (why != null) wlog('crypt core: $why');
            }
            if (enc != null && (session != null || fk != null)) {
              /* lot 405: the pass works FILE TO FILE when the native export
                 resolves. The ciphertext is not lost, it moves: the sandbox
                 copy is RENAMED to <path>.cipher, the core reads it and
                 writes the clear copy to <path>, and encState keeps the
                 path for the signature check ( the /ByteRange digest covers
                 the ciphertext, see verify_encrypted ). Dart never holds the
                 document, and a 500 MB scan holds two buffers in the core
                 instead of four. */
              final cipherPath = '$path.cipher';
              final filePass = nativePdfFilePass();
              final core = session;
              /* lot 433: the CLEAR copy no longer touches the disk when the
                 core answers it in memory. The ciphertext leaves the path
                 ( renamed <path>.cipher, kept for the signature check ) and
                 the clear bytes go straight to pdfium. A core older than
                 this lot, a refused pass or a pdfium that will not take the
                 bytes falls through to the file pass below, which logs its
                 own line: the fallback keeps the document open, never the
                 promise. */
              if (core != null) {
                try {
                  final cipher = File(cipherPath);
                  if (cipher.existsSync()) cipher.deleteSync();
                  File(path).renameSync(cipherPath);
                  final tMem = DateTime.now();
                  /* lot 462: the clear of the whole file walked the
                     core without a word before it: the run of the
                     17/12 timed out at 87 s on the AES-GCM file of
                     173 MB and the log could not say where the time
                     went ( the report of the skeleton took 250 ms ) */
                  wlog('lot 462: the core clear of $path starts '
                      '( ${(File(cipherPath).lengthSync() / 1048576)
                          .toStringAsFixed(1)} MB, ${enc.scheme.name} )');
                  final clear = cryptSessionClearBytes(core, cipherPath);
                  /* lot 434: the core and pdfium are two costs, and the
                     line below used to add them into one number */
                  final tDec =
                      DateTime.now().difference(tMem).inMilliseconds;
                  if (clear != null && clear.allClear) {
                    final tRead = DateTime.now();
                    try {
                      final doc = await PdfDocument.openData(clear.bytes,
                          sourceName: path);
                      encState[path] = WorkerEncState(enc, cipherPath,
                          session: core, crypt: crypt);
                      wlog('lot 433: the clear copy of $path stayed in '
                          'memory ( ${clear.bytes.length} bytes, '
                          '${enc.scheme.name}, the core cleared them in '
                          '$tDec ms, pdfium read them in '
                          '${DateTime.now().difference(tRead).inMilliseconds} '
                          'ms, no clear file )');
                      return answerOpen(doc, tCore, 'memory, no clear file');
                    } catch (e) {
                      wlog('lot 433: pdfium refused the clear bytes of '
                          '$path ( $e ), the file pass answers');
                    }
                  } else if (clear != null) {
                    wlog('lot 433: the memory pass of $path did not clear '
                        'every stream, the file pass answers');
                  }
                  /* the ciphertext goes back where it came from: the file
                     pass below reads it and writes its own copy */
                  try {
                    File(cipherPath).renameSync(path);
                  } catch (_) {
                    /* the file pass answers its own error */
                  }
                } catch (e) {
                  wlog('lot 433: the memory pass failed on $path ( $e )');
                  try {
                    if (!File(path).existsSync() &&
                        File(cipherPath).existsSync()) {
                      File(cipherPath).renameSync(path);
                    }
                  } catch (_) {
                    /* the file pass answers its own error */
                  }
                }
              }
              var done = false;
              if (core != null || (filePass != null && fk != null)) {
                try {
                  final cipher = File(cipherPath);
                  if (cipher.existsSync()) cipher.deleteSync();
                  File(path).renameSync(cipherPath);
                  final r = core != null
                      ? core.decryptFile(cipherPath, path)
                      : filePass!(enc, fk!, cipherPath, path);
                  if (r != null && r.wrote && r.allClear) {
                    encState[path] = WorkerEncState(enc, cipherPath,
                        session: core, crypt: crypt);
                    done = true;
                    wlog('lot 405: the sandbox copy of $path was decrypted in '
                        'place, file to file ( scheme ${enc.scheme.name} )');
                    if (core != null) {
                      wlog('lot 411: the key of $path lives in the core, the '
                          'Dart heap never held it');
                    }
                  } else {
                    /* nothing usable was written: a refusal writes nothing,
                       a failed write may leave a partial file. The ciphertext
                       goes back where it came from, the bytes pass below
                       reads it */
                    try {
                      final out = File(path);
                      if (out.existsSync()) out.deleteSync();
                      cipher.renameSync(path);
                    } catch (_) {
                      /* the bytes pass below answers its own error */
                    }
                    if (r != null) {
                      wlog('lot 405: the file pass refused $path, the bytes '
                          'pass answers');
                    }
                  }
                } catch (e) {
                  wlog('lot 405: the file pass failed on $path ( $e )');
                  try {
                    final out = File(path);
                    if (out.existsSync()) out.deleteSync();
                    File(cipherPath).renameSync(path);
                  } catch (_) {
                    /* the bytes pass below answers its own error */
                  }
                }
              }
              /* lot 411: a session that could not write the copy leaves at
                 once, its key with it. The Dart twin below derives the key
                 it needs, so a refusal is the only path that ever builds a
                 Dart key now, and the next open of that document walks the
                 core again. */
              if (!done) core?.close();
              /* lot 412: the file pass that WROTE the clear copy answers
                 HERE. The block of the lot 405 only logged its success and
                 fell through to the refusal below: the caller saw "no
                 password" on a copy that was already clear, the tab said
                 the file was unprotected, and the next open of that same
                 copy asked nothing at all ( the rewritten copy carries no
                 /Encrypt any more ). */
              if (done) {
                try {
                  final doc = await PdfDocument.openFile(path);
                  return answerOpen(
                      doc, tCore, 'file pass, the copy is clear');
                } catch (e) {
                  wlog('lot 412: the clear copy of $path still refuses '
                      'the open ( $e )');
                  /* a clear copy pdfium still refuses: the ciphertext
                     goes back where it came from and the session leaves
                     with it, so the next open starts from the state this
                     one started from */
                  encState.remove(path)?.close();
                  try {
                    final out = File(path);
                    if (out.existsSync()) out.deleteSync();
                    File(cipherPath).renameSync(path);
                  } catch (_) {
                    /* the refusal below answers the error of the open */
                  }
                }
              }
              /* lot 413: the key of the check, never a second
                 derivation of the same password */
              final bfk = done ? null : fk;
              if (!done && bfk != null) {
                /* lot 391: ONE read of the sandbox copy. The bytes served the
                   pass, and the signature state ( which needs the CIPHERTEXT )
                   read the same file a second time: a second copy of the
                   document sat in the heap while the decrypted one went
                   back to the disk. */
                final orig = File(path).readAsBytesSync();
                final res = decryptPdfBytes(enc, bfk, orig);
                /* all or nothing: only a copy whose every stream was
                   cleared is written back and reopened without the
                   password; otherwise pdfium already refused with the
                   password and the refusal below answers */
                if (res.allStreamsClear) {
                  /* lot 372: keep the original ciphertext before the
                     in-place rewrite, the signatures of an encrypted
                     file verify on it ( the /Contents strings get
                     decrypted at verify time, see verify_encrypted ).
                     lot 405: it lands next to the copy as the file pass
                     would have left it, so one reader serves both. */
                  try {
                    File(cipherPath).writeAsBytesSync(orig, flush: false);
                    encState[path] = WorkerEncState(enc, cipherPath,
                        fk: bfk, crypt: crypt);
                  } catch (_) {
                    encState.remove(path)?.close();
                  }
                  File(path).writeAsBytesSync(res.bytes);
                  wlog('lot 367: the sandbox copy of $path was decrypted in '
                      'place ( scheme ${enc.scheme.name}, ${res.engine} )');
                  final doc = await PdfDocument.openFile(path);
                  return answerOpen(
                      doc, tCore, 'bytes pass, the copy is clear');
                } else if (res.engine != 'native') {
                  /* lot 391: 'native+dart' is a file that really resists ( the
                     core refused AND the twin refused ), 'dart' a core that
                     threw or answered nothing: the trace the old path lost,
                     where a native bug and a hostile file read the same. */
                  wlog('lot 391: the pass refused $path ( ${res.engine} )');
                }
              }
            }
          } catch (_) {
            /* the decrypted retry never masks the original error */
          }
          /* lot 434: only a core path that answered NOTHING reaches
             this line; the ones that answer measure themselves in
             answerOpen, before their return.
             lot 435: and only when a session was asked. A probe without
             a password opens no session and walks none of the three
             paths, so the line announced "answered nothing" on every
             probe of every protected document, which reads like a
             refusal of the core where nothing was ever asked of it (
             the log of the 16/12 carried one per document, 0 ms ). */
          if (opens) {
            wlog('lot 413: the core path of $path answered nothing in '
                '${DateTime.now().difference(tCore).inMilliseconds} ms');
          }
        }
        /* lot 353: the refusal answers its reason, a protected
           document alone wears the mask of a password, the
           parent never asks the password of a broken file;
            lot 373: 'locked' for a certificate-locked file */
        var reason = 'broken';
        try {
          /* lot 413: the skeleton of this open answers again, the copy
             walked back to its ciphertext carries the same bytes */
          final s = skel;
          reason = openRefusalReasonOf(s ?? skeletonOf(path, log: wlog));
        } catch (_) {
          /* the reason never masks the error of the open */
        }
        /* lot 460: pdfium names the cause it met itself: a
           document that wants a password answers so, whatever our
           window saw before. The dialog opens on that word alone,
           and a broken file keeps its own ( its message carries
           no password ) */
        if (reason == 'broken' && pdfiumSaysPassword(e)) {
          reason = 'password';
        }
        return {'ok': false, 'error': '$e',
            'reason': reason};
      }
    }
    if (cmd == 'render') {
      final path = r['path'];
      final page = r['page'];
      final scale = r['scale'];
      final rot = r['rot'];
      final invert = r['invert'] == true;
      /* lot 329: the editing view asks its pages bare, the
         annotations of the file are baked into the raster of
         pdfium: the import of the lot 321 already holds them
         as marks, the view hides the originals here so a
         move or a delete never leaves a ghost underneath; the
         reader, the print dialog and the exports keep the
         annotated pages, the save of the editor drops every
         seat of the file anyway ( lot 311 ) */
      final bare = r['annots'] == false;
      /* lot 229: the id names the sidecar file of the payload, it
         rides every render request of the client */
      final id = r['id'];
      if (path is! String || page is! int || scale is! num ||
          id is! int) {
        return {'ok': false, 'error': 'bad args'};
      }
      /* lot 206octier: the crop walks the rect of the visible area
         in display points ( left, top, width, height, the axes
         already swapped by the rotation ), a request without it
         keeps the whole page on the road of the lot 205 */
      var cropPts = const <double>[];
      final rawCrop = r['crop'];
      if (rawCrop is List &&
          rawCrop.length == 4 &&
          rawCrop.every((v) => v is num && v >= 0)) {
        cropPts = [for (final v in rawCrop) (v as num).toDouble()];
      }
      final doc = docs[path];
      if (doc == null) return {'ok': false, 'error': 'not open'};
      /* lot 415: the page of the protocol is 1..pageCount, the list
         of pdfrx is 0..pageCount-1: a caller that slips a 0 used to
         reach "doc.pages[-1]" and answer a stack trace where a
         refusal belongs ( 55 of them in the log of the 15/12 ) */
      if (page < 1 || page > doc.pages.length) {
        return {
          'ok': false,
          'error': 'page $page outside 1..${doc.pages.length}',
        };
      }
      try {
        final p = doc.pages[page - 1];
        /* the rotation of the tile bakes into the pixels ( lot
           182 ): an odd number of quarter turns swaps the axes */
        final swap = rot is int && (rot & 1) == 1;
        /* lot 205: the zoom asks its tiles at the scale of the zoom,
           the clamp keeps a giant zoom inside a sane buffer. Lot
           232: the budget of pixels walked BEFORE the buffer, a
           giant page ( a poster of dozens of megapixels ) rendered
           at the scale the budget allowed and never died inside
           the wall of the 8192. Lot 609: the budget walks out, the
           callers own their fit ( overviewScaleOf of the machine
           profile for the whole-page asks, the crop of the window
           for the stage, ADR 0017 ), the wall of the 8192 stays
           the guard of the whole-page road alone. */
        final eff = scale.toDouble();
        final w = ((swap ? p.height : p.width) * eff)
            .round()
            .clamp(1, 8192)
            .toInt();
        final h = ((swap ? p.width : p.height) * eff)
            .round()
            .clamp(1, 8192)
            .toInt();
        /* lot 206vingtseptier: the base road of the tile ( the
           thumbnails, the continuous view, the base of the zoom )
           rides fullWidth/fullHeight: in pdfrx 3.x the pair
           width/height names the SUB-AREA of the page in pixels (
           the corner at the origin, 72 dpi ), the run read a corner
           of the page in every thumbnail. The pair
           fullWidth/fullHeight names the virtual size the whole
           page scales into, the same road the crop rides since the
           lot 205 */
        final annotMode = bare
            ? PdfAnnotationRenderingMode.none
            : PdfAnnotationRenderingMode.annotationAndForms;
        var rendered = cropPts.length == 4
            ? await _renderCrop(p, cropPts, eff, swap,
                annotationRenderingMode: annotMode)
            : await p.render(
                fullWidth: w.toDouble(),
                fullHeight: h.toDouble(),
                annotationRenderingMode: annotMode);
        /* lot 254: a page pdfium refuses whole ( the annotation of
           a foreign producer can break the walk, the file reads in
           the other readers ) answers its pixels WITHOUT them: the
           page without its annotations beats a blank one, the
           trust panel keeps its list of the annotations anyway.
           Lot 329: a bare ask already walked without them, the
           retry stays the road of the annotated asks alone */
        if (!bare) {
          rendered ??= cropPts.length == 4
              ? await _renderCrop(p, cropPts, eff, swap,
                  annotationRenderingMode:
                      PdfAnnotationRenderingMode.none)
              : await p.render(
                  fullWidth: w.toDouble(),
                  fullHeight: h.toDouble(),
                  annotationRenderingMode:
                      PdfAnnotationRenderingMode.none);
        }
        /* pdfrx stays silent on a failed render: the page answers
           its error */
        if (rendered == null) {
          return {'ok': false, 'error': 'render failed'};
        }
        /* lot 206douzecier: a raw render answers the BGRA buffer
           alone, no encoder rides the tile: pdfium renders the clip
           natively in a blink, while the pure Dart JPEG of the
           crop of a zoomed page ( around 1.7 megapixels ) asked
           half a minute to minutes of the debug VM, the tile
           never landed inside the window of the client. The parent
           uploads the bytes to the gpu, the zoom reads sharp
           behind the debounce, the small base tiles keep the JPEG
           road of the lot 181 */
        if (r['raw'] == true) {
          /* lot 229: the buffer lands raw in its sidecar file, no
             base64 encode rides the answer; the JSON that names it
             lands after the bytes, the parent never reads a
             payload half written */
          File('${outDir.path}/${payloadFileName(token, id)}')
              .writeAsBytesSync(rendered.pixels);
          final w = rendered.width;
          final h = rendered.height;
          rendered.dispose();
          return {'ok': true, 'bin': 'raw', 'w': w, 'h': h};
        }
        /* lot 206: the inversion died with the night mode, the
           plain pixels walk to the encoder without a copy: the
           peak of one boosted tile halves, the worker stays under
           the memory cap of its job */
        final pixels = invert
            ? Uint8List.fromList(rendered.pixels)
            : rendered.pixels;
        /* the night mode of the lot 186 inverts the pixels before
           the encode */
        if (invert) invertBgra(pixels);
        /* lot 206septier: 80 for the tiles of the zoom, the page
           reads sharp and the encode of the worker drops a notch */
        final jpeg = bgraToJpeg(
            (pixels, rendered.width, rendered.height, 80));
        /* lot 206nonier: the PdfImage of pdfrx carries the raw
           buffer, its contract asks a dispose after use: the
           native memory of every tile leaves with the encode done,
           the peak of the worker stays flat ( the encode reads the
           pixels before, the copy of the invert path owns its
           bytes ) */
        rendered.dispose();
        if (jpeg == null) return {'ok': false, 'error': 'render failed'};
        /* lot 229: the jpeg lands raw in its sidecar file, the
           JSON answer names it and carries no byte */
        File('${outDir.path}/${payloadFileName(token, id)}')
            .writeAsBytesSync(jpeg);
        return {'ok': true, 'bin': 'jpeg'};
      } catch (e) {
        return {'ok': false, 'error': '$e'};
      }
    }
    if (cmd == 'search') {
      final path = r['path'];
      final query = r['query'];
      if (path is! String || query is! String) {
        return {'ok': false, 'error': 'bad args'};
      }
      final doc = docs[path];
      if (doc == null) return {'ok': false, 'error': 'not open'};
      try {
        final hits = <Map<String, dynamic>>[];
        for (var pi = 0; pi < doc.pages.length; pi++) {
          final p = doc.pages[pi];
          String? text;
          try {
            text = await p.loadSearchText();
          } catch (_) {
            /* a page without a search text falls back to the raw */
          }
          text ??= (await p.loadText())?.fullText;
          if (text == null || text.isEmpty) continue;
          final found = findHits(text, query);
          if (found.isEmpty) continue;
          final raw = await p.loadText();
          final charRects = raw?.charRects ?? const [];
          for (final h in found) {
            final rects = <List<double>>[];
            final end = h.start + h.length;
            for (var ci = h.start; ci < end && ci < charRects.length; ci++) {
              final cr = charRects[ci];
              /* the rects leave in PDF page coordinates ( y up ),
                 the parent converts them to its display frame */
              rects.add([cr.left, cr.top, cr.right, cr.bottom]);
            }
            hits.add({
              'page': pi + 1,
              'start': h.start,
              'len': h.length,
              'rects': mergeRects(rects),
            });
          }
        }
        return {'ok': true, 'hits': hits};
      } catch (e) {
        return {'ok': false, 'error': '$e'};
      }
    }
    if (cmd == 'text') {
      final path = r['path'];
      final page = r['page'];
      if (path is! String || page is! int) {
        return {'ok': false, 'error': 'bad args'};
      }
      final doc = docs[path];
      if (doc == null) return {'ok': false, 'error': 'not open'};
      try {
        if (page < 1 || page > doc.pages.length) {
          return {'ok': false, 'error': 'page out of range'};
        }
        final raw = await doc.pages[page - 1].loadText();
        if (raw == null) return {'ok': false, 'error': 'no text'};
        final rects = <List<double>>[];
        for (final cr in raw.charRects) {
          /* the rects leave in PDF page coordinates ( y up ), the
             parent converts them to its display frame */
          rects.add([cr.left, cr.top, cr.right, cr.bottom]);
        }
        return {'ok': true, 'text': raw.fullText, 'rects': rects};
      } catch (e) {
        return {'ok': false, 'error': '$e'};
      }
    }
    if (cmd == 'outline') {
      final path = r['path'];
      if (path is! String) return {'ok': false, 'error': 'bad args'};
      final doc = docs[path];
      if (doc == null) return {'ok': false, 'error': 'not open'};
      try {
        final nodes = await doc.loadOutline();
        return {
          'ok': true,
          'outline': [for (final n in nodes) outlineNodeToMap(n)],
        };
      } catch (e) {
        return {'ok': false, 'error': '$e'};
      }
    }
    if (cmd == 'signatures') {
      final path = r['path'];
      final rawTrusted = r['trusted'];
      final trusted = rawTrusted is List
          ? {for (final e in rawTrusted) if (e is String) e}
          : const <String>{};
      if (path is! String) return {'ok': false, 'error': 'bad args'};
      try {
        /* the raw bytes stay in the sandbox: the verifier walks
           the /Sig objects and checks them ( digest of the
           ByteRange, RSA of the CMS, chain, dates ) */
        final bytes = await File(path).readAsBytes();
        var raw = readSignaturesRaw(bytes);
        var digestBytes = bytes;
        /* lot 372: when the sandbox copy was decrypted in place, the
           file on disk is the clear copy but the signature covers
           the ORIGINAL ciphertext: digest the original bytes and
           decrypt only the /Contents strings of the raw list */
        final snap = encState[path];
        if (snap != null) {
          /* lot 405: the ciphertext lives next to the clear copy, it is
             read HERE, at the rare moment a signature check runs */
          try {
            digestBytes = await File(snap.cipherPath).readAsBytes();
            raw = readSignaturesRaw(digestBytes);
            /* lot 411: the key lives in the core when the session of the
               core wrote the copy, so the object key of every /Contents
               stays there too: this handler holds the clear strings and
               never a key */
            final core = snap.session;
            final key = snap.fk;
            if (core != null) {
              raw = decryptSignatureContents(raw, snap.enc, null,
                  viaCore: (int objNum, int genNum, Uint8List c) =>
                      core.decryptStream(objNum, genNum, c));
            } else if (key != null) {
              raw = decryptSignatureContents(raw, snap.enc, key);
            }
          } catch (_) {
            /* the cipher left with the folder: the digest falls back on the
               clear copy, the answer of the lots 367-391 */
            digestBytes = bytes;
            raw = readSignaturesRaw(bytes);
          }
        }
        final infos =
            verifyPdfSignatures(digestBytes, raw, trusted: trusted);
        return {
          'ok': true,
          'signatures': [for (final s in infos) s.toMap()],
        };
      } catch (e) {
        return {'ok': false, 'error': '$e'};
      }
    }
    if (cmd == 'links') {
      final path = r['path'];
      if (path is! String) return {'ok': false, 'error': 'bad args'};
      final doc = docs[path];
      if (doc == null) return {'ok': false, 'error': 'not open'};
      try {
        final links = <Map<String, dynamic>>[];
        for (var pi = 0; pi < doc.pages.length; pi++) {
          final p = doc.pages[pi];
          try {
            final ls = await p.loadLinks(compact: true);
            for (final l in ls) {
              links.add({
                'page': pi + 1,
                'rects': [
                  for (final rc in l.rects)
                    [rc.left, rc.top, rc.right, rc.bottom],
                ],
                'url': l.url?.toString(),
                'dest': l.dest?.pageNumber,
              });
            }
          } catch (_) {
            /* a page without readable annotations answers nothing */
          }
        }
        return {'ok': true, 'links': links};
      } catch (e) {
        return {'ok': false, 'error': '$e'};
      }
    }
    if (cmd == 'docinfo') {
      /* lot 187: the trust panel, the file scanned by the pure
         domain, the page count from pdfium */
      final path = r['path'];
      if (path is! String) return {'ok': false, 'error': 'bad args'};
      try {
        final all = File(path).readAsBytesSync();
        /* lot 250 ( R7 ): the scan walks a bounded window ( the
           head plus the tail of the file ), the trailer keeps the
           /Encrypt detection, a giant file stops flooding the
           memory of the worker */
        final bytes = scanWindow(all);
        /* lot 217 ( R2 ): the scan walks the SKELETON of the file
           ( the structural text without the content of the
           streams, the object streams ride inflated, the
           dictionaries of the modern files live inside them ).
           The inflated content streams of the lots before carried
           the markers of the binary noise ( the trigramtes base64
           of an embedded payload read as /JS ), one file in four
           of the real corpus answered a false alert, the skeleton
           keeps the true dictionary keys alone */
        final doc = docs[path];
        final info = scanDocInfo(
            pdfSkeleton(latin1.decode(bytes), bytes),
            pageCount: doc?.pages.length ?? 0);
        return {'ok': true, 'info': info.toMap()};
      } catch (e) {
        return {'ok': false, 'error': '$e'};
      }
    }
    if (cmd == 'close') {
      final path = r['path'];
      final doc = path is String ? docs.remove(path) : null;
      if (path is String) {
        /* lot 405: the ciphertext of a decrypted-in-place copy leaves with
           the document ( it is a whole second copy on the disk ) */
        final snap = encState.remove(path);
        if (snap != null) {
          /* lot 411: the key of the core leaves with the document, its
             zeroed bytes and its registry row with it */
          snap.close();
          try {
            final cipher = File(snap.cipherPath);
            if (cipher.existsSync()) cipher.deleteSync();
          } catch (_) {
            /* the folder is swept with the session anyway */
          }
          /* lot 412: the CLEAR copy leaves with the document as well.
             The parent copies the file again on its next open ( its
             cache of copies answers a path that no longer exists ), so
             a sandbox holds no plaintext of a protected document once
             the tab is closed, and a reload asks its password again
             instead of reading a copy that lost its /Encrypt. */
          try {
            final clear = File(path);
            if (clear.existsSync()) clear.deleteSync();
          } catch (_) {
            /* the folder is swept with the session anyway */
          }
        }
      }
      doc?.dispose();
      return {'ok': true};
    }
    return {'ok': false, 'error': 'unknown cmd'};
  }

  /* lot 206dixseptier: the throttles of the error lines of the
     scan, a broken folder or a half written request would spam the
     log every twenty milliseconds */
  int scanErrors = 0;
  int reqErrors = 0;

  /* lot 206vingtsixier: one scan at a time. The periodic timer
     fires every twenty milliseconds into an async scan, the open
     handler of a big file suspends for seconds while its request
     file still sits on the folder: every next tick read the same
     request again and relaunched it, the run of the lot
     206vingtcinqier traced the same open handled seventy five
     times inside one minute, its storm of duplicated answers met
     the sixty seconds timeout of the parent and the first page
     froze with it ( the crash of the typed rate landed in the
     same storm ). The guard below keeps one pass at a time, the
     request file dies inside its own pass before the next pass
     can read it again */
  bool scanning = false;

  Future<void> scanPass() async {
    List<File> files;
    try {
      files = inDir.listSync().whereType<File>().toList();
    } catch (e) {
      /* lot 206dixseptier: a poll that cannot read its folder says
         so, the silence of a mute child reads here */
      if (scanErrors < 10) {
        scanErrors++;
        wlog('scan failed: $e');
      }
      return;
    }
    final prefix = 'req-$token-';
    /* lot 206vingthuitier: the pass reads every request first,
       then walks them BY PRIORITY: the single worker serializes
       every render of the editor ( the thumbnails of the rail,
       the base tiles, the sharp whole pages of the zoom ), the
       file order of the folder ( alphabetical names, req-...-10
       walks before req-...-2 ) never owns the queue again. The
       renders carry their pri ( 0 the page on stage, 1 the
       neighbour, 2 the thumbnails ), a call without pri ( the
       open, the reads of the user ) walks first, the id keeps
       the order inside a priority */
    final reqs = <Map<String, dynamic>>[];
    final reqFiles = <File>[];
    for (final f in files) {
      /* lot 191: only the requests of this session are read, a
         foreign file stays for its own worker */
      final name = f.path.split(RegExp(r'[\\/]')).last;
      if (!name.startsWith(prefix)) continue;
      try {
        final r = parseResponse(f.readAsStringSync());
        if (r == null || r['token'] != token) {
          f.deleteSync();
          continue;
        }
        reqs.add(r);
        reqFiles.add(f);
      } catch (e) {
        /* a half written request waits the next pass */
      }
    }
    final order = List<int>.generate(reqs.length, (k) => k);
    order.sort((a, b) {
      final pa = reqs[a]['pri'] is int ? reqs[a]['pri'] as int : 0;
      final pb = reqs[b]['pri'] is int ? reqs[b]['pri'] as int : 0;
      if (pa != pb) return pa.compareTo(pb);
      final ia = reqs[a]['id'] is int ? reqs[a]['id'] as int : 0;
      final ib = reqs[b]['id'] is int ? reqs[b]['id'] as int : 0;
      return ia.compareTo(ib);
    });
    for (final k in order) {
      final f = reqFiles[k];
      final r = reqs[k];
      try {
        final id = r['id'];
        /* lot 206dixseptier: a request rides the log before its
           handler, a hang of the open or of the render reads here */
        wlog('request id=$id cmd=${r['cmd']} seen');
        final res = await handle(r);
        if (id is int) {
          res['id'] = id;
          res['token'] = token;
          File('${outDir.path}/${responseFileName(token, id)}')
              .writeAsStringSync(jsonEncode(res));
          wlog('answer id=$id written');
        }
        f.deleteSync();
      } catch (e) {
        /* a half written request waits the next pass */
        /* lot 206dixseptier: a handler that dies says its reason,
           throttled like the scan */
        if (reqErrors < 10) {
          reqErrors++;
          wlog('request failed: $e');
        }
      }
    }
  }

  /* the guard wrapper walks AFTER its pass: a local function of
     the Dart reads only the locals declared BEFORE it ( the
     lesson of the failed build of the lot 206vingtsixier ) */
  Future<void> scan() async {
    if (scanning) return;
    scanning = true;
    try {
      await scanPass();
    } finally {
      scanning = false;
    }
  }

  /* lot 229: the loop wakes on the events of the in/ folder ( the
     native change notifications of the platform ), the pass lands
     twenty milliseconds after the first event of a burst: a
     request file is created before its bytes, the debounce gives
     the parent the time to flush and one pass reads the whole
     burst. The half second scan stays the safety net of a missed
     event. A worker that watches its folder wakes nothing while
     it idles ( the twenty milliseconds scan of the lots before
     woke it fifty times a second, a laptop paid it in sleep ), a
     refused watch walks the old scan alone. */
  bool watchOk = false;
  bool scanQueued = false;
  Timer? fallbackScan;
  void queueScan() {
    if (scanQueued || !watchOk) return;
    scanQueued = true;
    Timer(const Duration(milliseconds: 20), () {
      scanQueued = false;
      scan();
    });
  }

  void startFallbackScan() {
    fallbackScan ??= Timer.periodic(
        const Duration(milliseconds: 20), (_) => scan());
  }

  try {
    /* the stream of the watch stays alive on its own: the native
       watcher of dart:io owns its source, the worker dies with
       its parent and the folder leaves with it */
    inDir.watch().listen((_) => queueScan(),
        onError: (Object e) {
      wlog('in watch down: $e, the scan alone carries the '
          'requests');
      watchOk = false;
      startFallbackScan();
    });
    watchOk = true;
    wlog('in watch ok');
  } catch (e) {
    wlog('in watch refused: $e, the scan alone carries the '
        'requests');
  }
  if (watchOk) {
    Timer.periodic(const Duration(milliseconds: 500), (_) => scan());
  } else {
    startFallbackScan();
  }
  /* the worker lives until the parent kills it */
  await Completer<void>().future;
}

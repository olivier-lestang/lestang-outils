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
    Lot 615: the wall of the lot 232 read the PAGE the ask lived
    in even on the crop road: a big map page ( 3600 pt wide )
    capped every crop ask above 8192 / 3600 = 2.27, the cells of
    the visible grid above 200 % answered bitmaps at the scale of
    the cap and their seats painted them at their natural size:
    the tiles shrank inside their seats and white gaps grew
    between them with the zoom ( the REGION map read broken from
    200 %, the A4 pages never crossed the wall ). The wall reads
    the CROP the ask names now ( ADR 0017 ): the buffer the
    render owns is the crop alone, an honest ask never walks a
    silent shrink again.
    Lot 616: the wall doubles for the 8K screens. The honest
    rasters of the era walk closer to the old bound than the lot
    wants: the whole-page asks of the handle ( the print dialog,
    the OCR probes, the exports ) read a big page ( the REGION
    map of 3600 pt, the A0 poster of 3370 pt ) at the dpi the 8K
    screens ask and cross the 8192, the cells of a screen of a
    strong dpr walk the same road. The bound walks to 16384
    pixels per side ( ADR 0017 ): the wall stays the allocation
    guard of a hostile or stale ask, never a policy that shrinks
    an honest raster, and the worst allocation of the guard
    quadruples ( 1 GiB of BGRA for a square crop at the bound,
    the doctrine keeps refusing the silent shrink ).
    */
/* Lot 235: the text request. The worker answers the full text of
   one page with the rect of every character ( PDF page
   coordinates, y up ), the selection layer of the reader reads
   it.
    */
import 'dart:async';
import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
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

part 'pdf_render_native.dart';
part 'pdf_worker_handle.dart';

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

/* Lot 615: the wall of the crop asks. The guard of the lot 205
   read the FULL PAGE: a big map page ( 3600 pt wide ) capped
   every crop ask above 8192 / 3600 = 2.27 and the tiles of the
   visible grid landed at the scale of the cap, smaller than
   their seats ( the white gaps of the zoom above 200 % ). The
   wall reads the CROP the ask names now: the buffer the render
   owns is the crop alone ( pdfrx allocates the pixels of the
   crop, its fullWidth only walks the matrix ), an honest ask
   keeps its scale, a hostile or stale ask stays bounded at the
   wall. Lot 616: the bound doubles to 16384 pixels a side ( the
   honest rasters of the 8K screens walk closer to the 8192 than
   the lot wants, ADR 0017 ). Pure, the test suite walks it. */
double cropWallOf(double scale, double cropW, double cropH) {
  var vs = scale;
  if (cropW > 0 && 16384 / cropW < vs) vs = 16384 / cropW;
  if (cropH > 0 && 16384 / cropH < vs) vs = 16384 / cropH;
  return vs;
}

/* lot 206octier: the render of one sub-region of the page, the
   architecture of the mature readers: the rect walks in display
   points, the scale of the zoom maps it into the pixels of the
   full page, and pdfrx answers the pixels of the crop alone (
   its fullWidth keeps the scale ). No dart:math here, two ifs
   keep the min and the floor of every edge.
   Lot 615: the clamp of the lot 205 read the page and capped the
   scale of a giant page in silence; the wall walks the crop the
   ask names now ( cropWallOf ), the buffer the raster owns.
   Lot 206nonier: pdfrx 3.2.0 names its rendered image PdfImage (
   the PdfPageImage of the old docs does not exist ), the answer
   of render is a Future<PdfImage?>. */
Future<PdfImage?> _renderCrop(PdfPage p, List<double> pts, double scale,
    bool swap,
    {PdfAnnotationRenderingMode annotationRenderingMode =
        PdfAnnotationRenderingMode.annotationAndForms}) async {
  if (pts.length != 4 ||
      pts.any((v) => !v.isFinite) ||
      pts[2] <= 0 || pts[3] <= 0 ||
      scale <= 0 || !scale.isFinite) {
    return null;
  }
  final dispW = swap ? p.height : p.width;
  final dispH = swap ? p.width : p.height;
  final vs = cropWallOf(scale, pts[2], pts[3]);
  /* A wall that lowers the scale is an honest REFUSAL here. Rendering
     smaller and letting the seat stretch the answer would reintroduce
     the exact resampling the physical grid exists to prevent. */
  if (vs <= 0 || vs != scale) return null;
  /* pdfrx accepts doubles here. Keeping the exact virtual full page
     preserves the scale; rounding both dimensions independently would
     change it and shift every tile of the page. */
  final fw = dispW * vs;
  final fh = dispH * vs;
  if (!fw.isFinite || !fh.isFinite || fw < 1 || fh < 1) return null;
  final fullW = fw.floor();
  final fullH = fh.floor();
  var x = (pts[0] * vs).round();
  var y = (pts[1] * vs).round();
  var w = (pts[2] * vs).round();
  var h = (pts[3] * vs).round();
  if (x < 0) x = 0;
  if (x > fullW - 1) x = fullW - 1;
  if (y < 0) y = 0;
  if (y > fullH - 1) y = fullH - 1;
  if (w < 1 || h < 1) return null;
  if (w > fullW - x) w = fullW - x;
  if (h > fullH - y) h = fullH - y;
  if (w < 1 || h < 1) return null;
  return p.render(
      x: x,
      y: y,
      width: w,
      height: h,
      fullWidth: fw,
      fullHeight: fh,
      annotationRenderingMode: annotationRenderingMode);
}

/* Shared state for the request handler part. The bootstrap and the scan
   loop keep their existing locals and pass them to this private context. */
class _PdfWorkerContext {
  _PdfWorkerContext({
    required this.token,
    required this.wlog,
    required this.docs,
    required this.encState,
    required this.portableRender,
    required this.inDir,
    required this.outDir,
  });

  final String token;
  final void Function(String) wlog;
  final Map<String, PdfDocument> docs;
  final Map<String, WorkerEncState> encState;
  final _PortablePdfRenderNative portableRender;
  final Directory inDir;
  final Directory outDir;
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
  /* lot 406: a crypt symbol that never resolved is INVISIBLE: the app
      is slower and nobody knows why. One line at start tells which core
      walks ( the same rule as the OCR worker, whose refusal is loud ).
      Lot 612: the Dart twins left, the line stays the honest tell of
      the core of this runner. */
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

  final context = _PdfWorkerContext(
      token: token,
      wlog: wlog,
      docs: docs,
      encState: encState,
      /* Lot 645: the portable PDFium context is lazy and process-lived.
         pdfrx stays active until this confined worker dies, so no nested
         FPDF_DestroyLibrary runs during a session. Documents still close
         explicitly on replacement and on the close command. */
      portableRender: _PortablePdfRenderNative(),
      inDir: inDir,
      outDir: outDir);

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
        final res = await context.handle(r);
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


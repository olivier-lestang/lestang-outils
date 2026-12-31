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

import 'pdf_fnv1a.dart';
import 'pdf_pool_policy.dart';
import 'pdf_shared_tile_ffi.dart';
import 'pdf_tile_cache.dart';
import 'pdf_worker_protocol.dart';
import 'open_secret.dart' show writeOpenSecret;
import 'render_stats.dart';
import 'respawn_policy.dart';

import 'worker_timeouts.dart';
import 'package:lestang_outils/core/worker_death.dart'
    show bundleLogTail;

// Split into parts below 1000 lines; all declarations share this private scope.
part 'pdf_render_shard.dart';
part 'pdf_native_raw_client.dart';
part 'pdf_native_raw_probe.dart';
part 'pdf_render_facade.dart';
part 'pdf_render_reads.dart';
part 'pdf_render_tile_queue.dart';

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

/// Bounds of the exact double scale accepted by the native crop matrix.
/// The integer dpi fallback keeps its older 10...1200 range for whole
/// pages; a raw crop owns a small bitmap even when its scale is high.
bool nativeTileScaleOk(double scale) =>
    scale.isFinite && scale >= 0.01 && scale <= 100.0;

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

/// Validates the portable raw tile contract without transforming a byte.
/// The native producer owns BGRA order, alpha and top-down orientation;
/// width, height, packed stride and exact payload size must all agree.
bool nativeBgraTileOk(
    Uint8List bytes,
    int widthPx,
    int heightPx,
    int strideBytes,
    String format,
    String orientation) {
  if (widthPx < 1 ||
      heightPx < 1 ||
      widthPx > 4096 ||
      heightPx > 4096 ||
      widthPx * heightPx > 5000000) {
    return false;
  }
  final expectedStride = widthPx * 4;
  final expectedBytes = expectedStride * heightPx;
  return format == 'bgra8888' &&
      orientation == 'top-down' &&
      strideBytes == expectedStride &&
      bytes.length == expectedBytes &&
      bytes.length <= 32 * 1024 * 1024;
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


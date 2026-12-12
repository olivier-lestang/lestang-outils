/* The protocol of the confined render worker ( lot 181 ): one JSON request
   per file in the in/ folder of the working directory, one JSON
   response per file in out/, the ids keep the pairs. Files instead
   of pipes: the native spawn of Windows hands no pipe to Dart.
   Pure code, the test suite walks it.
   The lot 186 adds the reading requests: search ( the text of every
   page with its hit rects in PDF page coordinates ), outline ( the
   bookmarks as nested maps ) and links ( the link annotations with
   their rects ), and the invert flag of the render for the night
   mode. The lot 187 adds the docinfo request ( the trust panel ),
   the lot 191 adds the session token: the file names carry it and
   every response repeats it, a file planted in the working folder
   by another process cannot spoof an answer. The lot 195 factors
   the channel out to core/file_channel. Lot 199: the folder is
   the render worker of the PDF editor, the name "sandbox" was
   confusing ( the confinement itself is the shared module
   core/os_sandbox, it also serves the network worker of the
   internet tools ). Lot 225: the open request carries the
   optional pass field, the password of an encrypted PDF the
   parent already asked the user for, the worker hands it to
   pdfium and never echoes it back.
   Lot 229: the binary channel. The payload of a render answer
   lands raw in a sidecar file ( res-<token>-<id>.bin ), the JSON
   answer of the same id names it and stays small, no base64 walks
   the channel anymore. The version of the protocol rides every
   request, the pair ( client, worker ) ships inside one binary.
   Lot 232: the pixel budget of a giant page, the clamp walks the
   scale of the render down until the answer fits the budget.
   SPDX-License-Identifier: MIT. */
import 'dart:math' show sqrt;
import 'dart:typed_data';

export 'package:lestang_outils/core/file_channel/file_channel.dart';

/// One document opened inside the worker.
class WorkerDoc {
  WorkerDoc(this.path, this.pageCount, this.sizes, {this.crypt});

  final String path;
  final int pageCount;

  /// The width and height of every page, in points.
  final List<List<double>> sizes;

  /// The crypt report of an encrypted file ( lot 367 ), null when
  /// the file carries no readable /Encrypt. The password never
  /// rides the channel, only its verdict.
  final Map<String, dynamic>? crypt;

  Map<String, dynamic> toMap() => {
        'path': path,
        'pages': pageCount,
        'sizes': sizes,
        'crypt': crypt,
      };

  static WorkerDoc? fromMap(Map<String, dynamic> m) {
    final path = m['path'];
    final pages = m['pages'];
    if (path is! String || pages is! int) return null;
    final raw = m['sizes'];
    final sizes = <List<double>>[];
    if (raw is List) {
      for (final s in raw) {
        if (s is List && s.length == 2) {
          sizes.add([(s[0] as num).toDouble(), (s[1] as num).toDouble()]);
        }
      }
    }
    final rawCrypt = m['crypt'];
    return WorkerDoc(path, pages, sizes,
        crypt: rawCrypt is Map
            ? Map<String, dynamic>.from(rawCrypt)
            : null);
  }
}

/* lot 195: the file names, the JSON encode/decode and the session
   token moved to the shared core/file_channel ( the net worker uses
   the same channel ), they stay re-exported here for the callers of
   the PDF worker. */

/// The render request ( lot 181/182, invert of the lot 186, crop
/// of the 206octier, raw of the 206douzecier ): [crop] walks the
/// rect of the visible area in display points ( left, top, width,
/// height, the axes already swapped by the rotation ), null
/// renders the whole page; [raw] asks the BGRA buffer of the
/// pixels instead of an encoded JPEG: the pure Dart encoder asks
/// half a minute to minutes of a debug VM for the crop of a
/// zoomed page, the raw answer lands in seconds. [pri] ( lot
/// 206vingthuitier ) names the priority in the queue of the
/// worker: 0 the page on stage, 1 the neighbour of the implicit
/// scrolling, 2 the thumbnails of the rail, a call without pri (
/// the open, the reads of the user, the base of the continuous
/// view ) walks first. [annots] ( lot 329 ) keeps the
/// annotations of the file on the page: false asks a bare
/// raster, the editing view hides the baked originals behind
/// the marks its import already holds ( lot 321 ), the
/// reader and the exports keep the default.
Map<String, dynamic> renderCmd(String path, int page, double scale,
        {int rot = 0,
        bool invert = false,
        List<double>? crop,
        bool raw = false,
        bool annots = true,
        int pri = 0}) =>
    {'cmd': 'render', 'path': path, 'page': page, 'scale': scale, 'rot': rot, 'invert': invert, 'crop': crop, 'raw': raw, 'annots': annots, 'pri': pri};

/* lot 206douzecier: the raw answer of a crop render, the BGRA
   buffer of the visible area with its size in pixels: pdfium
   renders the clip natively in a blink, no encode rides the
   answer, the parent uploads the bytes to the gpu and the zoom
   reads sharp behind the debounce. Pure value, the test suite
   walks it */
class PdfRawTile {
  final Uint8List pixels;
  final int width;
  final int height;
  const PdfRawTile(this.pixels, this.width, this.height);
}

/// The search request ( lot 186 ): the worker answers the hits of
/// every page with their merged character rects in PDF page
/// coordinates ( y up ).
Map<String, dynamic> searchCmd(String path, String query) =>
    {'cmd': 'search', 'path': path, 'query': query};

/// The outline request ( lot 186 ): nested maps title/page/children.
Map<String, dynamic> outlineCmd(String path) =>
    {'cmd': 'outline', 'path': path};

/// The links request ( lot 186 ): one map per link with page, rects
/// in PDF page coordinates, url and dest.
Map<String, dynamic> linksCmd(String path) => {'cmd': 'links', 'path': path};

/// The docinfo request ( lot 187 ): the worker scans the raw bytes of
/// the file ( Info dictionary, encryption, JavaScript, open action,
/// signature ) and answers the map of a DocInfo.
Map<String, dynamic> docInfoCmd(String path) =>
    {'cmd': 'docinfo', 'path': path};
/// The text request ( lot 235 ): the full text of one page with the
/// rect of every character ( PDF page coordinates, y up ), the
/// selection layer of the reader reads it.
Map<String, dynamic> textCmd(String path, int page) =>
    {'cmd': 'text', 'path': path, 'page': page};

/// The signatures request ( lot 241 ): the worker reads the raw
/// file in the sandbox, walks the /Sig objects and verifies them
/// ( digest of the ByteRange, RSA of the CMS, chain, dates ). The
/// trusted fingerprints of the user ride along.
Map<String, dynamic> signaturesCmd(
        String workerPath, List<String> trusted) =>
    {'cmd': 'signatures', 'path': workerPath, 'trusted': trusted};


/* lot 232: the pixel budget of a giant page. A page of dozens of
   megapixels ( a poster, a cad drawing ) asks a buffer no small
   machine holds: the clamp walks the scale of the render down
   until the answer fits the budget, the worker answers a sane
   tile instead of dying inside its memory cap. Pure math, the
   test suite walks the clamp without an engine. */
const int kGiantTilePixels = 16 * 1024 * 1024;

/// The ceiling of ONE raw answer that crosses the channel ( lot
/// 232 ): the worker clamps at [kGiantTilePixels], the parent
/// checks the answer again, a defense in depth against a worker
/// of an older build.
const int kMaxAnswerPixels = 20 * 1024 * 1024;

/// The scale that keeps [dispW] x [dispH] display points inside
/// [budget] pixels ( lot 232 ): the scale untouched when the
/// page already fits, min( scale, sqrt( budget / pixels ) )
/// when it does not. The guards keep the degenerate sizes of a
/// broken document on the road of the clamps of the worker.
double clampScaleToPixelBudget(
    num dispW, num dispH, double scale, int budget) {
  final pixels = (dispW * dispH).toDouble();
  if (pixels <= 0 || budget <= 0 || scale <= 0) return scale;
  if (pixels * scale * scale <= budget) return scale;
  final f = sqrt(budget / pixels);
  return f < scale ? f : scale;
}

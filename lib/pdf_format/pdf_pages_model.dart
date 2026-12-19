/* Pure model of the PDF page organiser: the page list holds only
   the original number of the page, the cumulative rotation and the
   selection flag; the helpers below stay free of every plugin
   import, the test suite runs them without the pdfium engine.
   Standard(s): none, pure application model.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// One page of the organiser: the original number of the page in
/// the opened document, the cumulative rotation and the selection.
class PdfPageModel {
  PdfPageModel(this.number,
      {this.docIndex = 0,
      this.uid = 0,
      this.rotation = 0,
      this.selected = false});

  /// The number of the page in its document, the first page is 1.
  final int number;

  /// The document the page lives in: 0 the opened file, the
  /// insertions of the lot 174 ( a blank page, the pages of
  /// another PDF ) count theirs behind.
  final int docIndex;

  /// The identity of the page on stage: the marks and the keys of
  /// the grid read it, the numbers of two documents would collide
  /// once the pages of another PDF join the run.
  final int uid;

  /// The cumulative rotation in degrees, always 0, 90, 180 or 270.
  int rotation;

  /// Whether the page belongs to the selection of the run.
  bool selected;
}

/// Moves one page of the list: the reorderable grid hands the index
/// of the tile the drag hovers over, the page inserts at that slot
/// once removed ( the semantic of the package, the same fix as the
/// ReorderableListView does not apply here, a page moved down the
/// list lands after its target ).
void reorderPages(List<PdfPageModel> pages, int oldIndex, int newIndex) {
  if (newIndex == oldIndex) return;
  final page = pages.removeAt(oldIndex);
  pages.insert(newIndex, page);
}

/// The pages of the export: the selection when it holds one page at
/// least, every displayed page otherwise.
List<PdfPageModel> exportPages(List<PdfPageModel> pages) {
  final selection = pages.where((p) => p.selected).toList();
  return selection.isEmpty ? List.of(pages) : selection;
}

/// The name of one page of the JPEG series: the number grows on
/// three digits, document-001.jpg, document-002.jpg...
String jpegName(String base, int n) =>
    '$base-${n.toString().padLeft(3, '0')}.jpg';

/// The first free number of the JPEG series: the names already taken
/// in the target folder jump over, the series never overwrites an
/// existing file.
int firstFreeNumber(Set<String> existing, String base) {
  var n = 1;
  while (existing.contains(jpegName(base, n))) {
    n++;
  }
  return n;
}

/// BGRA pixels to JPEG: the render of pdfium hands BGRA8888 over,
/// the encoder of the package image wants RGBA storage. A top level
/// function: the message of the compute call carries only sendable
/// values ( a closure written inside the state drags the whole
/// element tree into the isolate message and the isolate refuses
/// it ). lot 206septier: the old loop wrote the millions of pixels
/// of a boosted tile one by one through setPixelRgba, a crawl in
/// the debug VM ( the zoom tile missed its 60 s slot and the viewer
/// kept the base tile stretched = the pixelized page ); fromBytes
/// copies the rows with setRange and swaps the blue and the red
/// channels through the pixel views of the package, the same job
/// without the per pixel call. The pages of pdfium render opaque (
/// the alpha byte sits at 255 ), the JPEG format knows no alpha and
/// the encoder drops the channel: the compositing pass over white
/// died with the loop.
Uint8List? bgraToJpeg((Uint8List, int, int, int) args) {
  final (pixels, width, height, quality) = args;
  if (width <= 0 || height <= 0 || pixels.length < width * height * 4) {
    return null;
  }
  /* a view of the exact pixel span: the buffer of a render can be
     wider than the page and the bytesOffset of fromBytes lands the
     rows at the right place */
  final bgra = pixels.length == width * height * 4
      ? pixels
      : Uint8List.sublistView(pixels, 0, width * height * 4);
  final image = img.Image.fromBytes(
      width: width,
      height: height,
      bytes: bgra.buffer,
      bytesOffset: bgra.offsetInBytes,
      numChannels: 4,
      order: img.ChannelOrder.bgra);
  return img.encodeJpg(image, quality: quality);
}
/// The tab the strip lands on when one tab closes ( lot 180 ): the
/// right neighbour, the left one at the end of the strip, 0 when
/// the last tab closed ( the strip hides then ).
int tabAfterClose(int remaining, int closed) {
  if (remaining <= 0) return 0;
  return closed < remaining ? closed : remaining - 1;
}

/// The tab a path wakes ( lot 180 ): its index when the file is
/// already open, -1 when a new tab has to open.
int tabOfPath(List<String> paths, String path) => paths.indexOf(path);

/* The session file of the organiser ( lot 184 ): the unsaved work
   survives a crash, the file is read back at the next start. The
   marks and the pages ride as plain JSON maps, the enum of the
   mark type travels as its index. */

/// One mark as a JSON map: the type rides as its enum index.
Map<String, dynamic> markToMap({
  required int type,
  required int page,
  required double x,
  required double y,
  required double w,
  required double h,
  required List<double> points,
  required String text,
  required int color,
  required double fontSize,
  bool dashed = false,
  double opacity = 1.0,
  int rotation = 0,
  List<Map<String, dynamic>>? runs,
  List<int>? imageBytes,
  int imageWidth = 0,
  int imageHeight = 0,
}) =>
    {
      't': type,
      'p': page,
      'x': x,
      'y': y,
      'w': w,
      'h': h,
      'pts': points,
      'txt': text,
      'c': color,
      'fs': fontSize,
      /* the lot 186: the dashed stroke rides with the mark */
      'd': dashed ? 1 : 0,
      /* the lot 351: the opacity rides along, the session keeps
         the fade of the marks */
      'o': opacity,
      /* lot 354: the angle of the handle and the styled runs ride
         with the mark, a restored session keeps them whole */
      'rot': rotation,
      'runs': runs ?? const [],
      'ib': imageBytes,
      'iw': imageWidth,
      'ih': imageHeight,
    };

/// The inverse of [markToMap] with normalised numbers, null when
/// the value is not a mark map.
Map<String, dynamic>? markFromMap(dynamic m) {
  if (m is! Map) return null;
  final t = m['t'];
  final p = m['p'];
  if (t is! int || p is! int) return null;
  return {
    't': t,
    'p': p,
    'x': (m['x'] as num?)?.toDouble() ?? 0.0,
    'y': (m['y'] as num?)?.toDouble() ?? 0.0,
    'w': (m['w'] as num?)?.toDouble() ?? 0.0,
    'h': (m['h'] as num?)?.toDouble() ?? 0.0,
    'pts': ((m['pts'] as List?) ?? const [])
        .whereType<num>()
        .map((e) => e.toDouble())
        .toList(),
    'txt': (m['txt'] as String?) ?? '',
    'c': (m['c'] as num?)?.toInt() ?? 0xffdc2626,
    'fs': (m['fs'] as num?)?.toDouble() ?? 14.0,
    'd': m['d'] == 1,
    'o': (m['o'] as num?)?.toDouble() ?? 1.0,
    'rot': (m['rot'] as num?)?.toInt() ?? 0,
    'runs': [
      for (final r in (m['runs'] as List?) ?? const [])
        if (r is Map) Map<String, dynamic>.from(r),
    ],
    'ib': (m['ib'] as List?)?.whereType<int>().toList(),
    'iw': (m['iw'] as num?)?.toInt() ?? 0,
    'ih': (m['ih'] as num?)?.toInt() ?? 0,
  };
}

/// One page as a JSON map: n the original number, d the document
/// index, u the uid, r the rotation, s the selection.
Map<String, dynamic> pageToMap(
        int number, int docIndex, int uid, int rotation, bool selected) =>
    {'n': number, 'd': docIndex, 'u': uid, 'r': rotation, 's': selected};

/// The inverse of [pageToMap], null when the value is not a page.
Map<String, dynamic>? pageFromMap(dynamic m) {
  if (m is! Map) return null;
  final n = m['n'];
  final u = m['u'];
  if (n is! int || u is! int) return null;
  return {
    'n': n,
    'd': (m['d'] as num?)?.toInt() ?? 0,
    'u': u,
    'r': (m['r'] as num?)?.toInt() ?? 0,
    's': m['s'] == true,
  };
}

/// Encodes the session: the list of the tab maps under a version.
String sessionEncode(List<Map<String, dynamic>> tabs) =>
    jsonEncode({'v': 1, 'tabs': tabs});

/// Decodes a session, an empty list when the text is not one.
List<Map<String, dynamic>> sessionDecode(String text) {
  try {
    final v = jsonDecode(text);
    if (v is! Map) return const [];
    final tabs = v['tabs'];
    if (tabs is! List) return const [];
    return [
      for (final t in tabs)
        if (t is Map) Map<String, dynamic>.from(t),
    ];
  } catch (_) {
    return const [];
  }
}

/// Maps the saved document paths of a restored tab onto the files
/// that still exist ( lot 184 ): the temp files of the inserted
/// pages may be gone after a crash. Returns the kept paths and,
/// for every saved page ( in order ), its new docIndex or -1 when
/// the page drops out.
List<dynamic> remapRestoredPaths({
  required String mainPath,
  required List<String> savedPaths,
  required List<int> pageDocIndexes,
  required Set<String> existing,
}) {
  final paths = <String>[];
  final indexOf = <int, int>{};
  for (var i = 0; i < savedPaths.length; i++) {
    final p = savedPaths[i];
    if (p == mainPath || existing.contains(p)) {
      indexOf[i] = paths.length;
      paths.add(p);
    }
  }
  return [
    paths,
    [for (final d in pageDocIndexes) indexOf[d] ?? -1],
  ];
}

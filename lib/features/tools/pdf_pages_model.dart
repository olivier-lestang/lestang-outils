/* Pure model of the PDF page organiser: the page list holds only
   the original number of the page, the cumulative rotation and the
   selection flag; the helpers below stay free of every plugin
   import, the test suite runs them without the pdfium engine.
   SPDX-License-Identifier: MIT. */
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
/// the encode of the package image wants RGB. A pixel of an alpha
/// below 255 composites over white, the PDF pages render opaque and
/// the guard stays for the malformed buffers. A top level function:
/// the message of the compute call carries only sendable values (
/// a closure written inside the state drags the whole element tree
/// into the isolate message and the isolate refuses it ).
Uint8List? bgraToJpeg((Uint8List, int, int, int) args) {
  final (pixels, width, height, quality) = args;
  if (width <= 0 || height <= 0 || pixels.length < width * height * 4) {
    return null;
  }
  final image = img.Image(width: width, height: height);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final i = (y * width + x) * 4;
      var b = pixels[i];
      var g = pixels[i + 1];
      var r = pixels[i + 2];
      final a = pixels[i + 3];
      if (a < 255) {
        /* composite over white, the JPEG format knows no alpha */
        r = (r * a + 255 * (255 - a)) ~/ 255;
        g = (g * a + 255 * (255 - a)) ~/ 255;
        b = (b * a + 255 * (255 - a)) ~/ 255;
      }
      image.setPixelRgba(x, y, r, g, b, 255);
    }
  }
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

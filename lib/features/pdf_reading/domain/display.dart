/* The display options of the reader ( lot 186 ): the view mode of
   the page area ( grid, continuous scroll, double page ), the night
   mode that inverts the rendered pages, and the scale of the
   thumbnails of the rail. The inversion works on the raw BGRA
   pixels of the worker render, pure and tested.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

/// The way the page area shows the pages.
enum PdfViewMode { grid, continuous, doublePage }

/// The key of the preference of the view mode.
const String kViewModePrefKey = 'pdf-view-mode';

/// The key of the preference of the night mode.
const String kNightPrefKey = 'pdf-night';

/// Parses a saved view mode, the grid when the text is unknown.
PdfViewMode viewModeOf(String? s) {
  switch (s) {
    case 'continu':
      return PdfViewMode.continuous;
    case 'double':
      return PdfViewMode.doublePage;
    default:
      return PdfViewMode.grid;
  }
}

/// The name saved in the preference.
String viewModeName(PdfViewMode m) {
  switch (m) {
    case PdfViewMode.continuous:
      return 'continu';
    case PdfViewMode.doublePage:
      return 'double';
    case PdfViewMode.grid:
      return 'grille';
  }
}

/// Inverts the RGB channels of a BGRA buffer in place, the alpha
/// channel stays: the night mode of the reader. A white page turns
/// dark, the black ink turns light.
void invertBgra(Uint8List px) {
  for (var i = 0; i + 3 < px.length; i += 4) {
    px[i] = 255 - px[i];
    px[i + 1] = 255 - px[i + 1];
    px[i + 2] = 255 - px[i + 2];
  }
}

/// The scale that renders one page into a thumbnail of [thumbW]
/// pixels wide: the tile shows the page at that width.
double thumbScale(double pageW, double thumbW) {
  if (pageW <= 0 || thumbW <= 0) return 0.12;
  return thumbW / pageW;
}

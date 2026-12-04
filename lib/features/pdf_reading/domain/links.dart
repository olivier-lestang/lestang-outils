/* The links of the document ( lot 186 ): the worker reads the link
   annotations of every page with pdfium inside the sandbox, the
   parsing and the hit test live here, pure and tested. The rects
   arrive in PDF page coordinates ( y up ), the hit test works in
   display coordinates, the caller converts with pdfRectToDisplay.
   SPDX-License-Identifier: MIT. */

/// One link of one page: its rects in PDF page coordinates
/// ( [ left, top, right, bottom ], y up ), either an url or the
/// destination page ( 1 based ).
class PageLink {
  const PageLink(this.page, this.rects, this.url, this.destPage);

  final int page;
  final List<List<double>> rects;
  final String? url;
  final int? destPage;
}

/// Parses the worker answer: a list of maps with page, rects, url
/// and dest.
List<PageLink> linksFromWorker(dynamic v) {
  if (v is! List) return const [];
  final out = <PageLink>[];
  for (final e in v) {
    if (e is! Map) continue;
    final page = e['page'];
    if (page is! int) continue;
    final rects = <List<double>>[];
    final raw = e['rects'];
    if (raw is List) {
      for (final r in raw) {
        if (r is List && r.length == 4) {
          rects.add([for (final x in r) (x as num).toDouble()]);
        }
      }
    }
    final url = e['url'] is String ? e['url'] as String : null;
    final dest = e['dest'];
    out.add(PageLink(
        page, rects, url, dest is int && dest >= 1 ? dest : null));
  }
  return out;
}

/// The link whose display rects contain the point ( x, y ), null
/// when the tap lands on no link. [displayRects] are
/// [ left, top, right, bottom ] in display coordinates.
PageLink? linkAt(List<PageLink> links, int page, double x, double y,
    List<List<double>> Function(PageLink l) displayRects) {
  for (final l in links) {
    if (l.page != page) continue;
    for (final r in displayRects(l)) {
      if (x >= r[0] && x <= r[2] && y >= r[1] && y <= r[3]) return l;
    }
  }
  return null;
}

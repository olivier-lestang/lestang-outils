/* The outline ( a.k.a. bookmarks, sommaire ) of the reader ( lot
   186 ): the worker reads the outline of the document with pdfium
   inside the sandbox and answers it as nested JSON maps, the parsing
   and the flattening live here, pure and tested.
   SPDX-License-Identifier: MIT. */

/// One node of the outline: a title, the page it jumps to ( 1
/// based, 1 when the destination is unknown ) and its children.
class OutlineNode {
  const OutlineNode(this.title, this.page, this.children);

  final String title;
  final int page;
  final List<OutlineNode> children;

  Map<String, dynamic> toMap() => {
        'title': title,
        'page': page,
        'children': [for (final c in children) c.toMap()],
      };
}

/// Parses the worker answer: a list of maps with title, page and
/// children, anything else drops out.
List<OutlineNode> outlineFromWorker(dynamic v) {
  if (v is! List) return const [];
  return [
    for (final e in v)
      if (e is Map) _nodeFromMap(e),
  ];
}

OutlineNode _nodeFromMap(Map m) {
  final title = (m['title'] is String) ? m['title'] as String : '';
  final page = (m['page'] is int && (m['page'] as int) >= 1)
      ? m['page'] as int
      : 1;
  final children = <OutlineNode>[];
  final raw = m['children'];
  if (raw is List) {
    for (final c in raw) {
      if (c is Map) children.add(_nodeFromMap(c));
    }
  }
  return OutlineNode(title, page, children);
}

/// One row of the flattened outline: [ depth, title, page ].
typedef OutlineRow = List<dynamic>;

/// Flattens the tree into rows the panel walks top to bottom.
List<OutlineRow> flattenOutline(List<OutlineNode> nodes, {int depth = 0}) {
  final out = <OutlineRow>[];
  for (final n in nodes) {
    out.add([depth, n.title, n.page]);
    out.addAll(flattenOutline(n.children, depth: depth + 1));
  }
  return out;
}

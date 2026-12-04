/* The protocol of the sandbox worker ( lot 181 ): one JSON request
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
   by another process cannot spoof an answer. SPDX-License-Identifier: MIT. */
import 'dart:convert';

/// One document opened inside the worker.
class WorkerDoc {
  WorkerDoc(this.path, this.pageCount, this.sizes);

  final String path;
  final int pageCount;

  /// The width and height of every page, in points.
  final List<List<double>> sizes;

  Map<String, dynamic> toMap() => {
        'path': path,
        'pages': pageCount,
        'sizes': sizes,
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
    return WorkerDoc(path, pages, sizes);
  }
}

/// The name of the request file of one id inside one session
/// ( lot 191 ): the token of the session rides in the name, the
/// worker of another session never reads it.
String requestFileName(String token, int id) => 'req-$token-$id.json';

/// The name of the response file of one id inside one session.
String responseFileName(String token, int id) => 'res-$token-$id.json';

/// Encodes one request as a JSON line.
String encodeRequest(Map<String, dynamic> r) => jsonEncode(r);

/// Parses one response, null when the text is not a JSON object.
Map<String, dynamic>? parseResponse(String text) {
  try {
    final v = jsonDecode(text);
    return v is Map<String, dynamic> ? v : null;
  } catch (_) {
    return null;
  }
}

/// The render request ( lot 181/182, invert of the lot 186 ).
Map<String, dynamic> renderCmd(String path, int page, double scale,
    {int rot = 0, bool invert = false}) =>
    {'cmd': 'render', 'path': path, 'page': page, 'scale': scale, 'rot': rot, 'invert': invert};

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

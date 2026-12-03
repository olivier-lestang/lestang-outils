/* The protocol of the sandbox worker ( lot 181 ): one JSON request
   per file in the in/ folder of the working directory, one JSON
   response per file in out/, the ids keep the pairs. Files instead
   of pipes: the native spawn of Windows hands no pipe to Dart.
   Pure code, the test suite walks it. SPDX-License-Identifier: MIT. */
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

/// The name of the request file of one id.
String requestFileName(int id) => 'req-$id.json';

/// The name of the response file of one id.
String responseFileName(int id) => 'res-$id.json';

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

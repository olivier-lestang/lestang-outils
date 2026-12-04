/* The file channel between the app and its confined workers ( lot
   195, factored out of the PDF worker protocol of the lot 181 ): one
   JSON request per file in the in/ folder of a working directory,
   one JSON response per file in out/, and a random session token of
   128 bits that rides in every file name and every response ( lot
   191 ), so a file planted in the working folder by another process
   cannot spoof an answer. Pure code, the test suite walks it.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:math';

/// The name of the request file of one id inside one session: the
/// token of the session rides in the name, the worker of another
/// session never reads it.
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

/// A fresh session token: 16 random bytes as 32 hex characters.
String newSessionToken() {
  final r = Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  return b.map((e) => e.toRadixString(16).padLeft(2, '0')).join();
}

/* The file channel between the app and its confined workers ( lot
   195, factored out of the PDF worker protocol of the lot 181 ): one
   JSON request per file in the in/ folder of a working directory,
   one JSON response per file in out/, and a random session token of
   128 bits that rides in every file name and every response ( lot
   191 ), so a file planted in the working folder by another process
   cannot spoof an answer. Pure code, the test suite walks it.
   Lot 229: the binary payload. The raw bytes of a tile stop
   riding the JSON answer as base64: they land in a sidecar file
   the JSON answer names, the JSON stays small, the reader saves
   the encode, the decode and a quarter of the bytes of every
   answer. The channel stays on files ( the native spawn of the
   platform hands no pipe to Dart ), the confinement and the
   token walk untouched.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:math';

/// The name of the request file of one id inside one session: the
/// token of the session rides in the name, the worker of another
/// session never reads it.
String requestFileName(String token, int id) => 'req-$token-$id.json';

/// The name of the response file of one id inside one session.
String responseFileName(String token, int id) => 'res-$token-$id.json';

/// The name of the sidecar that carries the password of an open (
/// lot 474 ): raw bytes, no JSON, no escaping. The JSON of the
/// request names it, the worker deletes it as soon as it read it, the
/// plaintext of a protected document never sleeps in the working
/// folder.
String secretFileName(String token, int id) => 'sec-$token-$id.bin';

/// The name of the binary payload file of one response ( lot 229 ):
/// the raw bytes of a tile land in this sidecar file, the JSON
/// response of the same id lands after them, the reader trusts
/// the JSON alone so a payload is never read half written.
String payloadFileName(String token, int id) => 'res-$token-$id.bin';

/// The version of the channel protocol ( lot 229 ): the client and
/// the worker ship inside the same binary, no negotiation walks
/// the channel, the number rides every request so a mismatch of
/// two builds reads its error in the log instead of a guess.
const int channelProtocolVersion = 2;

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

/* The pure Dart RC4 ( lot 367 ): the stream cipher of the old
   revisions of the standard security handler ( R2 to R4, V1 and
   V2 ), still read by the app in read-only mode. Twenty lines, the
   KSA then the PRGA, the test suite pins it on the classic
   "Key"/"Plaintext" vector.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

/// RC4: [key] 1 to 256 bytes, [data] any length, returns the
/// ciphered bytes ( the cipher is symmetric ).
Uint8List rc4(List<int> key, List<int> data) {
  /* lot 375: an empty key is a division by zero in the KSA below ( key[i % key.length] ); the C++ twin refuses the same way */
  if (key.isEmpty) return Uint8List(data.length);
  final s = List<int>.generate(256, (i) => i);
  var j = 0;
  for (var i = 0; i < 256; i++) {
    j = (j + s[i] + key[i % key.length]) & 0xFF;
    final t = s[i];
    s[i] = s[j];
    s[j] = t;
  }
  final out = Uint8List(data.length);
  var i = 0;
  j = 0;
  for (var k = 0; k < data.length; k++) {
    i = (i + 1) & 0xFF;
    j = (j + s[i]) & 0xFF;
    final t = s[i];
    s[i] = s[j];
    s[j] = t;
    out[k] = data[k] ^ s[(s[i] + s[j]) & 0xFF];
  }
  return out;
}

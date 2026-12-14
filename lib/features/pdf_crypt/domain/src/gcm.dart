/* The pure Dart AES-GCM of the crypt panel ( lot 382 ): the mode of the
   /CFM /AESV4 crypt filter ( /V 6 /R 7, ISO/TS 32003 ), which the PDF
   standard security handler runs with the FILE key, a 12 byte IV
   generated per object and a 16 byte tag, no padding, no per-object
   derivation and no associated data. The byte layout of a stream is
   IV ( 12 ) | ciphertext | tag ( 16 ).
   lot 389, the limits of the mode as this app runs it. The IV is 12
   bytes and nothing else ( J0 = IV || 0x00000001 ), which is the only
   length the crypt filter writes: an 8 byte IV would need the GHASH
   construction of SP 800-38D and is refused here ( null ) instead of
   decrypted under a wrong J0. The counter starts at 2 and rides on 32
   bits, so one stream past 2^32 - 2 blocks ( about 64 GiB ) would
   repeat the keystream, a size no PDF reaches under the 2 GiB /Length
   cap of the format, so the wrap is documented, not detected. There is
   no AAD, which is correct: the PDF crypt filter authenticates the
   ciphertext alone.
   Only the decryption the panel needs is here: the GHASH of NIST
   SP 800-38D ( no AAD, so the length block carries the bit length of
   the ciphertext alone ), the CTR keystream on the AES of aes.dart, and
   the tag compared in constant time before anything is released. The
   vectors of test/pdf_crypt_stream_test.dart come from an independent
   implementation, and the C++ core of the runner pins the same bytes in
   native/pdf_crypt/pdf_crypt_smoke.cpp.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import 'aes.dart' show Aes;

/// The multiplication of two 128-bit blocks in GF(2^128) with the
/// reduction polynomial of GHASH ( R = 11100001 || 0^120 ).
List<int> _gfMul(List<int> x, List<int> h) {
  final z = List<int>.filled(16, 0);
  final v = List<int>.of(h);
  for (var i = 0; i < 128; i++) {
    if ((x[i >> 3] >> (7 - (i & 7))) & 1 != 0) {
      for (var k = 0; k < 16; k++) {
        z[k] ^= v[k];
      }
    }
    final lsb = v[15] & 1;
    for (var k = 15; k > 0; k--) {
      v[k] = ((v[k] >> 1) | ((v[k - 1] & 1) << 7)) & 0xFF;
    }
    v[0] = (v[0] >> 1) & 0xFF;
    if (lsb != 0) v[0] ^= 0xE1;
  }
  return z;
}

/// The GHASH of the given 16-byte blocks under [h] = E( K, 0^128 ).
List<int> _ghash(List<int> h, List<List<int>> blocks) {
  var y = List<int>.filled(16, 0);
  for (final b in blocks) {
    final x = List<int>.generate(16, (i) => y[i] ^ b[i]);
    y = _gfMul(x, h);
  }
  return y;
}

/// Decrypts one AES-GCM stream: [key] 32 bytes ( the file key ), [iv]
/// 12 bytes, [ct] the ciphertext and [tag] the 16 byte tag. Null when
/// the lengths do not fit or the tag does not authenticate, which is
/// the only proof the key is the right one ( a CBC stream accepts a
/// wrong padding once in 256, GCM never accepts a wrong tag ).
Uint8List? aesGcmDecrypt(
    List<int> key, List<int> iv, Uint8List ct, Uint8List tag) {
  if (key.length != 32 || iv.length != 12 || tag.length != 16) return null;
  final aes = Aes(key);
  final h = aes.encryptBlock(List<int>.filled(16, 0));
  final blocks = <List<int>>[];
  for (var i = 0; i + 16 <= ct.length; i += 16) {
    blocks.add(ct.sublist(i, i + 16));
  }
  final rem = ct.length % 16;
  if (rem != 0) {
    /* the ciphertext is zero-padded to a whole block for the hash only */
    final tail = List<int>.filled(16, 0);
    tail.setRange(0, rem, ct.sublist(ct.length - rem));
    blocks.add(tail);
  }
  /* the length block: no associated data, then the ciphertext bits */
  final lens = List<int>.filled(16, 0);
  final bits = ct.length * 8;
  for (var i = 0; i < 8; i++) {
    lens[15 - i] = (bits >> (8 * i)) & 0xFF;
  }
  blocks.add(lens);
  final s = _ghash(h, blocks);
  final mask = aes.encryptBlock(<int>[...iv, 0, 0, 0, 1]);
  var diff = 0;
  for (var i = 0; i < 16; i++) {
    diff |= mask[i] ^ s[i] ^ tag[i];
  }
  if (diff != 0) return null;
  final out = Uint8List(ct.length);
  var counter = 2;
  for (var off = 0; off < ct.length; off += 16) {
    final ks = aes.encryptBlock(<int>[
      ...iv,
      (counter >> 24) & 0xFF,
      (counter >> 16) & 0xFF,
      (counter >> 8) & 0xFF,
      counter & 0xFF,
    ]);
    final take = ct.length - off < 16 ? ct.length - off : 16;
    for (var k = 0; k < take; k++) {
      out[off + k] = ct[off + k] ^ ks[k];
    }
    counter++;
  }
  return out;
}

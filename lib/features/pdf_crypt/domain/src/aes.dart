/* The pure Dart AES ( lot 367 ): the block cipher of FIPS-197,
   128, 192 and 256 bit keys, the encrypt and decrypt of one block,
   and the CBC mode without padding the PDF encryption algorithms
   ask for ( algorithm 2.B walks AES-128-CBC, /UE /OE /Perms walk
   AES-256 with a zero IV ). No dependency: the app already carries
   the digests of package:crypto, the cipher itself is small and the
   test suite pins it on the FIPS-197 vectors. The tables are built
   once at construction, the rounds walk the bytes.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

/// The S-box of FIPS-197, built through the multiplicative inverse
/// in GF(2^8) and the affine transform ( the loop of the standard ).
final List<int> aesSBox = _buildSBox();

List<int> _buildSBox() {
  final sbox = List<int>.filled(256, 0);
  var p = 1, q = 1;
  while (true) {
    /* multiply p by 3 */
    p = p ^ ((p << 1) & 0xFF) ^ (p & 0x80 != 0 ? 0x1B : 0);
    /* divide q by 3 ( equals multiplication by 0xF6 ) */
    q ^= (q << 1) & 0xFF;
    q ^= (q << 2) & 0xFF;
    q ^= (q << 4) & 0xFF;
    if (q & 0x80 != 0) q ^= 0x09;
    final x = q ^
        (((q << 1) | (q >> 7)) & 0xFF) ^
        (((q << 2) | (q >> 6)) & 0xFF) ^
        (((q << 3) | (q >> 5)) & 0xFF) ^
        (((q << 4) | (q >> 4)) & 0xFF);
    sbox[p] = (x ^ 0x63) & 0xFF;
    if (p == 1) break;
  }
  sbox[0] = 0x63;
  return sbox;
}

final List<int> _aesInvSBox = _buildInvSBox();

List<int> _buildInvSBox() {
  final inv = List<int>.filled(256, 0);
  for (var i = 0; i < 256; i++) {
    inv[aesSBox[i]] = i;
  }
  return inv;
}

const List<int> _rcon = [
  0x01, 0x02, 0x04, 0x08, 0x10, 0x20, 0x40, 0x80, 0x1B, 0x36, 0x6C, 0xD8,
];

int _xtime(int a) =>
    a & 0x80 != 0 ? ((a << 1) ^ 0x1B) & 0xFF : (a << 1) & 0xFF;

int _gmul(int a, int b) {
  var r = 0;
  for (var k = 0; k < 8; k++) {
    if (b & 1 != 0) r ^= a;
    a = _xtime(a);
    b >>= 1;
  }
  return r;
}

/// One AES cipher with its expanded key schedule.
class Aes {
  /// [key] holds 16, 24 or 32 bytes.
  Aes(List<int> key) : _rounds = key.length ~/ 4 + 6 {
    if (key.length != 16 && key.length != 24 && key.length != 32) {
      throw ArgumentError('AES key of 16, 24 or 32 bytes, not \${key.length}');
    }
    _expand(key);
  }

  late final int _rounds;
  late final List<List<int>> _w;

  void _expand(List<int> key) {
    final nk = key.length ~/ 4;
    final w = <List<int>>[
      for (var i = 0; i < nk; i++) key.sublist(4 * i, 4 * i + 4),
    ];
    for (var i = nk; i < 4 * (_rounds + 1); i++) {
      var t = List<int>.of(w[i - 1]);
      if (i % nk == 0) {
        t = [t[1], t[2], t[3], t[0]];
        t = [for (final b in t) aesSBox[b]];
        t[0] ^= _rcon[i ~/ nk - 1];
      } else if (nk > 6 && i % nk == 4) {
        t = [for (final b in t) aesSBox[b]];
      }
      w.add([for (var j = 0; j < 4; j++) w[i - nk][j] ^ t[j]]);
    }
    _w = w;
  }

  void _addRoundKey(List<int> s, int rnd) {
    for (var c = 0; c < 4; c++) {
      for (var r = 0; r < 4; r++) {
        s[r + 4 * c] ^= _w[rnd * 4 + c][r];
      }
    }
  }

  void _subBytes(List<int> s, List<int> box) {
    for (var i = 0; i < 16; i++) {
      s[i] = box[s[i]];
    }
  }

  void _shiftRows(List<int> s) {
    final t = List<int>.of(s);
    for (var r = 1; r < 4; r++) {
      for (var c = 0; c < 4; c++) {
        s[r + 4 * c] = t[r + 4 * ((c + r) % 4)];
      }
    }
  }

  void _invShiftRows(List<int> s) {
    final t = List<int>.of(s);
    for (var r = 1; r < 4; r++) {
      for (var c = 0; c < 4; c++) {
        s[r + 4 * c] = t[r + 4 * ((c - r + 4) % 4)];
      }
    }
  }

  void _mixColumns(List<int> s) {
    for (var c = 0; c < 4; c++) {
      final a = [s[0 + 4 * c], s[1 + 4 * c], s[2 + 4 * c], s[3 + 4 * c]];
      s[0 + 4 * c] = _gmul(a[0], 2) ^ _gmul(a[1], 3) ^ a[2] ^ a[3];
      s[1 + 4 * c] = a[0] ^ _gmul(a[1], 2) ^ _gmul(a[2], 3) ^ a[3];
      s[2 + 4 * c] = a[0] ^ a[1] ^ _gmul(a[2], 2) ^ _gmul(a[3], 3);
      s[3 + 4 * c] = _gmul(a[0], 3) ^ a[1] ^ a[2] ^ _gmul(a[3], 2);
    }
  }

  void _invMixColumns(List<int> s) {
    for (var c = 0; c < 4; c++) {
      final a = [s[0 + 4 * c], s[1 + 4 * c], s[2 + 4 * c], s[3 + 4 * c]];
      s[0 + 4 * c] =
          _gmul(a[0], 14) ^ _gmul(a[1], 11) ^ _gmul(a[2], 13) ^ _gmul(a[3], 9);
      s[1 + 4 * c] =
          _gmul(a[0], 9) ^ _gmul(a[1], 14) ^ _gmul(a[2], 11) ^ _gmul(a[3], 13);
      s[2 + 4 * c] =
          _gmul(a[0], 13) ^ _gmul(a[1], 9) ^ _gmul(a[2], 14) ^ _gmul(a[3], 11);
      s[3 + 4 * c] =
          _gmul(a[0], 11) ^ _gmul(a[1], 13) ^ _gmul(a[2], 9) ^ _gmul(a[3], 14);
    }
  }

  /// Encrypts one 16-byte block.
  Uint8List encryptBlock(List<int> block) {
    final s = List<int>.of(block);
    _addRoundKey(s, 0);
    for (var rnd = 1; rnd < _rounds; rnd++) {
      _subBytes(s, aesSBox);
      _shiftRows(s);
      _mixColumns(s);
      _addRoundKey(s, rnd);
    }
    _subBytes(s, aesSBox);
    _shiftRows(s);
    _addRoundKey(s, _rounds);
    return Uint8List.fromList(s);
  }

  /// Decrypts one 16-byte block.
  Uint8List decryptBlock(List<int> block) {
    final s = List<int>.of(block);
    _addRoundKey(s, _rounds);
    for (var rnd = _rounds - 1; rnd >= 1; rnd--) {
      _invShiftRows(s);
      _subBytes(s, _aesInvSBox);
      _addRoundKey(s, rnd);
      _invMixColumns(s);
    }
    _invShiftRows(s);
    _subBytes(s, _aesInvSBox);
    _addRoundKey(s, 0);
    return Uint8List.fromList(s);
  }

  /// AES-CBC without padding, [data] a multiple of 16 bytes.
  static Uint8List cbcEncrypt(
      List<int> key, List<int> iv, List<int> data) {
    final aes = Aes(key);
    final out = BytesBuilder(copy: false);
    var prev = Uint8List.fromList(iv);
    for (var i = 0; i + 16 <= data.length; i += 16) {
      final blk = Uint8List(16);
      for (var k = 0; k < 16; k++) {
        blk[k] = data[i + k] ^ prev[k];
      }
      prev = aes.encryptBlock(blk);
      out.add(prev);
    }
    return out.toBytes();
  }

  /// AES-CBC without padding, [data] a multiple of 16 bytes.
  static Uint8List cbcDecrypt(
      List<int> key, List<int> iv, List<int> data) {
    final aes = Aes(key);
    final out = BytesBuilder(copy: false);
    var prev = Uint8List.fromList(iv);
    for (var i = 0; i + 16 <= data.length; i += 16) {
      final blk = data.sublist(i, i + 16);
      final dec = aes.decryptBlock(blk);
      out.add(Uint8List.fromList([
        for (var k = 0; k < 16; k++) dec[k] ^ prev[k],
      ]));
      prev = Uint8List.fromList(blk);
    }
    return out.toBytes();
  }
}

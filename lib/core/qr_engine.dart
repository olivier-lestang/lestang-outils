/* The QR engine of the web showcase, ported from the moteurQR script of
   the QR page ( ISO 18004 ): versions 1 to 10, levels L/M/Q/H,
   self-contained, no dependency. Automatic extension up to version 10
   ( 57 x 57 ): 119 bytes in H, 271 in L.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

/* the Galois field of the Reed-Solomon codes, 2^8 with the ISO
   polynomial 0x11d */
class _Gf {
  final Uint8List exp, log;
  const _Gf(this.exp, this.log);
}

final _Gf _gf = _initGf();

_Gf _initGf() {
  final exp = Uint8List(512), log = Uint8List(256);
  var x = 1;
  for (var i = 0; i < 255; i++) {
    exp[i] = x;
    log[x] = i;
    x <<= 1;
    if (x & 0x100 != 0) x ^= 0x11d;
  }
  for (var i = 255; i < 512; i++) {
    exp[i] = exp[i - 255];
  }
  return _Gf(exp, log);
}

int _gmul(int a, int b) => (a == 0 || b == 0) ? 0 : _gf.exp[_gf.log[a] + _gf.log[b]];

/* the generator polynomial of the error correction */
List<int> _genPoly(int n) {
  var poly = <int>[1];
  for (var i = 0; i < n; i++) {
    final np = List<int>.filled(poly.length + 1, 0);
    for (var k = 0; k < poly.length; k++) {
      np[k] ^= poly[k];
      np[k + 1] ^= _gmul(poly[k], _gf.exp[i]);
    }
    poly = np;
  }
  return poly;
}

/* the Reed-Solomon remainder of the data words */
List<int> rs(List<int> dataWords, int ecLen) {
  final gen = _genPoly(ecLen);
  final rem = List<int>.filled(ecLen, 0, growable: true);
  for (var i = 0; i < dataWords.length; i++) {
    final f = dataWords[i] ^ rem[0];
    rem.removeAt(0);
    rem.add(0);
    if (f != 0) {
      for (var k = 0; k < ecLen; k++) {
        rem[k] ^= _gmul(gen[k + 1], f);
      }
    }
  }
  return rem;
}

/* the format bits of the levels: L=01, M=00, Q=11, H=10 */
const _levels = {'L': 1, 'M': 0, 'Q': 3, 'H': 2};

/* the official EC block table ( ISO 18004, versions 1-10 ): the length
   of the error correction, then the groups [ count, words ] */
const _table = <String, Map<int, List<Object>>>{
  'L': {
    1: [7, [[1, 19]]], 2: [10, [[1, 34]]], 3: [15, [[1, 55]]], 4: [20, [[1, 80]]],
    5: [26, [[1, 108]]], 6: [18, [[2, 68]]], 7: [20, [[2, 78]]], 8: [24, [[2, 97]]],
    9: [30, [[2, 116]]], 10: [18, [[2, 68], [2, 69]]],
  },
  'M': {
    1: [10, [[1, 16]]], 2: [16, [[1, 28]]], 3: [26, [[1, 44]]], 4: [18, [[2, 32]]],
    5: [24, [[2, 43]]], 6: [16, [[4, 27]]], 7: [18, [[4, 31]]],
    8: [22, [[2, 38], [2, 39]]], 9: [22, [[3, 36], [2, 37]]],
    10: [26, [[4, 43], [1, 44]]],
  },
  'Q': {
    1: [13, [[1, 13]]], 2: [22, [[1, 22]]], 3: [18, [[2, 17]]], 4: [26, [[2, 24]]],
    5: [18, [[2, 15], [2, 16]]], 6: [24, [[4, 19]]],
    7: [18, [[2, 14], [4, 15]]], 8: [22, [[4, 18], [2, 19]]],
    9: [20, [[4, 16], [4, 17]]], 10: [24, [[6, 19], [2, 20]]],
  },
  'H': {
    1: [17, [[1, 9]]], 2: [28, [[1, 16]]], 3: [22, [[2, 13]]], 4: [16, [[4, 9]]],
    5: [22, [[2, 11], [2, 12]]], 6: [28, [[4, 15]]],
    7: [26, [[4, 13], [1, 14]]], 8: [26, [[4, 14], [2, 15]]],
    9: [24, [[4, 12], [4, 13]]], 10: [28, [[6, 15], [2, 16]]],
  },
};

int _dataCodewords(String level, int v) {
  var t = 0;
  final b = _table[level]![v]!;
  for (final g in b[1] as List) {
    t += (g[0] as int) * (g[1] as int);
  }
  return t;
}

/* the payload capacity of a version: the data words minus the mode,
   the length and the terminator */
int capacity(String level, int v) {
  final bitsTotal = _dataCodewords(level, v) * 8;
  final overhead = 4 + (v <= 9 ? 8 : 16);
  return (bitsTotal - overhead) ~/ 8;
}

/* the column centres of the alignment patterns */
const _centres = <int, List<int>>{
  1: [6], 2: [6, 18], 3: [6, 22], 4: [6, 26], 5: [6, 30], 6: [6, 34],
  7: [6, 22, 38], 8: [6, 24, 42], 9: [6, 26, 46], 10: [6, 28, 50],
};

int _matrixSize(int v) => 17 + 4 * v;

/// The smallest QR version holding [text] at [level], null when none fits.
int? chooseVersion(String text, String level) {
  final n = utf8.encode(text).length;
  for (var v = 1; v <= 10; v++) {
    if (n <= capacity(level, v)) return v;
  }
  return null;
}

/* the data codewords: mode, length, payload, terminator, padding,
   then the error correction and the interleaving of the blocks */
List<int>? _dataStream(String text, int version, String level) {
  final bytes = utf8.encode(text);
  final d = _dataCodewords(level, version);
  if (bytes.length > capacity(level, version)) return null;
  final bits = <int>[];
  void push(int val, int n) {
    for (var u = n - 1; u >= 0; u--) {
      bits.add((val >> u) & 1);
    }
  }

  push(4, 4);
  push(bytes.length, version <= 9 ? 8 : 16);
  for (final o in bytes) {
    push(o, 8);
  }
  final limit = d * 8;
  push(0, (limit - bits.length) < 4 ? limit - bits.length : 4);
  while (bits.length % 8 != 0) {
    bits.add(0);
  }
  final pad = [0xEC, 0x11];
  var p = 0;
  while (bits.length < limit) {
    push(pad[p++ % 2], 8);
  }
  final dataBytes = <int>[];
  for (var k = 0; k < bits.length; k += 8) {
    var b = 0;
    for (var q = 0; q < 8; q++) {
      b = (b << 1) | bits[k + q];
    }
    dataBytes.add(b);
  }
  final spec = _table[level]![version]!;
  final ecLen = spec[0] as int;
  final blocks = <List<int>>[];
  var pos = 0;
  for (final g in spec[1] as List) {
    for (var n = 0; n < (g[0] as int); n++) {
      blocks.add(dataBytes.sublist(pos, pos + (g[1] as int)));
      pos += g[1] as int;
    }
  }
  final ecBlocks = blocks.map((bl) => rs(bl, ecLen)).toList();
  final finalBytes = <int>[];
  var maxLen = 0;
  for (final bl in blocks) {
    if (bl.length > maxLen) maxLen = bl.length;
  }
  for (var k = 0; k < maxLen; k++) {
    for (final bl in blocks) {
      if (k < bl.length) finalBytes.add(bl[k]);
    }
  }
  for (var k = 0; k < ecLen; k++) {
    for (final bl in ecBlocks) {
      finalBytes.add(bl[k]);
    }
  }
  return finalBytes;
}

List<List<int?>> _matriceVide(int v) {
  final t = _matrixSize(v);
  return [
    for (var r = 0; r < t; r++)
      [for (var c = 0; c < t; c++) null]
  ];
}

List<List<int?>> _copie(List<List<int?>> m) => [
      for (final l in m) [...l]
    ];

/* one finder pattern, 7 x 7 */
void _finder(List<List<int?>> m, int r, int c) {
  for (var i = 0; i < 7; i++) {
    for (var j = 0; j < 7; j++) {
      final bord = i == 0 || i == 6 || j == 0 || j == 6;
      final center = i >= 2 && i <= 4 && j >= 2 && j <= 4;
      m[r + i][c + j] = (bord || center) ? 1 : 0;
    }
  }
}

/* the BCH code of the version information, versions 7+ */
int _bitsVersion(int v) {
  var c = v << 12;
  for (var i = 17; i >= 12; i--) {
    if ((c >> i) & 1 == 1) c ^= 0x1F25 << (i - 12);
  }
  return ((v << 12) | c) & 0xFFFF;
}

/* the empty matrix with every fixed pattern: finders, separators,
   timing, alignment, dark module, format and version areas */
List<List<int?>> _traceMotifs(List<List<int?>> m, int v) {
  final t = _matrixSize(v);
  for (var r = 0; r <= 7; r++) {
    for (var c = 0; c <= 7; c++) {
      m[r][c] = 0;
      m[r][t - 1 - c] = 0;
      m[t - 1 - r][c] = 0;
    }
  }
  _finder(m, 0, 0);
  _finder(m, 0, t - 7);
  _finder(m, t - 7, 0);
  for (var k = 8; k < t - 8; k++) {
    m[6][k] = k % 2 == 0 ? 1 : 0;
    m[k][6] = k % 2 == 0 ? 1 : 0;
  }
  final cs = _centres[v]!;
  for (var r = 0; r < cs.length; r++) {
    for (var c = 0; c < cs.length; c++) {
      final rr = cs[r], cc = cs[c];
      if ((rr == 6 && cc == 6) ||
          (rr == 6 && cc == cs[cs.length - 1]) ||
          (rr == cs[cs.length - 1] && cc == 6)) {
        continue;
      }
      for (var i = -2; i <= 2; i++) {
        for (var j = -2; j <= 2; j++) {
          m[rr + i][cc + j] =
              (i.abs() > j.abs() ? i.abs() : j.abs()) != 1 ? 1 : 0;
        }
      }
    }
  }
  m[t - 8][8] = 1;
  for (var k = 0; k <= 8; k++) {
    if (m[8][k] == null) m[8][k] = 0;
    if (m[k][8] == null) m[k][8] = 0;
  }
  for (var k = 0; k < 8; k++) {
    if (m[8][t - 1 - k] == null) m[8][t - 1 - k] = 0;
    if (m[t - 1 - k][8] == null) m[t - 1 - k][8] = 0;
  }
  if (v >= 7) {
    final bits = _bitsVersion(v);
    for (var k = 0; k < 18; k++) {
      final bit = (bits >> k) & 1;
      final a = t - 11 + (k % 3), b = k ~/ 3;
      m[b][a] = bit;
      m[a][b] = bit;
    }
  }
  return m;
}

/* the 15 format bits: level and mask, BCH protected, masked */
List<int> _formatBits(String level, int mask) {
  final f = (_levels[level]! << 3) | mask;
  var c = f << 10;
  for (var i = 14; i >= 10; i--) {
    if ((c >> i) & 1 == 1) c ^= 0x537 << (i - 10);
  }
  final word = ((f << 10) | c) ^ 0x5412;
  return [for (var i = 0; i < 15; i++) (word >> (14 - i)) & 1];
}

void _placeFormat(List<List<int?>> m, String level, int mask) {
  final f = _formatBits(level, mask);
  final t = m.length;
  for (var i = 0; i <= 5; i++) {
    m[8][i] = f[i];
  }
  m[8][7] = f[6];
  m[8][8] = f[7];
  m[7][8] = f[8];
  for (var i = 9; i <= 14; i++) {
    m[14 - i][8] = f[i];
  }
  for (var i = 0; i <= 6; i++) {
    m[t - 1 - i][8] = f[i];
  }
  m[8][t - 8] = f[7];
  for (var i = 8; i <= 14; i++) {
    m[8][t - 15 + i] = f[i];
  }
}

int _maskBit(int mask, int r, int c) {
  switch (mask) {
    case 0:
      return (r + c) % 2 == 0 ? 1 : 0;
    case 1:
      return r % 2 == 0 ? 1 : 0;
    case 2:
      return c % 3 == 0 ? 1 : 0;
    case 3:
      return (r + c) % 3 == 0 ? 1 : 0;
    case 4:
      return ((r ~/ 2) + (c ~/ 3)) % 2 == 0 ? 1 : 0;
    case 5:
      return (r * c) % 2 + (r * c) % 3 == 0 ? 1 : 0;
    case 6:
      return (((r * c) % 2) + ((r * c) % 3)) % 2 == 0 ? 1 : 0;
    default:
      return (((r + c) % 2) + ((r * c) % 3)) % 2 == 0 ? 1 : 0;
  }
}

/* the free cells, column pairs in zigzag from the right */
List<List<int>> _zigzagCells(List<List<int?>> m) {
  final t = m.length;
  final cell = <List<int>>[];
  var upward = true;
  for (var c = t - 1; c > 0; c -= 2) {
    if (c == 6) c--;
    for (var i = 0; i < t; i++) {
      final r = upward ? t - 1 - i : i;
      if (m[r][c] == null) cell.add([r, c]);
      if (m[r][c - 1] == null) cell.add([r, c - 1]);
    }
    upward = !upward;
  }
  return cell;
}

/* the penalty score of a mask: runs, blocks, the finder-like pattern
   and the dark ratio */
int _penalty(List<List<int?>> m) {
  final t = m.length;
  var p = 0;
  for (var r = 0; r < t; r++) {
    var run = 1;
    for (var c = 1; c < t; c++) {
      if (m[r][c] == m[r][c - 1]) {
        run++;
        if (run == 5) {
          p += 3;
        } else if (run > 5) {
          p += 1;
        }
      } else {
        run = 1;
      }
    }
  }
  for (var c = 0; c < t; c++) {
    var run = 1;
    for (var r = 1; r < t; r++) {
      if (m[r][c] == m[r - 1][c]) {
        run++;
        if (run == 5) {
          p += 3;
        } else if (run > 5) {
          p += 1;
        }
      } else {
        run = 1;
      }
    }
  }
  for (var r = 0; r < t - 1; r++) {
    for (var c = 0; c < t - 1; c++) {
      final v = m[r][c];
      if (m[r][c + 1] == v && m[r + 1][c] == v && m[r + 1][c + 1] == v) {
        p += 3;
      }
    }
  }
  const pat = [1, 0, 1, 1, 1, 0, 1, 0, 0, 0, 0];
  for (var r = 0; r < t; r++) {
    for (var c = 0; c <= t - 11; c++) {
      var ok = true;
      for (var k = 0; k < 11; k++) {
        if (m[r][c + k] != pat[k]) {
          ok = false;
          break;
        }
      }
      if (ok) p += 40;
    }
  }
  for (var c = 0; c < t; c++) {
    for (var r = 0; r <= t - 11; r++) {
      var ok = true;
      for (var k = 0; k < 11; k++) {
        if (m[r + k][c] != pat[k]) {
          ok = false;
          break;
        }
      }
      if (ok) p += 40;
    }
  }
  var darks = 0;
  for (var r = 0; r < t; r++) {
    for (var c = 0; c < t; c++) {
      if (m[r][c] == 1) darks++;
    }
  }
  p += ((100 * darks) / (t * t) - 50).abs() ~/ 5 * 10;
  return p;
}

/* one QR generation: the matrix of the best mask, its version, level
   and size. A null result means the text stays too long. */
/// The result of a QR encoding: the matrix and the version chosen.
class QrResult {
  final List<List<int>> matrix;
  final int version;
  final String level;
  final int size;
  const QrResult(this.matrix, this.version, this.level, this.size);
}

/// Encodes [text] as a QR code at the given error level, null when too long.
QrResult? generate(String text, String level) {
  final version = chooseVersion(text, level);
  if (version == null) return null;
  final bytes = _dataStream(text, version, level)!;
  final base = _traceMotifs(_matriceVide(version), version);
  final cells = _zigzagCells(base);
  List<List<int>>? best;
  var bestScore = 1 << 30;
  for (var mask = 0; mask < 8; mask++) {
    final m = _copie(base);
    for (var k = 0; k < cells.length; k++) {
      final r = cells[k][0], c = cells[k][1];
      final bit = k < bytes.length * 8
          ? (bytes[k >> 3] >> (7 - (k & 7))) & 1
          : 0;
      m[r][c] = bit ^ _maskBit(mask, r, c);
    }
    _placeFormat(m, level, mask);
    final score = _penalty(m);
    if (score < bestScore) {
      bestScore = score;
      best = [for (final l in m) [for (final x in l) x!]];
    }
  }
  return QrResult(best!, version, level, _matrixSize(version));
}

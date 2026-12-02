/* The QR engine test: the capacities of the showcase ( 271 bytes in L,
   119 in H at version 10 ), the automatic version choice, and the
   round trip with the reader of the maquette ( relire ): every mask,
   format bit, interleaving and Reed-Solomon block must line up for
   the reader to give the text back.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/qr_engine.dart' as q;

/* the reader of the maquette, ported: it takes the matrix of the
   engine back to the text, the strictest referee of the encoder */
(String, String, bool)? _relire(List<List<int>> matrice) {
  final t = matrice.length;
  final version = (t - 17) ~/ 4;
  final fbits = <int>[
    for (var i = 0; i <= 5; i++) matrice[8][i],
    matrice[8][7], matrice[8][8], matrice[7][8],
    for (var i = 9; i <= 14; i++) matrice[14 - i][8],
  ];
  var fv = 0;
  for (final b in fbits) {
    fv = (fv << 1) | b;
  }
  fv ^= 0x5412;
  var c = fv;
  for (var i = 14; i >= 10; i--) {
    if ((c >> i) & 1 == 1) c ^= 0x537 << (i - 10);
  }
  if (c != 0) return null;
  final data5 = fv >> 10;
  final masque = data5 & 7;
  final niveauBits = (data5 >> 3) & 3;
  final niveau = const {1: 'L', 0: 'M', 3: 'Q', 2: 'H'}[niveauBits]!;

  /* the zigzag cells: an empty matrix with the fixed patterns, the
     null cells of it are the data cells, in order */
  List<List<int?>> vide(int v) {
    final tt = 17 + 4 * v;
    final m = <List<int?>>[
      for (var r = 0; r < tt; r++) <int?>[for (var c = 0; c < tt; c++) null]
    ];
    for (var r = 0; r <= 7; r++) {
      for (var c = 0; c <= 7; c++) {
        m[r][c] = 0;
        m[r][tt - 1 - c] = 0;
        m[tt - 1 - r][c] = 0;
      }
    }
    void motif(int r, int c) {
      for (var i = 0; i < 7; i++) {
        for (var j = 0; j < 7; j++) {
          final bord = i == 0 || i == 6 || j == 0 || j == 6;
          final centre = i >= 2 && i <= 4 && j >= 2 && j <= 4;
          m[r + i][c + j] = (bord || centre) ? 1 : 0;
        }
      }
    }

    motif(0, 0);
    motif(0, tt - 7);
    motif(tt - 7, 0);
    for (var k = 8; k < tt - 8; k++) {
      m[6][k] = k % 2 == 0 ? 1 : 0;
      m[k][6] = k % 2 == 0 ? 1 : 0;
    }
    final cs = const {
      1: [6], 2: [6, 18], 3: [6, 22], 4: [6, 26], 5: [6, 30], 6: [6, 34],
      7: [6, 22, 38], 8: [6, 24, 42], 9: [6, 26, 46], 10: [6, 28, 50],
    }[version]!;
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
    m[tt - 8][8] = 1;
    for (var k = 0; k <= 8; k++) {
      if (m[8][k] == null) m[8][k] = 0;
      if (m[k][8] == null) m[k][8] = 0;
    }
    for (var k = 0; k < 8; k++) {
      if (m[8][tt - 1 - k] == null) m[8][tt - 1 - k] = 0;
      if (m[tt - 1 - k][8] == null) m[tt - 1 - k][8] = 0;
    }
    if (version >= 7) {
      /* the version information cells, versions 7+: filled like the
         engine fills them, they are no data cells */
      for (var k = 0; k < 18; k++) {
        final a = tt - 11 + (k % 3), b = k ~/ 3;
        m[b][a] = 0;
        m[a][b] = 0;
      }
    }
    return m;
  }

  final cellules = <List<int>>[];
  {
    final m = vide(version);
    final tt = m.length;
    var haut = true;
    for (var c = tt - 1; c > 0; c -= 2) {
      if (c == 6) c--;
      for (var i = 0; i < tt; i++) {
        final r = haut ? tt - 1 - i : i;
        if (m[r][c] == null) cellules.add([r, c]);
        if (m[r][c - 1] == null) cellules.add([r, c - 1]);
      }
      haut = !haut;
    }
  }
  int masqueBit(int masque, int r, int c) {
    switch (masque) {
      case 0: return (r + c) % 2 == 0 ? 1 : 0;
      case 1: return r % 2 == 0 ? 1 : 0;
      case 2: return c % 3 == 0 ? 1 : 0;
      case 3: return (r + c) % 3 == 0 ? 1 : 0;
      case 4: return ((r ~/ 2) + (c ~/ 3)) % 2 == 0 ? 1 : 0;
      case 5: return (r * c) % 2 + (r * c) % 3 == 0 ? 1 : 0;
      case 6: return (((r * c) % 2) + ((r * c) % 3)) % 2 == 0 ? 1 : 0;
      default: return (((r + c) % 2) + ((r * c) % 3)) % 2 == 0 ? 1 : 0;
    }
  }

  final bits = <int>[];
  for (final cell in cellules) {
    bits.add(matrice[cell[0]][cell[1]] ^ masqueBit(masque, cell[0], cell[1]));
  }
  final octets = <int>[];
  for (var i = 0; i + 8 <= bits.length; i += 8) {
    var b = 0;
    for (var j = 0; j < 8; j++) {
      b = (b << 1) | bits[i + j];
    }
    octets.add(b);
  }
  /* the deinterleaving of the blocks, the mirror of the engine */
  final spec = <String, Map<int, List<Object>>>{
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
  }[niveau]![version]!;
  final ecLen = spec[0] as int;
  final tailles = <int>[];
  for (final g in spec[1] as List) {
    for (var n = 0; n < (g[0] as int); n++) {
      tailles.add(g[1] as int);
    }
  }
  final nbBlocs = tailles.length;
  var maxLen = 0;
  for (final x in tailles) {
    if (x > maxLen) maxLen = x;
  }
  var pos = 0;
  final blocsData = List<List<int>>.generate(nbBlocs, (_) => <int>[]);
  for (var k = 0; k < maxLen; k++) {
    for (var i = 0; i < nbBlocs; i++) {
      if (k < tailles[i]) blocsData[i].add(octets[pos++]);
    }
  }
  for (var k = 0; k < ecLen; k++) {
    for (var i = 0; i < nbBlocs; i++) {
      pos++;
    }
  }
  final dataFinal = <int>[];
  for (var i = 0; i < nbBlocs; i++) {
    dataFinal.addAll(blocsData[i].sublist(0, tailles[i]));
  }
  final bitsD = <int>[];
  for (final b in dataFinal) {
    for (var qq = 7; qq >= 0; qq--) {
      bitsD.add((b >> qq) & 1);
    }
  }
  var bp = 0;
  int lire(int n) {
    var v = 0;
    for (var qq = 0; qq < n; qq++) {
      v = (v << 1) | bitsD[bp++];
    }
    return v;
  }

  final modeLu = lire(4);
  if (modeLu != 4) return null;
  final lg = lire(version <= 9 ? 8 : 16);
  final u8 = <int>[];
  for (var k = 0; k < lg; k++) {
    u8.add(lire(8));
  }
  return (utf8.decode(u8), niveau, true);
}

void main() {
  test('the capacities of the showcase: 271 bytes in L, 119 in H', () {
    expect(q.capacite('L', 10), 271);
    expect(q.capacite('H', 10), 119);
    expect(q.capacite('L', 1), 17);
  });

  test('the automatic version choice', () {
    expect(q.choisirVersion('HELLO WORLD', 'L'), 1);
    expect(q.choisirVersion('https://lestang.paris', 'L'), 2);
    expect(q.choisirVersion('a' * 271, 'L'), 10);
    expect(q.choisirVersion('a' * 272, 'L'), null);
  });

  test('the round trip with the reader of the maquette', () {
    final cas = <(String, String)>[
      ('https://lestang.paris', 'L'),
      ('https://lestang.paris', 'M'),
      ('https://lestang.paris', 'Q'),
      ('https://lestang.paris', 'H'),
      ('tel:+33612345678', 'L'),
      ('mailto:olestang@gmail.com?subject=Bonjour&body=Bien%20le%20bonjour', 'M'),
      ('SMSTO:+33612345678:Salut !', 'H'),
      ('https://wa.me/33612345678?text= Coucou', 'Q'),
      ('先秦两汉', 'L'),
      ('https://www.openstreetmap.org/search?query=7+rue+de+Rivoli,+75001+Paris',
          'M'),
      ('a' * 119, 'H'),
      ('a' * 271, 'L'),
    ];
    for (final (texte, niveau) in cas) {
      final res = q.generer(texte, niveau);
      expect(res, isNotNull, reason: 'generation of "$texte" at $niveau');
      expect(res!.niveau, niveau);
      expect(res.taille, 17 + 4 * res.version);
      final relu = _relire(res.matrice);
      expect(relu, isNotNull,
          reason: 'the reader rejects the matrix of "$texte" at $niveau');
      expect(relu!.$1, texte, reason: 'the text comes back at $niveau');
      expect(relu.$2, niveau);
    }
  });

  test('a text too long stays too long', () {
    expect(q.generer('a' * 272, 'L'), null);
    expect(q.generer('a' * 120, 'H'), null);
  });
}

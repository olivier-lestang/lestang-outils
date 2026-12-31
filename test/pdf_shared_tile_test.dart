import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/render_worker/pdf_fnv1a.dart';
import 'package:lestang_outils/render_worker/pdf_shared_tile_ffi.dart';
import 'package:lestang_outils/render_worker/pdf_worker_protocol.dart';

void main() {
  group('Lot 645 shared tile capacity', () {
    test('matches the seven portable golden upper bounds', () {
      const cases = <(List<double>, double, int)>[
        ([0, 0, 200, 100], 1.0, 80000),
        ([0, 0, 100, 200], 1.0, 80000),
        ([0, 0, 200, 100], 1.0, 80000),
        ([0, 0, 100, 200], 1.0, 80000),
        ([10.25, 20.25, 30.5, 20.5], 1.25, 38 * 26 * 4),
        ([0, 0, 200, 100], 1.25, 125000),
        ([0, 0, 200, 100], 15.0, 18000000),
      ];
      for (final c in cases) {
        expect(nativeSharedCapacityFor(c.$1, c.$2), c.$3);
      }
    });

    test('refuses invalid geometry and caps excessive allocation bounds', () {
      expect(nativeSharedCapacityFor(null, 1), isNull);
      expect(nativeSharedCapacityFor([0, 0, 10], 1), isNull);
      expect(nativeSharedCapacityFor([0, 0, 0, 10], 1), isNull);
      expect(nativeSharedCapacityFor([-1, 0, 10, 10], 1), isNull);
      expect(nativeSharedCapacityFor([0, double.nan, 10, 10], 1), isNull);
      expect(nativeSharedCapacityFor([0, 0, 10, 10], 0), isNull);
      expect(nativeSharedCapacityFor([0, 0, 10, 10], 101), isNull);
      expect(nativeSharedCapacityFor([0, 0, 4097, 1], 1), 32 * 1024 * 1024);
      expect(nativeSharedCapacityFor([0, 0, 4096, 4096], 1), 32 * 1024 * 1024);
      expect(nativeSharedCapacityFor([0, 0, 2500, 2001], 1), 32 * 1024 * 1024);
      expect(nativeSharedCapacityFor([0, 0, 200, 100], 20), 32 * 1024 * 1024);
    });

    test('keeps fractional scaling exact instead of lowering it', () {
      expect(nativeSharedCapacityFor([0, 0, 30.5, 20.5], 1.25), 38 * 26 * 4);
      expect(nativeSharedCapacityFor([0, 0, 1, 1], 0.01), isNull);
    });
  });

  group('Lot 645 portable FNV-1a', () {
    test('matches independent 64-bit reference vectors', () {
      final cases = <(Uint8List, String)>[
        (Uint8List(0), 'cbf29ce484222325'),
        (Uint8List.fromList([0]), 'af63bd4c8601b7df'),
        (Uint8List.fromList([1, 2, 3, 4]), 'be7a5e775165785d'),
        (
          Uint8List.fromList(List<int>.generate(256, (i) => i)),
          '4242dc5249c33625',
        ),
        (
          Uint8List.fromList(
              List<int>.generate(10000, (i) => (i * 37) & 0xff)),
          'd85aa860f2979a35',
        ),
      ];
      for (final c in cases) {
        expect(pdfFnv1a64Hex(c.$1), c.$2);
      }
    });

    test('keeps both limbs exact across many bytes', () {
      final bytes = Uint8List.fromList(
          List<int>.generate(1000000, (i) => (i * 29 + 7) & 0xff));
      expect(pdfFnv1a64Hex(bytes), '4464aa00be74a1e5');
    });
  });

  group('Lot 645 raw tile lease API', () {
    test('owned tiles keep a no-op disposal and no lease marker', () {
      final tile = PdfRawTile(Uint8List(4), 1, 1);
      expect(tile.hasLease, isFalse);
      expect(tile.stride, 4);
      tile.dispose();
    });

    test('shared tiles expose their release callback', () {
      var releases = 0;
      final tile = PdfRawTile(Uint8List(4), 1, 1,
          onDispose: () => releases++);
      expect(tile.hasLease, isTrue);
      tile.dispose();
      expect(releases, 1);
    });
  });
}

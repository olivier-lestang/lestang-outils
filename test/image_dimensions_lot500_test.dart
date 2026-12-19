import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/core/image_edge.dart';

void main() {
  void le32(List<int> b, int at, int value) {
    b[at] = value & 0xff;
    b[at + 1] = (value >> 8) & 0xff;
    b[at + 2] = (value >> 16) & 0xff;
    b[at + 3] = (value >> 24) & 0xff;
  }

  test('PNG and JPEG headers expose width and height', () {
    final png = List<int>.filled(24, 0)
      ..[0] = 0x89
      ..[1] = 0x50
      ..[2] = 0x4e
      ..[3] = 0x47
      ..[4] = 0x0d
      ..[5] = 0x0a
      ..[6] = 0x1a
      ..[7] = 0x0a
      ..[16] = 0
      ..[17] = 0
      ..[18] = 0
      ..[19] = 4
      ..[20] = 0
      ..[21] = 0
      ..[22] = 0
      ..[23] = 3;
    final pngSize = imageDimensionsOf(png);
    expect(pngSize?.width, 4);
    expect(pngSize?.height, 3);

    final jpeg = <int>[
      0xff, 0xd8,
      0xff, 0xe0, 0x00, 0x04, 0x00, 0x00,
      0xff, 0xc0, 0x00, 0x07, 0x08, 0x00, 0x02, 0x00, 0x03,
    ];
    final jpegSize = imageDimensionsOf(jpeg);
    expect(jpegSize?.width, 3);
    expect(jpegSize?.height, 2);
  });

  test('WebP VP8X header exposes width and height', () {
    final webp = List<int>.filled(30, 0)
      ..[0] = 0x52
      ..[1] = 0x49
      ..[2] = 0x46
      ..[3] = 0x46
      ..[8] = 0x57
      ..[9] = 0x45
      ..[10] = 0x42
      ..[11] = 0x50
      ..[12] = 0x56
      ..[13] = 0x50
      ..[14] = 0x38
      ..[15] = 0x58
      ..[24] = 3
      ..[27] = 2;
    final size = imageDimensionsOf(webp);
    expect(size?.width, 4);
    expect(size?.height, 3);
  });

  test('BMP accepts bottom-up and top-down positive canvases', () {
    final bottomUp = List<int>.filled(26, 0)
      ..[0] = 0x42
      ..[1] = 0x4d;
    le32(bottomUp, 14, 40);
    le32(bottomUp, 18, 5);
    le32(bottomUp, 22, 6);
    final a = imageDimensionsOf(bottomUp);
    expect(a?.width, 5);
    expect(a?.height, 6);

    final topDown = List<int>.from(bottomUp);
    le32(topDown, 22, -6);
    final b = imageDimensionsOf(topDown);
    expect(b?.width, 5);
    expect(b?.height, 6);
  });

  test('truncated or inconsistent headers are refused', () {
    expect(imageDimensionsOf(const [0xff, 0xd8, 0xff]), isNull);
    expect(imageDimensionsOf(const [0x42, 0x4d]), isNull);
    final png = List<int>.filled(24, 0);
    expect(imageDimensionsOf(png), isNull);
  });
}

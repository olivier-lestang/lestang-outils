import 'dart:typed_data';

/// Returns the 64-bit FNV-1a hash as sixteen lowercase hexadecimal digits.
///
/// Two 32-bit limbs keep every intermediate below 2^53. This avoids a BigInt
/// allocation per byte while remaining exact on every Dart platform.
String pdfFnv1a64Hex(Uint8List bytes) {
  var high = 0xcbf29ce4;
  var low = 0x84222325;
  for (final byte in bytes) {
    // Only the low byte changes during the XOR. Keeping that operation on an
    // octet avoids relying on wide bitwise operators on the web platform.
    final lowByte = low % 0x100;
    low = low - lowByte + (lowByte ^ byte);
    // The prime is 2^40 + 0x1b3. Only the low 24 bits of the low limb
    // contribute to the high limb through the 2^40 term, modulo 2^64.
    final lowProduct = low * 0x1b3;
    final highProduct = high * 0x1b3 +
        (low % 0x1000000) * 0x100 +
        (lowProduct ~/ 0x100000000);
    low = lowProduct % 0x100000000;
    high = highProduct % 0x100000000;
  }
  return high.toRadixString(16).padLeft(8, '0') +
      low.toRadixString(16).padLeft(8, '0');
}

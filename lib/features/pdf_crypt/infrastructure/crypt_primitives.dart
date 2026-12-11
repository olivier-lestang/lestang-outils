/* The primitives behind the crypt panel ( lot 367 ): one interface,
   two implementations. The desktop builds link the C++ core of
   native/pdf_crypt/pdf_crypt_native.cpp into the runner and resolve
   its exports on DynamicLibrary.process() ( the native path, the
   one Olivier mandates ), every other target ( the CI runner, where no
   native library carries the symbols ) walks the pure Dart twins of
   domain/src ( package:crypto for the digests, the FIPS-197 AES and
   the RC4 of the domain ). Both sides answer the same bytes: the test
   suite pins the standard vectors on each and compares them when the
   native core is present.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import 'crypt_primitives_dart.dart';
import 'crypt_primitives_native.dart';

/// The cryptographic primitives of the PDF security handler: MD5,
/// SHA-256/384/512, RC4 and AES-CBC without padding ( 128, 192 and
/// 256-bit keys ).
abstract class CryptPrimitives {
  /// MD5 ( RFC 1321 ), 16 bytes out.
  Uint8List md5(List<int> data);

  /// SHA-256, 32 bytes out.
  Uint8List sha256(List<int> data);

  /// SHA-384, 48 bytes out.
  Uint8List sha384(List<int> data);

  /// SHA-512, 64 bytes out.
  Uint8List sha512(List<int> data);

  /// RC4 ( symmetric ): [key] 1 to 256 bytes.
  Uint8List rc4(List<int> key, List<int> data);

  /// AES-CBC without padding, [data] a multiple of 16 bytes.
  Uint8List aesCbcEncrypt(List<int> key, List<int> iv, List<int> data);

  /// AES-CBC without padding, [data] a multiple of 16 bytes.
  Uint8List aesCbcDecrypt(List<int> key, List<int> iv, List<int> data);
}

CryptPrimitives? _cryptPrimitives;

/// The primitives of the session: the C++ core of the runner when its
/// symbols resolve, the pure Dart twins otherwise. Resolved once, the
/// lookup of a desktop process never moves under the app.
CryptPrimitives get cryptPrimitives =>
    _cryptPrimitives ??= nativeCryptPrimitives() ?? CryptPrimitivesDart();

/* The primitives behind the crypt panel ( lot 367 ): one interface,
   one implementation. The desktop builds link the C++ core of
   native/pdf_crypt/pdf_crypt_native.cpp into the runner and resolve
   its exports on DynamicLibrary.process() ( the native path, the one
   Olivier mandates ). Lot 612: the pure Dart twins of the domain left
   with the retention of the Dart cryptography; a process that carries
   no core refuses the primitives outright ( the CI runner walks the
   C++ smoke and the per-platform self-test for the vectors ).
    */
import 'dart:typed_data';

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

  /// AES-CBC without padding, [key] 1 to 256 bytes.
  Uint8List aesCbcEncrypt(List<int> key, List<int> iv, List<int> data);

  /// AES-CBC without padding, [data] a multiple of 16 bytes.
  Uint8List aesCbcDecrypt(List<int> key, List<int> iv, List<int> data);
}

CryptPrimitives? _cryptPrimitives;

/// The primitives of the session: the C++ core of the runner, the only
/// implementation. Resolved once, the lookup of a desktop process never
/// moves under the app. A process without the core refuses ( lot 612 ):
/// the cryptography never walks a second implementation.
CryptPrimitives get cryptPrimitives =>
    _cryptPrimitives ??= nativeCryptPrimitives() ??
        (throw StateError(
            'the native crypt core is not available: the crypt primitives are refused'));

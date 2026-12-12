/* The pure Dart twins of the C++ core ( lot 367 ): the digests of
   package:crypto, the AES of domain/src/aes.dart ( FIPS-197 ) and the
   RC4 of domain/src/rc4.dart. The CI runner and the targets without
   the native library walk this implementation; the test suite pins it
   on the same vectors as the C++ core.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

import '../domain/src/aes.dart';
import '../domain/src/rc4.dart' as rc4src;
import 'crypt_primitives.dart';

/// The pure Dart implementation of [CryptPrimitives].
class CryptPrimitivesDart implements CryptPrimitives {
  @override
  Uint8List md5(List<int> data) =>
      Uint8List.fromList(crypto.md5.convert(data).bytes);

  @override
  Uint8List sha256(List<int> data) =>
      Uint8List.fromList(crypto.sha256.convert(data).bytes);

  @override
  Uint8List sha384(List<int> data) =>
      Uint8List.fromList(crypto.sha384.convert(data).bytes);

  @override
  Uint8List sha512(List<int> data) =>
      Uint8List.fromList(crypto.sha512.convert(data).bytes);

  @override
  Uint8List rc4(List<int> key, List<int> data) => rc4src.rc4(key, data);

  @override
  Uint8List aesCbcEncrypt(List<int> key, List<int> iv, List<int> data) =>
      Aes.cbcEncrypt(key, iv, data);

  @override
  Uint8List aesCbcDecrypt(List<int> key, List<int> iv, List<int> data) =>
      Aes.cbcDecrypt(key, iv, data);
}

/* Lot 413: ONE password check per open instead of four.
   The AES-256 R6 and the AES-GCM files of the 15/12 asked their
   password after seven seconds, and pdfium was not the reason any more
   ( lot 412 ): the crypt report ran validateUserPassword twice, then
   validateOwnerPassword, then fileKeyOf, and on an R6 or an R7 file
   each of those is a whole algorithm 2.B, a second of AES in the
   worker. The refusal that followed ran two more before the dialog of
   the password opened. This file pins the surface the worker reads
   now: the report takes the check a caller already ran and answers the
   very same map, and the free mode still reads the EMPTY password.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_crypt/pdf_crypt.dart';

Uint8List h(String s) => Uint8List.fromList(hex.decode(s));

/// The R6 fixture of the suite ( user123 / owner456 ): /U, /O, /UE, /OE
/// and /Perms of the vectors, the file key 000102..1f.
EncryptInfo r6() => EncryptInfo(
      filter: 'Standard',
      v: 5,
      r: 6,
      p: -3392,
      lengthBytes: 32,
      encryptMetadata: true,
      cfm: 'AESV3',
      stmF: 'StdCF',
      strF: 'StdCF',
      u: h('290be92f6a8c1c63ab04f127c03f78e2125bc228c8b1c0efdeb132f7b19e1ae1'
          '00112233445566778899aabbccddeeff'),
      o: h('4d1eaaaf015fd00512366807cd007a8f0aff49f70ff5ba4a35f5a75df10881a2'
          'a1a2a3a4a5a6a7a8b1b2b3b4b5b6b7b8'),
      ue: h('84d50f1ad2f60732fe137d095a2437b26127671fd7d16710c163521a1e00e22d'),
      oe: h('c00c8a503bfc20c78d3b0cc08e340b44ddee6c7a7529b57f835e639d52883582'),
      perms: h('4d58b2d6fa8ee714eae7f6f04cf2eba4'),
      id0: h('0123456789abcdeffedcba9876543210'),
      scheme: CryptScheme.aes256R6,
    );

/// The R4 fixture ( MD5 and RC4, no 2.B at all ): user123 opens it, the
/// cheap twin of the very same surface.
EncryptInfo r4() => EncryptInfo(
      filter: 'Standard',
      v: 4,
      r: 4,
      p: -3392,
      lengthBytes: 16,
      encryptMetadata: true,
      cfm: 'AESV2',
      stmF: 'StdCF',
      strF: 'StdCF',
      /* the /U of test/pdf_crypt_test.dart, group R4: user123 opens it */
      u: h('5fc5815bad5ebab25d2869d7ea99a47800112233445566778899aabbccddeeff'),
      o: h('ee8e487f033c93f5a3650c8f0dd9df16181d7e5bf5059679346ec108c25cbfee'),
      /* /V 4 carries no key salt, but the field is required */
      ue: Uint8List(0),
      oe: Uint8List(0),
      perms: Uint8List(0),
      id0: h('0123456789abcdeffedcba9876543210'),
      scheme: CryptScheme.aes128,
    );

void main() {
  group('lot 413: the report reads ONE check', () {
    test('a handed check answers the very same report', () {
      final e = r4();
      final check = checkPasswordOf(e, 'user123');
      final own = cryptReport(e, 'user123');
      final handed = cryptReport(e, 'user123', check);
      expect(handed, equals(own));
      expect(check.userOk, isTrue);
      expect(check.fileKey, isNotNull);
      expect(handed['userValid'], isTrue);
      expect(handed['userEmpty'], isFalse);
      /* the map carries neither the password nor the key */
      expect(handed.toString().contains('user123'), isFalse);
      expect(handed.containsKey('fileKey'), isFalse);
    });

    test('a refused password answers the same report both ways', () {
      final e = r4();
      final check = checkPasswordOf(e, 'mauvais');
      expect(check.userOk, isFalse);
      expect(check.ownerOk, isFalse);
      expect(check.fileKey, isNull);
      expect(cryptReport(e, 'mauvais', check),
          equals(cryptReport(e, 'mauvais')));
      expect(cryptReport(e, 'mauvais', check)['userValid'], isFalse);
    });

    test('no password: the empty check answers the whole report', () {
      final e = r4();
      final check = checkPasswordOf(e, '');
      expect(cryptReport(e, '', check), equals(cryptReport(e, '')));
      expect(cryptReport(e, '', check)['userEmpty'], check.userOk);
      expect(cryptReport(e, '', check)['ownerValid'], check.ownerOk);
    });

    test('the R6 file walks the same surface, 2.B or not', () {
      final e = r6();
      final check = checkPasswordOf(e, 'user123');
      final handed = cryptReport(e, 'user123', check);
      expect(handed, equals(cryptReport(e, 'user123')));
      expect(check.fileKey, isNotNull);
      expect(handed['labelKey'], 'pdf-crypt-aes-256-r6');
      expect(handed['userValid'], isTrue);
      expect(handed['ownerValid'], isFalse);
      /* the owner side answers on its own password */
      expect(cryptReport(e, 'owner456', checkPasswordOf(e, 'owner456'))['ownerValid'],
          isTrue);
    });

    test('cryptReportOf keeps the signature mark of the skeleton', () {
      final r = cryptReportOf('trailer << /Encrypt '
          '<< /Filter /Standard /V 4 /R 4 /Length 128 /P -3392 '
          '/O <ee8e487f033c93f5a3650c8f0dd9df16181d7e5bf5059679346ec108c25cbfee> '
          '/U <5fc5815bad5ebab25d2869d7ea99a47800112233445566778899aabbccddeeff> '
          '/ID [<0123456789abcdeffedcba9876543210> <00>] >> '
          '/ByteRange [0 10 100 90] >>');
      expect(r, isNotNull);
      expect(r!['signed'], isTrue);
      expect(cryptReportOf('trailer << >>'), isNull);
    });
  });
}

/* Lot 472: the permissions of a document, pure. The /P of the
   encryption, the owner password that lifts it ( ISO 32000-1,
   7.6.3.4 ) and the certification that no password lifts ( ISO
   32000-2, 12.8.2.2 ).
    */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_crypt/domain/pdf_crypt.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_permissions.dart';

void main() {
  test('the keys of the model are the keys of the /P bits', () {
    expect(kPermissionKeys, [for (final (_, k) in kPermissionBits) k]);
  });

  test('a plain file lets every command answer ( lot 472 )', () {
    const p = EditorPermissions.free();
    expect(permissionRefusalKeyOf(p, 'b_highlight'), isNull);
    expect(permissionRefusalKeyOf(p, 'b_deletePage'), isNull);
    expect(permissionRefusalKeyOf(p, 'b_compress'), isNull);
    expect(permissionRefusalKeyOf(p, 'b_toJpg'), isNull);
    expect(permissionRefusalKeyOf(p, 'b_zoomIn'), isNull);
    expect(saveRefusalKeyOf(p, content: true, marks: true), isNull);
  });

  test('the user password wears the /P bits', () {
    final p = editorPermissionsOf(crypt: <String, dynamic>{
      'permsGranted': <String>['pdf-crypt-p-print', 'pdf-crypt-p-copy'],
      'ownerValid': false,
    });
    expect(p.canPrint, isTrue);
    expect(p.canModify, isFalse);
    expect(p.canAnnotate, isFalse);
    expect(p.owner, isFalse);
    expect(permissionRefusalKeyOf(p, 'b_highlight'), 'pdf-crypt-p-annot');
    expect(permissionRefusalKeyOf(p, 'b_deletePage'), 'pdf-crypt-p-assemble');
    expect(permissionRefusalKeyOf(p, 'b_compress'), 'pdf-crypt-p-modify');
    expect(permissionRefusalKeyOf(p, 'b_toJpg'), 'pdf-crypt-p-extract');
    expect(permissionRefusalKeyOf(p, 'b_zoomIn'), isNull);
    expect(saveRefusalKeyOf(p, content: false, marks: false), isNull);
    expect(saveRefusalKeyOf(p, content: true, marks: false),
        'pdf-crypt-p-modify');
    expect(saveRefusalKeyOf(p, content: false, marks: true),
        'pdf-crypt-p-annot');
  });

  test('the owner password lifts the /P of the encryption', () {
    final p = editorPermissionsOf(crypt: <String, dynamic>{
      'permsGranted': <String>[],
      'ownerValid': true,
    });
    expect(p.owner, isTrue);
    expect(p.canModify, isTrue);
    expect(p.canAnnotate, isTrue);
    expect(p.canAssemble, isTrue);
    expect(saveRefusalKeyOf(p, content: true, marks: true), isNull);
  });

  test('an unknown scheme is not more permissive than a known one', () {
    final p = editorPermissionsOf(crypt: <String, dynamic>{
      'scheme': 'unknown',
      'dictResolved': false,
      'permsGranted': <String>[],
      'ownerValid': false,
    });
    expect(p.canModify, isFalse);
    expect(p.canAnnotate, isFalse);
  });

  test('a certification narrows what no password lifts', () {
    final p1 = editorPermissionsOf(crypt: null, docMdp: 1);
    expect(p1.certified, isTrue);
    expect(p1.canPrint, isTrue);
    expect(p1.canModify, isFalse);
    expect(p1.canAnnotate, isFalse);
    expect(p1.canFillForms, isFalse);
    expect(p1.canAssemble, isFalse);
    expect(saveRefusalKeyOf(p1, content: false, marks: true),
        'pdf-crypt-p-modify');
    final p2 = editorPermissionsOf(crypt: null, docMdp: 2);
    expect(p2.canAnnotate, isFalse);
    expect(permissionRefusalKeyOf(p2, 'layer:front'),
        'pdf-crypt-p-annot');
    expect(p2.canFillForms, isTrue);
    expect(saveRefusalKeyOf(p2, content: false, marks: true),
        'pdf-crypt-p-annot');
    final p3 = editorPermissionsOf(crypt: null, docMdp: 3);
    expect(p3.canAnnotate, isTrue);
    expect(permissionRefusalKeyOf(p3, 'layer:front'), isNull);
    expect(p3.canFillForms, isTrue);
    expect(p3.canModify, isFalse);
    expect(saveRefusalKeyOf(p3, content: false, marks: true), isNull);
    expect(saveRefusalKeyOf(p3, content: true, marks: true),
        'pdf-crypt-p-modify');
  });

  test('the owner of a certified file still wears the certification', () {
    final p = editorPermissionsOf(
        crypt: <String, dynamic>{
          'permsGranted': <String>[],
          'ownerValid': true,
        },
        docMdp: 3);
    expect(p.canAnnotate, isTrue);
    expect(p.canModify, isFalse);
    expect(saveRefusalKeyOf(p, content: true, marks: false),
        'pdf-crypt-p-modify');
  });
}

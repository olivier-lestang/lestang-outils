/* Lot 473: no command of the ribbon escapes the permissions. The
   model of the lot 472 stays permissive for a command it does not
   know, which is the right stance for a READER ( it must never
   refuse a button it did not think about ) and the wrong one for
   an AUDIT ( a new tool then rides the permissions unasked, and
   the protection dialog did exactly that ). This test walks the
   sources of the ribbon and refuses a command that is in no list.
   SPDX-License-Identifier: MIT. */

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_permissions.dart';

/// The folder of the ribbon in the sources, found from the current
/// directory: flutter test runs from the package root, a tool may run
/// from elsewhere, and the walk keeps the contract reachable either
/// way ( a test that cannot read the sources must say it, not pass ).
Directory? ribbonSourceDir() {
  var d = Directory.current;
  for (var i = 0; i < 6; i++) {
    final c = Directory('${d.path}/lib/pdf_editor/ui/ribbon');
    if (c.existsSync()) return c;
    final parent = d.parent;
    if (parent.path == d.path) break;
    d = parent;
  }
  return null;
}

/// The command ids the ribbon of the sources carries.
Set<String> ribbonCommandIds() {
  final root = ribbonSourceDir();
  if (root == null) {
    throw StateError(
        'the ribbon folder is not reachable from ${Directory.current.path}');
  }
  final ids = <String>{};
  final re = RegExp("'b_[A-Za-z0-9_]+'");
  for (final e in root.listSync(recursive: true)) {
    if (e is! File || !e.path.endsWith('.dart')) continue;
    for (final m in re.allMatches(e.readAsStringSync())) {
      final s = m.group(0)!;
      ids.add(s.substring(1, s.length - 1));
    }
  }
  return ids;
}
void main() {
  late final Set<String> ids = ribbonCommandIds();
  final known = <String>{
    ...kFreeRibbonCommands,
    for (final g in kPermissionCommandGroups) ...g,
  };

  test('the ribbon of the sources answers its commands ( lot 473 )',
      () {
    expect(ids.length, greaterThan(60));
    expect(ids, contains('b_password'));
  });

  test('every command is classified or named free ( lot 473 )', () {
    final unknown = ids.difference(known).toList()..sort();
    expect(unknown, isEmpty,
        reason: 'a command that is in no list rides the permissions '
            'unasked: classify it, or name it in kFreeRibbonCommands '
            'with the reason it changes nothing');
  });

  test('realign needs modification permission ( lot 510 )', () {
    const permissions = EditorPermissions(
      canPrint: false,
      canModify: false,
      canCopy: false,
      canAnnotate: false,
      canFillForms: false,
      canExtract: false,
      canAssemble: false,
      canHqPrint: false,
      owner: false,
      docMdp: 1,
    );
    expect(permissionRefusalKeyOf(permissions, 'b_ocr'),
        'pdf-crypt-p-modify');
    expect(permissionRefusalKeyOf(permissions, 'b_realign'),
        'pdf-crypt-p-modify');
  });

  test('no command is claimed by two groups ( lot 473 )', () {
    final groups = [...kPermissionCommandGroups, kFreeRibbonCommands];
    final seen = <String, int>{};
    for (var i = 0; i < groups.length; i++) {
      for (final c in groups[i]) {
        expect(seen[c], isNull,
            reason: '$c rides the group ${seen[c]} and the group $i: '
                'the first match wins, the second never answers');
        seen[c] = i;
      }
    }
  });

  test('a listed command still exists in the ribbon ( lot 473 )', () {
    final stale = known.difference(ids).toList()..sort();
    expect(stale, isEmpty,
        reason: 'a listed command the ribbon no longer carries never '
            'answers: it leaves the lists with its button');
  });
}

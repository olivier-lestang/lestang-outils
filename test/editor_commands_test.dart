/* Lot 630: the contract of the single table of the editor commands.

   The test reads the switch of runCommand in screen_actions.dart and
   compares its case ids with kEditorCommandIds: the table and the
   switch can never part, whichever shard carries the test. The test
   ensures its own preconditions, it reads the file itself.
    */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/model/editor_commands.dart';

/// The body of the runCommand method of screen_actions.dart, braces
/// counted so the other switches of the file stay out.
String _runCommandBody() {
  final source =
      File('lib/pdf_editor/screen_actions.dart').readAsStringSync();
  final start = source.indexOf('void runCommand');
  final brace = source.indexOf('{', start);
  var depth = 0;
  for (var i = brace; i < source.length; i++) {
    if (source[i] == '{') depth++;
    if (source[i] == '}') {
      depth--;
      if (depth == 0) return source.substring(start, i + 1);
    }
  }
  throw StateError('runCommand body not found');
}

void main() {
  group('Lot 630 editor commands', () {
    test('the table and the runCommand switch answer the same ids', () {
      final body = _runCommandBody();
      final switchIds = RegExp("case '([^']+)':")
          .allMatches(body)
          .map((m) => m.group(1)!)
          .toList()
        ..sort();
      final tableIds = kEditorCommandIds.toList()..sort();
      expect(tableIds, switchIds);
    });

    test('the table holds 66 ids, none empty', () {
      expect(kEditorCommandIds.length, 66);
      for (final id in kEditorCommandIds) {
        expect(id.trim().isNotEmpty, isTrue);
      }
    });

    test('isEditorCommand answers known and unknown ids', () {
      expect(isEditorCommand('b_hand'), isTrue);
      expect(isEditorCommand('b_ocr'), isTrue);
      expect(isEditorCommand('b_notACommand'), isFalse);
      expect(isEditorCommand(''), isFalse);
    });
  });
}

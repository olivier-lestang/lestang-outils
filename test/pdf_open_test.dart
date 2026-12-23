/* Lot 582: the pdf_open family walks one file. Every original
   file keeps its header, its tests and its assertions
   verbatim below; its top-level declarations walk the
   top level of this file ( the lesson of the lot 581: a
   const demoted to a local of a closure reddens the
   analyze ), a colliding name walks the prefix of the
   original lot of its file. The ceiling pin of the
   living comment walks here too (3 sources, 311-582).
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/screen.dart';
import 'dart:convert';
import 'dart:io';
import 'package:lestang_outils/core/file_channel/file_channel.dart' show secretFileName;
import 'package:lestang_outils/render_worker/open_secret.dart';
import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/file_meta.dart';
import 'package:lestang_outils/render_worker/pdf_render_client.dart' show copyRefusalOf, fileWritable;

// original file: pdf_open_writability_test.dart ( declarations hoisted, lot 582 )
String _refusalOf(int code) => copyRefusalOf(FileSystemException(
    'the copy failed', 'doc.pdf', OSError('refused', code)));

class _FakeActions implements PdfEditorActions {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _RecordingActions implements PdfEditorActions {
  final commands = <String>[];

  @override
  void runCommand(String command) => commands.add(command);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  group('pdf open refusal', () {
    // original file: pdf_open_refusal_test.dart
    /* Lot 471: the words of a refused open, pure. A scheme of the
       standard handler the core does not implement used to answer
       'password': the box asked for a password no word could ever
       satisfy. The worker answers 'unsupported', the box names the
       scheme, and a certificate keeps its own cause ( lot 414 ).
       SPDX-License-Identifier: MIT. */

    test('an unsupported scheme is not a password ( lot 471 )', () {
      expect(openRefusalTitleKey('unsupported'), 'pdf-open-refused');
      expect(openRefusalMessageKey('unsupported'), 'pdf-crypt-unknown');
    });

    test('the certificate keeps its own cause ( lot 414 )', () {
      expect(openRefusalTitleKey('certificate'), 'pdf-open-refused');
      expect(openRefusalMessageKey('certificate'), 'pdf-crypt-pubsec');
    });

    test('a reason without a cause keeps its single statement', () {
      expect(openRefusalMessageKey('locked'), isNull);
      expect(openRefusalMessageKey('denied'), isNull);
      expect(openRefusalMessageKey('timeout'), isNull);
      expect(openRefusalMessageKey('broken'), isNull);
    });

    test('the reasons of the engine keep their word ( lot 462 )', () {
      expect(openRefusalTitleKey('timeout'), 'pdf-open-slow');
      expect(openRefusalTitleKey('dead'), 'pdf-open-slow');
      expect(openRefusalTitleKey('locked'), 'pdf-open-locked');
      expect(openRefusalTitleKey('denied'), 'pdf-open-denied');
      expect(openRefusalTitleKey('unreachable'), 'pdf-open-unreachable');
    });
  });

  group('pdf open secret', () {
    // original file: pdf_open_secret_test.dart
    /* Lot 474: the password of an open never sleeps in a JSON file.
       SPDX-License-Identifier: MIT. */

    test('the sidecar of the password is raw bytes ( lot 474 )', () {
      expect(secretFileName('abc', 7), 'sec-abc-7.bin');
      expect(secretFileName('abc', 7).endsWith('.json'), isFalse);
    });

    test('the worker reads the password, then the file leaves', () {
      final dir = Directory.systemTemp.createTempSync('lestang-secret');
      addTearDown(() {
        try {
          dir.deleteSync(recursive: true);
        } catch (_) {}
      });
      final name = writeOpenSecret(dir.path, 'tok', 3, 'user123');
      expect(name, 'sec-tok-3.bin');
      final f = File('${dir.path}/$name');
      expect(f.existsSync(), isTrue);
      expect(f.readAsBytesSync(), utf8.encode('user123'));
      expect(readOpenSecret({'passFile': name}, dir.path), 'user123');
      expect(f.existsSync(), isFalse,
          reason: 'the sidecar leaves as soon as the worker read it');
    });

    test('an open without a password writes nothing ( lot 474 )', () {
      final dir = Directory.systemTemp.createTempSync('lestang-secret');
      addTearDown(() {
        try {
          dir.deleteSync(recursive: true);
        } catch (_) {}
      });
      expect(writeOpenSecret(dir.path, 'tok', 4, null), isNull);
      expect(writeOpenSecret(dir.path, 'tok', 5, ''), isNull);
      expect(readOpenSecret({}, dir.path), isNull);
      expect(readOpenSecret({'passFile': 'nope.bin'}, dir.path), isNull);
      expect(dir.listSync(), isEmpty);
    });
  });

  group('pdf open writability', () {
    // original file: pdf_open_writability_test.dart
    /* Lot 354: the write test of the original and the reasons of the
       refused copy answer their pure laws: a code of the system names
       its refusal, the honest dialog picks its key by the reason, and
       the read only badge answers the file meta of the status bar.
       SPDX-License-Identifier: MIT. */
    test('the codes of the system answer their reasons', () {
      expect(_refusalOf(32), 'locked');
      expect(_refusalOf(5), 'denied');
      expect(_refusalOf(13), 'denied');
      expect(_refusalOf(53), 'unreachable');
      expect(_refusalOf(64), 'unreachable');
      expect(_refusalOf(121), 'unreachable');
      expect(_refusalOf(2), 'gone');
      expect(_refusalOf(0), 'copy');
    });

    test('a text without a code keeps the honest copy', () {
      expect(copyRefusalOf('not a file error'), 'copy');
    });

    test('the honest dialog picks its key by the reason', () {
      expect(openRefusalTitleKey('locked'), 'pdf-open-locked');
      expect(openRefusalTitleKey('denied'), 'pdf-open-denied');
      expect(openRefusalTitleKey('unreachable'), 'pdf-open-unreachable');
      expect(openRefusalTitleKey('copy'), 'pdf-open-refused');
      expect(openRefusalTitleKey('password'), 'pdf-open-refused');
      /* lot 414: a certificate lock says its own name, never the sharing
         violation of another program */
      expect(openRefusalTitleKey('certificate'), 'pdf-open-refused');
      /* lot 462: a worker that did not answer names the engine, the
         file keeps its own words for its own faults */
      expect(openRefusalTitleKey('timeout'), 'pdf-open-slow');
      expect(openRefusalTitleKey('dead'), 'pdf-open-slow');
      expect(openRefusalMessageKey('certificate'), 'pdf-crypt-pubsec');
      expect(openRefusalMessageKey('locked'), isNull);
      expect(openRefusalMessageKey('password'), isNull);
    });

    test('a living file answers writable, a gone file answers no',
        () async {
      final dir = await Directory.systemTemp.createTemp('writ');
      final p = '${dir.path}/doc.pdf';
      File(p).writeAsStringSync('pdf');
      expect(await fileWritable(p), isTrue);
      expect(await fileWritable('${dir.path}/gone.pdf'), isFalse);
      /* the readonly answer walks the Unix chmod alone, the
         Windows commands own no chmod */
      if (!Platform.isWindows) {
        Process.runSync('chmod', ['444', p]);
        final w = await fileWritable(p);
        Process.runSync('chmod', ['644', p]);
        expect(w, isFalse);
      }
    });

    testWidgets('the read only badge answers the file meta',
        (tester) async {
      final tr = Translator('fr');
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: FileMeta(
            translator: tr,
            palette: editorPalette(false),
            actions: _FakeActions(),
            fileSizeLabel: '1,2 Mo',
            isProtected: false,
            isReadOnly: true,
            isFreed: false,
          ),
        ),
      ));
      expect(find.text('Lecture seule'), findsOneWidget);
    });

    test('the probe walks its polite cadence', () {
      expect(probeDelayOf(r'\\SERVER\share\doc.pdf'),
          const Duration(seconds: 60));
      expect(probeDelayOf('//server/share/doc.pdf'),
          const Duration(seconds: 60));
      expect(probeDelayOf(r'C:\docs\doc.pdf'),
          const Duration(seconds: 10));
      expect(probeDelayOf('/home/olivier/doc.pdf'),
          const Duration(seconds: 10));
    });

    testWidgets('the freed badge answers its reload command',
        (tester) async {
      final tr = Translator('fr');
      final actions = _RecordingActions();
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: FileMeta(
            translator: tr,
            palette: editorPalette(false),
            actions: actions,
            fileSizeLabel: '1,2 Mo',
            isProtected: false,
            isReadOnly: true,
            isFreed: true,
          ),
        ),
      ));
      await tester.tap(find.text('Édition disponible'));
      expect(actions.commands, ['b_reloadFreed']);
    });
  });
}

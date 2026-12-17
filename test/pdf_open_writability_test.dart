/* Lot 354: the write test of the original and the reasons of the
   refused copy answer their pure laws: a code of the system names
   its refusal, the honest dialog picks its key by the reason, and
   the read only badge answers the file meta of the status bar.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/screen.dart'
    show openRefusalMessageKey, openRefusalTitleKey, probeDelayOf;
import 'package:lestang_outils/shared/palette_editor.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/file_meta.dart';
import 'package:lestang_outils/render_worker/pdf_render_client.dart'
    show copyRefusalOf, fileWritable;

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
}

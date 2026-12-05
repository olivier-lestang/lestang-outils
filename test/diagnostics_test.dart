/* The tests of the diagnostics snapshot ( lot 224 ): the tail of
   the security log, the formatter of the snapshot. Pure, no
   engine, everything runs on the VM with the temp folder of the
   system.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/diagnostics/diagnostics.dart';

void main() {
  group('securityLogTail', () {
    test('a null path answers nothing ( android )', () {
      expect(securityLogTail(null), isEmpty);
    });

    test('an absent log answers nothing', () {
      expect(securityLogTail(
          '${Directory.systemTemp.path}/lestang-absent-224.log'), isEmpty);
    });

    test('the tail keeps the last lines only', () {
      final dir = Directory.systemTemp.createTempSync('lestang-224');
      final file = File(
          '${dir.path}${Platform.pathSeparator}security.log');
      addTearDown(() => dir.deleteSync(recursive: true));
      final lines = List.generate(80, (i) => '2026-12-05T10:00:0$i event $i');
      file.writeAsStringSync(lines.join('\n'));
      final tail = securityLogTail(file.path);
      expect(tail.length, 50);
      expect(tail.first, '2026-12-05T10:00:030 event 30');
      expect(tail.last, '2026-12-05T10:00:079 event 79');
    });

    test('a short log answers everything', () {
      final dir = Directory.systemTemp.createTempSync('lestang-224');
      final file = File(
          '${dir.path}${Platform.pathSeparator}security.log');
      addTearDown(() => dir.deleteSync(recursive: true));
      file.writeAsStringSync('a\nb\n\n');
      expect(securityLogTail(file.path), ['a', 'b']);
    });
  });

  group('formatDiagnostics', () {
    String t(String k) => '[$k]';
    const s = DiagnosticsSnapshot(
      platform: 'windows 11',
      language: 'fr',
      workerState: WorkerState.running,
      workerPid: 4242,
      incidentCount: 2,
      documentCount: 3,
      logPath: 'C:\\Logs\\security.log',
      logLines: ['one', 'two'],
    );

    test('the block walks every row in order', () {
      final text = formatDiagnostics(s, t);
      expect(text, contains('[pdf-diag-plateforme]: windows 11'));
      expect(text, contains('[pdf-diag-langue]: fr'));
      expect(text, contains('[pdf-diag-worker]: '
          '[pdf-diag-etat-actif], pid 4242'));
      expect(text, contains('[pdf-diag-incidents]: 2'));
      expect(text, contains('[pdf-diag-documents]: 3'));
      expect(text, contains('[pdf-diag-journal]: C:\\Logs\\security.log'));
      expect(text, contains('one'));
      expect(text, contains('two'));
    });

    test('the fallback and the stopped worker read their labels', () {
      const fb = DiagnosticsSnapshot(
          platform: 'p', language: 'en', workerState: WorkerState.fallback);
      expect(formatDiagnostics(fb, t),
          contains('[pdf-diag-worker]: [pdf-diag-etat-ecroule]'));
      const stopped = DiagnosticsSnapshot(
          platform: 'p', language: 'en', workerState: WorkerState.stopped);
      final text = formatDiagnostics(stopped, t);
      expect(text, contains('[pdf-diag-etat-arrete]'));
      /* no pid, no comma */
      expect(text, isNot(contains('pid')));
    });

    test('a null log path reads the dash', () {
      const s = DiagnosticsSnapshot(
          platform: 'p', language: 'en', workerState: WorkerState.stopped);
      expect(formatDiagnostics(s, t), contains('[pdf-diag-journal]: -'));
    });
  });
}

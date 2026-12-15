/* Lot 416: the sweep of the sandbox, the folders of the runs that
   died. The measurement of the 15/12: 181 folders, 460 clear copies
   of documents, 5.8 GB, left by the runs that were killed.
   Lot 417: the network worker ( lestang-net- ) is the second family,
   14 folders of it were still waiting on the same machine.
   Lot 430: the OCR worker ( lestang-ocr- ) is the third, 19 folders
   without a stamp, the oldest from the 11/12.
   SPDX-License-Identifier: MIT. */

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/os_sandbox/sandbox_lifecycle.dart';

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('sweep-test-');
  });

  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  Directory mk(String name) {
    final sep = Platform.pathSeparator;
    final d = Directory('${root.path}$sep$name')
      ..createSync(recursive: true);
    final f = File('${d.path}${sep}files${sep}doc-1.pdf');
    f.parent.createSync(recursive: true);
    f.writeAsBytesSync(List<int>.filled(1024, 7));
    return d;
  }

  test('a dead folder goes, the live ones and the strangers stay', () async {
    final now = DateTime(2026, 12, 15, 12, 0, 0);
    final dead = mk('lestang-render-dead');
    final live = mk('lestang-render-live');
    final young = mk('lestang-render-young');
    final stranger = mk('bundle-1234');

    final report = await sweepDeadSandboxDirs(
      basePath: root.path,
      now: now,
      signOfLife: (d) {
        if (d.path.endsWith('dead')) {
          return now.subtract(const Duration(hours: 3));
        }
        if (d.path.endsWith('live')) {
          return now.subtract(const Duration(minutes: 2));
        }
        return now.subtract(const Duration(minutes: 1));
      },
    );

    expect(dead.existsSync(), isFalse);
    expect(live.existsSync(), isTrue);
    expect(young.existsSync(), isTrue);
    /* a folder of another family is none of the sweep's business */
    expect(stranger.existsSync(), isTrue);
    expect(report.folders, 1);
    expect(report.files, 1);
    expect(report.bytes, 1024);
    expect(report.kept.length, 2);
    expect(report.failed, isEmpty);
  });

  test('a folder the pool keeps is never touched, whatever its stamp',
      () async {
    final now = DateTime(2026, 12, 15, 12, 0, 0);
    final alive = mk('lestang-render-alive');
    final report = await sweepDeadSandboxDirs(
      basePath: root.path,
      keep: {alive.path},
      now: now,
      signOfLife: (_) => now.subtract(const Duration(days: 2)),
    );
    expect(alive.existsSync(), isTrue);
    expect(report.folders, 0);
    expect(report.kept.length, 1);
  });

  test('the folders of the network worker ride the same sweep', () async {
    final now = DateTime(2026, 12, 15, 12, 0, 0);
    final deadNet = mk('lestang-net-dead');
    final liveNet = mk('lestang-net-live');
    final report = await sweepDeadSandboxDirs(
      basePath: root.path,
      now: now,
      signOfLife: (d) => d.path.endsWith('dead')
          ? now.subtract(const Duration(hours: 3))
          : now.subtract(const Duration(minutes: 2)),
    );
    expect(deadNet.existsSync(), isFalse);
    expect(liveNet.existsSync(), isTrue);
    expect(report.folders, 1);
  });

  test('the folders of the OCR worker ride the same sweep ( lot 430 )',
      () async {
    final now = DateTime(2026, 12, 15, 12, 0, 0);
    final deadOcr = mk('lestang-ocr-dead');
    final liveOcr = mk('lestang-ocr-live');
    final report = await sweepDeadSandboxDirs(
      basePath: root.path,
      now: now,
      signOfLife: (d) => d.path.endsWith('dead')
          ? now.subtract(const Duration(days: 4))
          : now.subtract(const Duration(minutes: 2)),
    );
    expect(deadOcr.existsSync(), isFalse);
    expect(liveOcr.existsSync(), isTrue);
    expect(report.folders, 1);
  });

  test('the stamp of a live run beats the modification time', () {
    final d = mk('lestang-render-stamp');
    final at = DateTime.now().add(const Duration(minutes: 5));
    markSandboxAlive(d.path, at: at);
    final life = lastSignOfLifeOf(d);
    expect(life.isBefore(at.subtract(const Duration(seconds: 1))), isFalse);
  });

  test('a folder without a stamp answers its own modification time', () {
    final d = mk('lestang-render-bare');
    final life = lastSignOfLifeOf(d);
    expect(life.year, greaterThan(2000));
  });
}

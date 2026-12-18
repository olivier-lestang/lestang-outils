/* Lot 493: the death report of a worker, decoded and evidenced. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/worker_death.dart';

void main() {
  test('the usual Windows codes keep their number and gain a name', () {
    expect(describeExitCode(0xC0000409),
        contains('STATUS_STACK_BUFFER_OVERRUN'));
    expect(describeExitCode(0xC0000409), contains('0xC0000409'));
    /* the same code, signed, as the channel sometimes delivers it */
    expect(describeExitCode(-1073740791),
        contains('STATUS_STACK_BUFFER_OVERRUN'));
    expect(describeExitCode(0xC0000005), contains('STATUS_ACCESS_VIOLATION'));
    expect(describeExitCode(0xE06D7363), contains('C++'));
  });

  test('an unknown code keeps its raw number', () {
    expect(describeExitCode(42), contains('exit 42 (0x0000002A)'));
    expect(describeExitCode(-1), contains('0xFFFFFFFF'));
  });

  test('readLogTail answers empty when the file is absent', () {
    expect(readLogTail('/nonexistent/dir/log.txt'), '');
  });

  test('readLogTail keeps the last lines and caps the length', () async {
    final dir = await Directory.systemTemp.createTemp('worker_death');
    try {
      final f = File('${dir.path}/design-debug.log');
      final b = StringBuffer();
      for (var i = 0; i < 30; i++) {
        b.writeln('line $i');
      }
      await f.writeAsString(b.toString());
      final tail = readLogTail(f.path, maxLines: 5);
      expect(tail, contains('line 29'));
      expect(tail, contains('line 25'));
      expect(tail, isNot(contains('line 24')));
      final short = readLogTail(f.path, maxLines: 30, maxChars: 40);
      expect(short.length, 40);
      expect(short, contains('line 29'));
    } finally {
      dir.deleteSync(recursive: true);
    }
  });

  test('the two clients decode the code and read the bundle log', () {
    final ocr = File('lib/pdf_editor/ocr/ocr_client.dart').readAsStringSync();
    final ren = File('lib/render_worker/pdf_render_client.dart')
        .readAsStringSync();
    expect(ocr, contains('describeExitCode(exit)'));
    expect(ocr, contains('bundleLogTail()'));
    expect(ren, contains('bundleLogTail()'));
  });
}

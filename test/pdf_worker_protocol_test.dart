/* The pure protocol of the sandbox worker ( lot 181 ): the file
   names, the JSON encode/decode, the WorkerDoc round trip.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/tools/pdf_sandbox/pdf_worker_protocol.dart';

void main() {
  test('the request and response file names carry the id', () {
    expect(requestFileName(7), 'req-7.json');
    expect(responseFileName(7), 'res-7.json');
  });

  test('a worker doc round trips through its map', () {
    final doc = WorkerDoc('/docs/a.pdf', 2, [
      [595.0, 842.0],
      [842.0, 595.0],
    ]);
    final back = WorkerDoc.fromMap(jsonDecode(jsonEncode(doc.toMap()))
        as Map<String, dynamic>);
    expect(back, isNotNull);
    expect(back!.path, '/docs/a.pdf');
    expect(back.pageCount, 2);
    expect(back.sizes.first, [595.0, 842.0]);
  });

  test('a malformed response parses to null', () {
    expect(parseResponse('not json'), isNull);
    expect(parseResponse('[1,2]'), isNull);
    expect(parseResponse('{"ok":true}')!['ok'], true);
  });

  test('a request encodes to one json object', () {
    final line = encodeRequest({'cmd': 'ping', 'id': 3});
    expect(jsonDecode(line), {'cmd': 'ping', 'id': 3});
  });
}

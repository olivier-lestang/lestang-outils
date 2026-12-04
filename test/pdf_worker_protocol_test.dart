/* The pure protocol of the sandbox worker ( lot 181 ): the file
   names, the JSON encode/decode, the WorkerDoc round trip.
   The lot 191 adds the session token to the file names, the lot 195
   factors the channel out to core/file_channel ( re-exported here ).
   SPDX-License-Identifier: MIT. */
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/render_worker/pdf_worker_protocol.dart';

void main() {
  test('the request and response file names carry the token and the id', () {
    expect(requestFileName('tok', 7), 'req-tok-7.json');
    expect(responseFileName('tok', 7), 'res-tok-7.json');
  });

  test('a session token is 32 hex characters and two draws differ', () {
    final a = newSessionToken();
    final b = newSessionToken();
    expect(RegExp(r'^[0-9a-f]{32}$').hasMatch(a), isTrue);
    expect(a == b, isFalse);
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

  // lot 206vingthuitier: the priority of a render rides its
  // request, the queue of the worker reads it.
  test('the priority of a render rides its request', () {
    expect(renderCmd('/a.pdf', 1, 2.0)['pri'], 0);
    expect(renderCmd('/a.pdf', 1, 2.0, pri: 2)['pri'], 2);
  });
}

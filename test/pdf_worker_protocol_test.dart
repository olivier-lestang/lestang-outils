/* The pure protocol of the sandbox worker ( lot 181 ): the file
   names, the JSON encode/decode, the WorkerDoc round trip.
   The lot 191 adds the session token to the file names, the lot 195
   factors the channel out to core/file_channel ( re-exported here ).
   SPDX-License-Identifier: MIT. */
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/render_worker/pdf_worker_protocol.dart';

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

  // lot 329: the bare ask of the editing view rides its request,
  // the worker hides the baked annotations of the file behind
  // the imported marks of the editor.
  test('the bare ask of a render rides its request', () {
    expect(renderCmd('/a.pdf', 1, 2.0)['annots'], true);
    expect(renderCmd('/a.pdf', 1, 2.0, annots: false)['annots'], false);
  });

  // lot 229: the binary payload rides a sidecar file beside the
  // JSON answer of the same id, no base64 walks the channel
  // anymore.
  test('the payload file name carries the token and the id', () {
    expect(payloadFileName('tok', 9), 'res-tok-9.bin');
    expect(payloadFileName('ab12cd34', 3), 'res-ab12cd34-3.bin');
  });

  // lot 229: the version of the channel rides every request, the
  // pair ( client, worker ) ships inside one binary, a mixed run
  // of two builds reads its error in the log.
  test('the protocol version of the binary channel is 2', () {
    expect(channelProtocolVersion, 2);
  });

  // lot 232: the clamp of a giant page walks the scale down to
  // the budget, the pure math answers without an engine.
  test('the pixel budget clamps the scale of a giant page', () {
    final s = clampScaleToPixelBudget(
        20000, 20000, 1.0, kGiantTilePixels);
    expect(s < 1.0, isTrue);
    expect(s, closeTo(0.2048, 0.0005));
    expect(
        20000 * 20000 * s * s <= kGiantTilePixels + 1, isTrue);
  });

  test('a small page keeps its scale untouched', () {
    expect(clampScaleToPixelBudget(595, 842, 2.0, kGiantTilePixels),
        2.0);
    expect(clampScaleToPixelBudget(0, 842, 2.0, kGiantTilePixels),
        2.0);
    expect(clampScaleToPixelBudget(595, 842, 0.0, kGiantTilePixels),
        0.0);
  });
}

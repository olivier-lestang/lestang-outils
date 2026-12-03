/* The pure model of the PDF page organiser ( lot 161 ): the
   reorder of the grid hands a target index over, the export walks
   the selection or the whole list, the JPEG series numbers itself
   and never overwrites, the BGRA pixels of the pdfium render
   become a JPEG of the package image. The tests stay free of every
   plugin import, they run without the pdfium engine.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lestang_outils/features/tools/pdf_pages_model.dart';

void main() {
  test('a page moved up lands before its target', () {
    final pages = [for (var i = 1; i <= 4; i++) PdfPageModel(i)];
    /* the page 4 goes to the head of the list */
    reorderPages(pages, 3, 0);
    expect(pages.map((p) => p.number).toList(), [4, 1, 2, 3]);
  });

  test('a page moved down lands after its target', () {
    final pages = [for (var i = 1; i <= 4; i++) PdfPageModel(i)];
    /* the page 1 lands on the slot of the page 3: the grid hands
       the target over, the page inserts after it */
    reorderPages(pages, 0, 2);
    expect(pages.map((p) => p.number).toList(), [2, 3, 1, 4]);
  });

  test('the export walks the selection when it holds one page', () {
    final pages = [for (var i = 1; i <= 4; i++) PdfPageModel(i)];
    pages[1].selected = true;
    pages[3].selected = true;
    expect(exportPages(pages).map((p) => p.number).toList(), [2, 4]);
  });

  test('the export walks every displayed page without a selection', () {
    final pages = [PdfPageModel(1), PdfPageModel(2), PdfPageModel(3)];
    pages.removeAt(0);
    expect(exportPages(pages).map((p) => p.number).toList(), [2, 3]);
  });

  test('the JPEG series numbers itself and jumps over the taken names',
      () {
    expect(jpegName('lettre', 7), 'lettre-007.jpg');
    expect(jpegName('lettre', 123), 'lettre-123.jpg');
    final taken = {'lettre-001.jpg', 'lettre-002.jpg'};
    expect(firstFreeNumber(taken, 'lettre'), 3);
    /* a series of a folder that never saw the base starts at 1 */
    expect(firstFreeNumber({}, 'lettre'), 1);
  });

  test('the BGRA buffer of the render becomes a JPEG', () {
    /* a 2x1 page: one blue pixel of a full alpha, one half
       transparent red pixel, the composite over white gives rose */
    final pixels = Uint8List.fromList([
      255, 0, 0, 255, //
      0, 0, 255, 128,
    ]);
    final jpeg = bgraToJpeg((pixels, 2, 1, 95));
    expect(jpeg, isNotNull);
    final image = img.decodeJpg(jpeg!);
    expect(image!.width, 2);
    expect(image.height, 1);
    final blue = image.getPixel(0, 0);
    expect(blue.b, greaterThan(200));
    expect(blue.r, lessThan(60));
    final rose = image.getPixel(1, 0);
    expect(rose.r, greaterThan(120));
    expect(rose.b, greaterThan(100));
  });

  test('a malformed buffer refuses the encode', () {
    final short = Uint8List(3);
    expect(bgraToJpeg((short, 2, 1, 95)), isNull);
    expect(bgraToJpeg((Uint8List(0), 0, 0, 95)), isNull);
  });
  test('the strip lands on a neighbour when a tab closes', () {
    expect(tabAfterClose(2, 0), 0);
    expect(tabAfterClose(2, 1), 1); /* the last closed: the left one */
    expect(tabAfterClose(0, 0), 0); /* the strip hides */
  });

  test('a path wakes its tab or asks for a new one', () {
    expect(tabOfPath(['a.pdf', 'b.pdf'], 'b.pdf'), 1);
    expect(tabOfPath(['a.pdf'], 'c.pdf'), -1);
  });

  test('a mark round-trips through its session map', () {
    final m = markToMap(
        type: 6,
        page: 42,
        x: 1.5,
        y: 2.5,
        w: 30,
        h: 12,
        points: const [1, 2, 3, 4],
        text: 'héllo',
        color: 0xff2563eb,
        fontSize: 18);
    final back = markFromMap(jsonDecode(jsonEncode(m)));
    expect(back, isNotNull);
    expect(back!['t'], 6);
    expect(back['p'], 42);
    expect(back['x'], 1.5);
    expect(back['pts'], [1.0, 2.0, 3.0, 4.0]);
    expect(back['txt'], 'héllo');
    expect(back['c'], 0xff2563eb);
    expect(back['fs'], 18.0);
    expect(markFromMap('nope'), isNull);
    expect(markFromMap({'t': 'x', 'p': 1}), isNull);
  });

  test('a page round-trips through its session map', () {
    final back = pageFromMap(jsonDecode(jsonEncode(pageToMap(3, 1, 1000002, 90, true))));
    expect(back, isNotNull);
    expect(back!['n'], 3);
    expect(back['d'], 1);
    expect(back['u'], 1000002);
    expect(back['r'], 90);
    expect(back['s'], true);
    expect(pageFromMap(42), isNull);
  });

  test('the session encodes and decodes its tabs', () {
    final tabs = [
      {
        'path': 'a.pdf',
        'dirty': true,
        'pages': [pageToMap(1, 0, 1, 0, false)],
      }
    ];
    final back = sessionDecode(sessionEncode(tabs));
    expect(back.length, 1);
    expect(back[0]['path'], 'a.pdf');
    expect(back[0]['dirty'], true);
    expect(sessionDecode('not json'), isEmpty);
    expect(sessionDecode('{"v":1}'), isEmpty);
  });

  test('the restore remaps the paths of a crashed session', () {
    /* the inserted temp page is gone, its page drops out and the
       docIndex of the survivor shifts down */
    final r = remapRestoredPaths(
      mainPath: 'a.pdf',
      savedPaths: ['a.pdf', '/tmp/blank.pdf'],
      pageDocIndexes: [0, 1, 0],
      existing: {'a.pdf'},
    );
    expect(r[0], ['a.pdf']);
    expect(r[1], [0, -1, 0]);
    /* everything still there keeps its indexes */
    final full = remapRestoredPaths(
      mainPath: 'a.pdf',
      savedPaths: ['a.pdf', '/tmp/blank.pdf'],
      pageDocIndexes: [0, 1],
      existing: {'a.pdf', '/tmp/blank.pdf'},
    );
    expect(full[0], ['a.pdf', '/tmp/blank.pdf']);
    expect(full[1], [0, 1]);
  });

}

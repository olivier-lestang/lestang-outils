/* The tests of the reading and navigation feature ( lot 186 ): the
   pure domain of pdf_reading and the new marks of pdf_marks. No
   engine, no worker, everything runs on the VM.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart';
import 'package:lestang_outils/pdf_editor_v2/marks/pdf_marks.dart';
import 'package:lestang_outils/pdf_format/pdf_pages_model.dart';

void main() {
  group('foldForSearch', () {
    test('case, accents and whitespace runs collapse', () {
      final f = foldForSearch('  Héritage   DE\tl\nÉlu ');
      /* the whitespace runs collapse, the leading and the trailing
         one keep one space each, the map stays code unit per code
         unit */
      expect(f.text, ' heritage de l elu ');
      /* every folded code unit walks back to its original index */
      expect(f.map.length, f.text.length);
      expect(f.map[1], 2); /* h of heritage was at index 2 */
    });

    test('surrogate pairs keep their two code units', () {
      final f = foldForSearch('a😀b');
      expect(f.text.length, 4);
      expect(f.map, [0, 1, 2, 3]);
    });
  });

  group('findHits', () {
    test('an accentless query finds the accented word', () {
      final hits = findHits("L'héritage de l'élu", 'heritage');
      expect(hits.length, 1);
      expect(hits.first.start, 2);
      expect('L\'héritage'.substring(2, 2 + hits.first.length), 'héritage');
    });

    test('every occurrence lands, the empty query finds nothing', () {
      final hits = findHits('un deux un deux un', 'un');
      expect(hits.length, 3);
      expect(findHits('abc', '  '), isEmpty);
      expect(findHits('abc', 'z'), isEmpty);
    });
  });

  group('SearchHit maps', () {
    test('toMap and fromMap roundtrip', () {
      const h = SearchHit(3, 12, 5, [
        [1, 2, 3, 4],
        [10, 20, 30, 40],
      ]);
      final back = SearchHit.fromMap(h.toMap());
      expect(back, isNotNull);
      expect(back!.page, 3);
      expect(back.start, 12);
      expect(back.length, 5);
      expect(back.rects.length, 2);
      expect(back.rects[1][2], 30);
      expect(SearchHit.fromMap({'page': 'x'}), isNull);
    });
  });

  group('mergeRects', () {
    test('the rects of one line merge, the lines stay apart', () {
      final merged = mergeRects([
        [0, 10, 10, 20],
        [11, 10, 20, 20],
        [0, 30, 10, 40],
      ]);
      expect(merged.length, 2);
      expect(merged[0], [0, 10, 20, 20]);
    });
  });

  group('coordinate frames', () {
    test('baseToDisplay turns the quarter turns', () {
      /* the odd turns swap the sides of the display: a base page of
         100 by 200 shows 200 wide once turned a quarter or three */
      expect(baseToDisplay(10, 20, 0, 100, 200), [10, 20]);
      expect(baseToDisplay(10, 20, 1, 200, 100), [180, 10]);
      expect(baseToDisplay(10, 20, 2, 100, 200), [90, 180]);
      expect(baseToDisplay(10, 20, 3, 200, 100), [20, 90]);
    });

    test('pdfRectToDisplay flips the y axis at rest', () {
      final d = pdfRectToDisplay(0, 10, 50, 20, 0, 595, 842, 595, 842);
      expect(d, [0, 822, 50, 832]);
    });
  });

  group('outline', () {
    test('parses the worker answer and flattens it', () {
      final nodes = outlineFromWorker([
        {
          'title': 'Chapitre 1',
          'page': 1,
          'children': [
            {'title': 'Section 1.1', 'page': 2, 'children': <dynamic>[]},
          ],
        },
        {'title': 'Chapitre 2', 'page': 5},
        'junk',
      ]);
      expect(nodes.length, 2);
      final rows = flattenOutline(nodes);
      expect(rows.length, 3);
      expect(rows[0], [0, 'Chapitre 1', 1]);
      expect(rows[1], [1, 'Section 1.1', 2]);
      expect(rows[2], [0, 'Chapitre 2', 5]);
      expect(outlineFromWorker('nope'), isEmpty);
    });
  });

  group('links', () {
    test('parses the worker answer and hits in display rects', () {
      final links = linksFromWorker([
        {
          'page': 2,
          'rects': [
            [10, 20, 110, 40],
          ],
          'url': 'https://example.com',
        },
        {
          'page': 3,
          'rects': [
            [0, 0, 50, 50],
          ],
          'dest': 7,
        },
      ]);
      expect(links.length, 2);
      expect(links[0].url, 'https://example.com');
      expect(links[1].destPage, 7);
      final hit = linkAt(links, 2, 50, 30, (l) => l.rects);
      expect(hit?.url, 'https://example.com');
      expect(linkAt(links, 2, 500, 500, (l) => l.rects), isNull);
      expect(linkAt(links, 9, 10, 10, (l) => l.rects), isNull);
    });
  });

  group('recent files', () {
    test('add moves the twin to the head and caps the list', () {
      var r = recentAdd(const [], '/a.pdf');
      r = recentAdd(r, '/b.pdf');
      r = recentAdd(r, '/a.pdf');
      expect(r, ['/a.pdf', '/b.pdf']);
      var big = <String>[];
      for (var i = 0; i < 20; i++) {
        big = recentAdd(big, '/f$i.pdf');
      }
      expect(big.length, kRecentCap);
      expect(big.first, '/f19.pdf');
    });

    test('remove, encode, decode and the label', () {
      final list = ['/x/y/rapport.pdf', '/z/notes.pdf'];
      expect(recentRemove(list, '/z/notes.pdf'), ['/x/y/rapport.pdf']);
      expect(recentDecode(recentEncode(list)), list);
      expect(recentDecode('{broken'), isEmpty);
      expect(recentLabel('/x/y/rapport.pdf'), 'rapport');
    });
  });

  group('history log', () {
    test('records, reverses, pops and truncates', () {
      final h = HistoryLog();
      expect(h.isEmpty, isTrue);
      h.record('pdf-hist-ajouter', 1);
      h.record('pdf-hist-ajouter', 2);
      h.record('pdf-hist-supprimer', 1);
      expect(h.isEmpty, isFalse);
      expect(h.reversed.first.markCount, 1);
      final first = h.entries.first;
      expect(h.popsTo(first), 2);
      h.truncateFrom(h.entries[1]);
      expect(h.entries.length, 1);
    });
  });

  group('display', () {
    test('the view mode parses and names', () {
      expect(viewModeOf('continu'), PdfViewMode.continuous);
      expect(viewModeOf('double'), PdfViewMode.doublePage);
      expect(viewModeOf(null), PdfViewMode.grid);
      expect(viewModeOf('???'), PdfViewMode.grid);
      expect(viewModeName(PdfViewMode.continuous), 'continu');
      expect(viewModeName(PdfViewMode.doublePage), 'double');
      expect(viewModeName(PdfViewMode.grid), 'grille');
    });

    test('invertBgra flips the rgb channels, keeps the alpha', () {
      final px = Uint8List.fromList([0, 0, 0, 255, 10, 20, 30, 128]);
      invertBgra(px);
      expect(px, [255, 255, 255, 255, 245, 235, 225, 128]);
    });

    test('thumbScale guards the zero sizes', () {
      expect(thumbScale(595, 119), closeTo(0.2, 0.001));
      expect(thumbScale(0, 119), 0.12);
    });
  });

  group('cloudPoints', () {
    test('four sides of bumps, two doubles per point', () {
      final pts = cloudPoints(10, 20, 100, 50, bumps: 6);
      expect(pts.length, 4 * 6 * 2);
      /* the first bump of the top side sits on the top edge */
      expect(pts[0], 10);
      expect(pts[1], 20);
    });
  });

  group('the new marks of the lot 186', () {
    test('the polygon closes its run, the dashed stroke writes d', () {
      final plain = pdfMarkContent([
        const PdfMarkModel(
            type: PdfMarkType.polygon,
            page: 1,
            points: [0, 0, 10, 0, 10, 10, 0, 10])
      ], pageW: 595, pageH: 842);
      expect(plain, contains('h S'));
      expect(plain, isNot(contains('[4 3] 0 d')));
      final dashed = pdfMarkContent([
        const PdfMarkModel(
            type: PdfMarkType.polygon,
            page: 1,
            dashed: true,
            points: [0, 0, 10, 0, 10, 10, 0, 10])
      ], pageW: 595, pageH: 842);
      expect(dashed, contains('[4 3] 0 d'));
      expect(dashed, contains('[] 0 d'));
    });

    test('the cloud draws its scallops closed', () {
      final c = pdfMarkContent([
        const PdfMarkModel(type: PdfMarkType.cloud, page: 1, x: 10, y: 20, w: 100, h: 50)
      ], pageW: 595, pageH: 842);
      expect(c, contains('h S'));
    });

    test('the double arrow heads both ends', () {
      final a = pdfMarkContent([
        const PdfMarkModel(
            type: PdfMarkType.arrow2,
            page: 1,
            points: [0, 0, 100, 0])
      ], pageW: 595, pageH: 842);
      /* two filled triangles: two " f " operators */
      expect(a.split(' f ').length - 1, 2);
    });

    test('the stamp frames its text', () {
      final st = pdfMarkContent([
        const PdfMarkModel(
            type: PdfMarkType.stamp,
            page: 1,
            x: 5,
            y: 6,
            w: 80,
            h: 20,
            text: 'Vu',
            fontSize: 12)
      ], pageW: 595, pageH: 842);
      expect(st, contains('re S'));
      expect(st, contains('Vu'));
    });

    test('the mark map roundtrips the dashed flag', () {
      final m = markToMap(
          type: PdfMarkType.rect.index,
          page: 2,
          x: 1,
          y: 2,
          w: 3,
          h: 4,
          points: const [],
          text: '',
          color: 0xff00ff00,
          fontSize: 14,
          dashed: true);
      expect(m['d'], 1);
      final back = markFromMap(m);
      expect(back, isNotNull);
      expect(back!['d'], isTrue);
      final plain = markFromMap(markToMap(
          type: 0, page: 1, x: 0, y: 0, w: 1, h: 1, points: const [],
          text: '', color: 0xffdc2626, fontSize: 14));
      expect(plain!['d'], isFalse);
    });
  });

  group('url policy ( lot 189 )', () {
    test('the domain drops the scheme, the case and the www', () {
      expect(domainOf('https://WWW.Example.COM/x.pdf'), 'example.com');
      expect(domainOf('http://sub.example.org/'), 'sub.example.org');
      expect(domainOf('notaurl'), isNull);
      expect(domainOf('file:///tmp/a.pdf'), isNull);
    });

    test('only http and https are allowed', () {
      expect(schemeAllowed('https://example.com'), isTrue);
      expect(schemeAllowed('http://example.com'), isTrue);
      expect(schemeAllowed('file:///tmp/x'), isFalse);
      expect(schemeAllowed('javascript:alert(1)'), isFalse);
      expect(schemeAllowed('ftp://x'), isFalse);
    });

    test('the allowed list adds, deduplicates and caps', () {
      var l = urlAllowAdd(const [], 'Example.com');
      expect(l, ['example.com']);
      l = urlAllowAdd(l, 'example.com');
      expect(l.length, 1);
      l = urlAllowAdd(l, 'b.org');
      expect(urlAllows(l, 'B.org'), isTrue);
      expect(urlAllows(l, 'c.net'), isFalse);
      l = const [];
      for (var i = 0; i < 60; i++) {
        l = urlAllowAdd(l, 'd$i.example');
      }
      expect(l.length, kUrlAllowCap);
      expect(l.first, 'd10.example');
      expect(urlAllowRemove(l, 'd10.example').length, kUrlAllowCap - 1);
    });

    test('the encode and decode roundtrip, broken text reads empty', () {
      final l = ['a.example', 'b.example'];
      expect(urlAllowDecode(urlAllowEncode(l)), l);
      expect(urlAllowDecode('not json'), isEmpty);
      expect(urlAllowDecode('[1, "a"]'), ['a']);
    });
  });
}

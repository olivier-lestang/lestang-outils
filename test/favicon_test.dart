/* Lot 582: the favicon family walks one file. Every original
   file keeps its header, its tests and its assertions
   verbatim below; its top-level declarations walk the
   top level of this file ( the lesson of the lot 581: a
   const demoted to a local of a closure reddens the
   analyze ), a colliding name walks the prefix of the
   original lot of its file. The ceiling pin of the
   living comment walks here too (4 sources, 311-582).
   SPDX-License-Identifier: MIT. */

import 'dart:convert' show base64Encode, utf8;
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lestang_outils/core/favicon.dart';
import 'package:lestang_outils/core/ico.dart';
import 'package:lestang_outils/core/raster.dart';
import 'package:lestang_outils/core/favicon_smoke.dart';
import 'package:lestang_outils/core/launch_modes.dart';
import 'package:lestang_outils/core/net_gate/net_gate.dart';
import 'package:lestang_outils/core/favicon_trace.dart';
import 'dart:async';
import 'dart:io';

void main() {
  group('favicon', () {
    // original file: favicon_test.dart
    /* The favicons of the shortcuts: the svg renderer answers a png,
       the ico container decodes, the icon links of a page come out
       ranked and resolved. SPDX-License-Identifier: MIT. */
    test('the svg renderer paints a filled square', () {
      final png = rasterizeSvgToPng(
          '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
          '<path fill="#ff0000" d="M4 4h16v16h-16z"/></svg>',
          size: 32);
      expect(png, isNotNull);
      final im = img.decodePng(png!);
      expect(im!.width, 32);
      expect(im.height, 32);
      final c = im.getPixel(16, 16);
      expect(c.r, 255);
      expect(c.g, 0);
      expect(c.b, 0);
      expect(c.a, 255);
      /* outside the square the canvas stays transparent */
      final o = im.getPixel(1, 1);
      expect(o.a, 0);
    });

    test('the svg renderer follows the arcs of a path', () {
      final png = rasterizeSvgToPng(
          '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
          '<path d="M2 12a10 10 0 1 0 20 0a10 10 0 1 0 -20 0"/></svg>',
          size: 32);
      expect(png, isNotNull);
      final im = img.decodePng(png!);
      expect(im!.getPixel(16, 16).a, 255);
      expect(im.getPixel(1, 1).a, 0);
    });

    test('the svg renderer inherits the fill of the groups', () {
      final png = rasterizeSvgToPng(
          '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
          '<g fill="#0000ff" transform="translate(2 2)">'
          '<circle cx="10" cy="10" r="8"/></g></svg>',
          size: 32);
      expect(png, isNotNull);
      final im = img.decodePng(png!);
      final c = im!.getPixel(16, 16);
      expect(c.b, 255);
      expect(c.r, 0);
    });

    test('the ico container decodes its dib images', () {
      /* one 2x2 icon, 32 bits, one blue pixel, one red, one green,
         one with the alpha byte alone */
      final b = BytesBuilder();
      b.add([0, 0, 1, 0, 1, 0]); /* header: type 1, one image */
      final dib = BytesBuilder();
      final h = ByteData(40);
      h.setUint32(0, 40, Endian.little);
      h.setInt32(4, 2, Endian.little);
      h.setInt32(8, 4, Endian.little); /* the doubled height */
      h.setUint16(12, 1, Endian.little);
      h.setUint16(14, 32, Endian.little);
      dib.add(h.buffer.asUint8List());
      /* the rows sit bottom up, the bytes read bgra */
      dib.add([255, 0, 0, 255, 0, 0, 255, 255]); /* blue, red */
      dib.add([0, 255, 0, 255, 0, 0, 0, 128]); /* green, half alpha */
      dib.add([0, 0, 0, 0, 0, 0, 0, 0]); /* the and-mask paints */
      final dibBytes = dib.toBytes();
      final entry = ByteData(16);
      entry.setUint8(0, 2);
      entry.setUint8(1, 2);
      entry.setUint16(4, 1, Endian.little); /* the planes */
      entry.setUint16(6, 32, Endian.little); /* the bits */
      entry.setUint32(8, dibBytes.length, Endian.little);
      entry.setUint32(12, 6 + 16, Endian.little);
      b.add(entry.buffer.asUint8List());
      b.add(dibBytes);
      final png = icoToPng(b.toBytes());
      expect(png, isNotNull);
      final im = img.decodePng(png!);
      expect(im!.width, 2);
      expect(im.height, 2);
      /* the first stored row is the bottom one */
      expect(im.getPixel(0, 0).g, 255); /* top left: green */
      expect(im.getPixel(1, 0).a, 128); /* top right: half alpha */
      expect(im.getPixel(0, 1).b, 255); /* bottom left: blue */
      expect(im.getPixel(1, 1).r, 255); /* bottom right: red */
    });

    test('the ico container decodes the 4 bits palettes', () {
      /* one 2x2 icon, 4 bits, two colours in the palette of sixteen */
      final b = BytesBuilder();
      b.add([0, 0, 1, 0, 1, 0]);
      final dib = BytesBuilder();
      final h = ByteData(40);
      h.setUint32(0, 40, Endian.little);
      h.setInt32(4, 2, Endian.little);
      h.setInt32(8, 4, Endian.little);
      h.setUint16(12, 1, Endian.little);
      h.setUint16(14, 4, Endian.little);
      dib.add(h.buffer.asUint8List());
      dib.add([0, 0, 255, 0]); /* 0: red */
      dib.add([255, 0, 0, 0]); /* 1: blue */
      dib.add(List<int>.filled(56, 0)); /* the palette stops at sixteen */
      dib.add([0x01, 0, 0, 0]); /* the bottom row: red, blue */
      dib.add([0x10, 0, 0, 0]); /* the top row: blue, red */
      dib.add(List<int>.filled(8, 0)); /* the and-mask paints */
      final dibBytes = dib.toBytes();
      final entry = ByteData(16);
      entry.setUint8(0, 2);
      entry.setUint8(1, 2);
      entry.setUint8(2, 16);
      entry.setUint16(4, 1, Endian.little);
      entry.setUint16(6, 4, Endian.little);
      entry.setUint32(8, dibBytes.length, Endian.little);
      entry.setUint32(12, 6 + 16, Endian.little);
      b.add(entry.buffer.asUint8List());
      b.add(dibBytes);
      final png = icoToPng(b.toBytes());
      expect(png, isNotNull);
      final im = img.decodePng(png!);
      expect(im!.getPixel(0, 1).r, 255); /* bottom left: red */
      expect(im.getPixel(1, 1).b, 255); /* bottom right: blue */
      expect(im.getPixel(0, 0).b, 255); /* top left: blue */
      expect(im.getPixel(1, 0).r, 255); /* top right: red */
    });

    test('the icon links of a page come out ranked', () {
      const base = 'https://example.com/dir/page.html';
      const html = '<html><head>'
          '<link rel="apple-touch-icon" href="/apple.png">'
          '<link rel="icon" type="image/svg+xml" href="icon.svg">'
          '<link rel="mask-icon" href="mask.svg">'
          '<link rel="stylesheet" href="style.css">'
          '</head></html>';
      final links = extractIconLinks(html, Uri.parse(base));
      expect(links.length, 3);
      expect(links[0], Uri.parse('https://example.com/dir/icon.svg'));
      expect(links[1], Uri.parse('https://example.com/apple.png'));
      expect(links[2], Uri.parse('https://example.com/favicon.ico'));
    });

    test('the icon links read the base of the landing page', () {
      /* lot 277: the worker renders the landing address of the
         redirects, the icon links of the landing page resolve
         against the landing host ( sncf.fr lands on
         groupe-sncf.com, its apple icon lives there ) */
      const base = 'https://www.groupe-sncf.com/fr';
      const html = '<html><head>'
          '<link rel="apple-touch-icon" href="/apple-icon.png?4206">'
          '</head></html>';
      final links = extractIconLinks(html, Uri.parse(base));
      expect(links[0],
          Uri.parse('https://www.groupe-sncf.com/apple-icon.png?4206'));
      expect(links[1], Uri.parse('https://www.groupe-sncf.com/favicon.ico'));
    });

    test('the sniffing keeps a sane png and refuses the hidden canvas', () {
      /* lot 257: the pass-through asks its header first, a png that
         hides its canvas never reaches a decoder */
      final png = pngBytes(8, 8, Uint8List(8 * 8 * 4));
      expect(convertIcon(png), png);
      expect(
          convertIcon(
              Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 1, 2, 3])),
          isNull);
      expect(convertIcon(Uint8List.fromList([1, 2, 3, 4])), isNull);
    });

    test('a truncated svg answers null, the ladder walks on', () {
      expect(convertIcon(utf8.encode('<svg>')), isNull);
    });

    test('the ladder of the last resort walks to the bare domain', () {
      /* www.cdiscount.com answers 403 to the app, cdiscount.com
         answers the icon: the host first, the bare domain next */
      final ladder =
          faviconFallbacks(Uri.parse('https://www.cdiscount.com/dir/page.html'));
      expect(ladder.length, 2);
      expect(ladder[0], Uri.parse('https://www.cdiscount.com/favicon.ico'));
      expect(ladder[1], Uri.parse('https://cdiscount.com/favicon.ico'));
      /* a host without www. keeps its single address */
      expect(faviconFallbacks(Uri.parse('https://example.com')),
          [Uri.parse('https://example.com/favicon.ico')]);
    });

    test('the data addresses decode their payload', () {
      /* the 403 of darty declares its logo as a base64 icon */
      final b64 = base64Encode([0x89, 0x50, 0x4e, 0x47, 1, 2, 3]);
      expect(dataUriBytes(Uri.parse('data:image/png;base64,$b64')),
          Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 1, 2, 3]));
      /* the percent-encoded payloads read as text */
      expect(dataUriBytes(Uri.parse('data:text/plain,hello%20world')),
          Uint8List.fromList(utf8.encode('hello world')));
      /* the url-safe base64 variant answers too */
      expect(dataUriBytes(Uri.parse('data:image/png;base64,AAAB')), isNotNull);
      /* anything else answers null; the malformed payload dies at the
         parse of Dart itself, the helper never sees it */
      expect(dataUriBytes(Uri.parse('https://example.com/icon.png')), isNull);
      expect(
          () => Uri.parse('data:image/png;base64,!!'), throwsFormatException);
    });

    test('the html answers tell themselves apart from the icons', () {
      /* the error pages of the big sites carry their icon links, an
         svg document or a plain text wall does not */
      expect(looksLikeHtml(utf8.encode('<!DOCTYPE html><html>')), true);
      expect(looksLikeHtml(utf8.encode('  <link rel="icon">')), true);
      expect(
          looksLikeHtml(
              utf8.encode('<svg xmlns="http://www.w3.org/2000/svg"></svg>')),
          false);
      expect(looksLikeHtml(utf8.encode('Forbidden')), false);
      expect(looksLikeHtml(const []), false);
    });

    test('the page title decodes and collapses', () {
      /* the title of a page a nameless shortcut borrows ( lot 157 ):
         whitespace collapses, entities decode */
      expect(extractPageTitle('<html><head><title>Leboncoin</title>'),
          'Leboncoin');
      expect(extractPageTitle('<TITLE lang="fr">  Site\n  officiel </TITLE>'),
          'Site officiel');
      expect(extractPageTitle('<title>Fish &amp; Chips</title>'),
          'Fish & Chips');
      expect(extractPageTitle('<title>L&apos;heure&nbsp;bleue</title>'),
          "L'heure bleue");
      expect(extractPageTitle('<title>&lt;Sans&gt; &#39;guillemets&#39;</title>'),
          '<Sans> \'guillemets\'');
      expect(extractPageTitle('<head><title></title></head>'), isNull);
      expect(extractPageTitle('<head><title>   </title></head>'), isNull);
      expect(extractPageTitle('<html>no title at all</html>'), isNull);
    });
  });

  group('favicon smoke', () {
    // original file: favicon_smoke_test.dart
    /* The pure tests of the favicon smoke ( lot 269 ): the list of
       the walk answers here alone ( no network in the suite, the
       CI of the runner stays fast and green ): one hundred sites,
       one hundred distinct hosts, every address https and accepted
       by the policy of the gate, and the argument of the smoke
       belongs to no other mode of the launch.
       SPDX-License-Identifier: MIT. */
    test('the smoke walks one hundred sites', () {
      expect(kFaviconSmokeSites.length, 100);
    });

    test('the smoke walks one hundred distinct hosts', () {
      final hosts =
          kFaviconSmokeSites.map((u) => Uri.parse(u).host).toSet();
      expect(hosts.length, 100);
    });

    test('every site answers https and passes the gate', () {
      const policy = NetPolicy();
      for (final u in kFaviconSmokeSites) {
        expect(Uri.parse(u).scheme, 'https', reason: u);
        expect(policy.checkUrl(u), NetVerdict.allowed, reason: u);
      }
    });

    test('the smoke argument belongs to no other mode', () {
      expect(netWorkerModeOf([kFaviconSmokeArg]), isFalse);
      expect(pdfEditorModeOf([kFaviconSmokeArg]), isFalse);
      expect(newWindowModeOf([kFaviconSmokeArg]), isFalse);
      expect(toolsModeOf([kFaviconSmokeArg]), isFalse);
    });
  });

  group('favicon trace', () {
    // original file: favicon_trace_test.dart
    /* The pure tests of the favicon trace ( lot 270 ): the handful
       of the trace answers here alone ( no network in the suite,
       the CI of the runner stays fast and green ): the sites walk
       with distinct hosts, every address https, accepted by the
       policy of the gate and sitting in the list of the smoke,
       and the argument of the trace belongs to no other mode of
       the launch ( the smoke included ).
       SPDX-License-Identifier: MIT. */
    test('the trace walks its handful of sites', () {
      expect(kFaviconTraceSites, isNotEmpty);
      expect(kFaviconTraceSites.length, lessThan(10));
    });

    test('the trace walks distinct hosts', () {
      final hosts =
          kFaviconTraceSites.map((u) => Uri.parse(u).host).toSet();
      expect(hosts.length, kFaviconTraceSites.length);
    });

    test('every site of the trace sits in the smoke and passes the gate', () {
      const policy = NetPolicy();
      for (final u in kFaviconTraceSites) {
        expect(Uri.parse(u).scheme, 'https', reason: u);
        expect(policy.checkUrl(u), NetVerdict.allowed, reason: u);
        expect(kFaviconSmokeSites.contains(u), isTrue, reason: u);
      }
    });

    test('the trace argument belongs to no other mode', () {
      expect(netWorkerModeOf([kFaviconTraceArg]), isFalse);
      expect(pdfEditorModeOf([kFaviconTraceArg]), isFalse);
      expect(newWindowModeOf([kFaviconTraceArg]), isFalse);
      expect(toolsModeOf([kFaviconTraceArg]), isFalse);
      expect(kFaviconTraceArg == kFaviconSmokeArg, isFalse);
    });
  });

  group('favicon walk', () {
    // original file: favicon_walk_test.dart
    /* The tests of the wave of the favicon walks ( lot 272 ): the
       walks queue behind a small gate ( the tile wave of a big
       board buried the worker under twenty five pages ), the
       failure of a transport never memoizes its host ( a dead
       worker is not the verdict of a chain ). Pure, no network.
       SPDX-License-Identifier: MIT. */
    test('the walk limit stays small, the worker breathes', () {
      expect(kFaviconWalkLimit, greaterThan(0));
      expect(kFaviconWalkLimit, lessThan(9));
    });

    test('a dead worker or a timeout is infra, a verdict is not',
        () {
      expect(
          faviconInfraFailure(const NetException('net worker: worker died',
              infra: true)),
          isTrue);
      expect(faviconInfraFailure(TimeoutException('x')), isTrue);
      expect(faviconInfraFailure(const SocketException('x')), isTrue);
      expect(
          faviconInfraFailure(
              const NetException('answer refused (403)')),
          isFalse);
      expect(faviconInfraFailure(const HttpException('x')), isFalse);
      expect(faviconInfraFailure(const FileSystemException('x')),
          isFalse);
    });

    test('the net exception keeps its message and its silence', () {
      const e = NetException('answer refused (403)');
      expect(e.infra, isFalse);
      expect(e.toString(), 'NetException: answer refused (403)');
    });
  });
}

/* Favicons of the shortcuts: the icon of a tile comes from the html
   of its site — no third party service — the <link rel="icon">
   candidates ranked ( the vector first, the apple-touch-icon and
   the sizes next ), their relative addresses resolved against the
   page, /favicon.ico as the last resort. The downloaded bytes are
   sniffed: png, jpeg, gif and webp stay as they are ( the Image
   widget reads the content, not the name ), an ico decodes here,
   an svg rasterizes here. The result lives on disk, one png by
   domain in the support folder of the application — the temporary
   folder of the cleaner of the disk of Windows, the purge of
   /tmp of Linux and the sweeps of macOS would eat the icons —
   and one failure per session keeps the offline user away from
   the network.
   SPDX-License-Identifier: MIT. */
import 'dart:convert' show utf8;
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:lestang_outils/core/ico.dart';
import 'package:lestang_outils/core/raster.dart';

const _timeout = Duration(seconds: 10);

/* the icon links of a page, best first: the svg vector, then the
   apple-touch icons, then the sizes; every address resolved
   against the base of the page */
/// The icon links of an HTML page, resolved against [base].
List<Uri> extractIconLinks(String html, Uri base) {
  final out = <Uri>[];
  final seen = <String>{};
  int score(Map<String, String> a) {
    final rel = (a['rel'] ?? '').toLowerCase();
    final type = (a['type'] ?? '').toLowerCase();
    final href = (a['href'] ?? '').toLowerCase();
    var s = 0;
    if (type.contains('svg') || href.endsWith('.svg')) s += 10000;
    if (rel.contains('apple-touch')) s += 1000;
    final m = RegExp(r'(\d+)[x\u00d7](\d+)').firstMatch(a['sizes'] ?? '');
    if (m != null) {
      s += math.min(int.parse(m.group(1)!), int.parse(m.group(2)!));
    } else if ((a['sizes'] ?? '').contains('any')) {
      s += 10000;
    }
    return s;
  }

  final links = <Map<String, String>>[];
  for (final t in RegExp(r'<link\b[^>]*>', caseSensitive: false)
      .allMatches(html)) {
    final raw = t.group(0)!;
    final a = <String, String>{};
    for (final m in RegExp(
            r'''([\w:.-]+)\s*=\s*(?:"([^"]*)"|'([^']*)')''')
        .allMatches(raw)) {
      a[m.group(1)!.toLowerCase()] = m.group(2) ?? m.group(3) ?? '';
    }
    final rel = (a['rel'] ?? '').toLowerCase().split(RegExp(r'\s+'));
    /* mask-icon draws the monochrome template of the platform */
    final wanted = (rel.contains('icon') ||
            rel.contains('apple-touch-icon')) &&
        !rel.contains('mask');
    if (wanted && (a['href'] ?? '').isNotEmpty) links.add(a);
  }
  links.sort((x, y) => score(y).compareTo(score(x)));
  for (final a in links) {
    final u = base.resolve(a['href']!);
    if (seen.add(u.toString())) out.add(u);
  }
  /* the historic address, the ico of it decodes now */
  final fallback = base.resolve('/favicon.ico');
  if (seen.add(fallback.toString())) out.add(fallback);
  return out;
}

/* one favicon by domain on disk, the failures of the session are
   remembered to leave the network alone */
class Favicons {
  final _paths = <String, String>{};
  final _failed = <String>{};
  final _busy = <String, Future<String?>>{};
  /* the path of the cached png of a shortcut, null while unknown */
  Future<String?> pathOf(String url) async {
    final host = Uri.tryParse(url)?.host ?? '';
    if (host.isEmpty) return null;
    if (_paths.containsKey(host)) return _paths[host];
    if (_failed.contains(host)) return null;
    return _busy.putIfAbsent(host, () async {
      final path = await _fetch(host, url);
      _busy.remove(host);
      if (path == null) _failed.add(host);
      return path;
    });
  }

  Future<String?> _fetch(String host, String url) async {
    try {
      final dir = await _cacheDir();
      /* p.join keeps the separator of the platform: the host of an
         Uri never carries a path separator, the name stays flat */
      final file = File(p.join(dir.path, '$host.png'));
      if (await file.exists()) {
        _paths[host] = file.path;
        return file.path;
      }
      /* the candidates build themselves: the icon links of the page
         when it answers, the historic address alone otherwise; the
         sites behind an anti-bot wall ( leboncoin, boulanger,
         chrono24 ) or a heavy javascript page ( chat.mistral.ai )
         used to fail on the html of the front door, the direct
         favicon.ico then rescued the icon */
      final links = <Uri>[];
      try {
        final page = await http
            .get(Uri.parse(url), headers: _headers)
            .timeout(_timeout);
        if (page.statusCode == 200) {
          final html = utf8.decode(page.bodyBytes, allowMalformed: true);
          links.addAll(extractIconLinks(html, Uri.parse(url)));
        }
      } catch (_) {
        /* the page stays silent, the historic address answers */
      }
      final base = Uri.tryParse(url);
      if (base != null && base.scheme.startsWith('http')) {
        final fallback = base.resolve('/favicon.ico');
        if (!links.any((u) => u == fallback)) links.add(fallback);
      }
      for (final link in links) {
        final png = await _download(link);
        if (png != null) {
          await file.writeAsBytes(png, flush: true);
          _paths[host] = file.path;
          return file.path;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List?> _download(Uri u) async {
    try {
      final r = await http.get(u, headers: _headers).timeout(_timeout);
      if (r.statusCode != 200) return null;
      return convertIcon(r.bodyBytes);
    } catch (_) {
      return null;
    }
  }

  /* the support folder is the only durable place on every
     platform: the temporary folder leaves with the cleaner of
     the disk ( Windows ), the boot ( Linux ) or the system
     ( macOS, Android under memory pressure ) */
  Future<Directory> _cacheDir() async {
    final root = await getApplicationSupportDirectory();
    final dir = Directory('${root.path}favicons${Platform.pathSeparator}');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }
}

/* the headers of an ordinary browser: the anti-bot walls of the big
   sites answer 403 to the unknown agents, the icons of leboncoin,
   boulanger and chrono24 stayed unreachable behind theirs */
const _headers = {
  'user-agent':
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
          '(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
  'accept': 'text/html,application/xhtml+xml,image/*;q=0.8,*/*;q=0.5',
  'accept-language': 'fr-FR,fr;q=0.9,en;q=0.8',
};

/* the sniffed bytes of a candidate: the png, jpeg, gif and webp
   pass through, the ico decodes, the svg rasterizes */
/// Converts a downloaded icon ( ico, png, svg ) to PNG bytes, null when impossible.
Uint8List? convertIcon(Uint8List b) {
  bool at(int i, int v) => b.length > i && b[i] == v;
  if (at(0, 0x89) && at(1, 0x50) && at(2, 0x4e) && at(3, 0x47)) return b;
  if (at(0, 0xff) && at(1, 0xd8) && at(2, 0xff)) return b;
  if (at(0, 0x47) && at(1, 0x49) && at(2, 0x46)) return b;
  if (at(0, 0x52) &&
      at(1, 0x49) &&
      at(2, 0x46) &&
      at(3, 0x46) &&
      at(8, 0x57) &&
      at(9, 0x45)) {
    return b;
  }
  if (at(0, 0) && at(1, 0) && at(2, 1) && at(3, 0)) return icoToPng(b);
  final s = utf8.decode(b, allowMalformed: true).trimLeft();
  if (s.startsWith('<')) return rasterizeSvgToPng(s);
  return null;
}

/* the shared store of the app */
final favicons = Favicons();

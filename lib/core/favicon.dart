/* Favicons of the shortcuts: the icon of a tile comes from the html
   of its site — no third party service — the <link rel="icon">
   candidates ranked ( the vector first, the apple-touch-icon and
   the sizes next ), their relative addresses resolved against the
   page, /favicon.ico as the last resort. The page walks through
   its redirects to its final host ( leboncoin.com lands on
   leboncoin.fr ), and the html answers whatever its status: the
   anti-bot walls and the error pages of the big sites still carry
   their icon links ( the 403 of darty declares its logo as a
   data: address, the 404 of boulanger carries its static package ),
   the same harvest runs on the answers of the candidates. The
   ladder of the last resort tries the favicon.ico of the final
   host, then of its bare domain ( www.cdiscount.com answers 403 to
   the app, cdiscount.com answers the icon ), then the host of the
   shortcut and its bare domain. The downloaded bytes are sniffed:
   png, jpeg, gif and webp stay as they are ( the Image widget reads
   the content, not the name ), an ico decodes here, an svg
   rasterizes here, a data: address decodes here. The result lives
   on disk, one png by domain in the support folder of the
   application — the temporary folder of the cleaner of the disk of
   Windows, the purge of /tmp of Linux and the sweeps of macOS
   would eat the icons — and one failure per session keeps the
   offline user away from the network.
   SPDX-License-Identifier: MIT. */
import 'dart:async' show Completer, TimeoutException;
import 'dart:convert' show base64, utf8;
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:lestang_outils/core/design_log.dart' show designDebugLog;
import 'package:lestang_outils/core/ico.dart';
import 'package:lestang_outils/core/image_edge.dart' show imageEdgeOf;
import 'package:lestang_outils/core/net_gate/net_gate.dart'
    show NetException, netGate;
import 'package:lestang_outils/core/raster.dart';

/* lot 257: the page of a shortcut reads through a window: the icon
   links and the title live in the <head> of the document, a
   voluminous site still serves them inside the window and the
   download stops there ( the transport closes the stream ). One
   icon candidate walks under its own cap: a real icon never weighs
   megabytes, a hostile answer never lands whole. */
const int kFaviconPageWindow = 256 * 1024;
const int kFaviconMaxBytes = 2 * 1024 * 1024;

/* the canvas an icon may declare: a favicon renders inside the
   badge of 46 pixels of its tile, a thousand is already generous,
   and a small file that declares a giant one asks a decoder for
   gigabytes ( the decompression bomb ) */
const int kIconMaxEdge = 1024;

/* lot 272: the hosts walk behind a small gate: the tiles of a big
   board ask their icons at once at the opening of the screen, the
   wave of the lot 270 buried the worker under twenty five pages,
   the walks queue like the waves of the smoke */
const int kFaviconWalkLimit = 6;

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
    /* mask icon draws the monochrome template of the platform */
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

/* the ladder of the last resort for one base: the favicon.ico of
   the host, then the one of its bare domain ( the www. of the
   everyday sites goes away, cdiscount answers the app where
   www.cdiscount answers 403 ) */
/// The favicon.ico fallback addresses of [base], host first, bare domain next.
List<Uri> faviconFallbacks(Uri base) {
  final out = <Uri>[base.resolve('/favicon.ico')];
  final host = base.host;
  if (host.startsWith('www.')) {
    final apex = host.substring(4);
    if (apex.contains('.')) {
      out.add(Uri(scheme: base.scheme, host: apex, path: '/favicon.ico'));
    }
  }
  return out;
}

/* the bytes of a data: address ( the 403 of darty declares its
   logo as a base64 icon ): the payload decodes base64 or
   percent-encoding, the sniffing of convertIcon reads the result */
/// The decoded payload of a data: URI, null for anything else.
Uint8List? dataUriBytes(Uri u) {
  if (u.scheme != 'data') return null;
  var s = u.toString();
  if (s.startsWith('data:')) s = s.substring(5);
  final comma = s.indexOf(',');
  if (comma < 0) return null;
  final meta = s.substring(0, comma).toLowerCase();
  var payload = s.substring(comma + 1);
  try {
    if (meta.contains('base64')) {
      final norm = payload
          .replaceAll(RegExp(r'\s'), '')
          .replaceAll('-', '+')
          .replaceAll('_', '/');
      final pad = norm.length % 4 == 0 ? '' : '=' * (4 - norm.length % 4);
      return base64.decode('$norm$pad');
    }
    return Uint8List.fromList(utf8.encode(Uri.decodeComponent(payload)));
  } catch (_) {
    return null;
  }
}

/* the title of an html page: the <title> tag trimmed, its whitespace
   collapsed, its entities decoded ( the handful the titles carry ),
   null when the page wears none. The error pages never answer here:
   the caller keeps their status ( the walls of the big sites greet
   with Maintenance or Access Denied, a shortcut deserves better ) */
/// The decoded <title> of an HTML page, null without one.
String? extractPageTitle(String html) {
  final m = RegExp(r'<title[^>]*>(.*?)</title>',
          caseSensitive: false, dotAll: true)
      .firstMatch(html);
  if (m == null) return null;
  var t = m.group(1)!
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .trim();
  if (t.isEmpty) return null;
  return t;
}

/* the sniff of an html answer: the pages open with a tag the svg
   documents never carry, an html body harvested for its icon
   links ( the error pages of the big sites ) without confusing
   the vector icons of the candidates */
/// Whether [bytes] look like an HTML page ( not an icon, not plain text ).
bool looksLikeHtml(List<int> bytes) {
  var i = 0;
  while (i < bytes.length &&
      (bytes[i] == 0x20 || bytes[i] == 0x09 ||
          bytes[i] == 0x0a || bytes[i] == 0x0d)) {
    i++;
  }
  if (i >= bytes.length || bytes[i] != 0x3c) return false;
  final head = utf8
      .decode(bytes.sublist(i, math.min(bytes.length, i + 2048)),
          allowMalformed: true)
      .toLowerCase();
  return RegExp(r'<(!doctype|html\b|head\b|body\b|link\b|meta\b)')
      .hasMatch(head);
}

/* lot 272: the failure of a transport ( a dead worker, a timeout,
   a socket that never answered ) is not the verdict of a chain:
   the host keeps its chance, the next screen walks it again */
/// Whether [e] is the transport failing ( the host retries later ),
/// not the chain refusing its site.
bool faviconInfraFailure(Object e) =>
    e is TimeoutException ||
    e is SocketException ||
    (e is NetException && e.infra);

/* one favicon by domain on disk, the failures of the session are
   remembered to leave the network alone */
class Favicons {
  final _paths = <String, String>{};
  final _failed = <String>{};
  final _busy = <String, Future<String?>>{};

  /* lot 272: the walks queue behind the small gate of the wave */
  int _walking = 0;
  final _waiting = <Completer<void>>[];

  Future<void> _enter() async {
    if (_walking >= kFaviconWalkLimit) {
      final c = Completer<void>();
      _waiting.add(c);
      await c.future;
    }
    _walking++;
  }

  void _leave() {
    if (_walking > 0) _walking--;
    if (_waiting.isNotEmpty) _waiting.removeAt(0).complete();
  }
  /* the path of the cached png of a shortcut, null while
     unknown; lot 269: the smoke of the debug runs asks the
     network anyway ( fetchAnyway ), its walk refreshes the png
     whatever the disk already holds */
  Future<String?> pathOf(String url,
      {bool fetchAnyway = false}) async {
    final host = Uri.tryParse(url)?.host ?? '';
    if (host.isEmpty) return null;
    if (_paths.containsKey(host)) return _paths[host];
    /* lot 272: the memo answers the tiles, a refresh ( fetchAnyway )
       retries the hosts that failed their walk */
    if (!fetchAnyway && _failed.contains(host)) return null;
    return _busy.putIfAbsent(host, () async {
      String? path;
      var memo = true;
      try {
        /* lot 272: the walk waits its turn behind the small gate,
           the wave of the tiles no longer buries the worker */
        await _enter();
        path = await _fetch(host, url, fetchAnyway: fetchAnyway);
      } catch (e) {
        /* the failure of a transport is not the verdict of a chain:
           the host keeps its chance for the next screen */
        memo = !faviconInfraFailure(e);
      } finally {
        _leave();
      }
      _busy.remove(host);
      if (path == null && memo) _failed.add(host);
      return path;
    });
  }

  /* the page of the shortcut through the door of dart:io, the only
     client that tells the address it lands on: the redirects walk
     ( leboncoin.com arrives on leboncoin.fr ) and the html answers
     whatever its status, the walls and the error pages of the big
     sites still carry their <link rel="icon"> */
  Future<({String? html, Uri base, int status})> _getPage(String url) async {
    final start = Uri.tryParse(url);
    if (start == null || !start.scheme.startsWith('http')) {
      return (html: null, base: start ?? Uri(), status: 0);
    }
    /* lot 195: the page walks through the network gate ( the confined
       net worker on the desktop ): the redirects are followed by the
       gate and every one was re-checked, the base of the page is the
       final url, the icon links resolve against the final host */
    try {
      final r = await netGate().get(url,
          headers: _headers,
          maxBytes: kFaviconPageWindow,
          truncated: true,
          /* lot 271: the walls answer their error pages, the icon
             links of darty and boulanger live inside them */
          anyStatus: true);
      /* lot 257: the icon links and the title live in the head, a
         voluminous site still serves them inside the window */
      if (r.truncated) {
        designDebugLog('favicon: the page of $url stops at its window');
      }
      final base = Uri.tryParse(r.finalUrl) ?? start;
      if (looksLikeHtml(r.body)) {
        return (
          html: utf8.decode(r.body, allowMalformed: true),
          base: base,
          status: r.status
        );
      }
      return (html: null, base: base, status: r.status);
    } catch (e) {
      /* lot 257: the refusal says why in the design log, the
         ladder of the last resort keeps its silence */
      designDebugLog('favicon: the page of $url refused ($e)');
      /* lot 272: the failure of a transport rides up, the walk of
         the host aborts without its verdict */
      if (faviconInfraFailure(e)) rethrow;
      return (html: null, base: start, status: 0);
    }
  }

  /* the title of the page a shortcut points to, after its redirects
     ( leboncoin.com answers on leboncoin.fr ): the visitor that adds
     an address without a name reads the name of the site itself. The
     error pages stay silent ( their Maintenance greets, a shortcut
     deserves the name of the real site ), the caller falls back to
     the host */
  Future<String?> pageTitleOf(String url) async {
    final page = await _getPage(url);
    if (page.status != 200 || page.html == null) return null;
    return extractPageTitle(page.html!);
  }

  Future<String?> _fetch(String host, String url,
      {bool fetchAnyway = false}) async {
    try {
      final dir = await _cacheDir();
      /* p.join keeps the separator of the platform: the host of an
         Uri never carries a path separator, the name stays flat */
      final file = File(p.join(dir.path, '$host.png'));
      if (!fetchAnyway && await file.exists()) {
        _paths[host] = file.path;
        return file.path;
      }
      /* the queue of the candidates grows while it walks: the page
         first ( whatever it answered, the icon links of the walls
         and the error pages travel too ), then the ladder of the
         historic favicon.ico, the final host of the redirects, its
         bare domain, the host of the shortcut and its bare domain */
      final page = await _getPage(url);
      final queue = <Uri>[];
      void offer(Uri? u) {
        if (u != null && !queue.contains(u)) queue.add(u);
      }
      if (page.html != null) {
        for (final l in extractIconLinks(page.html!, page.base)) {
          offer(l);
        }
      }
      for (final b in [page.base, Uri.tryParse(url)]) {
        if (b == null || !b.scheme.startsWith('http')) continue;
        for (final u in faviconFallbacks(b)) {
          offer(u);
        }
      }
      /* every candidate downloads in its turn: an html answer
         ( the 404 of boulanger carries its static package ) gives
         its own icon links back to the queue, the loop stops at
         the first icon that converts */
      for (var i = 0; i < queue.length && i < 12; i++) {
        final png = await _download(queue[i], queue);
        if (png != null) {
          await file.writeAsBytes(png, flush: true);
          _paths[host] = file.path;
          return file.path;
        }
      }
      return null;
    } catch (e) {
      /* lot 272: the failure of a transport rides up, the host
         keeps its chance for the next screen */
      if (faviconInfraFailure(e)) rethrow;
      return null;
    }
  }

  Future<Uint8List?> _download(Uri u, List<Uri> queue) async {
    try {
      /* the data: address of a page ( the 403 of darty ) carries
         its icon inside itself */
      if (u.scheme == 'data') {
        final b = dataUriBytes(u);
        return b == null ? null : convertIcon(b);
      }
      /* lot 195: the download walks through the network gate too */
      final r = await netGate().get(u.toString(),
          headers: _headers,
          maxBytes: kFaviconMaxBytes,
          /* lot 271: a candidate that answers an error page gives
             its icon links back to the queue */
          anyStatus: true);
      final png = convertIcon(r.body);
      if (png != null) return png;
      /* the failed candidate answers an error page: its icon links
         join the queue ( the 404 of boulanger carries the png of
         its favicon package ) */
      if (looksLikeHtml(r.body)) {
        for (final l in extractIconLinks(
            utf8.decode(r.body, allowMalformed: true), u)) {
          if (!queue.contains(l)) queue.add(l);
        }
      }
      return null;
    } catch (e) {
      /* lot 257: a candidate that the policy or the cap refuses is
         the everyday life of the ladder, the design log says which */
      designDebugLog('favicon: candidate $u refused ($e)');
      /* lot 272: the failure of a transport rides up */
      if (faviconInfraFailure(e)) rethrow;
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
   pass through once their header declares a sane canvas, the ico
   decodes under its edge, the svg rasterizes under its shapes */
/// Converts a downloaded icon ( ico, png, svg ) to PNG bytes, null
/// when impossible or oversized ( lot 257 ).
Uint8List? convertIcon(Uint8List b) {
  bool at(int i, int v) => b.length > i && b[i] == v;
  /* lot 257: the raster formats that pass through declare their
     canvas first: a header that hides its size or announces a giant
     one never reaches the decoder of the display ( the
     decompression bomb pays its memory nowhere ) */
  bool edgeOk() {
    final e = imageEdgeOf(b);
    return e != null && e <= kIconMaxEdge;
  }
  if (at(0, 0x89) && at(1, 0x50) && at(2, 0x4e) && at(3, 0x47)) {
    return edgeOk() ? b : null;
  }
  if (at(0, 0xff) && at(1, 0xd8) && at(2, 0xff)) {
    return edgeOk() ? b : null;
  }
  if (at(0, 0x47) && at(1, 0x49) && at(2, 0x46)) {
    return edgeOk() ? b : null;
  }
  if (at(0, 0x52) &&
      at(1, 0x49) &&
      at(2, 0x46) &&
      at(3, 0x46) &&
      at(8, 0x57) &&
      at(9, 0x45)) {
    return edgeOk() ? b : null;
  }
  if (at(0, 0) && at(1, 0) && at(2, 1) && at(3, 0)) {
    return icoToPng(b, maxEdge: kIconMaxEdge);
  }
  final s = utf8.decode(b, allowMalformed: true).trimLeft();
  if (s.startsWith('<')) {
    /* lot 275: a truncated svg ( the five bytes of a wall )
       walks the parser out of its bounds, a document that
       crashes the rasterizer is not an icon, the ladder
       keeps walking */
    try {
      return rasterizeSvgToPng(s);
    } catch (_) {
      return null;
    }
  }
  return null;
}

/* the shared store of the app */
final favicons = Favicons();

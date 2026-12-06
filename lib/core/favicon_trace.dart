/* The favicon trace of the debug runs ( lot 270 ): the smoke of
   the lot 269 answers which icons fail, the trace answers where
   the walk dies. The exe relaunched with --favicon-trace walks a
   handful of sites step by step through the real chain ( the
   network gate, the confined worker, the harvest of the icon
   links, the conversion, the cache ), one line by step lands in
   design-debug.log next to the executable: the transport behind
   the gate, the page and its status or the refusal of the gate,
   the icon candidates of the html, every candidate download and
   its status, the verdict of the real chain at the end. The
   walled sites ( the 403 of darty, the 404 of boulanger ) carry
   their icon inside the page of their wall: when the gate refuses
   the answer the trace says it here, black on white. The release
   ignores the argument and boots normally.
   SPDX-License-Identifier: MIT. */
import 'dart:convert' show utf8;
import 'dart:io' show File;

import 'package:flutter/foundation.dart' show kDebugMode;

import 'package:lestang_outils/core/design_log.dart'
    show designDebugLog;
import 'package:lestang_outils/core/favicon.dart'
    show
        convertIcon,
        extractIconLinks,
        favicons,
        faviconFallbacks,
        kFaviconMaxBytes,
        kFaviconPageWindow,
        looksLikeHtml;
import 'package:lestang_outils/core/net_gate/net_gate.dart'
    show NetException, netGate;

/// The argument that runs the trace: --favicon-trace.
const String kFaviconTraceArg = '--favicon-trace';

/* the handful of the trace: the walled sites whose icon lives
   inside the page of their wall, and the controls that answered
   in the smoke, a control landing proves the worker alive when
   the walled ones fail */
const List<String> kFaviconTraceSites = [
  'https://www.darty.com',
  'https://www.boulanger.com',
  'https://www.chrono24.com',
  'https://www.leboncoin.fr',
  'https://fr.wikipedia.org',
];

/* the headers of the walk of favicon.dart, repeated here: the
   trace must see the same answers as the real chain, the walled
   sites greet the unknown agents with their wall */
const _headers = {
  'user-agent':
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
          '(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
  'accept': 'text/html,application/xhtml+xml,image/*;q=0.8,*/*;q=0.5',
  'accept-language': 'fr-FR,fr;q=0.9,en;q=0.8',
};

void _log(String line) => designDebugLog('favicon-trace: $line');

/* one site walked step by step: the page through the gate first
   ( the windowed read of the real chain ), the icon candidates
   of the html next, every candidate through the gate in its
   turn, the real chain at the end ( cache, conversion, disk ) */
Future<bool> _traceOne(String url) async {
  final host = Uri.parse(url).host;
  _log('=== $host ===');
  var walled = false;
  final candidates = <Uri>[];
  final bases = <Uri>[Uri.parse(url)];
  try {
    final page = await netGate().get(url,
        headers: _headers,
        maxBytes: kFaviconPageWindow,
        truncated: true,
        /* lot 271: the trace walks like the chain, the walls answer
           their error pages too */
        anyStatus: true);
    _log('page ${page.status}, ${page.body.length} bytes, base '
        '${page.finalUrl}');
    final base = Uri.tryParse(page.finalUrl) ?? Uri.parse(url);
    if (looksLikeHtml(page.body)) {
      final html = utf8.decode(page.body, allowMalformed: true);
      for (final l in extractIconLinks(html, base)) {
        if (!candidates.contains(l)) candidates.add(l);
      }
      if (!bases.contains(base)) bases.add(base);
    } else {
      _log('the page answers no html');
    }
  } on NetException catch (e) {
    walled = true;
    _log('the gate REFUSES the page: $e');
    _log('the harvest of the error pages of favicon.dart never '
        'reads this answer');
  } catch (e) {
    _log('the page failed ($e)');
  }
  /* the ladder of the last resort walks even without a page: a
     walled site keeps the favicon.ico of its hosts */
  for (final b in bases) {
    for (final u in faviconFallbacks(b)) {
      if (!candidates.contains(u)) candidates.add(u);
    }
  }
  _log('${candidates.length} candidates');
  for (var i = 0; i < candidates.length && i < 12; i++) {
    final u = candidates[i];
    try {
      final r = await netGate().get(u.toString(),
          headers: _headers,
          maxBytes: kFaviconMaxBytes,
          anyStatus: true);
      if (convertIcon(r.body) != null) {
        _log('candidate ${i + 1} converts ($u, ${r.status}, '
            '${r.body.length} bytes)');
        break;
      }
      _log('candidate ${i + 1} answers ${r.status}, '
          '${r.body.length} bytes, no icon inside');
    } on NetException catch (e) {
      _log('candidate ${i + 1} refused ($u, $e)');
    } catch (e) {
      _log('candidate ${i + 1} failed ($u, $e)');
    }
  }
  /* the real chain at the end, the cache and the disk included:
     the verdict the tile of the shortcut sees */
  final path = await favicons.pathOf(url, fetchAnyway: true);
  if (path == null) {
    final why = walled
        ? ' (the page of the wall meets the refusal of the gate)'
        : '';
    _log('$host verdict: FAIL$why');
    return false;
  }
  var kb = 0.0;
  try {
    kb = File(path).lengthSync() / 1024.0;
  } catch (_) {
    /* the cleaner of the disk may sit between the write and the
       measure, the trace keeps its line */
  }
  _log('$host verdict: ok ($host.png, ${kb.toStringAsFixed(1)} KB)');
  return true;
}

/// Walks the trace sites step by step through the real chain and
/// logs one line by step, then a summary. Returns the count of
/// the failures ( the exit code of the trace run ).
Future<int> runFaviconTrace() async {
  if (!kDebugMode) return 0;
  final t0 = DateTime.now();
  final transport = netGate().transport.runtimeType.toString();
  _log('${kFaviconTraceSites.length} sites, transport $transport');
  var ok = 0;
  /* the sites walk one by one: the trace reads every answer, a
     wave would bury its own story */
  for (final url in kFaviconTraceSites) {
    if (await _traceOne(url)) ok++;
  }
  final s = DateTime.now().difference(t0).inMilliseconds / 1000.0;
  _log('$ok ok, ${kFaviconTraceSites.length - ok} fail, '
      '${s.toStringAsFixed(1)} s');
  return kFaviconTraceSites.length - ok;
}

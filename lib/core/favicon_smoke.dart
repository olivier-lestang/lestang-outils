/* The favicon smoke of the debug runs ( lot 269 ): the exe
   relaunched with --favicon-smoke walks the hundred most visited
   sites of the everyday user through the whole real chain ( the
   network gate, the confined worker, the harvest of the icon
   links, the conversion, the cache of the support folder ), one
   line by site lands in design-debug.log next to the executable
   ( ok with its size and its time, or the fail of the live chain
   of the day, the tile keeps the png of an earlier day ), a
   summary closes the walk and the exit code carries the count
   of the failures. The release ignores the argument and boots
   normally.
   SPDX-License-Identifier: MIT. */
import 'dart:io' show File;

import 'package:flutter/foundation.dart' show kDebugMode;

import 'package:lestang_outils/core/design_log.dart'
    show designDebugLog;
import 'package:lestang_outils/core/favicon.dart' show favicons;
import 'package:lestang_outils/core/net_gate/net_gate.dart'
    show netGate;

/// The argument that runs the smoke: --favicon-smoke.
const String kFaviconSmokeArg = '--favicon-smoke';

/* the hundred most visited sites of the everyday French user:
   the giants of the web and the sites of the country, one host
   by site ( the cache answers by host, a twin would tell
   nothing new ) */
const List<String> kFaviconSmokeSites = [
  /* the giants of the web */
  'https://www.google.com',
  'https://www.youtube.com',
  'https://www.facebook.com',
  'https://www.instagram.com',
  'https://x.com',
  'https://www.wikipedia.org',
  'https://www.reddit.com',
  'https://www.tiktok.com',
  'https://www.netflix.com',
  'https://www.amazon.com',
  'https://chatgpt.com',
  'https://www.linkedin.com',
  'https://www.pinterest.com',
  'https://www.twitch.tv',
  'https://www.yahoo.com',
  'https://www.microsoft.com',
  'https://www.apple.com',
  'https://www.office.com',
  'https://outlook.com',
  'https://www.bing.com',
  'https://zoom.us',
  'https://discord.com',
  'https://github.com',
  'https://stackoverflow.com',
  'https://www.ebay.com',
  'https://www.paypal.com',
  'https://www.booking.com',
  'https://www.tripadvisor.com',
  'https://www.aliexpress.com',
  'https://www.shein.com',
  'https://www.temu.com',
  'https://www.canva.com',
  'https://www.dropbox.com',
  'https://www.whatsapp.com',
  'https://www.bbc.com',
  /* the everyday sites of France */
  'https://www.google.fr',
  'https://fr.wikipedia.org',
  'https://www.amazon.fr',
  'https://www.lemonde.fr',
  'https://www.lefigaro.fr',
  'https://www.liberation.fr',
  'https://www.ouest-france.fr',
  'https://www.leparisien.fr',
  'https://www.20minutes.fr',
  'https://www.bfmtv.com',
  'https://www.francetvinfo.fr',
  'https://www.france24.com',
  'https://www.tf1.fr',
  'https://www.m6.fr',
  'https://www.france.tv',
  'https://numerama.com',
  'https://www.01net.com',
  'https://www.lesnumeriques.com',
  'https://www.lequipe.fr',
  'https://www.allocine.fr',
  'https://www.jeuxvideo.com',
  'https://www.marmiton.org',
  'https://meteofrance.com',
  'https://www.doctolib.fr',
  'https://www.pagesjaunes.com',
  'https://www.cdiscount.com',
  'https://www.boulanger.com',
  'https://www.darty.com',
  'https://www.fnac.com',
  'https://www.auchan.fr',
  'https://www.carrefour.fr',
  'https://www.e-leclerc.com',
  'https://www.intermarche.com',
  'https://www.leroymerlin.fr',
  'https://www.castorama.fr',
  'https://www.micromania.fr',
  'https://www.rueducommerce.com',
  'https://www.vinted.fr',
  'https://www.leboncoin.fr',
  'https://www.seloger.com',
  'https://www.lacentrale.fr',
  'https://www.credit-agricole.fr',
  'https://www.creditmutuel.fr',
  'https://www.labanquepostale.fr',
  'https://www.societegenerale.fr',
  'https://www.boursorama.com',
  'https://www.axa.fr',
  'https://www.maif.fr',
  'https://www.ameli.fr',
  'https://www.impots.gouv.fr',
  'https://www.service-public.fr',
  'https://www.laposte.fr',
  'https://www.edf.fr',
  'https://www.engie.fr',
  'https://www.orange.fr',
  'https://www.free.fr',
  'https://www.sfr.fr',
  'https://www.bouyguestelecom.fr',
  'https://www.sncf-connect.com',
  'https://www.ouigo.com',
  'https://www.airfrance.fr',
  'https://www.ryanair.com',
  'https://www.ratp.fr',
  'https://www.chrono24.com',
  'https://www.paris.fr',
];

/* one line of the walk: the ok site says its time and the size
   of its png, the failed site keeps a short line ( the refusals
   of the page and of the candidates already tell their story
   in the same log ) */
Future<bool> _walkOne(String url) async {
  final host = Uri.parse(url).host;
  final start = DateTime.now();
  final path = await favicons.pathOf(url, fetchAnyway: true);
  final ms = DateTime.now().difference(start).inMilliseconds;
  if (path == null) {
    designDebugLog('favicon-smoke: FAIL $host ($ms ms)');
    return false;
  }
  var kb = 0.0;
  try {
    kb = File(path).lengthSync() / 1024.0;
  } catch (_) {
    /* the cleaner of the disk may sit between the write and the
       measure, the walk keeps its line */
  }
  designDebugLog('favicon-smoke: ok $host ($ms ms, '
      '${kb.toStringAsFixed(1)} KB)');
  return true;
}

/// Walks the smoke sites through the real favicon chain and
/// logs one line by site, then a summary. Returns the count of
/// the failures ( the exit code of the smoke run ).
Future<int> runFaviconSmoke() async {
  if (!kDebugMode) return 0;
  final t0 = DateTime.now();
  final transport = netGate().transport.runtimeType.toString();
  designDebugLog('favicon-smoke: ${kFaviconSmokeSites.length} '
      'sites, transport $transport');
  var ok = 0;
  /* the sites walk by waves of eight: the grid asks its icons
     the same way, a bigger wave would bury the worker, one
     file at a time would take ages */
  const int wave = 8;
  for (var i = 0; i < kFaviconSmokeSites.length; i += wave) {
    final slice = kFaviconSmokeSites.skip(i).take(wave).toList();
    final results = await Future.wait(slice.map(_walkOne));
    ok += results.where((r) => r).length;
  }
  final s = DateTime.now().difference(t0).inMilliseconds / 1000.0;
  final fails = kFaviconSmokeSites.length - ok;
  designDebugLog('favicon-smoke: $ok ok, $fails fail, '
      '${s.toStringAsFixed(1)} s');
  return fails;
}

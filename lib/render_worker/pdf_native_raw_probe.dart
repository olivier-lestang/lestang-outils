part of 'pdf_render_client.dart';

// Boot-time production probe for the real Dart -> confined C++ route.
// It deliberately uses the same client and lease consumer contract as the
// viewer. Pixel goldens stay in the native C++ probe; this probe owns the
// production commands, exact descriptors, sidecar cleanup and lease release.
class _PdfProductionProbeCase {
  const _PdfProductionProbeCase(this.name, this.scale, this.rotation,
      this.crop, this.width, this.height);

  final String name;
  final double scale;
  final int rotation;
  final List<double> crop;
  final int width;
  final int height;
}

const List<_PdfProductionProbeCase> _pdfProductionProbeCases =
    <_PdfProductionProbeCase>[
  _PdfProductionProbeCase('rotation-0', 1.0, 0,
      <double>[0, 0, 200, 100], 200, 100),
  _PdfProductionProbeCase('rotation-1', 1.0, 1,
      <double>[0, 0, 100, 200], 100, 200),
  _PdfProductionProbeCase('rotation-2', 1.0, 2,
      <double>[0, 0, 200, 100], 200, 100),
  _PdfProductionProbeCase('rotation-3', 1.0, 3,
      <double>[0, 0, 100, 200], 100, 200),
  _PdfProductionProbeCase('fractional', 1.25, 1,
      <double>[10.25, 20.25, 30.5, 20.5], 38, 26),
  _PdfProductionProbeCase('scaled-file', 1.25, 0,
      <double>[0, 0, 200, 100], 250, 125),
  _PdfProductionProbeCase('large-18mb', 15.0, 0,
      <double>[0, 0, 200, 100], 3000, 1500),
];

String _pdfProductionProbeEnv(String name) {
  final value = Platform.environment[name];
  if (value == null || value.isEmpty) {
    throw StateError('$name is required');
  }
  return value;
}

bool _pdfProductionJpegOk(Uint8List? bytes) {
  return bytes != null &&
      bytes.length > 4 &&
      bytes[0] == 0xff &&
      bytes[1] == 0xd8 &&
      bytes[2] == 0xff &&
      bytes[bytes.length - 2] == 0xff &&
      bytes[bytes.length - 1] == 0xd9;
}

Future<int> runPdfNativeRawProductionProbe() async {
  final output = Platform.environment['PDF_RENDER_PRODUCTION_PROBE_OUT'];
  final cases = <Map<String, dynamic>>[];
  final commands = <String, bool>{
    'facadeStartup': false,
    'open': false,
    'jpeg': false,
    'text': false,
    'search': false,
    'outline': false,
    'links': false,
    'docinfo': false,
    'signatures': false,
    'encryptedOpen': false,
    'encryptedRefusal': false,
    'encryptedText': false,
    'encryptedDocinfo': false,
    'signedEncrypted': false,
    'repairedPage': false,
  };
  final details = <String, dynamic>{};
  final closeResults = <String, bool>{};
  _PdfNativeRawClient? client;
  PdfRenderClient? facade;
  Map<String, dynamic>? snapshot;
  Map<String, dynamic>? confinement;
  Map<String, dynamic>? disposal;
  Map<String, dynamic>? poolEvidence;
  final workerConfinement = <Map<String, dynamic>>[];
  final workerDisposal = <Map<String, dynamic>>[];
  var poolOk = false;
  var ok = true;
  var confined = false;
  var sidecarFree = false;
  var leasesReleased = true;
  var wholePageRawRefused = false;
  var invalidPageRefused = false;
  var oversizedTileRefused = false;
  var closed = false;
  var disposed = false;
  String? failure;
  try {
    if (output == null || output.isEmpty) {
      throw StateError('PDF_RENDER_PRODUCTION_PROBE_OUT is required');
    }
    final rawDocument = _pdfProductionProbeEnv('PDF_RENDER_PROBE_DOC');
    final readDocument =
        _pdfProductionProbeEnv('PDF_RENDER_PROBE_READ_DOC');
    final encryptedDocument =
        _pdfProductionProbeEnv('PDF_RENDER_PROBE_ENCRYPTED_DOC');
    final signedEncryptedDocument = _pdfProductionProbeEnv(
        'PDF_RENDER_PROBE_SIGNED_ENCRYPTED_DOC');
    final repairedDocument =
        _pdfProductionProbeEnv('PDF_RENDER_PROBE_REPAIRED_DOC');
    final password = _pdfProductionProbeEnv('PDF_RENDER_PROBE_PASSWORD');
    final trustedLeaf =
        _pdfProductionProbeEnv('PDF_RENDER_PROBE_TRUSTED_LEAF');

    final runningFacade = await PdfRenderClient.start();
    facade = runningFacade;
    final native = runningFacade._nativeRaw;
    commands['facadeStartup'] = runningFacade._shards.isEmpty &&
        native != null &&
        !native.isDead &&
        identical(runningFacade.process, native.process);
    if (native == null) {
      throw StateError('the production facade started no native worker');
    }
    final owned = native;
    client = owned;
    final pid = owned.process.pid;
    if (pid == null) throw StateError('the production worker has no pid');

    final plain = await owned.open(readDocument);
    commands['open'] = plain != null &&
        plain.pageCount == 1 &&
        plain.sizes.length == 1 &&
        plain.crypt == null;
    final jpeg = await owned.renderJpeg(readDocument, 1, 1.0, crop: null);
    commands['jpeg'] = _pdfProductionJpegOk(jpeg);
    details['jpegBytes'] = jpeg?.length;
    final pageText = await owned.text(readDocument, 1);
    commands['text'] = pageText != null &&
        pageText.text.contains('Lestang probe text') &&
        pageText.rects.length == pageText.text.length;
    final hits = await owned.search(readDocument, 'Lestang');
    commands['search'] = hits.isNotEmpty &&
        hits.every((hit) => hit.page == 1 && hit.rects.isNotEmpty);
    details['searchHits'] = hits.length;
    final outline = await owned.outline(readDocument);
    commands['outline'] = outline.length == 2 &&
        outline[0].title == 'First chapter' &&
        outline[1].title == 'Second chapter';
    final links = await owned.links(readDocument);
    commands['links'] = links.length == 1 &&
        links[0].url == 'https://example.com/lestang';
    final info = await owned.docInfoRaw(readDocument);
    commands['docinfo'] = info != null &&
        info['title'] == 'Lestang probe' &&
        info['producer'] == 'Lestang worker' &&
        info['pageCount'] == 1 &&
        info['signature'] == true &&
        info['encrypted'] == false;
    final signatures = await owned.signatures(readDocument,
        trusted: <String>[trustedLeaf]);
    commands['signatures'] = signatures.length == 1 &&
        signatures[0].valid &&
        signatures[0].trusted;
    details['signatureReason'] =
        signatures.isEmpty ? 'missing' : signatures[0].reason;
    details['signatureValid'] =
        signatures.isEmpty ? null : signatures[0].valid;
    details['signatureTrusted'] =
        signatures.isEmpty ? null : signatures[0].trusted;
    details['signatureFingerprint'] =
        signatures.isEmpty ? null : signatures[0].certFingerprint;
    closeResults['plain'] = await owned.closeDoc(readDocument);

    String? refusal;
    final wrong = await owned.open(encryptedDocument,
        password: 'wrong-password', onRefused: (reason) => refusal = reason);
    commands['encryptedRefusal'] =
        wrong == null && refusal == 'password' && !owned.isDead;
    details['encryptedRefusal'] = refusal;
    details['encryptedWrongOpened'] = wrong != null;
    details['encryptedWrongCrypt'] = wrong?.crypt;
    final encrypted = await owned.open(encryptedDocument, password: password);
    final encryptedCrypt = encrypted?.crypt;
    commands['encryptedOpen'] = encrypted != null &&
        encrypted.pageCount == 1 &&
        encryptedCrypt?['scheme'] == 'rc4_40' &&
        encryptedCrypt?['userValid'] == true &&
        encryptedCrypt?['keyLocked'] is bool &&
        encryptedCrypt?['signed'] == false;
    details['encryptedScheme'] = encryptedCrypt?['scheme'];
    details['encryptedCrypt'] = encryptedCrypt;
    final encryptedText = await owned.text(encryptedDocument, 1);
    commands['encryptedText'] = encryptedText != null &&
        encryptedText.text.contains('Lestang probe text') &&
        encryptedText.rects.length == encryptedText.text.length;
    final encryptedInfo = await owned.docInfoRaw(encryptedDocument);
    final encryptedInfoCrypt = encryptedInfo?['crypt'];
    commands['encryptedDocinfo'] = encryptedInfo != null &&
        encryptedInfo['encrypted'] == true &&
        encryptedInfoCrypt is Map &&
        encryptedInfoCrypt['userValid'] == true &&
        encryptedInfoCrypt['keyLocked'] is bool;
    closeResults['encrypted'] = await owned.closeDoc(encryptedDocument);

    final signedEncrypted =
        await owned.open(signedEncryptedDocument, password: password);
    final signedCrypt = signedEncrypted?.crypt;
    final encryptedSignatures = await owned.signatures(signedEncryptedDocument,
        trusted: <String>[trustedLeaf]);
    commands['signedEncrypted'] = signedEncrypted != null &&
        signedCrypt?['scheme'] == 'rc4_40' &&
        signedCrypt?['userValid'] == true &&
        signedCrypt?['keyLocked'] is bool &&
        signedCrypt?['signed'] == true &&
        encryptedSignatures.length == 1 &&
        encryptedSignatures[0].valid &&
        encryptedSignatures[0].trusted;
    details['signedEncryptedReason'] = encryptedSignatures.isEmpty
        ? 'missing'
        : encryptedSignatures[0].reason;
    details['signedCrypt'] = signedCrypt;
    details['signedEncryptedValid'] = encryptedSignatures.isEmpty
        ? null
        : encryptedSignatures[0].valid;
    details['signedEncryptedTrusted'] = encryptedSignatures.isEmpty
        ? null
        : encryptedSignatures[0].trusted;
    details['signedEncryptedFingerprint'] = encryptedSignatures.isEmpty
        ? null
        : encryptedSignatures[0].certFingerprint;
    closeResults['signedEncrypted'] =
        await owned.closeDoc(signedEncryptedDocument);

    final repaired = await owned.open(repairedDocument);
    final repairedTile = await owned.renderRaw(repairedDocument, 1, 1.0,
        rotation: 0, crop: <double>[0, 0, 200, 100], annotations: true);
    if (repairedTile != null) {
      try {
        commands['repairedPage'] = repaired != null &&
            repaired.pageCount == 1 &&
            repairedTile.width == 200 &&
            repairedTile.height == 100 &&
            repairedTile.stride == 800 &&
            repairedTile.pixels.length == 80000 &&
            repairedTile.hasLease;
      } finally {
        repairedTile.dispose();
      }
    }
    leasesReleased = leasesReleased && owned.activeLeaseCount == 0;
    closeResults['repaired'] = await owned.closeDoc(repairedDocument);

    for (final probe in _pdfProductionProbeCases) {
      final result = <String, dynamic>{
        'name': probe.name,
        'ok': false,
      };
      cases.add(result);
      final tile = await owned.renderRaw(rawDocument, 1, probe.scale,
          rotation: probe.rotation, crop: probe.crop, annotations: true);
      if (tile == null) {
        result['error'] = 'the production raw route refused the tile';
        ok = false;
        continue;
      }
      try {
        final caseOk = tile.hasLease &&
            tile.width == probe.width &&
            tile.height == probe.height &&
            tile.stride == probe.width * 4 &&
            tile.pixels.length == probe.width * probe.height * 4;
        result['width'] = tile.width;
        result['height'] = tile.height;
        result['stride'] = tile.stride;
        result['bytes'] = tile.pixels.length;
        result['ok'] = caseOk;
        if (!caseOk) ok = false;
      } finally {
        tile.dispose();
      }
      if (owned.activeLeaseCount != 0) {
        leasesReleased = false;
        ok = false;
      }
    }

    final sequentialEvents = owned.leaseEvents;
    final generations = <int, int>{};
    var slotReuse = false;
    var generationIncrease = false;
    for (final event in sequentialEvents) {
      final slot = event['slot'];
      final generation = event['generation'];
      if (slot is! int || generation is! int) continue;
      final previous = generations[slot];
      if (previous != null && generation > previous) {
        slotReuse = true;
        generationIncrease = true;
      }
      generations[slot] = generation;
    }

    final eventStart = owned.leaseEvents.length;
    final concurrent = await Future.wait<PdfRawTile?>(<Future<PdfRawTile?>>[
      owned.renderRaw(rawDocument, 1, 1.0,
          rotation: 0, crop: <double>[0, 0, 200, 100], annotations: true),
      owned.renderRaw(rawDocument, 1, 1.0,
          rotation: 0, crop: <double>[0, 0, 200, 100], annotations: true),
    ]);
    final concurrentTiles = concurrent.whereType<PdfRawTile>().toList();
    final concurrentEvents = owned.leaseEvents.skip(eventStart).toList();
    final concurrentPids = <int>{};
    final concurrentSlots = <int>{};
    for (final event in concurrentEvents) {
      final eventPid = event['pid'];
      final eventSlot = event['slot'];
      if (eventPid is int) concurrentPids.add(eventPid);
      if (eventSlot is int) concurrentSlots.add(eventSlot);
    }
    final concurrentWorkers = concurrentTiles.length == 2 &&
        concurrentPids.length == 2;
    final distinctConcurrentSlots = concurrentTiles.length == 2 &&
        concurrentSlots.length == 2;
    for (final tile in concurrentTiles) {
      tile.dispose();
    }
    poolOk = owned.workerCount >= 2 &&
        slotReuse &&
        generationIncrease &&
        concurrentWorkers &&
        distinctConcurrentSlots;
    poolEvidence = <String, dynamic>{
      'workerCount': owned.workerCount,
      'slotReuse': slotReuse,
      'generationIncrease': generationIncrease,
      'concurrentWorkers': concurrentWorkers,
      'concurrentSlots': distinctConcurrentSlots,
      'leaseEvents': owned.leaseEvents,
    };
    if (!poolOk) ok = false;

    // 4000 x 2000 exceeds the five-million-pixel budget while staying below
    // the side and transport ceilings. The exact scale must be refused.
    final oversized = await owned.renderRaw(rawDocument, 1, 20.0,
        rotation: 0, crop: <double>[0, 0, 200, 100], annotations: true);
    oversizedTileRefused = oversized == null &&
        !owned.isDead &&
        owned.activeLeaseCount == 0;
    oversized?.dispose();
    if (!oversizedTileRefused) ok = false;
    final invalidPage = await owned.renderRaw(rawDocument, 0, 1.0,
        rotation: 0, crop: <double>[0, 0, 200, 100], annotations: true);
    invalidPageRefused = invalidPage == null && !owned.isDead;
    invalidPage?.dispose();
    if (!invalidPageRefused) ok = false;
    final wholePage = await owned.renderRaw(rawDocument, 1, 1.0,
        rotation: 0, crop: null, annotations: true);
    wholePageRawRefused = wholePage == null;
    wholePage?.dispose();
    if (!wholePageRawRefused) ok = false;
    closeResults['raw'] = await owned.closeDoc(rawDocument);

    final currentSnapshot = owned.probeSnapshot();
    snapshot = currentSnapshot;
    final workers = currentSnapshot['workers'];
    final workerCount = currentSnapshot['workerCount'];
    confined = workerCount is int &&
        workerCount >= 2 &&
        workers is List &&
        workers.length == workerCount;
    final statuses = <Map<String, dynamic>>[];
    if (workers is List) {
      for (final entry in workers) {
        if (entry is! Map) {
          confined = false;
          continue;
        }
        final workerPid = entry['pid'];
        final status = workerPid is int
            ? await checkSpawnedConfined(workerPid)
            : null;
        if (status != null) statuses.add(status);
        if (!_pdfNativeRawConfined(status)) confined = false;
      }
    }
    confinement = statuses.isEmpty ? null : statuses.first;
    workerConfinement.addAll(statuses);
    if (!confined) ok = false;
    closed = closeResults.length == 5 &&
        closeResults.values.every((result) => result);
    sidecarFree = workers is List &&
        workers.every((dynamic entry) {
      if (entry is! Map) return false;
      final outFiles = entry['outFiles'];
      return outFiles is List && outFiles.isEmpty;
    });
    leasesReleased = leasesReleased && owned.activeLeaseCount == 0;
    if (!sidecarFree || !leasesReleased || !closed) ok = false;
  } catch (e) {
    ok = false;
    failure = '$e';
  } finally {
    final ownedClient = client;
    if (ownedClient != null) {
      try {
        await ownedClient.dispose();
      } catch (e) {
        ok = false;
        failure ??= 'native dispose: $e';
      }
      try {
        final workers = ownedClient.probeSnapshot()['workers'];
        final statuses = <Map<String, dynamic>>[];
        if (workers is List) {
          for (final entry in workers) {
            if (entry is! Map) continue;
            final workerPid = entry['pid'];
            if (workerPid is! int) continue;
            final status = await checkSpawnedConfined(workerPid);
            if (status != null) statuses.add(status);
          }
        }
        disposal = statuses.isEmpty ? null : statuses.first;
        workerDisposal.addAll(statuses);
        disposed = ownedClient.isDead &&
            workers is List &&
            workers.length == ownedClient.workerCount &&
            statuses.length == workers.length &&
            statuses.every((Map<String, dynamic> status) =>
                status['alive'] == false);
      } catch (e) {
        ok = false;
        failure ??= 'native disposal status: $e';
      }
    }
    final runningFacade = facade;
    if (runningFacade != null) {
      try {
        await runningFacade.dispose();
      } catch (e) {
        ok = false;
        failure ??= 'facade dispose: $e';
      }
    }
  }
  final commandsOk =
      commands.values.every((commandOk) => commandOk == true);
  final report = <String, dynamic>{
    'ok': ok &&
        disposed &&
        commandsOk &&
        confined &&
        sidecarFree &&
        leasesReleased &&
        wholePageRawRefused &&
        invalidPageRefused &&
        oversizedTileRefused &&
        closed &&
        poolOk &&
        cases.length == _pdfProductionProbeCases.length &&
        cases.every((c) => c['ok'] == true),
    'route': 'Dart production client to confined LestangPdfWorker.exe',
    'confined': confined,
    'confinement': confinement,
    'sidecarFree': sidecarFree,
    'leasesReleased': leasesReleased,
    'wholePageRawRefused': wholePageRawRefused,
    'invalidPageRefused': invalidPageRefused,
    'oversizedTileRefused': oversizedTileRefused,
    'close': closed,
    'closeResults': closeResults,
    'dispose': disposed,
    'disposal': disposal,
    'snapshot': snapshot,
    'pool': poolEvidence,
    'poolOk': poolOk,
    'workerConfinement': workerConfinement,
    'workerDisposal': workerDisposal,
    'commands': commands,
    'details': details,
    'cases': cases,
    if (failure != null) 'error': failure,
  };
  if (output != null && output.isNotEmpty) {
    try {
      File(output).writeAsStringSync(jsonEncode(report));
    } catch (e) {
      stderr.writeln('the production probe report failed: $e');
      return 1;
    }
  }
  stdout.writeln(jsonEncode(report));
  return report['ok'] == true ? 0 : 1;
}

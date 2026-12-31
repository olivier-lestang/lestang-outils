part of 'pdf_render_client.dart';

// Boot-time production probe for the real Dart -> confined C++ raw route.
// It deliberately uses the same client and lease consumer contract as the
// viewer. Pixel goldens stay in the native C++ probe; this probe owns the
// production route, exact descriptors and lease cleanup.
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

Future<int> runPdfNativeRawProductionProbe() async {
  final document = Platform.environment['PDF_RENDER_PROBE_DOC'];
  final output = Platform.environment['PDF_RENDER_PRODUCTION_PROBE_OUT'];
  final cases = <Map<String, dynamic>>[];
  _PdfNativeRawClient? client;
  Map<String, dynamic>? snapshot;
  Map<String, dynamic>? confinement;
  Map<String, dynamic>? disposal;
  int? workerPid;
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
    if (document == null || document.isEmpty ||
        output == null || output.isEmpty) {
      ok = false;
      throw StateError('PDF_RENDER_PROBE_DOC and '
          'PDF_RENDER_PRODUCTION_PROBE_OUT are required');
    }
    final owned = await _PdfNativeRawClient.start();
    client = owned;
    final pid = owned.process.pid;
    if (pid == null) throw StateError('the production worker has no pid');
    workerPid = pid;
    for (final probe in _pdfProductionProbeCases) {
      final result = <String, dynamic>{
        'name': probe.name,
        'ok': false,
      };
      cases.add(result);
      final tile = await owned.renderRaw(document, 1, probe.scale,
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
    // 4000 x 2000 exceeds the five-million-pixel budget while staying below
    // the side and transport ceilings. The exact scale must be refused.
    final oversized = await owned.renderRaw(document, 1, 20.0,
        rotation: 0, crop: <double>[0, 0, 200, 100], annotations: true);
    oversizedTileRefused = oversized == null &&
        !owned.isDead &&
        owned.activeLeaseCount == 0;
    oversized?.dispose();
    if (!oversizedTileRefused) ok = false;
    final invalidPage = await owned.renderRaw(document, 0, 1.0,
        rotation: 0, crop: <double>[0, 0, 200, 100], annotations: true);
    invalidPageRefused = invalidPage == null && !owned.isDead;
    invalidPage?.dispose();
    if (!invalidPageRefused) ok = false;
    final wholePage = await owned.renderRaw(document, 1, 1.0,
        rotation: 0, crop: null, annotations: true);
    wholePageRawRefused = wholePage == null;
    wholePage?.dispose();
    if (!wholePageRawRefused) ok = false;
    final status = await checkSpawnedConfined(pid);
    confinement = status;
    confined = _pdfNativeRawConfined(status);
    if (!confined) ok = false;
    closed = await owned.closeDoc(document);
    if (!closed) ok = false;
    final currentSnapshot = owned.probeSnapshot();
    snapshot = currentSnapshot;
    final outFiles = currentSnapshot['outFiles'];
    sidecarFree = outFiles is List && outFiles.isEmpty;
    leasesReleased = leasesReleased && owned.activeLeaseCount == 0;
    if (!sidecarFree || !leasesReleased) ok = false;
  } catch (e) {
    ok = false;
    failure = '$e';
  } finally {
    final ownedClient = client;
    if (ownedClient != null) {
      await ownedClient.dispose();
      final pid = workerPid;
      final status = pid == null ? null : await checkSpawnedConfined(pid);
      disposal = status;
      disposed = ownedClient.isDead &&
          status != null &&
          status['alive'] == false;
    }
  }
  final report = <String, dynamic>{
    'ok': ok &&
        disposed &&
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
    'dispose': disposed,
    'disposal': disposal,
    'snapshot': snapshot,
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

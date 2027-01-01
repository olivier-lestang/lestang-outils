/* Thin fail-closed client for the native macOS worker channel (lot 597).
   Lot 598 adds the annotations flag of the tile asks: the channel owns
   the flag the same way it owns the bookmark, Dart only names the page it
   wants with or without the baked annotations of the file. Lot 599 adds
   the opening secret of a password-open document: the channel walks it
   into the per-job password file of the supervised job. Lot 600 adds the
   structure reads: the outline and the links of a document answer the
   same supervised route, Dart only names the kind it asks for. Lot 601
   adds the page text: the text kind names its page, the same door
   answers the string and the character rects. Lot 602 adds the search:
   the search kind names its query, the same door answers the hits with
   their code unit ranges and merged rects. Lot 603 adds the trust
   scan: the docinfo kind names it, the same door answers the
   metadata, the dangerous markers and the crypt report of the file.
   Lot 605 adds the signatures: the signatures kind names the
   signature read, the trusted fingerprints of the ask ride it, the
   same door answers the verdicts of the raw /Sig dictionaries.
   Lot 609 adds the crop of the visible area: the render ask of the
   stage names the rect of the window in display points, the channel
   and the supervised job clip the raster to it, Dart keeps naming
   the document and the page alone. */
import 'package:flutter/services.dart';

const MethodChannel macosWorkerChannel = MethodChannel('macos_worker');

/// One render request of the native channel. The executable path, the
/// bookmark and the job limits are deliberately absent: the native channel
/// owns them, Dart only names the document and the page it wants.
class MacosWorkerRenderRequest {
  const MacosWorkerRenderRequest({
    required this.path,
    this.page = 1,
    this.dpi = 150,
    this.scale,
    this.annotations = false,
    this.crop,
    this.password,
  }) : assert(scale == null || crop != null,
            'an exact scale belongs to a raw crop');

  final String path;
  final int page;
  final int dpi;

  /// Exact physical scale of a raw crop ( zoom x dpr ). Null keeps the
  /// integer dpi road of the whole-page thumbnails. The native crop uses
  /// this double in its PDFium matrix instead of rounding the scale to a
  /// whole dpi, which would resample every tile at a fractional zoom.
  final double? scale;

  /// Lot 598: true asks the page with the baked annotations of the file
  /// ( the thumbnails of the rail ), false keeps the bare page ( the
  /// stage tiles of the editor and the OCR rasters ).
  final bool annotations;

  /// Lot 609: the rect of the visible area in display points ( left,
  /// top, width, height, the axes already swapped by the rotation ),
  /// null keeps the full page. The stage tiles of ADR 0017 ask the
  /// crop of the window, the supervised job clips the raster to it.
  final List<double>? crop;

  /// Lot 599: the opening secret of a password-open document, null keeps
  /// the passwordless ask. The channel walks it into the per-job password
  /// file of the supervised job, it never rides the command line.
  final String? password;

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'path': path,
      'page': page,
      'dpi': dpi,
      'annotations': annotations,
    };
    if (scale != null && crop != null) map['scale'] = scale;
    if (crop != null) map['crop'] = crop;
    if (password != null) map['password'] = password;
    return map;
  }
}

class MacosWorkerRenderResult {
  const MacosWorkerRenderResult({
    this.ok = false,
    this.errorCode = '',
    this.message = '',
    this.widthPx = 0,
    this.heightPx = 0,
    this.strideBytes = 0,
    this.pixelFormat = '',
    this.orientation = '',
    this.bytes,
    this.raw = const <String, dynamic>{},
  });

  final bool ok;
  final String errorCode;
  final String message;
  final int widthPx;
  final int heightPx;
  final int strideBytes;
  final String pixelFormat;
  final String orientation;
  final List<int>? bytes;

  /// The raw answer of the channel, for diagnostics only. Hostile data
  /// never reads as success: [ok] is the single success signal.
  final Map<String, dynamic> raw;

  factory MacosWorkerRenderResult.fromMap(Map<dynamic, dynamic> map) {
    final dynamic ok = map['ok'];
    final dynamic errorCode = map['errorCode'];
    final dynamic message = map['message'];
    final dynamic widthPx = map['outputWidthPx'];
    final dynamic heightPx = map['outputHeightPx'];
    final dynamic strideBytes = map['outputStrideBytes'];
    final dynamic pixelFormat = map['outputPixelFormat'];
    final dynamic orientation = map['outputOrientation'];
    final dynamic bytes = map['bitmapBytes'];
    return MacosWorkerRenderResult(
      ok: ok is bool && ok,
      errorCode: errorCode is String ? errorCode : '',
      message: message is String ? message : '',
      widthPx: widthPx is num ? widthPx.toInt() : 0,
      heightPx: heightPx is num ? heightPx.toInt() : 0,
      strideBytes: strideBytes is num ? strideBytes.toInt() : 0,
      pixelFormat: pixelFormat is String ? pixelFormat : '',
      orientation: orientation is String ? orientation : '',
      bytes: bytes is List<int> ? bytes : null,
      raw: Map<String, dynamic>.from(map),
    );
  }
}

/// Renders one page of a document through the native macOS worker channel.
/// The channel owns the PowerBox bookmark, the supervised XPC job and the
/// bitmap bytes; every unavailable channel, refused job or malformed answer
/// is an error result, never an in-process fallback.
Future<MacosWorkerRenderResult> renderPdfPage(
    MacosWorkerRenderRequest request) async {
  try {
    final Map<dynamic, dynamic>? answer =
        await macosWorkerChannel.invokeMethod<Map<dynamic, dynamic>>(
            'render', request.toMap());
    if (answer == null) {
      return const MacosWorkerRenderResult(
        errorCode: 'macos_worker_channel_failed',
        message: 'the macOS worker channel answered null',
      );
    }
    return MacosWorkerRenderResult.fromMap(answer);
  } on MissingPluginException {
    return const MacosWorkerRenderResult(
      errorCode: 'macos_worker_unavailable',
      message: 'the macOS worker channel is unavailable',
    );
  } on PlatformException catch (error) {
    return MacosWorkerRenderResult(
      errorCode: error.code,
      message: error.message ?? 'the macOS worker channel refused the job',
    );
  } catch (error) {
    return MacosWorkerRenderResult(
      errorCode: 'macos_worker_channel_failed',
      message: '$error',
    );
  }
}

/// One read request of the native channel ( lot 600, the page text of
/// lot 601, the search of lot 602, the trust scan of lot 603 ). The
/// kind names what the supervised job reads, the outline, the links of
/// the document, the text of one page, the hits of a search, the trust
/// scan of the file or the signatures of its /Sig dictionaries; the
/// executable
/// path, the bookmark and the job limits stay owned by the native
/// channel exactly like the render asks.
class MacosWorkerReadRequest {
  const MacosWorkerReadRequest({
    required this.path,
    required this.kind,
    this.page,
    this.query,
    this.trusted,
    this.password,
  });

  final String path;

  /// The structure the read asks for: 'outline', 'links', 'text',
  /// 'search', 'docinfo', 'signatures' or 'pages' ( the open ask of
  /// lot 611 ), the accepted kinds of the channel contract.
  final String kind;

  /// Lot 601: the page of the text kind ( 1...10000 ), null keeps the
  /// structure ask. The channel refuses a page on the other kinds.
  final int? page;

  /// Lot 602: the query of the search kind ( 1...1024 code units ),
  /// null keeps the other asks. The channel refuses a query on the
  /// other kinds.
  final String? query;

  /// Lot 605: the trusted fingerprints of the signatures kind ( at
  /// most 64 lowercase sha256 hex strings of 64 characters ), null
  /// keeps the ask without a trust list. The channel refuses the key
  /// on the other kinds.
  final List<String>? trusted;

  /// Lot 599: the opening secret of a password-open document, null keeps
  /// the passwordless ask. The channel walks it into the per-job password
  /// file of the supervised job, it never rides the command line.
  final String? password;

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'path': path,
      'kind': kind,
    };
    if (page != null) map['page'] = page;
    if (query != null) map['query'] = query;
    if (trusted != null) map['trusted'] = trusted;
    if (password != null) map['password'] = password;
    return map;
  }
}

class MacosWorkerReadResult {
  const MacosWorkerReadResult({
    this.ok = false,
    this.errorCode = '',
    this.message = '',
    this.kind = '',
    this.structure,
    this.info,
    this.signatures,
    this.raw = const <String, dynamic>{},
  });

  final bool ok;
  final String errorCode;
  final String message;

  /// The kind the answer names, 'outline' or 'links'. A mismatch with
  /// the ask is a refusal: the shape check of the facade reads it.
  final String kind;

  /// The structure the supervised job read, the outline nodes, the
  /// links of the document or the rects of the page text. Hostile data
  /// never reads as success: [ok] and [kind] are the single success
  /// signals.
  final dynamic structure;

  /// Lot 603: the info map of the trust scan, the metadata and the
  /// honest flags of the file. Hostile data never reads as success:
  /// [ok] and [kind] are the single success signals, the facade shape
  /// check reads the map.
  final Map<String, dynamic>? info;

  /// Lot 605: the signature verdicts of the signatures kind, one map
  /// per /Sig dictionary of the file. Hostile data never reads as
  /// success: [ok] and [kind] are the single success signals, the
  /// facade shape check reads the list.
  final dynamic signatures;

  /// The raw answer of the channel, for diagnostics only.
  final Map<String, dynamic> raw;

  factory MacosWorkerReadResult.fromMap(Map<dynamic, dynamic> map) {
    final dynamic ok = map['ok'];
    final dynamic errorCode = map['errorCode'];
    final dynamic message = map['message'];
    final dynamic kind = map['kind'];
    // Lot 601: the text kind answers its rects as the structure, the
    // facade shape check reads the string and the rects of the raw map.
    // Lot 602: the search kind answers its hits the same way. Lot 603:
    // the docinfo kind answers its info map, a hostile shape stays
    // null. Lot 605: the signatures kind answers its verdict list, a
    // hostile shape stays null.
    final dynamic structure =
        map['outline'] ?? map['links'] ?? map['rects'] ?? map['hits'];
    final dynamic info = map['info'];
    final dynamic signatures = map['signatures'];
    return MacosWorkerReadResult(
      ok: ok is bool && ok,
      errorCode: errorCode is String ? errorCode : '',
      message: message is String ? message : '',
      kind: kind is String ? kind : '',
      structure: structure,
      info: info is Map
          ? Map<String, dynamic>.from(info)
          : null,
      signatures: signatures is List ? signatures : null,
      raw: Map<String, dynamic>.from(map),
    );
  }
}

/// Reads the outline, the links, the page text, the search hits, the
/// trust scan, the signatures or the open ask of a document through
/// the native macOS worker channel ( the text since lot 601, the
/// search since lot 602, the trust scan since lot 603, the
/// signatures since lot 605, the open ask since lot 611 ). The
/// channel owns the PowerBox bookmark, the supervised XPC job and the
/// JSON parse; every unavailable channel, refused job or malformed
/// answer is an error result, never an in-process fallback.
Future<MacosWorkerReadResult> readPdfStructure(
    MacosWorkerReadRequest request) async {
  try {
    final Map<dynamic, dynamic>? answer =
        await macosWorkerChannel.invokeMethod<Map<dynamic, dynamic>>(
            'read', request.toMap());
    if (answer == null) {
      return const MacosWorkerReadResult(
        errorCode: 'macos_worker_channel_failed',
        message: 'the macOS worker channel answered null',
      );
    }
    return MacosWorkerReadResult.fromMap(answer);
  } on MissingPluginException {
    return const MacosWorkerReadResult(
      errorCode: 'macos_worker_unavailable',
      message: 'the macOS worker channel is unavailable',
    );
  } on PlatformException catch (error) {
    return MacosWorkerReadResult(
      errorCode: error.code,
      message: error.message ?? 'the macOS worker channel refused the job',
    );
  } catch (error) {
    return MacosWorkerReadResult(
      errorCode: 'macos_worker_channel_failed',
      message: '$error',
    );
  }
}

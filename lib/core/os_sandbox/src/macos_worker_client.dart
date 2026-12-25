/* Thin fail-closed client for the native macOS worker channel (lot 597).
   Lot 598 adds the annotations flag of the tile asks: the channel owns
   the flag the same way it owns the bookmark, Dart only names the page it
   wants with or without the baked annotations of the file. Lot 599 adds
   the opening secret of a password-open document: the channel walks it
   into the per-job password file of the supervised job. */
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
    this.annotations = false,
    this.password,
  });

  final String path;
  final int page;
  final int dpi;

  /// Lot 598: true asks the page with the baked annotations of the file
  /// ( the thumbnails of the rail ), false keeps the bare page ( the
  /// stage tiles of the editor and the OCR rasters ).
  final bool annotations;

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
    this.bytes,
    this.raw = const <String, dynamic>{},
  });

  final bool ok;
  final String errorCode;
  final String message;
  final int widthPx;
  final int heightPx;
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
    final dynamic bytes = map['bitmapBytes'];
    return MacosWorkerRenderResult(
      ok: ok is bool && ok,
      errorCode: errorCode is String ? errorCode : '',
      message: message is String ? message : '',
      widthPx: widthPx is num ? widthPx.toInt() : 0,
      heightPx: heightPx is num ? heightPx.toInt() : 0,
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

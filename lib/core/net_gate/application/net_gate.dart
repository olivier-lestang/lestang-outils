/* The network gate of the app ( lot 195 ): the single door every
   HTTP call of the app walks through ( the weather, the favicons of
   the shortcuts ). The url is checked by the pure policy before the
   call, the answer is checked again ( 2xx, under the cap ), the
   transport behind is either the confined net worker ( the default
   on the desktop ) or a direct client. SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

import '../domain/net_policy.dart';

/// One answer of the gate.
class NetResponse {
  const NetResponse({
    required this.status,
    required this.body,
    required this.finalUrl,
    this.contentType,
    this.truncated = false,
  });

  /// The HTTP status of the answer.
  final int status;

  /// The body, already capped by the policy.
  final Uint8List body;

  /// The url the answer really came from ( after the redirects ).
  final String finalUrl;

  /// The content type of the answer, when the server told one.
  final String? contentType;

  /// The body stopped at the cap of a windowed call ( lot 257 ):
  /// the caller asked for the head of a voluminous answer, the
  /// transport closed the stream at the cap and answers the bytes
  /// it read.
  final bool truncated;
}

/// The transport behind the gate: the confined worker on the desktop,
/// a direct client elsewhere or as a fallback.
abstract class NetTransport {
  /// Fetches [url], the policy of the gate already accepted it ( the
  /// transport re-checks anyway, defense in depth ). A call may
  /// tighten the cap of its answer ([maxBytes]) and ask for a window
  /// ([truncated], lot 257 ): a windowed transport stops the stream
  /// at the cap and answers the bytes it read instead of refusing
  /// the whole answer.
  /// A caller that asks for the walls ([anyStatus], lot 271 ) reads
  /// the body of an error page: the transport hands the answer of a
  /// 403 or a 404 over, the gate keeps its strict verdict for the
  /// callers that do not ask.
  Future<NetResponse> get(
    String url, {
    Map<String, String>? headers,
    int? maxBytes,
    bool truncated = false,
    bool anyStatus = false,
  });
}

/// A refused url, a refused answer, a timeout, an oversized body.
class NetException implements Exception {
  const NetException(this.message, {this.infra = false});
  final String message;

  /// True when the failure is the transport itself ( a dead
  /// worker, a timeout, a socket that never answered, lot 272 ):
  /// not the verdict of a chain, the caller may retry its host
  /// later.
  final bool infra;
  @override
  String toString() => 'NetException: $message';
}

/// The gate itself: policy in front, transport behind.
class NetGate {
  NetGate(this.transport, {this.policy = const NetPolicy()});

  /// The transport used for the calls.
  final NetTransport transport;

  /// The policy checked before and after every call.
  final NetPolicy policy;

  /// Fetches [url] when the policy allows it and the answer answers
  /// 2xx under the cap, throws a NetException otherwise. A call may
  /// tighten the cap of its answer ([maxBytes], never above the
  /// policy) and ask for a window ([truncated]): a voluminous page
  /// then answers its first bytes instead of nothing ( lot 257 ).
  /// A caller that asks for the walls ([anyStatus], lot 271 ) reads
  /// the body of an error page ( the favicon harvest gathers the
  /// icon links of the 403 of darty and the 404 of boulanger ): the
  /// cap, the window and the verdict of the url stay armed, the
  /// status stays honest in the answer.
  Future<NetResponse> get(
    String url, {
    Map<String, String>? headers,
    int? maxBytes,
    bool truncated = false,
    bool anyStatus = false,
  }) async {
    /* the per-call cap only tightens, the policy stays the ceiling
       of every call */
    var cap = policy.maxBytes;
    final mb = maxBytes;
    if (mb != null && mb < cap) cap = mb;
    final v = policy.checkUrl(url);
    if (v != NetVerdict.allowed) {
      throw NetException('url refused ($v): $url');
    }
    final r = await transport.get(url,
        headers: headers,
        maxBytes: cap < policy.maxBytes ? cap : null,
        truncated: truncated,
        anyStatus: anyStatus);
    /* a transport that stops without a window asked is a bug, an
       answer that stops inside its window is the answer */
    if (r.truncated && !truncated) {
      throw NetException('answer truncated without a window: $url');
    }
    if (r.truncated) {
      /* lot 271: a caller that asks for the walls reads the body of
         an error page, the cap and the window stay armed */
      if (r.body.length > cap ||
          (!anyStatus && (r.status < 200 || r.status >= 300))) {
        throw NetException(
            'answer refused (${r.status}, ${r.body.length} bytes): $url');
      }
      return r;
    }
    /* lot 271: the body of a wall travels when the caller asks for
       it, the verdict of the policy keeps its silence elsewhere */
    if (r.body.length > cap ||
        (!anyStatus && !policy.responseAllowed(r.status, r.body.length))) {
      throw NetException(
          'answer refused (${r.status}, ${r.body.length} bytes): $url');
    }
    return r;
  }

  /// Fetches [url] and decodes the body as UTF-8 text.
  Future<String> getText(String url, {Map<String, String>? headers}) async {
    final r = await get(url, headers: headers);
    return utf8.decode(r.body, allowMalformed: true);
  }

  /// Fetches [url] and decodes the body as JSON.
  Future<dynamic> getJson(String url, {Map<String, String>? headers}) async {
    return jsonDecode(await getText(url, headers: headers));
  }
}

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
  });

  /// The HTTP status of the answer.
  final int status;

  /// The body, already capped by the policy.
  final Uint8List body;

  /// The url the answer really came from ( after the redirects ).
  final String finalUrl;

  /// The content type of the answer, when the server told one.
  final String? contentType;
}

/// The transport behind the gate: the confined worker on the desktop,
/// a direct client elsewhere or as a fallback.
abstract class NetTransport {
  /// Fetches [url], the policy of the gate already accepted it ( the
  /// transport re-checks anyway, defense in depth ).
  Future<NetResponse> get(String url, {Map<String, String>? headers});
}

/// A refused url, a refused answer, a timeout, an oversized body.
class NetException implements Exception {
  const NetException(this.message);
  final String message;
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
  /// 2xx under the cap, throws a NetException otherwise.
  Future<NetResponse> get(String url, {Map<String, String>? headers}) async {
    final v = policy.checkUrl(url);
    if (v != NetVerdict.allowed) {
      throw NetException('url refused ($v): $url');
    }
    final r = await transport.get(url, headers: headers);
    if (!policy.responseAllowed(r.status, r.body.length)) {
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

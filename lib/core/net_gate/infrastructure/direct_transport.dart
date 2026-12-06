/* The direct transport of the network gate ( lot 195 ): the calls
   walk through package:http on every target, the redirects are
   followed by hand so each one is re-checked by the policy, the
   body streams under the cap. Used on the web and the mobile, and
   as the fallback of the desktop when the confined net worker
   cannot start. SPDX-License-Identifier: MIT. */
import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../application/net_gate.dart';
import '../domain/net_policy.dart';

class DirectTransport implements NetTransport {
  DirectTransport({this.policy = const NetPolicy()});

  /// The policy the redirects and the body are re-checked against.
  final NetPolicy policy;

  final http.Client _client = http.Client();

  @override
  Future<NetResponse> get(
    String url, {
    Map<String, String>? headers,
    int? maxBytes,
    bool truncated = false,
    bool anyStatus = false,
  }) async {
    /* lot 271: the direct transport always answered any status,
       the gate decides the verdict; the flag rides for the
       transports that refuse by themselves */
    /* lot 257: the per-call cap tightens the policy, the window
       stops the stream at the cap instead of refusing the answer */
    final cap = maxBytes ?? policy.maxBytes;
    var current = url;
    var redirects = 0;
    while (true) {
      /* defense in depth: the gate checked the url, the transport
         checks it again, and every redirect too */
      final v = policy.checkUrl(current);
      if (v != NetVerdict.allowed) {
        throw NetException('url refused ($v): $current');
      }
      final req = http.Request('GET', Uri.parse(current));
      if (headers != null) req.headers.addAll(headers);
      final res = await _client.send(req).timeout(policy.timeout);
      if (res.isRedirect) {
        if (redirects >= policy.maxRedirects) {
          await res.stream.drain();
          throw NetException('too many redirects: $url');
        }
        final loc = res.headers['location'];
        await res.stream.drain();
        if (loc == null) throw NetException('redirect without location: $current');
        current = Uri.parse(current).resolve(loc).toString();
        redirects++;
        continue;
      }
      final chunks = <int>[];
      var total = 0;
      var over = false;
      try {
        await for (final c in res.stream.timeout(policy.timeout)) {
          total += c.length;
          if (total > cap) {
            /* lot 257: a windowed call keeps its cap and closes the
               stream, the download stops there */
            if (!truncated) {
              throw NetException('body over $cap bytes: $current');
            }
            over = true;
            chunks.addAll(c.sublist(0, c.length - (total - cap)));
            break;
          }
          chunks.addAll(c);
        }
      } catch (e) {
        if (e is NetException) rethrow;
        throw NetException('read failed: $e');
      }
      return NetResponse(
        status: res.statusCode,
        body: Uint8List.fromList(chunks),
        contentType: res.headers['content-type'],
        finalUrl: current,
        truncated: over,
      );
    }
  }
}

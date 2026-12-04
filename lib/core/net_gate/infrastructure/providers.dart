/* The providers of the network gate ( lot 195 ): on the desktop the
   calls walk through the confined net worker when it starts, and
   fall back to the direct transport when it cannot ( or when the
   watchdog killed it ); on the web and the mobile the direct
   transport answers at once, there is no child process to spawn.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../application/net_gate.dart';
import 'direct_transport.dart';
import 'net_worker_client.dart';

/// The transport of the desktop: the confined worker first, the
/// direct client as the fallback ( and after a violation ).
class DesktopTransport implements NetTransport {
  NetTransport? _inner;
  Future<NetTransport>? _starting;

  Future<NetTransport> _start() {
    final s = _starting;
    if (s != null) return s;
    final f = () async {
      try {
        final w = await NetWorkerClient.start();
        /* a violation kills the worker: the direct transport takes
           over for the rest of the session */
        w.onViolation = (_) {
          if (!identical(_inner, w)) return;
          _inner = DirectTransport();
        };
        return w;
      } catch (_) {
        /* fail open on the transport, fail closed on the policy:
           the direct client still walks through the gate */
        return DirectTransport();
      }
    }();
    _starting = f;
    return f;
  }

  @override
  Future<NetResponse> get(String url, {Map<String, String>? headers}) async {
    final t = _inner ?? await _start();
    _inner ??= t;
    return t.get(url, headers: headers);
  }
}

/// The transport of the current target.
NetTransport netTransport() {
  if (kIsWeb || Platform.isAndroid || Platform.isIOS) {
    return DirectTransport();
  }
  return DesktopTransport();
}

NetGate? _gate;

/// The single network gate of the app, built once.
NetGate netGate() => _gate ??= NetGate(netTransport());

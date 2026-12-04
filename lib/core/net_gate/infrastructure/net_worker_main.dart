/* The main of the confined network worker ( lot 195 ): the same
   executable relaunched with --net-worker <workDir> <token> answers
   the HTTP calls of the app from inside the OS sandbox ( network
   allowed, the rest locked: on Linux no pid namespace change, on
   macOS network* allowed, on Windows the same Job Object with a low
   integrity token ). The protocol is the file channel of the lot
   191: token in every file name, token repeated in every response.
   The worker re-checks every url with the pure policy itself
   ( defense in depth ), follows the redirects by hand re-checking
   each one, and caps the body while it streams in.
   SPDX-License-Identifier: MIT. */
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../file_channel/file_channel.dart';
import '../../launch_modes.dart' show kNetWorkerArg;
import '../domain/net_policy.dart';

/// One HTTP answer as a JSON map for the parent process.
Map<String, dynamic> _responseToMap(HttpClientResponse res, Uint8List body,
    String finalUrl) {
  return {
    'ok': true,
    'status': res.statusCode,
    'body': base64Encode(body),
    'contentType': res.headers.value(HttpHeaders.contentTypeHeader),
    'finalUrl': finalUrl,
  };
}

/// Fetches [url] with the policy re-checked at every step, returns
/// the response map or an error map.
Future<Map<String, dynamic>> _httpGet(String url,
    Map<String, String>? headers, NetPolicy policy) async {
  var current = url;
  var redirects = 0;
  final client = HttpClient()
    ..connectionTimeout = policy.timeout
    ..autoUncompress = true;
  try {
    while (true) {
      final v = policy.checkUrl(current);
      if (v != NetVerdict.allowed) {
        return {'ok': false, 'error': 'url refused ($v): $current'};
      }
      final req = await client.getUrl(Uri.parse(current)).timeout(policy.timeout);
      if (headers != null) {
        headers.forEach((k, val) => req.headers.set(k, val));
      }
      final res = await req.close().timeout(policy.timeout);
      if (res.isRedirect && redirects < policy.maxRedirects) {
        final loc = res.headers.value(HttpHeaders.locationHeader);
        await res.drain<void>();
        if (loc == null) return {'ok': false, 'error': 'redirect without location'};
        current = Uri.parse(current).resolve(loc).toString();
        redirects++;
        continue;
      }
      final chunks = <int>[];
      var total = 0;
      await for (final c in res.timeout(policy.timeout)) {
        total += c.length;
        if (total > policy.maxBytes) {
          return {'ok': false, 'error': 'body over ${policy.maxBytes} bytes'};
        }
        chunks.addAll(c);
      }
      final map = _responseToMap(res, Uint8List.fromList(chunks), current);
      if (!policy.responseAllowed(res.statusCode, total)) {
        return {'ok': false, 'error': 'answer refused (${res.statusCode}, $total bytes)'};
      }
      return map;
    }
  } catch (e) {
    return {'ok': false, 'error': '$e'};
  } finally {
    client.close(force: true);
  }
}

/// Reads the requests of the in/ folder, answers in out/, forever.
/// The loop wakes every 20 ms, exits on a stop file.
Future<void> runNetWorker(List<String> args) async {
  final workDir = args.isNotEmpty && args.first == kNetWorkerArg && args.length > 1
      ? args[1]
      : '';
  /* lot 191 protocol: the session token comes with the working dir */
  final token = args.length > 2 ? args[2] : '';
  if (workDir.isEmpty) {
    stderr.writeln('usage: $kNetWorkerArg <workDir> [token]');
    exit(64);
  }
  final policy = const NetPolicy();
  final inDir = Directory('$workDir/in');
  final outDir = Directory('$workDir/out');
  inDir.createSync(recursive: true);
  outDir.createSync(recursive: true);
  final prefix = 'req-$token-';
  while (true) {
    List<FileSystemEntity> files;
    try {
      files = inDir.listSync().whereType<File>().toList();
    } catch (_) {
      files = const [];
    }
    for (final f in files) {
      try {
        final name = f.path.split(RegExp(r'[\\/]')).last;
        /* only the requests of this session are read ( lot 191 ) */
        if (!name.startsWith(prefix)) {
          f.deleteSync();
          continue;
        }
        final id = int.tryParse(name.substring(prefix.length, name.length - 5));
        final r = parseResponse(f.readAsStringSync());
        f.deleteSync();
        if (r == null || id == null || r['token'] != token) continue;
        Map<String, dynamic> res;
        final cmd = r['cmd'];
        if (cmd == 'ping') {
          res = {'ok': true, 'pong': true};
        } else if (cmd == 'httpget') {
          final url = r['url'];
          if (url is! String) {
            res = {'ok': false, 'error': 'no url'};
          } else {
            final h = r['headers'];
            res = await _httpGet(
                url,
                h is Map
                    ? h.map((k, v) => MapEntry('$k', '$v'))
                    : null,
                policy);
          }
        } else {
          res = {'ok': false, 'error': 'unknown cmd'};
        }
        res['id'] = id;
        res['token'] = token;
        File('$workDir/out/${responseFileName(token, id)}')
            .writeAsStringSync(encodeRequest(res));
      } catch (_) {
        /* a half written request waits the next pass */
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

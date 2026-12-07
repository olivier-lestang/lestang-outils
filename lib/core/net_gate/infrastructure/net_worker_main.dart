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
   The lot 273 gives the child its voice: the design log stays
   out of reach inside the sandbox, the milestones of the child
   travel through its working folder and the client relays them
   at its death.
   The lot 274 widens the voice: every request and every
   answer of the loop travel the same road, the last line
   names the work in flight when a silent death strikes.
   SPDX-License-Identifier: MIT. */
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../design_log.dart' show designDebugLog;
import '../../file_channel/file_channel.dart';
import '../../launch_modes.dart' show kNetWorkerArg;
import '../domain/net_policy.dart';

/* lot 210: the width of one pass: the requests of a pass answer in
   waves of [kNetPassWidth] parallel calls, the weather screen reads
   its nine cities at once and the sequential await of the old loop
   chained them ( ~7 s for a refresh, and one dns lookup and one tls
   handshake per city on top of it ) */
const int kNetPassWidth = 8;

/// The waves of one pass ( lot 210 ): the requests answer in groups
/// of [kNetPassWidth], the tail keeps its own shorter wave. Pure and
/// tested: the loop of the worker slices the files of its pass with
/// it, the order inside a wave never matters ( every answer carries
/// its id ).
List<List<File>> netPassWaves(List<File> files) {
  final waves = <List<File>>[];
  for (var i = 0; i < files.length; i += kNetPassWidth) {
    waves.add(files.sublist(
        i, i + kNetPassWidth > files.length ? files.length : i + kNetPassWidth));
  }
  return waves;
}

/// One HTTP answer as a JSON map for the parent process.
Map<String, dynamic> _responseToMap(HttpClientResponse res, Uint8List body,
    String finalUrl, bool truncated) {
  return {
    'ok': true,
    'status': res.statusCode,
    'body': base64Encode(body),
    'contentType': res.headers.value(HttpHeaders.contentTypeHeader),
    'finalUrl': finalUrl,
    /* lot 257: a windowed answer says so, the client tells the gate */
    if (truncated) 'truncated': true,
  };
}

/// Fetches [url] with the policy re-checked at every step, returns
/// the response map or an error map. The [client] belongs to the
/// loop of the worker ( lot 210 ): its keep-alive pool carries the
/// dns lookup and the tls handshake of a whole refresh, the client
/// per call of the lot 195 paid them again for every city.
Future<Map<String, dynamic>> _httpGet(
  String url, {
  Map<String, String>? headers,
  required NetPolicy policy,
  required HttpClient client,
  int? maxBytes,
  bool truncated = false,
  bool anyStatus = false,
}) async {
  /* lot 257: the per-call cap tightens the policy, the window stops
     the stream at the cap instead of refusing the answer */
  final cap = maxBytes ?? policy.maxBytes;
  var current = url;
  var redirects = 0;
  try {
    while (true) {
      final v = policy.checkUrl(current);
      if (v != NetVerdict.allowed) {
        return {'ok': false, 'error': 'url refused ($v): $current'};
      }
      final req = await client.getUrl(Uri.parse(current)).timeout(policy.timeout);
      /* lot 277: the client of dart:io walks the redirects by
         itself, the manual loop below never sees one and the
         final url of the answer stays the first url of the call:
         the hops walk here, the icon ladder of the harvest
         reads the page the call really landed on */
      req.followRedirects = false;
      if (headers != null) {
        headers.forEach((k, val) => req.headers.set(k, val));
      }
      final res = await req.close().timeout(policy.timeout);
      if (res.isRedirect) {
        /* lot 277: the hops walk in the worker ( the design of
           lot 195, the direct transport already walks them ),
           too many of them refuse like over there */
        if (redirects >= policy.maxRedirects) {
          await res.drain<void>();
          return {'ok': false, 'error': 'too many redirects: $url'};
        }
        final loc = res.headers.value(HttpHeaders.locationHeader);
        await res.drain<void>();
        if (loc == null) return {'ok': false, 'error': 'redirect without location'};
        current = Uri.parse(current).resolve(loc).toString();
        redirects++;
        continue;
      }
      final chunks = <int>[];
      var total = 0;
      var over = false;
      await for (final c in res.timeout(policy.timeout)) {
        total += c.length;
        if (total > cap) {
          /* lot 257: a windowed call keeps its cap and closes the
             stream, the download stops there */
          if (!truncated) {
            return {'ok': false, 'error': 'body over $cap bytes'};
          }
          over = true;
          chunks.addAll(c.sublist(0, c.length - (total - cap)));
          break;
        }
        chunks.addAll(c);
      }
      if (over) {
        /* a windowed answer stops inside its window: the head is
           the answer, the status stays honest */
        /* lot 271: a windowed wall answers its head when the caller
           asks for it, the gate decides the verdict at its end */
        if (!anyStatus &&
            (res.statusCode < 200 || res.statusCode >= 300)) {
          return {'ok': false, 'error': 'answer refused (${res.statusCode})'};
        }
        return _responseToMap(res, Uint8List.fromList(chunks), current, true);
      }
      final map =
          _responseToMap(res, Uint8List.fromList(chunks), current, false);
      /* lot 271: the body of a wall travels when the caller asks
         for it, the gate keeps its strict verdict elsewhere */
      if (!anyStatus && !policy.responseAllowed(res.statusCode, total)) {
        return {'ok': false, 'error': 'answer refused (${res.statusCode}, $total bytes)'};
      }
      return map;
    }
  } catch (e) {
    /* lot 272: the transport itself failed ( a timeout, a
       socket ), the error map wears its flag, the caller
       keeps the chance of its host */
    return {'ok': false, 'error': '$e', 'infra': true};
  }
}

/* lot 274: the voice of the loop itself: every request and its
   answer travel to the working folder with their hour, the
   client relays them at the death and the last line names the
   work in flight ( the milestones of the lot 273 never named
   one ) */
void _say(String workDir, String line) {
  try {
    File('$workDir/worker-dart.log').writeAsStringSync(
        '${DateTime.now().toString().substring(11, 23)} $line\n',
        mode: FileMode.append);
  } catch (_) {
    /* the voice never blocks the work */
  }
}

/* lot 274: the first line of an error, short enough for a
   log */
String _firstLine(Object? e) {
  final s = '$e'.split('\n').first.trim();
  return s.length > 60 ? '${s.substring(0, 57)}...' : s;
}

/* lot 210: one request of a wave: the file dies in its own handler,
   the answer lands in out/ with its id, a half written request
   waits the next pass; the handler never throws, a wave of
   Future.wait always completes */
Future<void> _answerOne(File f, String workDir, String prefix, String token,
    NetPolicy policy, HttpClient client) async {
  try {
    final name = f.path.split(RegExp(r'[\\/]')).last;
    /* only the requests of this session are read ( lot 191 ) */
    if (!name.startsWith(prefix)) {
      f.deleteSync();
      return;
    }
    final id = int.tryParse(name.substring(prefix.length, name.length - 5));
    final r = parseResponse(f.readAsStringSync());
    f.deleteSync();
    if (r == null || id == null || r['token'] != token) return;
    Map<String, dynamic> res;
    final cmd = r['cmd'];
    if (cmd == 'ping') {
      res = {'ok': true, 'pong': true};
    } else if (cmd == 'httpget') {
      final url = r['url'];
      if (url is! String) {
        res = {'ok': false, 'error': 'no url'};
      } else {
        /* lot 274: the request says itself before it walks,
           the last line of the log names the call in flight
           when the silent killer strikes */
        _say(workDir, 'req $id $url');
        final h = r['headers'];
        final mb = r['maxBytes'];
        res = await _httpGet(
          url,
          headers: h is Map
              ? h.map((k, v) => MapEntry('$k', '$v'))
              : null,
          policy: policy,
          client: client,
          maxBytes: mb is int ? mb : null,
          truncated: r['truncated'] == true,
          anyStatus: r['anyStatus'] == true,
        );
      }
    } else {
      res = {'ok': false, 'error': 'unknown cmd'};
    }
    res['id'] = id;
    res['token'] = token;
    File('$workDir/out/${responseFileName(token, id)}')
        .writeAsStringSync(encodeRequest(res));
    /* lot 274: the answer says itself too, a req without
       its res names the call that never came back */
    if (res['ok'] == true) {
      _say(workDir, 'res $id ok ${res['status']}');
    } else {
      _say(workDir, 'res $id err ${_firstLine(res['error'])}');
    }
  } catch (_) {
    /* a half written request waits the next pass */
  }
}

/* lot 272: the loop of the worker wears its guard, an uncaught
   error says its name in the design log then leaves ( the gate
   respawns the child ), a death without a line names the job and
   its memory ceiling */
Future<void> runNetWorker(List<String> args) async {
  await runZonedGuarded(() => _netWorkerLoop(args), (e, s) {
    designDebugLog('net worker: unhandled ($e)');
    /* lot 273: the crash names itself in the working folder too (
       the design log stays unreachable inside the sandbox ), the
       client relays this line at the death of the child */
    try {
      final dir = args.length > 1 ? args[1] : '';
      if (dir.isNotEmpty) {
        File('$dir/worker-dart.log').writeAsStringSync(
            'unhandled ($e)\n',
            mode: FileMode.append);
      }
    } catch (_) {
      /* the milestone never blocks the exit */
    }
    exit(70);
  });
}

/// Reads the requests of the in/ folder, answers in out/, forever.
/// The loop wakes every 20 ms, exits on a stop file, and answers a
/// pass in waves of eight parallel calls ( lot 210 ).
Future<void> _netWorkerLoop(List<String> args) async {
  final workDir = args.isNotEmpty && args.first == kNetWorkerArg && args.length > 1
      ? args[1]
      : '';
  /* lot 191 protocol: the session token comes with the working dir */
  final token = args.length > 2 ? args[2] : '';
  if (workDir.isEmpty) {
    stderr.writeln('usage: $kNetWorkerArg <workDir> [token]');
    exit(64);
  }
  const policy = NetPolicy();
  final inDir = Directory('$workDir/in');
  final outDir = Directory('$workDir/out');
  inDir.createSync(recursive: true);
  outDir.createSync(recursive: true);
  final prefix = 'req-$token-';
  /* lot 272: the boot says itself in the design log, a death
     between the boot line and the next one names the killer (
     the job and its ceiling ), an unhandled error says its name
     before it leaves */
  designDebugLog('net worker: boot ( pid $pid )');
  /* lot 273: the design log stays out of reach inside the sandbox
     ( the child never writes it, the lot 272 lines of the child
     never landed ): the milestone travels by the working folder,
     the client relays it at the death of the child, before the
     folder leaves */
  try {
    File('$workDir/worker-dart.log').writeAsStringSync(
        'boot ( pid $pid )\n',
        mode: FileMode.append);
  } catch (_) {
    /* the milestone never blocks the worker */
  }
  /* lot 210: one client for the life of the worker: its keep-alive
     pool carries the connections of the whole session, the dns
     lookup and the tls handshake of a host are paid once per
     refresh instead of once per city */
  final http = HttpClient()
    ..connectionTimeout = policy.timeout
    ..autoUncompress = true;
  while (true) {
    List<File> files;
    try {
      files = inDir.listSync().whereType<File>().toList();
    } catch (_) {
      files = const [];
    }
    /* lot 210: the requests of one pass answer in waves, the ones
       that land during a wave wait the next pass ( 20 ms ) */
    for (final wave in netPassWaves(files)) {
      await Future.wait([
        for (final f in wave)
          _answerOne(f, workDir, prefix, token, policy, http),
      ]);
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

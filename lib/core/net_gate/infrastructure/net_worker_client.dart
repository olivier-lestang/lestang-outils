/* The client of the confined network worker ( lot 195 ): the app
   spawns the same executable with --net-worker inside the OS sandbox
   with network access ( the profile forCurrent(netAccess: true) ) and
   talks to it through the file channel with a session token ( lot
   191 ), the working folder is locked to the current user before the
   child starts, a watchdog checks the confinement every three
   seconds and kills the child on a violation, a child that simply
   died ( lot 206 ) respawns without an alarm. When the worker cannot
   start the gate falls back to the direct transport. The lot
   273 relays the last words of the child ( the runner writes its
   legs in worker-cpp.log, the Dart of the worker its own in
   worker-dart.log, the sandbox keeps the design log out of reach
   of the child ): the client reads them before the working
   folder leaves, the check carries the commit of the child and
   the curve of the log names the ceiling of the job the day its
   cap kills.
   The lot 274 adds the exit code of the corpse to the death
   line: a native crash wears 0xC0000005, the guard of the
   loop wears 70, and the requests of the child say themselves
   in the same log.
   The lot 275 mends a flag: the death of a transport wears
   its infra mark on every path, a dead worker never poisons
   the memo of a host again.
   The lot 417 stamps the working folder of the worker every minute: a
   client that dies with the app leaves a lestang-net- folder behind,
   and the sweep of the next pool reclaims it.
   SPDX-License-Identifier: MIT. */
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kDebugMode;

import '../../design_log.dart' show designDebugLog;

import '../../file_channel/file_channel.dart';
import '../../launch_modes.dart' show kNetWorkerArg;
import '../../memory.dart';
import '../../os_sandbox/os_sandbox.dart';
import '../../os_sandbox/sandbox_lifecycle.dart';
import '../application/net_gate.dart';

class NetWorkerClient implements NetTransport {
  NetWorkerClient._(this.process, this.workDir, this.token) {
    Directory('$workDir/in').createSync(recursive: true);
    Directory('$workDir/out').createSync(recursive: true);
  }

  final SandboxedProcess process;
  final String workDir;

  /// The session token of the lot 191, rides in every file name and
  /// is validated in every response.
  final String token;
  int _id = 0;
  Timer? _timer;
  Timer? _watchdog;
  /* lot 417: the last stamp written into the working folder, one beat a
     minute, so the sweep of the next pool spares a live worker */
  DateTime? _aliveAt;
  /* lot 206ter: the poll walks with the work, a dead client never
     wakes again */
  bool _fast = false;
  bool _dead = false;
  final Map<int, Completer<Map<String, dynamic>>> _pending = {};

  /// Called when the watchdog sees the child leave its confinement:
  /// the client is already dead, the gate falls back to direct.
  void Function(String message)? onViolation;

  /// Called when the watchdog sees the child die ( lot 206 ): a
  /// dead worker is no escape, the client dies quietly and the
  /// gate respawns, the alarm stays for the true violations.
  void Function()? onDied;

  /* lot 207: a dead client answers at once, no call ever writes
     into the deleted working folder */
  bool get dead => _dead;

  /// Spawns the net worker inside the OS sandbox. Throws when no
  /// confinement is available ( fail closed, lot 191 ): the caller
  /// falls back to the direct transport.
  static Future<NetWorkerClient> start() async {
    /* lot 204: the working folder lives inside the profile folder of
       the confinement container, the only place of the user profile
       the child reaches ( the system temp is not one ); without the
       container the spawn fails closed and the gate falls back to
       the direct transport */
    final basePath = await containerWorkDir() ?? Directory.systemTemp.path;
    final workDir = await Directory(basePath).createTemp('lestang-net-');
    final token = newSessionToken();
    await hardenSandboxDir(workDir.path);
    /* lot 417: the folder wears the stamp of the sweep from its birth ( 14
       lestang-net- folders were still waiting on the machine of the 15/12 ) */
    markSandboxAlive(workDir.path);
    final profile = SandboxProfile.forCurrent(
        workDir: workDir.path, readDirs: const [], netAccess: true);
    final proc = await SandboxedProcess.start(
        profile, Platform.resolvedExecutable, [kNetWorkerArg, workDir.path, token]);
    /* lot 272: the memory ceiling of the job mirrors the rule of
       MakeJob ( the eighth of the ram, 1024-2048 in a debug
       build, 256-1024 in a release ), the line frames the life
       of the child when the log shows a death */
    {
      final total = systemMemory()?.totalBytes ?? 0;
      final eighth = total ~/ (8 * 1024 * 1024);
      final cap = kDebugMode
          ? (eighth < 1024
              ? 1024
              : (eighth > 2048 ? 2048 : eighth))
          : (eighth < 256
              ? 256
              : (eighth > 1024 ? 1024 : eighth));
      designDebugLog('net worker: the job asks its ceiling at '
          '$cap MB ( the machine answers '
          '${total ~/ (1024 * 1024)} MB )');
    }
    final client = NetWorkerClient._(proc, workDir.path, token);
    /* lot 206ter: the poll of the answers walks with the work: fast
       while calls wait, slow once idle */
    client._schedule();
    /* lot 206: the walk shortens to three seconds, a dead child
       comes back before its callers give up */
    client._watchdog = Timer.periodic(
        const Duration(seconds: 3), (_) => client._checkConfined());
    return client;
  }

  /* lot 206ter: the poll of the answers runs at 20 ms only while
     calls wait, it slows to half a second once the last answer
     landed: the empty scan of an idle worker wakes the machine
     twenty five times less often */
  void _schedule() {
    if (_dead) return;
    final wantFast = _pending.isNotEmpty;
    if (_timer != null && wantFast == _fast) return;
    _timer?.cancel();
    _fast = wantFast;
    _timer = Timer.periodic(
        Duration(milliseconds: wantFast ? 20 : 500), (_) => _poll());
  }

  void _poll() {
    final out = Directory('$workDir/out');
    List<File> files;
    try {
      files = out.listSync().whereType<File>().toList();
    } catch (_) {
      return;
    }
    final prefix = 'res-$token-';
    for (final f in files) {
      try {
        final name = f.path.split(RegExp(r'[\\/]')).last;
        if (!name.startsWith(prefix)) {
          f.deleteSync();
          continue;
        }
        final r = parseResponse(f.readAsStringSync());
        f.deleteSync();
        if (r == null || r['token'] != token) continue;
        final id = r['id'];
        if (id is int) {
          final c = _pending.remove(id);
          c?.complete(r);
        }
      } catch (_) {
        /* a half written response waits the next pass */
      }
    }
    /* lot 206ter: the poll walks with the work after every pass */
    _schedule();
  }

  /* lot 205: the AppContainer child keeps the medium integrity of
     its parent ( the lot 204 dropped the low integrity token ),
     the container is the wall, the old integrity rule only guards
     the builds without a container */
  /// Keeps the stamp of the working folder fresh. The watchdog walks every
  /// three seconds, the stamp is written once a minute: the sweep of the
  /// lot 416 reads it, a beat older than thirty minutes is a dead run.
  void _stamp() {
    final at = DateTime.now();
    final last = _aliveAt;
    if (last != null && at.difference(last) < const Duration(minutes: 1)) {
      return;
    }
    _aliveAt = at;
    markSandboxAlive(workDir, at: at);
  }

  Future<void> _checkConfined() async {
    _stamp();
    final pid = process.pid;
    if (pid == null) return; /* spawned through Process.start */
    final r = await checkSpawnedConfined(pid);
    if (r == null) return;
    /* lot 206: a pid the system cannot open is a dead child, not an
       escape: the worker died, the client dies quietly and the gate
       respawns */
    if (r['alive'] != true) {
      onDied?.call();
      /* lot 274: the corpse answers before the handle leaves,
         its exit code rides the check: a native crash wears
         0xC0000005, the guard of the loop 70, the ceiling of
         the job its own number */
      final exit = r['exitCode'];
      await _die(
          exit is int ? 'worker died, exit $exit' : 'worker died');
      return;
    }
    /* lot 273: the commit of the child rides every check, the
       curve of the design log tells the shape of its memory, a
       death right under the ceiling of the job names the cap of
       the lot 268 as the killer */
    final commit = r['commitMb'];
    if (commit is int) {
      designDebugLog('net worker: the child commits $commit MB');
    }
    final inJob = r['inJob'] == true;
    final integrity = r['integrity'] is int ? r['integrity'] as int : 0;
    final appContainer = r['appContainer'];
    if (inJob && (appContainer == true || integrity <= 0x1000)) {
      return;
    }
    onViolation?.call('net worker pid $pid out of confinement '
        '(inJob=$inJob integrity=$integrity appContainer=$appContainer)');
    await _die('sandbox violation');
  }

  Future<void> _die(String error) async {
    /* lot 272: a death says itself in the design log, the boot
       line and this line frame the life of the child */
    designDebugLog('net worker: the client dies ($error)');
    /* lot 273: the last words of the child live in its working
       folder ( the sandbox keeps the design log out of its
       reach, the runner writes its legs in worker-cpp.log, the
       Dart of the worker its own in worker-dart.log ): the
       client reads them before the folder leaves, a death with
       no milestone names a child that never reached its branch */
    var relayed = false;
    const milestones = {
      'worker-cpp.log': 'cpp',
      'worker-dart.log': 'dart',
    };
    milestones.forEach((name, label) {
      try {
        final f = File('$workDir/$name');
        if (!f.existsSync()) return;
        for (final line in f.readAsLinesSync()) {
          if (line.trim().isEmpty) continue;
          relayed = true;
          designDebugLog('net worker ($label): $line');
        }
      } catch (_) {
        /* the relay never blocks the death */
      }
    });
    if (!relayed) {
      designDebugLog('net worker: the child left no milestone, '
          'it died before its branch');
    }
    /* lot 206ter: a dead client never wakes its poll again */
    _dead = true;
    _timer?.cancel();
    _watchdog?.cancel();
    _timer = null;
    _watchdog = null;
    /* lot 207: the pending calls read the true cause of death;
       lot 275: the death of a transport wears its infra flag,
       a dead worker never poisons the memo of a host */
    for (final c in _pending.values) {
      c.complete({'ok': false, 'error': error, 'infra': true});
    }
    _pending.clear();
    await process.kill();
    try {
      Directory(workDir).deleteSync(recursive: true);
    } catch (_) {}
  }

  Future<Map<String, dynamic>> _send(Map<String, dynamic> r) {
    /* lot 207: a dead client completes at once, the caller never
       writes into the deleted working folder */
    if (_dead) {
      /* lot 275: the death of the worker wears its infra flag
         too, the chains never read a dead transport as their
         own verdict, the memo of a host keeps its chance */
      return Future<Map<String, dynamic>>.value(
          const <String, dynamic>{'ok': false, 'error': 'worker died',
            'infra': true});
    }
    final id = ++_id;
    r['id'] = id;
    r['token'] = token;
    final c = Completer<Map<String, dynamic>>();
    _pending[id] = c;
    File('$workDir/in/${requestFileName(token, id)}')
        .writeAsStringSync(encodeRequest(r));
    /* lot 206ter: a call that waits wakes the fast poll at once */
    _schedule();
    return c.future.timeout(const Duration(seconds: 30));
  }

  @override
  Future<NetResponse> get(
    String url, {
    Map<String, String>? headers,
    int? maxBytes,
    bool truncated = false,
    bool anyStatus = false,
  }) async {
    final r = await _send({
      'cmd': 'httpget',
      'url': url,
      'headers': ?headers,
      /* lot 257: the per-call cap and the window ride along, the
         worker tightens its stream and may answer a windowed body */
      'maxBytes': ?maxBytes,
      'truncated': truncated,
      /* lot 271: the walls ride along, the worker hands the body of
         an error page when the caller asks for it */
      'anyStatus': anyStatus,
    });
    if (r['ok'] != true) {
      /* lot 272: the failure of the transport ( a dead worker,
         a timeout ) rides its flag, the verdicts keep their
         silence */
      throw NetException('net worker: ${r['error'] ?? 'failed'}',
          infra: r['infra'] == true);
    }
    final body = r['body'];
    return NetResponse(
      status: r['status'] is int ? r['status'] as int : 0,
      body: body is String ? base64Decode(body) : Uint8List(0),
      contentType: r['contentType'] is String ? r['contentType'] as String : null,
      finalUrl: r['finalUrl'] is String ? r['finalUrl'] as String : url,
      truncated: r['truncated'] == true,
    );
  }

  Future<void> dispose() async {
    if (_timer == null && _watchdog == null) return;
    await _die('worker died');
  }
}

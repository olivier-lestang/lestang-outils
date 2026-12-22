/* The history of the generated passwords ( lot 152 ): the twenty last
   draws of the last seven days stay with the machine. The records
   live in the secure storage of the platform ( flutter_secure_storage ):
   the DPAPI of the Windows account encrypts them on Windows, the
   keychain of Apple on macOS and iOS, the keystore of Google on
   Android, the secret service of the desktop on Linux; nothing
   crosses the network and nothing lies plain on the disk. The pruning
   runs at every write: a record older than seven days leaves, the
   list keeps twenty records at most, the newest last.
   SPDX-License-Identifier: MIT. */
import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:io' show Platform;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// One generated password of the history, with its epoch in
/// milliseconds.
class PasswordRecord {
  final String password;
  final int at;
  const PasswordRecord(this.password, this.at);
}

/* the bounds of the history: twenty records, seven days */
const kPasswordHistoryMax = 20;
const kPasswordHistoryDays = 7;

/* keeps the records of the last seven days alone, twenty at most:
   the pruning runs at every write, the old passwords leave by
   themselves, the newest stay at the end */
/// Prunes a password history to its bounds, [now] in epoch ms.
List<PasswordRecord> prunePasswordHistory(
    List<PasswordRecord> records, int now) {
  final horizon =
      now - kPasswordHistoryDays * 24 * 60 * 60 * 1000;
  final kept = <PasswordRecord>[
    for (final r in records)
      if (r.at >= horizon) r
  ];
  if (kept.length > kPasswordHistoryMax) {
    kept.removeRange(0, kept.length - kPasswordHistoryMax);
  }
  return kept;
}

/* the records travel as one JSON array of [password, epoch] pairs,
   compact and plain to decode */
/// Encodes a password history to its JSON storage form.
String encodePasswordHistory(List<PasswordRecord> records) =>
    jsonEncode([
      for (final r in records) [r.password, r.at]
    ]);

/// Decodes a stored password history, tolerant to a null or a
/// corrupted value: the history starts again empty instead of
/// breaking the screen.
List<PasswordRecord> decodePasswordHistory(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    final out = <PasswordRecord>[];
    for (final e in decoded) {
      if (e is List && e.length == 2 && e[0] is String && e[1] is int) {
        out.add(PasswordRecord(e[0] as String, e[1] as int));
      }
    }
    return out;
  } catch (_) {
    return const [];
  }
}

/* macOS App Sandbox does not expose the Data Protection keychain to
   the runner without a keychain access group. The legacy keychain keeps
   the existing storage readable; no access group is requested. */
FlutterSecureStorage _defaultSecureStorage() {
  if (Platform.isMacOS) {
    return const FlutterSecureStorage(
      mOptions: MacOsOptions(usesDataProtectionKeychain: false),
    );
  }
  return const FlutterSecureStorage();
}

/* the shared store of the app: one key of the secure storage holds
   the whole history, the reads and the writes answer the screen */
class PasswordHistory {
  static const _key = 'password-history';
  final FlutterSecureStorage _store;
  PasswordHistory([FlutterSecureStorage? store])
      : _store = store ?? _defaultSecureStorage();

  /// The stored history, pruned to its bounds.
  Future<List<PasswordRecord>> read() async {
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      return prunePasswordHistory(
          decodePasswordHistory(await _store.read(key: _key)), now);
    } catch (_) {
      /* a storage that refuses to answer keeps its silence, the
         history stays empty rather than breaking the screen */
      return const [];
    }
  }

  /// Adds one password, prunes and writes: the pruning of the seven
  /// days runs here, a draw older than the horizon never comes back.
  Future<List<PasswordRecord>> add(String password) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final records = await read()
      ..add(PasswordRecord(password, now));
    final pruned = prunePasswordHistory(records, now);
    try {
      await _store.write(
          key: _key, value: encodePasswordHistory(pruned));
    } catch (_) {
      /* the write fails, the screen keeps its list anyway */
    }
    return pruned;
  }

  /// Erases the whole history.
  Future<void> clear() async {
    try {
      await _store.delete(key: _key);
    } catch (_) {
      /* the storage keeps its silence */
    }
  }
}

/* the shared store of the app */
final passwordHistory = PasswordHistory();

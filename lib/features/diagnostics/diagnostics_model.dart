/* DiagnosticsModel ( lot 224 ): the pure side of the diagnostics
   dialog of the PDF editor. The dialog hands the user the state
   of the app in one glance: the platform, the display language,
   the sandboxed worker ( running, in-process fallback after the
   give up of the respawns, or stopped ), the recent incidents,
   the open documents and the tail of the security log ( lot 218
   ). The model reads no widget, no engine: the screens build the
   snapshot, the format walks alone and the tests drive it by
   hand. The security log stays bounded by its own rotation, the
   tail reads at most the cap of the file.
   SPDX-License-Identifier: MIT. */

import 'dart:io';

/// The state of the sandboxed worker of the render ( lot 224 ):
/// running inside its confinement, fallen back to the in-process
/// render after the give up of the respawns ( lot 218 ), or
/// stopped between two spawns.
enum WorkerState { running, fallback, stopped }

/// The diagnostics of one moment of the PDF editor: the values
/// the dialog shows. Pure data, the screen builds it and the
/// formatter reads it.
class DiagnosticsSnapshot {
  const DiagnosticsSnapshot({
    required this.platform,
    required this.language,
    required this.workerState,
    this.workerPid,
    this.incidentCount = 0,
    this.documentCount = 0,
    this.logPath,
    this.logLines = const [],
  });

  /// The platform and its version ( Platform.operatingSystem and
  /// its version ).
  final String platform;

  /// The display language of the interface ( Translator.language ).
  final String language;

  /// The state of the sandboxed worker.
  final WorkerState workerState;

  /// The pid of the worker when it runs ( null in the fallback ).
  final int? workerPid;

  /// The incidents of the respawn window ( RespawnPolicy ).
  final int incidentCount;

  /// The documents opened in the organiser.
  final int documentCount;

  /// The path of the security log, null on the platforms without
  /// one ( android ).
  final String? logPath;

  /// The tail of the security log, already bounded.
  final List<String> logLines;
}

/// The last [maxLines] lines of the security log at [path], an
/// empty list when the path answers null ( android, no home ) or
/// the log still wrote nothing. A read that fails stays silent:
/// the diagnostics never break the app ( lot 218 ).
List<String> securityLogTail(String? path, {int maxLines = 50}) {
  if (path == null || maxLines <= 0) return const [];
  try {
    final file = File(path);
    if (!file.existsSync()) return const [];
    final lines = file
        .readAsStringSync()
        .split('\n')
        .where((l) => l.trim().isNotEmpty)
        .toList(growable: false);
    if (lines.length <= maxLines) return lines;
    return lines.sublist(lines.length - maxLines);
  } catch (_) {
    /* a locked or a vanished log answers nothing, never an error */
    return const [];
  }
}

/// The whole snapshot as one block of text: the debug log of the
/// design prints it in the debug runs alone and the copy button of
/// the dialog hands it to the user. [t] translates the labels, the
/// caller owns the language.
String formatDiagnostics(
    DiagnosticsSnapshot s, String Function(String key) t) {
  final state = s.workerState == WorkerState.running
      ? t('pdf-diag-state-active')
      : s.workerState == WorkerState.fallback
          ? t('pdf-diag-state-crashed')
          : t('pdf-diag-state-stopped');
  final pid = s.workerPid == null ? '' : ', pid ${s.workerPid}';
  final b = StringBuffer()
    ..writeln('${t('pdf-diag-platform')}: ${s.platform}')
    ..writeln('${t('pdf-diag-language')}: ${s.language}')
    ..writeln('${t('pdf-diag-worker')}: $state$pid')
    ..writeln('${t('pdf-diag-incidents')}: ${s.incidentCount}')
    ..writeln('${t('pdf-diag-documents')}: ${s.documentCount}')
    ..writeln('${t('pdf-diag-log')}: ${s.logPath ?? '-'}');
  for (final line in s.logLines) {
    b.writeln(line);
  }
  return b.toString();
}

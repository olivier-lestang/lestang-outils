/* The spawn of a detached window of the app ( lot 197, lot 198 ): the
   same executable relaunched with its launch args, a process of its
   own. Lot 197 drags a tab out of the PDF organiser strip with
   --pdf-editor --new-window <file>, a window that never joins the
   editor hand over lock. Lot 198 clicks the editor icon of the main
   app with --pdf-editor, a window that joins it, so a second click
   focuses the window already open. Detached mode in both cases, the
   child survives the window it came from.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../launch_modes.dart' show editorLaunchArgs, editorWindowArgs;

/// True when this platform can spawn a child process of the app:
/// the desktop only, the web and the mobile have none.
bool canSpawnDetachedProcess() =>
    !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

/// Spawns [exe] with [args] as a detached process, returns true when
/// the process started. False on the web and the mobile and when the
/// spawn fails.
Future<bool> spawnDetachedProcess(String exe, List<String> args) async {
  if (!canSpawnDetachedProcess()) return false;
  try {
    await Process.start(exe, args, mode: ProcessStartMode.detached);
    return true;
  } catch (e) {
    /* a spawn that refuses never blocks the caller, but the console
       of the debug run tells why ( lot 204quater: the error path
       stayed silent until the first live run crashed ) */
    debugPrint('spawn of the detached window failed: $e');
    return false;
  }
}

/// Launches a new standalone editor window on [path] ( lot 197 ),
/// returns true when the process started.
Future<bool> spawnDetachedEditorWindow(String exe, String path) async =>
    spawnDetachedProcess(exe, editorWindowArgs(path));

/// Opens the standalone editor window ( lot 198 ): on [path] when the
/// system hands a file over, without a file when the icon of the main
/// app is clicked. Returns true when the process started.
Future<bool> spawnEditorWindow(String exe, String? path) async =>
    spawnDetachedProcess(exe, editorLaunchArgs(path));

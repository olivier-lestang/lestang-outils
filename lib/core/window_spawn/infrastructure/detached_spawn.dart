/* The spawn of a detached window of the app ( lot 197, lot 198,
   lot 213 ): the same executable relaunched with its launch args,
   a process of its own. Lot 197 drags a tab out of the PDF
   organiser strip with --pdf-editor --new-window <file>, a window
   that never joins the editor hand over lock. Lot 198 clicks the
   editor icon of the toolbox with --pdf-editor, a window that
   joins it, so a second click focuses the window already open.
   Lot 213 flips the roles: the editor is the main app ( the
   default launch ), the editor of the toolbox opens the toolbox
   window with --toolbox on the bare executable, the blue identity
   of the main binary. Detached mode in both cases, the child
   survives the window it came from. Lot 212 gives the editor its
   own identity in the shell: on macOS the editor spawn walks the
   launcher bundle of ~/Applications ( the Dock groups by bundle ),
   elsewhere the bare executable answers ( the runner of Windows
   dresses the window itself, the runner of Linux maps the launch
   mode to its .desktop entry ). A provisioning that refuses falls
   back to the bare executable, the window always opens.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../launch_modes.dart'
    show editorLaunchArgs, editorWindowArgs, toolboxLaunchArgs;
import 'editor_launcher.dart' show ensureEditorLauncherBundle;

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
    _spawnEditorProcess(exe, editorWindowArgs(path));

/// Opens the standalone editor window ( lot 198 ): on [path] when the
/// system hands a file over, without a file when the icon of the app
/// is clicked. Returns true when the process started.
Future<bool> spawnEditorWindow(String exe, String? path) async =>
    _spawnEditorProcess(exe, editorLaunchArgs(path));

/// Opens the toolbox window ( lot 213 ): the bare executable with
/// --toolbox, never the editor launcher, so the toolbox keeps the
/// blue identity of the main binary on every desktop. Returns true
/// when the process started.
Future<bool> spawnToolboxWindow(String exe) async =>
    spawnDetachedProcess(exe, toolboxLaunchArgs());

/* lot 212: the editor process rides its own identity in the shell.
   On macOS the Dock groups the windows by bundle, so the editor
   spawn walks the launcher bundle the Dart provisions in
   ~/Applications ( the editor icon of its own ); the other
   platforms keep the bare executable, the identity of the editor
   lives in the runner of Windows and of Linux. A launcher that
   never provisions answers null: the bare executable opens the
   window like before. */
Future<bool> _spawnEditorProcess(String exe, List<String> args) async {
  final String? target = await ensureEditorLauncherBundle(exe);
  return spawnDetachedProcess(target ?? exe, args);
}

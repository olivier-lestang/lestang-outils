/* The spawn of a detached editor window ( lot 197 ): the same
   executable relaunched with --pdf-editor --new-window <file>, a
   process of its own that never joins the editor hand over lock,
   detached so it survives the window the tab came from.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../launch_modes.dart' show editorWindowArgs;

/// Launches a new standalone editor window on [path], returns true
/// when the process started. False on the web and the mobile ( no
/// child process there ) and when the spawn fails.
Future<bool> spawnDetachedEditorWindow(String exe, String path) async {
  if (kIsWeb) return false;
  if (!Platform.isWindows && !Platform.isMacOS && !Platform.isLinux) {
    return false;
  }
  try {
    await Process.start(exe, editorWindowArgs(path),
        mode: ProcessStartMode.detached);
    return true;
  } catch (_) {
    /* a spawn that refuses never blocks the drag */
    return false;
  }
}

/* The design log of the app ( lot 244 ): the decisions of the
   architecture land here in DEBUG runs ( the machine profile, the trims of
   the memory watch, the idle sleep of the pool, the prunes of the sandbox
   folders ): one timestamped line next to the executable, like
   render-debug.log of the render channel. The log tells which lever moved
   when a run misbehaves.
    */
import 'dart:io';

import 'package:flutter/foundation.dart' show kDebugMode;

/// One design decision in the design log.
void designDebugLog(String line) {
  if (!kDebugMode) {
    return;
  }
  try {
    final exe = File(Platform.resolvedExecutable).parent.path;
    File('$exe/design-debug.log').writeAsStringSync(
        '${DateTime.now().toIso8601String()} $line\n',
        mode: FileMode.append);
  } catch (_) {
    /* a read only build folder never breaks the app */
  }
}

/* Lot 493: the death of a confined worker must tell what it was.
   describeExitCode keeps the raw number and adds the name of the
   usual Windows codes, readLogTail reads the end of a log without
   loading the whole file in memory, bundleLogTail points at the
   design log of the bundle, where the confined child writes its
   own markers next to the executable.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

/// The exit code of a worker, raw number and usual name. The codes
/// arrive signed or unsigned depending on the channel: the mask
/// brings both back to the same 32 bits.
String describeExitCode(int code) {
  final u = code & 0xFFFFFFFF;
  const names = <int, String>{
    0xC0000409: 'STATUS_STACK_BUFFER_OVERRUN',
    0xC0000005: 'STATUS_ACCESS_VIOLATION',
    0xE06D7363: 'MSVC C++ exception',
    0xC00000FD: 'STATUS_STACK_OVERFLOW',
    0xC0000017: 'STATUS_NO_MEMORY',
    0xC0000135: 'STATUS_DLL_NOT_FOUND',
    0xC0000142: 'STATUS_DLL_INIT_FAILED',
    0x80000003: 'STATUS_BREAKPOINT',
  };
  final hex = '0x${u.toRadixString(16).toUpperCase().padLeft(8, '0')}';
  final name = names[u];
  return name == null ? 'exit $code ($hex)' : 'exit $code ($hex, $name)';
}

/// The last [maxLines] non empty lines of a log, joined on one line,
/// newest last, shortened to [maxChars] by keeping the most recent.
/// Empty when the file is absent or unreadable: a death never fails
/// because its report cannot be read.
String readLogTail(String path, {int maxLines = 20, int maxChars = 2000}) {
  try {
    final f = File(path);
    if (!f.existsSync()) return '';
    final lines = f
        .readAsLinesSync()
        .where((l) => l.trim().isNotEmpty)
        .toList();
    final from = lines.length > maxLines ? lines.length - maxLines : 0;
    var out = lines.skip(from).join(' | ');
    if (out.length > maxChars) out = out.substring(out.length - maxChars);
    return out;
  } catch (_) {
    return '';
  }
}

/// The tail of the design log of the bundle, the file the confined
/// worker writes its markers in.
String bundleLogTail() {
  final exe = File(Platform.resolvedExecutable).parent.path;
  return readLogTail('$exe/design-debug.log');
}

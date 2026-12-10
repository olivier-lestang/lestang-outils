/* The machine behind the pool of the OCR workers ( lot 341 ):
   the count of the workers answers the machine, never a mood.
   The cores answer through dart:io, the ram answers through the
   operating system itself: GlobalMemoryStatusEx on Windows ( pure
   dart:ffi, the project already rides ffi for onnxruntime ),
   /proc/meminfo on Linux ( a plain file read, the CI runner
   walks it for real ), sysctlbyname on macOS. One session of the
   lot 338a runs ONE intra-op thread and one worker costs about
   384 Mo ( the 31 Mo of the pinned models, the sessions of
   onnxruntime, the runtime of the child, the jpegs of its pages
   ): the rules read the machine, the probe never spawns a
   process, an antivirus never sees a probe.
   SPDX-License-Identifier: MIT. */
import 'dart:ffi' as ffi;
import 'dart:io' show File, Platform;

import 'package:ffi/ffi.dart' show calloc, Utf8;

/// The hard cap of the pool: a ceiling of eight workers costs
/// about 3 Go of ram and eight cores, a machine that carries more
/// gains little anyway ( the render line of the walk feeds the
/// pool at the speed of one worker ).
const int kOcrPoolHardCap = 8;

/// The honest cost of one OCR worker: the 31 Mo of the pinned
/// models, the sessions of onnxruntime, the runtime of the child
/// process and the jpeg of the page it chews.
const int kOcrWorkerMemoryMb = 384;

/// The ram the pool never touches: the editor, its render worker
/// and the machine of Olivier keep their gigabyte.
const int kOcrPoolMemoryReserveMb = 1024;

bool _probed = false;
int? _probeAnswer;

/// The ram of the machine in Mo, null when the probe refuses (
/// the pool then walks the cores alone ). The answer stays
/// CACHED for the session: the ram of a desktop never moves
/// under the app.
int? systemMemoryMb() {
  if (_probed) return _probeAnswer;
  _probed = true;
  if (Platform.isWindows) {
    _probeAnswer = _memoryMbWindows();
  } else if (Platform.isLinux) {
    _probeAnswer = _memoryMbLinux();
  } else if (Platform.isMacOS) {
    _probeAnswer = _memoryMbMacos();
  }
  return _probeAnswer;
}

/* The Windows probe: GlobalMemoryStatusEx answers the physical
   ram of the machine, the struct carries its own length ( the
   ABI of the call ) and the answer lands in the second field. */
final class _MemoryStatusEx extends ffi.Struct {
  @ffi.Uint32()
  external int dwLength;

  @ffi.Uint32()
  external int dwMemoryLoad;

  @ffi.Uint64()
  external int totalPhys;

  @ffi.Uint64()
  external int availPhys;

  @ffi.Uint64()
  external int totalPageFile;

  @ffi.Uint64()
  external int availPageFile;

  @ffi.Uint64()
  external int totalVirtual;

  @ffi.Uint64()
  external int availVirtual;

  @ffi.Uint64()
  external int availExtendedVirtual;
}

int? _memoryMbWindows() {
  try {
    final kernel32 = ffi.DynamicLibrary.open('kernel32.dll');
    final globalMemoryStatusEx = kernel32.lookupFunction<
        ffi.Int32 Function(ffi.Pointer<_MemoryStatusEx>),
        int Function(ffi.Pointer<_MemoryStatusEx>)>(
        'GlobalMemoryStatusEx');
    final status = calloc<_MemoryStatusEx>();
    try {
      status.ref.dwLength = ffi.sizeOf<_MemoryStatusEx>();
      if (globalMemoryStatusEx(status) == 0) return null;
      final bytes = status.ref.totalPhys;
      return bytes <= 0 ? null : bytes ~/ 1048576;
    } finally {
      calloc.free(status);
    }
  } catch (_) {
    return null;
  }
}

/* The Linux probe: the first line of /proc/meminfo carries the
   total in kB, a plain file read, the CI runner walks it for
   real. */
int? _memoryMbLinux() {
  try {
    final kb = parseMeminfoKb(File('/proc/meminfo').readAsStringSync());
    return kb == null ? null : kb ~/ 1024;
  } catch (_) {
    return null;
  }
}

/// Reads the MemTotal of the text of /proc/meminfo ( in kB ),
/// null when the line never lands: pure, the tests walk it with
/// a fixture.
int? parseMeminfoKb(String text) {
  for (final line in text.split('\n')) {
    if (!line.startsWith('MemTotal:')) continue;
    final parts = line.split(RegExp(r'\s+'));
    if (parts.length < 2) return null;
    return int.tryParse(parts[1]);
  }
  return null;
}

/* The macOS probe: sysctlbyname answers hw.memsize in bytes,
   the lookup walks the process itself ( libSystem ), no library
   opens, no process spawns. */
int? _memoryMbMacos() {
  try {
    final libc = ffi.DynamicLibrary.process();
    final sysctlbyname = libc.lookupFunction<
        ffi.Int32 Function(ffi.Pointer<ffi.Char>, ffi.Pointer<ffi.Void>,
            ffi.Pointer<ffi.Size>, ffi.Pointer<ffi.Void>, ffi.Size),
        int Function(ffi.Pointer<ffi.Char>, ffi.Pointer<ffi.Void>,
            ffi.Pointer<ffi.Size>, ffi.Pointer<ffi.Void>, int)>(
        'sysctlbyname');
    final name = 'hw.memsize'.toNativeUtf8();
    final out = calloc<ffi.Uint64>();
    final len = calloc<ffi.Size>();
    try {
      len.value = ffi.sizeOf<ffi.Uint64>();
      if (sysctlbyname(name.cast(), out.cast(), len, ffi.nullptr, 0) != 0) {
        return null;
      }
      final bytes = out.value;
      return bytes <= 0 ? null : bytes ~/ 1048576;
    } finally {
      calloc.free(name);
      calloc.free(out);
      calloc.free(len);
    }
  } catch (_) {
    return null;
  }
}

/// The count of workers the machine carries ( lot 341 ): one
/// session runs one intra-op thread ( lot 338a ), so one worker
/// costs about ONE core of inference, the cores halve
/// themselves ( the logical cores of a hyperthreaded machine
/// never double the inference ), two cores stay for the editor,
/// the render worker and the raster line. The ram caps the
/// count: the pool never touches the reserved gigabyte and
/// every worker eats its slice. [cores] and [memoryMb] answer
/// the tests, the machine answers otherwise.
int ocrPoolCeiling({int? cores, int? memoryMb}) {
  final c = cores ?? Platform.numberOfProcessors;
  final m = memoryMb ?? systemMemoryMb();
  var n = c <= 2 ? 1 : c ~/ 2;
  if (m != null) {
    final spare = m - kOcrPoolMemoryReserveMb;
    final byRam = spare < kOcrWorkerMemoryMb
        ? 1
        : spare ~/ kOcrWorkerMemoryMb;
    if (byRam < n) n = byRam;
  }
  if (n < 1) n = 1;
  if (n > kOcrPoolHardCap) n = kOcrPoolHardCap;
  return n;
}

/* The memory of the machine: the free and the total physical RAM of
   the user, read through the Win32 API on Windows ( GlobalMemoryStatusEx
   of kernel32, the same FFI road as the resident memory of the status
   bar ) and through /proc/meminfo on Linux, null where the platform
   keeps silent. The policy of the caches reads it: a machine pressed
   for memory gives up the idle caches sooner than a comfortable one.
    */
import 'dart:ffi' as ffi;
import 'dart:io' show File, Platform;

import 'package:flutter/foundation.dart' show ChangeNotifier;

/// The physical memory of the machine, null when the platform does
/// not tell: the web target and the exotic systems stay without a
/// policy, the default delay answers there.
class SystemMemory {
  /// The total physical RAM, in bytes.
  final int totalBytes;
  /// The RAM still available, in bytes.
  final int availableBytes;
  /// A snapshot of the two counters.
  const SystemMemory(this.totalBytes, this.availableBytes);
  /// The share of the memory in use, 0 to 1.
  double get load =>
      totalBytes <= 0 ? 0 : 1 - availableBytes / totalBytes;
}

/* MEMORYSTATUSEX of the Win32 API: the length first, then the load
   between 0 and 100, then the physical memory */
final class _MemoryStatusEx extends ffi.Struct {
  @ffi.Uint32()
  external int dwLength;
  @ffi.Uint32()
  external int dwMemoryLoad;
  @ffi.Uint64()
  external int ullTotalPhys;
  @ffi.Uint64()
  external int ullAvailPhys;
  @ffi.Uint64()
  external int ullTotalPageFile;
  @ffi.Uint64()
  external int ullAvailPageFile;
  @ffi.Uint64()
  external int ullTotalVirtual;
  @ffi.Uint64()
  external int ullAvailVirtual;
  @ffi.Uint64()
  external int ullAvailExtendedVirtual;
}

SystemMemory? _windowsMemory() {
  final kernel32 = ffi.DynamicLibrary.open('Kernel32.dll');
  final msvcrt = ffi.DynamicLibrary.open('msvcrt.dll');
  /* lot 495: resolve every entry BEFORE the allocation, then release
     the structure in finally even when a lookup or the API call fails */
  final allocate = msvcrt.lookupFunction<
      ffi.Pointer<ffi.Void> Function(ffi.IntPtr),
      ffi.Pointer<ffi.Void> Function(int)>('malloc');
  final free = msvcrt.lookupFunction<
      ffi.Void Function(ffi.Pointer<ffi.Void>),
      void Function(ffi.Pointer<ffi.Void>)>('free');
  final globalMemoryStatusEx = kernel32.lookupFunction<
      ffi.Int32 Function(ffi.Pointer<_MemoryStatusEx>),
      int Function(ffi.Pointer<_MemoryStatusEx>)>('GlobalMemoryStatusEx');
  final status = allocate(ffi.sizeOf<_MemoryStatusEx>())
      .cast<_MemoryStatusEx>();
  if (status == ffi.nullptr) return null;
  try {
    status.ref.dwLength = ffi.sizeOf<_MemoryStatusEx>();
    if (globalMemoryStatusEx(status) == 0) return null;
    return SystemMemory(
        status.ref.ullTotalPhys, status.ref.ullAvailPhys);
  } finally {
    free(status.cast());
  }
}

/* /proc/meminfo of Linux: MemTotal and MemAvailable, the honest free
   memory, the buffers and the page cache of the kernel count as
   available, they leave at the first need */
SystemMemory? _linuxMemory() {
  final values = <String, int>{};
  for (final line in File('/proc/meminfo').readAsLinesSync()) {
    final k = line.indexOf(':');
    if (k < 0) continue;
    final v = int.tryParse(line
        .substring(k + 1)
        .trim()
        .split(' ')
        .first);
    if (v != null) values[line.substring(0, k)] = v * 1024;
  }
  final total = values['MemTotal'], avail = values['MemAvailable'];
  if (total == null || avail == null) return null;
  return SystemMemory(total, avail);
}

/// The physical memory of the machine, null where nobody answers;
/// never throws.
SystemMemory? systemMemory() {
  try {
    if (Platform.isWindows) return _windowsMemory();
    if (Platform.isLinux) return _linuxMemory();
  } catch (_) {
    /* the platform keeps its memory silent */
  }
  return null;
}

/// The idle delay of the caches: the screen the user left keeps its
/// decoded data for this long, then the trim keeps the active screen
/// alone. Thirty minutes on a machine that breathes, the machines
/// pressed for memory let go sooner, a gigabyte of free RAM is the
/// floor of the desktop today.
Duration idleCacheDelay(SystemMemory? m) {
  final avail = m?.availableBytes;
  if (avail == null) return const Duration(minutes: 30);
  if (avail < 1024 * 1024 * 1024) return const Duration(minutes: 10);
  if (avail < 4 * 1024 * 1024 * 1024) {
    return const Duration(minutes: 20);
  }
  return const Duration(minutes: 30);
}

/// The floor of the emergency trim: under one free gigabyte the
/// machine loses its idle caches at once, whatever the delay ( lot
/// 141 ); a gigabyte of free RAM is the floor of the desktop today.
const int memoryLowFloor = 1024 * 1024 * 1024;

/// True when the machine keeps less than a gigabyte free.
bool memoryLow(SystemMemory? m) =>
    m != null && m.availableBytes < memoryLowFloor;

/// The memory state of the application, shared from the root down
/// through [AppScope]: the main window refreshes it every five
/// seconds, the status bar and the memory panel of the information
/// screen listen to it, and the trim of the idle caches goes through
/// [trimIdle] instead of a global hook. The emergency trim ( under
/// one free gigabyte ) fires here at most once a minute.
class MemoryController extends ChangeNotifier {
  SystemMemory? _memory;
  DateTime _lastEmergency = DateTime.fromMillisecondsSinceEpoch(0);

  /// How many times the idle trim ran; the main window restarts its
  /// idle timer when this counter moves.
  int trims = 0;

  /// The last reading of the machine, null where the platform keeps
  /// silent.
  SystemMemory? get memory => _memory;

  /// The door of the idle trim, installed by the main window: the
  /// information screen presses the same button.
  void Function()? onTrimIdle;

  /// Reads the machine again and notifies the listeners; under the
  /// emergency floor the idle caches go at once ( lot 141 ), at most
  /// once a minute.
  void refresh() {
    final m = systemMemory();
    if (m == null) return;
    _memory = m;
    notifyListeners();
    if (!memoryLow(m)) return;
    if (DateTime.now().difference(_lastEmergency) <
        const Duration(minutes: 1)) {
      return;
    }
    _lastEmergency = DateTime.now();
    trimIdle();
  }

  /// Runs the installed trim now and notifies the listeners.
  void trimIdle() {
    trims++;
    onTrimIdle?.call();
    notifyListeners();
  }
}

/// The label of a memory in the bar: whole mebibytes under a
/// mebibyte-thousand, gibibytes with one digit above.
String memoryLabel(int bytes) {
  const mib = 1024 * 1024;
  if (bytes < 1024 * mib) return '${(bytes / mib).round()} Mo';
  return '${(bytes / (1024 * mib)).toStringAsFixed(1)} Go';
}

/* PROCESS_MEMORY_COUNTERS of the Win32 API: cb, page faults, then sizes. */
final class _ProcessMemoryCounters extends ffi.Struct {
  @ffi.Uint32()
  external int cb;
  @ffi.Uint32()
  external int pageFaultCount;
  @ffi.IntPtr()
  external int peakWorkingSetSize;
  @ffi.IntPtr()
  external int workingSetSize;
  @ffi.IntPtr()
  external int quotaPeakPagedPoolUsage;
  @ffi.IntPtr()
  external int quotaPagedPoolUsage;
  @ffi.IntPtr()
  external int quotaPeakNonPagedPoolUsage;
  @ffi.IntPtr()
  external int quotaNonPagedPoolUsage;
  @ffi.IntPtr()
  external int pagefileUsage;
  @ffi.IntPtr()
  external int peakPagefileUsage;
}

/* Working set of this process on Windows: the Windows front end of Flutter
   does not expose dart:developer's ProcessInfo, so psapi is called. */
int _windowsRss() {
  final msvcrt = ffi.DynamicLibrary.open('msvcrt.dll');
  final allocate = msvcrt.lookupFunction<
      ffi.Pointer<ffi.Void> Function(ffi.IntPtr),
      ffi.Pointer<ffi.Void> Function(int)>('malloc');
  final free = msvcrt.lookupFunction<
      ffi.Void Function(ffi.Pointer<ffi.Void>),
      void Function(ffi.Pointer<ffi.Void>)>('free');
  final getCurrentProcess = ffi.DynamicLibrary.open('Kernel32.dll')
      .lookupFunction<ffi.Pointer<ffi.Void> Function(),
          ffi.Pointer<ffi.Void> Function()>('GetCurrentProcess');
  final getInfo = ffi.DynamicLibrary.open('Psapi.dll').lookupFunction<
      ffi.Int32 Function(ffi.Pointer<ffi.Void>,
          ffi.Pointer<_ProcessMemoryCounters>, ffi.Uint32),
      int Function(ffi.Pointer<ffi.Void>, ffi.Pointer<_ProcessMemoryCounters>,
          int)>('GetProcessMemoryInfo');
  final p = allocate(ffi.sizeOf<_ProcessMemoryCounters>())
      .cast<_ProcessMemoryCounters>();
  if (p == ffi.nullptr) return 0;
  try {
    p.ref.cb = ffi.sizeOf<_ProcessMemoryCounters>();
    if (getInfo(getCurrentProcess(), p, p.ref.cb) == 0) return 0;
    return p.ref.workingSetSize;
  } finally {
    free(p.cast());
  }
}

/* FILETIME of the Win32 process timer. The benchmark uses the same
   process CPU counter as the operating system, not wall-clock time. */
final class _FileTime extends ffi.Struct {
  @ffi.Uint32()
  external int dwLowDateTime;
  @ffi.Uint32()
  external int dwHighDateTime;
}

int _windowsCpuTimeMs() {
  final kernel32 = ffi.DynamicLibrary.open('Kernel32.dll');
  final getCurrentProcess = kernel32.lookupFunction<
      ffi.Pointer<ffi.Void> Function(), ffi.Pointer<ffi.Void> Function()>(
      'GetCurrentProcess');
  final getProcessTimes = kernel32.lookupFunction<
      ffi.Int32 Function(ffi.Pointer<ffi.Void>, ffi.Pointer<_FileTime>,
          ffi.Pointer<_FileTime>, ffi.Pointer<_FileTime>, ffi.Pointer<_FileTime>),
      int Function(ffi.Pointer<ffi.Void>, ffi.Pointer<_FileTime>,
          ffi.Pointer<_FileTime>, ffi.Pointer<_FileTime>,
          ffi.Pointer<_FileTime>)>('GetProcessTimes');
  final msvcrt = ffi.DynamicLibrary.open('msvcrt.dll');
  final allocate = msvcrt.lookupFunction<
      ffi.Pointer<ffi.Void> Function(ffi.IntPtr),
      ffi.Pointer<ffi.Void> Function(int)>('malloc');
  final free = msvcrt.lookupFunction<
      ffi.Void Function(ffi.Pointer<ffi.Void>),
      void Function(ffi.Pointer<ffi.Void>)>('free');
  final bytes = allocate(4 * ffi.sizeOf<_FileTime>());
  if (bytes == ffi.nullptr) return 0;
  try {
    final creation = bytes.cast<_FileTime>();
    final exit = ffi.Pointer<_FileTime>.fromAddress(
        bytes.address + ffi.sizeOf<_FileTime>());
    final kernel = ffi.Pointer<_FileTime>.fromAddress(
        bytes.address + 2 * ffi.sizeOf<_FileTime>());
    final user = ffi.Pointer<_FileTime>.fromAddress(
        bytes.address + 3 * ffi.sizeOf<_FileTime>());
    if (getProcessTimes(getCurrentProcess(), creation, exit, kernel, user) ==
        0) {
      return 0;
    }
    int ticks(_FileTime value) =>
        (value.dwHighDateTime << 32) | value.dwLowDateTime;
    /* FILETIME is 100 ns; 10,000 ticks make one millisecond. */
    return (ticks(kernel.ref) + ticks(user.ref)) ~/ 10000;
  } finally {
    free(bytes);
  }
}

/// CPU time consumed by this process in milliseconds, or 0 when the
/// platform does not expose it. It is a diagnostic counter, never a
/// substitute for the wall-clock latency of an inference.
int processCpuTimeMs() {
  try {
    if (Platform.isWindows) return _windowsCpuTimeMs();
  } catch (_) {
    /* this platform does not expose the process timer */
  }
  return 0;
}

/// The resident memory of this process, in bytes, 0 when the
/// platform does not tell; never throws.
int processRssBytes() {
  try {
    if (Platform.isWindows) {
      return _windowsRss();
    }
    if (Platform.isLinux || Platform.isAndroid) {
      final statm = File('/proc/self/statm').readAsStringSync().split(' ');
      if (statm.length > 1) return int.parse(statm[1]) * 4096;
    }
  } catch (_) {
    /* this platform does not expose its memory */
  }
  return 0;
}

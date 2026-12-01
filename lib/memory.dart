/* The memory of the machine: the free and the total physical RAM of
   the user, read through the Win32 API on Windows ( GlobalMemoryStatusEx
   of kernel32, the same FFI road as the resident memory of the status
   bar ) and through /proc/meminfo on Linux, null where the platform
   keeps silent. The policy of the caches reads it: a machine pressed
   for memory gives up the idle caches sooner than a comfortable one.
   SPDX-License-Identifier: MIT. */
import 'dart:ffi' as ffi;
import 'dart:io' show File, Platform;

/* the physical memory of the machine, null when the platform does
   not tell: the web target and the exotic systems stay without a
   policy, the default delay answers there */
class SystemMemory {
  final int totalBytes;
  final int availableBytes;
  const SystemMemory(this.totalBytes, this.availableBytes);
  /* the share of the memory in use, 0 to 1 */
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
  /* the struct lives in native memory, malloc hands it over like
     the resident memory of the status bar ( Psapi ), the same road */
  final status = msvcrt
      .lookupFunction<
          ffi.Pointer<ffi.Void> Function(ffi.IntPtr),
          ffi.Pointer<ffi.Void> Function(int)>('malloc')(
          ffi.sizeOf<_MemoryStatusEx>())
      .cast<_MemoryStatusEx>();
  status.ref.dwLength = ffi.sizeOf<_MemoryStatusEx>();
  final globalMemoryStatusEx = kernel32.lookupFunction<
      ffi.Int32 Function(ffi.Pointer<_MemoryStatusEx>),
      int Function(ffi.Pointer<_MemoryStatusEx>)>('GlobalMemoryStatusEx');
  SystemMemory? out;
  if (globalMemoryStatusEx(status) != 0) {
    out = SystemMemory(
        status.ref.ullTotalPhys, status.ref.ullAvailPhys);
  }
  msvcrt.lookupFunction<
      ffi.Void Function(ffi.Pointer<ffi.Void>),
      void Function(ffi.Pointer<ffi.Void>)>('free')(status.cast());
  return out;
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

/* the physical memory of the machine, null where nobody answers */
SystemMemory? systemMemory() {
  try {
    if (Platform.isWindows) return _windowsMemory();
    if (Platform.isLinux) return _linuxMemory();
  } catch (_) {
    /* the platform keeps its memory silent */
  }
  return null;
}

/* the idle delay of the caches: the screen the user left keeps its
   decoded data for this long, then the trim keeps the active screen
   alone. Thirty minutes on a machine that breathes, the machines
   pressed for memory let go sooner, a gigabyte of free RAM is the
   floor of the desktop today */
Duration idleCacheDelay(SystemMemory? m) {
  final avail = m?.availableBytes;
  if (avail == null) return const Duration(minutes: 30);
  if (avail < 1024 * 1024 * 1024) return const Duration(minutes: 10);
  if (avail < 4 * 1024 * 1024 * 1024) {
    return const Duration(minutes: 20);
  }
  return const Duration(minutes: 30);
}

/* the floor of the emergency trim: under one free gigabyte the
   machine loses its idle caches at once, whatever the delay ( lot
   141 ); a gigabyte of free RAM is the floor of the desktop today */
const int memoryLowFloor = 1024 * 1024 * 1024;

/* true when the machine keeps less than a gigabyte free */
bool memoryLow(SystemMemory? m) =>
    m != null && m.availableBytes < memoryLowFloor;

/* the trim of the application installs itself here: the watch of the
   main window calls this door every five seconds, the memory panel
   of the information screen presses the same button */
void Function()? memoryTrimHook;

/* the label of a memory in the bar: whole mebibytes under a
   mebibyte-thousand, gibibytes with one digit above */
String memoryLabel(int bytes) {
  const mib = 1024 * 1024;
  if (bytes < 1024 * mib) return '${(bytes / mib).round()} Mo';
  return '${(bytes / (1024 * mib)).toStringAsFixed(1)} Go';
}

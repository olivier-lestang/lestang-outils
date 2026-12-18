// Native handle and mini-dump calls for capture_hang.ps1.
// The caller owns the output path and uses CREATE_NEW, never an overwrite.
// No thread suspension, process termination or WER configuration lives here.
using System;
using System.Runtime.InteropServices;

namespace LestangOcrDiag {
  public static class HangDumpNative {
    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern IntPtr OpenProcess(
      uint desiredAccess, bool inheritHandle, uint processId);

    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern IntPtr CreateFile(
      string fileName, uint desiredAccess, uint shareMode,
      IntPtr securityAttributes, uint creationDisposition,
      uint flagsAndAttributes, IntPtr templateFile);

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool CloseHandle(IntPtr handle);

    [DllImport("dbghelp.dll", SetLastError = true)]
    private static extern bool MiniDumpWriteDump(
      IntPtr process, uint processId, IntPtr file, uint dumpType,
      IntPtr exceptionParam, IntPtr userStreamParam, IntPtr callbackParam);

    public static bool Capture(
      uint processId, string path, uint dumpType, out int error) {
      error = 0;
      IntPtr process = OpenProcess(0x0400 | 0x0010, false, processId);
      if (process == IntPtr.Zero) {
        error = Marshal.GetLastWin32Error();
        return false;
      }
      IntPtr file = IntPtr.Zero;
      try {
        // GENERIC_WRITE, no sharing, CREATE_NEW, FILE_ATTRIBUTE_NORMAL.
        file = CreateFile(
          path, 0x40000000, 0, IntPtr.Zero, 1, 0x80, IntPtr.Zero);
        if (file == new IntPtr(-1)) {
          error = Marshal.GetLastWin32Error();
          return false;
        }
        bool ok = MiniDumpWriteDump(
          process, processId, file, dumpType,
          IntPtr.Zero, IntPtr.Zero, IntPtr.Zero);
        error = ok ? 0 : Marshal.GetLastWin32Error();
        return ok;
      } finally {
        if (file != IntPtr.Zero && file != new IntPtr(-1)) {
          CloseHandle(file);
        }
        CloseHandle(process);
      }
    }
  }
}

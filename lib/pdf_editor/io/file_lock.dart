/* The deny-write handle of an open document ( lot 359 ): the
   OPEN takes the seat, the close of the tab, the close of the
   window and the CRASH of the app release it ( the kernel owns
   that road, a dead process never keeps a lock ). Windows walks
   CreateFileW ( the GENERIC_WRITE seat, the share keeps the READ
   alone: the viewers of the team never wait, the writers and the
   deletes answer a sharing violation while the tab lives ),
   Linux and macOS walk the cooperative flock road. A refused
   acquisition answers null: another writer holds the file, the
   read only badge of the lot 354 answers the stage, the probe of
   the lot 355 walks its polite road.
   SPDX-License-Identifier: MIT. */
import 'dart:async';
import 'dart:ffi' as ffi;
import 'dart:io' show Platform;

import 'package:ffi/ffi.dart';

import 'pdf_view_log.dart';

/// One held deny-write handle. The class never throws: a dead
/// handle, a refused path and an unknown platform answer the same
/// honest null.
class FileWriteLock {
  FileWriteLock._(this.path, this._handle, this._file);

  /// The path the handle guards.
  final String path;

  /* the Windows HANDLE of the CreateFileW road ( -1 when the
     posix branch holds the lock ) */
  final int _handle;

  /* the FILE* of the posix road ( null on Windows ), the fclose
     of the release walks it */
  ffi.Pointer<ffi.Void>? _file;

  bool _released = false;

  /// Takes the deny-write handle of the file, null when the file
  /// refuses it: another writer, a permission, an attribute, a
  /// gone path, a platform the lock never met.
  static FileWriteLock? acquire(String path) {
    try {
      if (Platform.isWindows) return _acquireWindows(path);
      if (Platform.isLinux || Platform.isMacOS) {
        return _acquirePosix(path);
      }
    } catch (_) {
      /* a road that refuses answers null, the editor walks on
         top of it */
      return null;
    }
    return null;
  }

  /// Lot 366: the polite ask of the open and of the save: a
  /// holder that lives a blink ( the antivirus pass on the fresh
  /// read, the preview of the shell dialog, the sync of a cloud
  /// home ) never wears the read only badge at once, the seat
  /// asks again over a breath. The probe keeps its own cadence
  /// after, the honest refusal stays honest.
  static Future<FileWriteLock?> acquirePatiently(String path,
      {int tries = 3,
      Duration pause = const Duration(milliseconds: 250)}) async {
    for (var i = 0; i < tries; i++) {
      final lock = acquire(path);
      if (lock != null) return lock;
      if (i < tries - 1) await Future<void>.delayed(pause);
    }
    return null;
  }

  /// Releases the handle. The close of a Windows handle and the
  /// fclose of the posix road answer the same way, the call
  /// walks twice without a hiccup.
  void release() {
    if (_released) return;
    _released = true;
    try {
      if (Platform.isWindows) {
        if (_handle == -1) return;
        final kernel32 = ffi.DynamicLibrary.open('kernel32.dll');
        final closeHandle = kernel32.lookupFunction<
            ffi.Int32 Function(ffi.IntPtr),
            int Function(int)>('CloseHandle');
        closeHandle(_handle);
      } else {
        final f = _file;
        _file = null;
        if (f == null || f.address == 0) return;
        final libc = ffi.DynamicLibrary.process();
        final fclose = libc.lookupFunction<
            ffi.Int32 Function(ffi.Pointer<ffi.Void>),
            int Function(ffi.Pointer<ffi.Void>)>('fclose');
        fclose(f);
      }
    } catch (_) {
      /* a handle the platform already dropped never breaks the
         close of a tab */
    }
  }

  static FileWriteLock? _acquireWindows(String path) {
    final kernel32 = ffi.DynamicLibrary.open('kernel32.dll');
    /* CreateFileW asks the GENERIC_READ and GENERIC_WRITE seats,
       the share keeps the READ alone: a reader never waits, a
       writer answers a sharing violation while the tab lives */
    final createFileW = kernel32.lookupFunction<
        ffi.IntPtr Function(
            ffi.Pointer<ffi.Uint16>,
            ffi.Uint32,
            ffi.Uint32,
            ffi.Pointer<ffi.Void>,
            ffi.Uint32,
            ffi.Uint32,
            ffi.Pointer<ffi.Void>),
        int Function(
            ffi.Pointer<ffi.Uint16>,
            int,
            int,
            ffi.Pointer<ffi.Void>,
            int,
            int,
            ffi.Pointer<ffi.Void>)>('CreateFileW');
    final name = path.toNativeUtf16();
    try {
      final handle = createFileW(
          name.cast<ffi.Uint16>(),
          /* GENERIC_READ | GENERIC_WRITE */
          0xC0000000,
          /* FILE_SHARE_READ alone */
          0x00000001,
          ffi.nullptr,
          /* OPEN_EXISTING */
          3,
          /* FILE_ATTRIBUTE_NORMAL */
          0x00000080,
          ffi.nullptr);
      /* INVALID_HANDLE_VALUE answers the refusal of the seat.
         Lot 366: the code of the refusal rides the design log (
         GetLastError reads at once, before any other road of the
         machine overwrites it ): 32 names another writer that
         holds the file, 5 names a permission or the read only
         attribute, the badge of the status bar tells its truth */
      if (handle == -1) {
        final err = kernel32.lookupFunction<
            ffi.Uint32 Function(),
            int Function()>('GetLastError');
        pdfViewLog('write lock refused ( err ${err()} )');
        return null;
      }
      return FileWriteLock._(path, handle, null);
    } finally {
      calloc.free(name);
    }
  }

  static FileWriteLock? _acquirePosix(String path) {
    /* the fopen road stays non-variadic: the open( ) of the libc
       answers its flags through a variadic tail, the
       lookupFunction of dart:ffi never rides that road */
    final libc = ffi.DynamicLibrary.process();
    final fopen = libc.lookupFunction<
        ffi.Pointer<ffi.Void> Function(
            ffi.Pointer<ffi.Uint8>, ffi.Pointer<ffi.Uint8>),
        ffi.Pointer<ffi.Void> Function(
            ffi.Pointer<ffi.Uint8>, ffi.Pointer<ffi.Uint8>)>('fopen');
    final fileno = libc.lookupFunction<
        ffi.Int32 Function(ffi.Pointer<ffi.Void>),
        int Function(ffi.Pointer<ffi.Void>)>('fileno');
    final flock = libc.lookupFunction<
        ffi.Int32 Function(ffi.Int32, ffi.Int32),
        int Function(int, int)>('flock');
    final fclose = libc.lookupFunction<
        ffi.Int32 Function(ffi.Pointer<ffi.Void>),
        int Function(ffi.Pointer<ffi.Void>)>('fclose');
    final name = path.toNativeUtf8();
    final mode = 'r+'.toNativeUtf8();
    try {
      /* the r+ mode asks the write seat of the file, a path the
         account does not own answers null */
      final f = fopen(name.cast(), mode.cast());
      if (f.address == 0) return null;
      /* LOCK_EX | LOCK_NB: the exclusive ask answers without
         waiting, a file another flock holds walks null */
      if (flock(fileno(f), 6) != 0) {
        fclose(f);
        return null;
      }
      return FileWriteLock._(path, -1, f);
    } finally {
      calloc.free(name);
      calloc.free(mode);
    }
  }
}

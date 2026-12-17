/* Worker timeouts ( lot 370 ): the pure clock of the requests of the
   confined sandbox worker. The crypt pass ( the open of a protected
   document, the whole-file decrypt ) runs the C++ exports inside the
   worker, and a worker that never answers must not block the app:
   the open rides a longer, size aware timeout and a timeout kills
   the worker for a respawn instead of waiting forever. The parent
   then falls back on the Dart twins ( the native and the Dart cores
   are tested byte for byte on the same vectors, a timeout says the
   process is stuck, not that the file is corrupt ). Pure Dart
   without any engine import, the tests drive the clock by hand.
   SPDX-License-Identifier: MIT. */

/// The timeout of the render requests ( lot 206ter ): a mute worker
/// still gets its seventy seconds.
const Duration kRequestTimeoutDefault = Duration(seconds: 70);

/// The base timeout of the open/crypt requests ( lot 370 ): the C++
/// whole-file pass walks big buffers, seventy seconds is the floor.
const Duration kCryptOpenTimeoutBase = Duration(seconds: 70);

/// One extra second per this many bytes of the document ( lot 464 ):
/// one megabyte buys one second. The lot 370 wrote ten, the speed of an
/// optimised build of a small pass; the clear of a 173 MB AES-GCM
/// document ran past 85 s in a debug build on 17/12 ( the harness of the
/// lot 449 measures 14,4 MB/s in an optimised build, and a debug build
/// with the checked iterators of MSVC walks several times slower ), so the
/// old ceiling killed the worker while it was clearing the very document
/// it was about to open. A ceiling never delays a fast pass: it only stops
/// calling a slow one broken.
const int kCryptOpenBytesPerSecond = 1 * 1024 * 1024;

/// The cap of the open/crypt timeout ( lot 370 ): ten minutes, a bigger
/// document is a broken document, not a slow one.
const Duration kCryptOpenTimeoutCap = Duration(minutes: 10);

/// The timeout of the request [cmd] for a document of [fileBytes]
/// bytes. The open and its crypt ride the size aware clock, every
/// other request keeps the default seventy seconds. Pure.
Duration requestTimeoutOf(String cmd, {int fileBytes = 0}) {
  if (cmd != 'open') return kRequestTimeoutDefault;
  final bytes = fileBytes < 0 ? 0 : fileBytes;
  var seconds =
      kCryptOpenTimeoutBase.inSeconds + bytes ~/ kCryptOpenBytesPerSecond;
  final cap = kCryptOpenTimeoutCap.inSeconds;
  if (seconds > cap) seconds = cap;
  return Duration(seconds: seconds);
}


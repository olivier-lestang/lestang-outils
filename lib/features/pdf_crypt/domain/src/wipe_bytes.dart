import 'dart:typed_data';

/// Zeroes [b] in place ( lot 390 ).
///
/// A password, a file key or a decrypted stream stays in the heap until
/// something writes over it: the collector of the Dart VM only marks the
/// object dead, it never touches its bytes, and a malloc'd block keeps
/// its content for the next allocation of the process. A wipe is the only
/// way to shorten that life. It is not a defence against a paused VM or a
/// heap dump, only against an accidental read of a block nothing owns.
///
/// The write goes through [fillRange] on the very buffer the caller still
/// holds, so the optimizer cannot drop it as a dead store on a local that
/// is never read again.
void wipeBytes(Uint8List b) {
  if (b.isEmpty) return;
  b.fillRange(0, b.length, 0);
}

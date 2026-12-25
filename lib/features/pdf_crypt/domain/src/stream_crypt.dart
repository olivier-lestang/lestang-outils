/* The whole-file and the session routes of the crypt panel: the C++
   core of the runner walks every byte ( pdfc_decrypt_pdf, the
   file-to-file pass, the open session of the lot 411 ), the Dart side
   owns the types and the routing alone. Lot 612: the pure Dart twin of
   the whole-file pass left with the retirement of the Dart
   cryptography, and the debug confrontation of the two passes left
   with it; a core that never resolves refuses the copy outright.
   The answers keep the shape of the lots 367-433: a [DecryptedPdf]
   names its engine, the refusal of the core is final, the bytes of
   the caller go back untouched.
    */
import 'dart:typed_data';

import '../../infrastructure/crypt_primitives_native.dart';
import '../pdf_crypt.dart';

class DecryptedPdf {
  const DecryptedPdf(this.bytes,
      {required this.allStreamsClear, this.engine = 'dart'});
  final Uint8List bytes;
  final bool allStreamsClear;

  /// lot 391: which pass wrote [bytes]. Lot 612 left one answer:
  /// 'native' ( the C++ core answered a clear copy ); a refusal hands
  /// the caller its own bytes back with [allStreamsClear] false, so
  /// the reader never mistakes a hostile file for a clear one. The
  /// 'dart', 'native+dart' and 'dart-after-native-veto' readings of
  /// the lots before left with the Dart twin: a native refusal and a
  /// hostile file never read the same again.
  final String engine;

  @override
  String toString() => 'DecryptedPdf($engine, clear: $allStreamsClear, '
      '${bytes.length} bytes)';
}


/// Writes a decrypted copy of [bytes]: the C++ core of the runner
/// alone ( pdfc_decrypt_pdf, the mandate of Olivier: all the
/// cryptography in C++ ). Lot 612: the Dart twin of the whole-file
/// pass left with the retirement of the Dart cryptography, a process
/// that carries no core refuses the copy outright instead of walking
/// the file a second time in the heap.
DecryptedPdf decryptPdfBytes(
    EncryptInfo e, Uint8List fileKey, Uint8List bytes) {
  final native = nativeDecryptPdf();
  if (native == null) {
    throw StateError(
        'the native crypt core is not available: the decrypted copy is refused');
  }
  final r = native(e.scheme.code, e.lengthBytes, e.encryptMetadata, fileKey,
      bytes);
  if (r == null) {
    /* the refusal of the core is final: the bytes of the caller go
       back untouched, the caller writes no clear copy */
    return DecryptedPdf(bytes, allStreamsClear: false, engine: 'native');
  }
  return DecryptedPdf(r.bytes, allStreamsClear: r.allClear, engine: 'native');
}

/// lot 406: is the C++ core of the runner resolved in THIS process?
/// The whole crypt panel refuses without it ( lot 612: the Dart twin
/// left ), so a symbol that never resolved ( the core not linked, an
/// export renamed ) costs the pass its whole speed budget and nothing
/// says so: the app looks slow, not broken.
/// The render worker logs this once at start, next to `pdfium ready`.
bool nativeCryptResolved() => nativeDecryptPdf() != null;

/// lot 405: the whole-file pass FILE TO FILE, when the native export of the
/// core resolves ( the desktop runner ). The caller hands the path of the
/// ciphertext and the path of the copy it wants: nothing crosses the
/// boundary but the key and the two paths, so a 500 MB scan never sits in
/// the Dart heap and the peak of the pass is two buffers in the core ( the
/// file, the copy ) where [decryptPdfBytes] held four.
/// Null when the symbol is absent ( the CI runner, the web target, a runner
/// built by the lots before ): the caller keeps the bytes pass.
({bool wrote, bool allClear})? Function(
        EncryptInfo e, Uint8List fileKey, String inPath, String outPath)?
    nativePdfFilePass() {
  final f = nativeDecryptPdfFile();
  if (f == null) return null;
  return (EncryptInfo e, Uint8List fileKey, String inPath, String outPath) =>
      f(e.scheme.code, e.lengthBytes, e.encryptMetadata, fileKey, inPath,
          outPath);
}

/// lot 411: an OPEN SESSION of the C++ core, the file key never in Dart.
/// The password of the revision is encoded here ( [passwordBytesFor] ), the
/// core runs the whole check of the lots 369-382 and keeps the key: this
/// side holds a handle, and the two uses the render worker made of a
/// Dart-held key ( the file pass of the lot 405, the /Contents of a
/// signature of the lot 372 ) walk through it.
/// Null when the exports are absent ( the CI runner, the web target, a
/// runner built by the lots before ), when the password opens nothing, or
/// when the core refused the arguments: the caller then refuses the copy ( lot 612 ).
CryptNativeSession? openCryptSession(EncryptInfo e, String pw) {
  try {
    /* lot 390: the bytes of the password are a scratch of THIS entry
       point, zeroed when it answers, the binding's own buffer included */
    return withPasswordScope(() => nativeCryptSessionOpen(
        e.scheme.code, e.r, e.lengthBytes, e.p, e.encryptMetadata, e.u, e.o,
        e.ue, e.oe, e.id0, passwordBytesFor(e, pw)));
  } catch (_) {
    /* a binding that throws reads as an absent symbol: the caller refuses */
    return null;
  }
}

/// lot 432: the session of the lot 411 opened from the FILE KEY the check
/// of the lots 369-382 already derived ( the `fileKey` of the password
/// answer ). The password path walked 2.B a second time for a key the
/// worker already held: on a large document that was a whole second
/// derivation per opening. Null when the key is missing or the exports of
/// the core are absent: the caller falls back to [openCryptSession].
CryptNativeSession? adoptCryptSession(EncryptInfo e, Uint8List? fileKey) {
  if (fileKey == null || fileKey.isEmpty) return null;
  try {
    return nativeCryptSessionAdopt(
        e.scheme.code, e.lengthBytes, e.encryptMetadata, fileKey);
  } catch (_) {
    /* a binding that throws never masks the fallback */
    return null;
  }
}

/// lot 433: the whole document in memory, decrypted by the core with the
/// key of a live session, the ciphertext read by the core. The clear text
/// goes straight to pdfium: no clear copy is written, so the disk never
/// carries the document. Null when the export is absent or the pass
/// refuses it: the caller keeps its file pass and says so in its log.
({Uint8List bytes, bool allClear})? cryptSessionClearBytes(
    CryptNativeSession s, String cipherPath) {
  try {
    return nativeCryptSessionClearBytes(s.handle, cipherPath);
  } catch (_) {
    /* a binding that throws never masks the file pass */
    return null;
  }
}

/// True when the session exports of the core resolve in this process. The
/// render worker says so once at start, next to `crypt native: true`: a
/// runner that carries the passes but not the session ( a build of the lots
/// before ) keeps the key in Dart and the log has to say which one it is.
bool nativeCryptSessionResolved() => nativeCryptSessionAvailable();

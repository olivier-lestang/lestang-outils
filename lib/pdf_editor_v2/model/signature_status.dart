/* Lot 371: the signature status of the open document and the save
   mode it drives, pure. A signed file carries one /ByteRange per
   signature dictionary; the coverage of a signature is complete
   when br[0] == 0 and br[2] + br[3] == the size of the file ( the
   hole between the two segments holds the hex /Contents, that is
   normal, ISO 32000-2 12.8 ). A document answers 'valid' when every
   signature covers the whole file and verifies, 'partial' as soon
   as one covers less or fails, 'none' when it carries no signature.
   And a signed or certified file only accepts INCREMENTAL saves (
   the decision of Olivier, 12/12: append-only, /Prev, a regenerated
   second /ID ): the signature of the original never breaks.
   SPDX-License-Identifier: MIT. */

/// True when the ByteRange [br] covers the whole file of
/// [fileBytes] bytes.
bool byteRangeCoversAll(List<int> br, int fileBytes) =>
    br.length == 4 && br[0] == 0 && br[2] + br[3] == fileBytes;

/// The signature status of a document from its raw signatures (
/// readSignaturesRaw, one map per /ByteRange seat ), the size of the
/// file in bytes and the cryptographic verdicts of the worker ( one
/// bool per signature, PdfSignatureInfo.valid ).
String sigStatusOf(List<Map<String, dynamic>> rawSigs, int fileBytes,
    List<bool> verified) {
  if (rawSigs.isEmpty) return 'none';
  var full = true;
  for (final s in rawSigs) {
    final br = s['byteRange'];
    final nums = br is List
        ? [for (final x in br) x is num ? x.toInt() : 0]
        : const <int>[];
    if (!byteRangeCoversAll(nums, fileBytes)) {
      full = false;
      break;
    }
  }
  var ok = verified.isNotEmpty && verified.length == rawSigs.length;
  for (final v in verified) {
    if (v != true) ok = false;
  }
  return full && ok ? 'valid' : 'partial';
}

/// Lot 371: a signed or certified file only accepts incremental
/// saves ( append-only ), a plain file keeps the complete rewrite
/// of the lot 348.
bool needsIncrementalSave(String sigStatus, bool certified) =>
    sigStatus != 'none' || certified;

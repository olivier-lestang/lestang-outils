/* Lot 337: the integrity of the pinned OCR assets. Every file of
   assets/ocr answers the manifest of
   lib/pdf_editor_v2/ocr/ocr_assets.dart with its exact size and
   its sha256, and every yml dictionary parses to its pinned
   character count. The weights are binaries, they only travel
   through the git of Olivier, the pins say what the engine
   accepts. SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/ocr/ocr_assets.dart';
import 'package:lestang_outils/pdf_editor_v2/ocr/ocr_dict.dart';

void main() {
  test('every pinned OCR file answers with its pins ( lot 337 )',
      () async {
    for (final f in ocrAllPinnedFiles) {
      final file = File(f.asset);
      expect(file.existsSync(), isTrue,
          reason: f.asset + ' is missing, git add assets/ocr');
      final bytes = await file.readAsBytes();
      expect(bytes.length, f.bytes,
          reason: f.asset + ' answers the wrong size');
      expect(sha256.convert(bytes).toString(), f.sha256,
          reason: f.asset + ' answers the wrong sha256');
    }
  });

  test('every OCR dictionary parses to its pinned count ( lot 337 )',
      () async {
    final dicts = <String, int>{
      ocrBaseDictFile.asset: ocrBaseDictChars,
      for (final p in ocrPacks) p.dict.asset: p.dictChars,
    };
    for (final d in dicts.entries) {
      final dict = parseOcrYmlDict(await File(d.key).readAsString());
      expect(dict.length, d.value, reason: d.key);
    }
  });
}

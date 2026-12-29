/* Lot 337: the pinned assets of the OCR, the PP-OCRv6 small
   weights and the script packs around it. Every file of
   assets/ocr answers with its exact size and its sha256 before
   any load: a forged or truncated weight never reaches the
   engine ( the pattern of the lot 282 md5, raised to sha256 ).
    */
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart' show rootBundle;

/// One pinned file of the OCR bundle.
class OcrPinnedFile {
  const OcrPinnedFile(this.asset, this.bytes, this.sha256);

  /// The asset path, rootBundle loads it.
  final String asset;

  /// The exact size in bytes.
  final int bytes;

  /// The sha256 hex the file must answer with.
  final String sha256;
}

/// The detection model of the base bundle.
const ocrDetFile = OcrPinnedFile(
    'assets/ocr/ppocrv6_small_det.onnx',
    9929594, '24c2c15dfb7a62cbd154090c7aa1bd3981d4d6869c1ebb79961fbc76ed4e4e32');

/// The yml config of the detection model, the thresholds of
/// ppocrv6.dart quote it.
const ocrDetConfigFile = OcrPinnedFile(
    'assets/ocr/ppocrv6_small_det.yml',
    885,
    '193f435274bf9f0b5f71a929bbfbcf148282df7e633b34e7c373e8f44741b516');

/// The recognition model of the base bundle, one head for the
/// latin scripts, english, chinese and japanese: 18710 classes,
/// 1 blank + 18708 characters + 1 space.
const ocrBaseRecFile = OcrPinnedFile(
    'assets/ocr/ppocrv6_small_rec.onnx',
    21154056, 'dfa6c7c5bf4908348b90f7aec54e0e0ae95f73f838d237bb958f5cc763dad15a');

/// The yml config of the base recognition model, its
/// character_dict section feeds the decoder.
const ocrBaseDictFile = OcrPinnedFile(
    'assets/ocr/ppocrv6_small_rec.yml',
    150579,
    'ab078671bb49f06228eadccd34f1bb501e157f7a047095ffb943ba81512c77d1');

/// The characters of the base dictionary.
const ocrBaseDictChars = 18708;

/* Lot 613 GPU FP16 opt-in assets. These graphs use FP16 weights and
   computation with FP32 graph inputs and outputs, so the float C ABI stays
   unchanged. They are pinned for the explicit GPU opt-in and the io32
   benchmark, but the default CPU path never loads them. */
const ocrGpuFp16DetFile = OcrPinnedFile(
    'assets/ocr/ppocrv6_small_det_fp16.onnx',
    5030100, '0b37efe352a243627d0193ba45f0fed7a47cfcb65ef3519920e5c3d45d49f9d9');

const ocrGpuFp16RecFile = OcrPinnedFile(
    'assets/ocr/ppocrv6_small_rec_fp16.onnx',
    10620980, '56c80062ca80385f0c0e1ca03e6d703eb9325ea66eb8a01eb8d57faec80253a7');

/* Keep the benchmark names as aliases of the same verified io32 assets. */
const ocrBenchmarkFp16DetFile = ocrGpuFp16DetFile;
const ocrBenchmarkFp16RecFile = ocrGpuFp16RecFile;

/* Lot 617: the io16 diagnostic control assets are gone. The corpus
   of the 28/12 kept io32 as the only FP16 frontier of the engine,
   the _fp16_io16.onnx files left assets/ocr with the other dead
   variants, and no pin may name a file the package no longer
   carries. */

/* Lot 620: the PP-DocLayout-S layout model, the community ONNX
   export m92/pp-doclayout-s-onnx ( Apache-2.0 ), verified for
   parity against the Paddle graph on the 9 pages of PDF Tests:
   identical counts and labels at the 0.3 and 0.5 thresholds, mean
   IoU 0.9999996. Two graph inputs, image and scale_factor, so the
   session walks runMulti of ocr_ort.dart. The native core does the
   geometry, this pin only guarantees the bytes of the model. */
const ocrLayoutFile = OcrPinnedFile(
    'assets/ocr/ppdoclayout_s.onnx',
    4917852,
    '5e1c67a1624fcb6073762f7b0f1950144e21b97e7bb74312b41849c961e8ea96');

/// The official inference config of the layout model: the 480 x 480
/// stretch, the ImageNet normalization and the 23 labels in their
/// order. The native module quotes it, the pin freezes it.
const ocrLayoutConfigFile = OcrPinnedFile(
    'assets/ocr/ppdoclayout_s.yml',
    1579,
    '6f690098c438214c67822239a568f0bc2bbe97a8f02fba93e492d4f2c47523c3');

/// One script pack beyond the base bundle: its own recognition
/// model, its own dictionary, the languages it answers for.
class OcrPack {
  const OcrPack(this.id, this.langs, this.model, this.dict, this.dictChars);

  /// Builds the pack of [id]: the model and the yml config ride
  /// assets/ocr/ with the id in their name.
  OcrPack.raw(String id, List<String> langs, int modelBytes,
      String modelSha, int dictBytes, String dictSha, int dictChars)
      : this(
            id,
            langs,
            OcrPinnedFile('assets/ocr/${id}_rec.onnx',
                modelBytes, modelSha),
            OcrPinnedFile(
                'assets/ocr/${id}_rec.yml', dictBytes, dictSha),
            dictChars);

  /// The pack id, the asset file names derive from it.
  final String id;

  /// The languages the pack covers, the headline codes, the UI
  /// lot pins the full lists.
  final List<String> langs;

  /// The recognition model of the pack.
  final OcrPinnedFile model;

  /// The yml config with the character_dict section.
  final OcrPinnedFile dict;

  /// The characters of the dictionary, the decoder adds the
  /// blank and the trailing space on top.
  final int dictChars;
}

/// The pack of [id] among the pinned ones, null when the id
/// names no pack ( the lot 350: the worker and the dialog ask
/// it, an unknown id answers a refusal, never a silent socle ).
OcrPack? ocrPackNamed(String id) {
  for (final p in ocrPacks) {
    if (p.id == id) return p;
  }
  return null;
}

/// The script packs of the repo, every one walks the same
/// detection model as the base bundle.
final ocrPacks = <OcrPack>[
  OcrPack.raw('korean', ['ko'], 13435372, '9584ae87e400023be3afff77b97ae1a9d04f638cfa572af93d07cdc94b8db826',
      96039,
      'f757fa1c40e99edcf27e9cce879b93eb2a51fa46f5ef39095689b8c37dd75998',
      11945),
  OcrPack.raw('cyrillic', ['ru', 'uk', 'be', 'bg', 'sr', 'mk'], 8065388, 'bee78157d135c1021763f53c93f020ee3c2af370fa9d1e6487d6e33baaef1c33',
      6991,
      '5c76cc91fa98410178a09f498db10050d0ec1634a660053d3005ab7be581f501',
      850),
  OcrPack.raw('arabic', ['ar', 'fa', 'ur', 'ps', 'ku', 'sd'], 8015536, '91a79cbde2900eb4329b14ac7398760b604f49a65eefc4dde2bb0d0483daeac9',
      6165,
      '21368419e6c016c31db55d316d59e11c128e1913e6e6fe10287084710043d3a6',
      747),
  OcrPack.raw('devanagari', ['hi', 'mr', 'ne', 'sa'], 7928900, '2b74c2b479da57e3be0c32a1345f919fd7f5bb3c4e77778fa3e3f78881cda29d',
      5027,
      '9bd172dd26440c8ce94d1cde5d5baea6aefdc7cf3c5c8492e0beedef656d4e54',
      568),
  OcrPack.raw('greek', ['el'], 7825324, 'c711182b824cfd29cda72d6372e5fc3c5500de05d4fbbba56f9566a5f8b4319a',
      3317,
      '17d85b2fe2d2f24cd4ab07bcbc33e0c126859b956ced36e281dc65e2d0c1f0bf',
      354),
  OcrPack.raw('thai', ['th'], 7907604, '03bc95c02a98fa0e713ae4e4e4bd1737dc054f93d7242f017bd02514f59c47a7',
      4667,
      'f6ba7fefc38ca1ff398ddafa75d67d16e0b3757c4e6c833adffee98a981766c9',
      524),
  OcrPack.raw('tamil', ['ta'], 7902280, 'a845c0a0cc62aa3e6b1635de95595f2e1d7d7a5364d595c54b79a6fd47efce2f',
      4579,
      '88a28f5a1bb30cabe38a0985cb5e6619fa4f0c7c78e57a08274674228c5219a6',
      513),
  OcrPack.raw('telugu', ['te'], 7915348, '0a231cbca73023b533968d879426c14dae4329347529bd0cb6087f0269ddd14c',
      4795,
      'acebbe53f1831bf28ddfed75aedf58225d7aa5d09100c1d5a9140a2a53b137ce',
      540),
];

/// Every pinned file of the bundle, the loader and the integrity
/// test walk the list.
List<OcrPinnedFile> get ocrAllPinnedFiles => <OcrPinnedFile>[
      ocrDetFile,
      ocrDetConfigFile,
      ocrBaseRecFile,
      ocrBaseDictFile,
      ocrGpuFp16DetFile,
      ocrGpuFp16RecFile,
      ocrLayoutFile,
      ocrLayoutConfigFile,
      for (final p in ocrPacks) ...[p.model, p.dict],
    ];

/// The sha256 hex of [bytes].
String ocrSha256Of(List<int> bytes) => sha256.convert(bytes).toString();

/// True when the pinned file loads with its exact size and its
/// digest. The walk never throws, a missing file answers false,
/// the engine only starts on true.
Future<bool> ocrAssetVerifies(OcrPinnedFile file) async {
  try {
    final data = await rootBundle.load(file.asset);
    if (data.lengthInBytes != file.bytes) return false;
    final bytes = data.buffer
        .asUint8List(data.offsetInBytes, data.lengthInBytes);
    return ocrSha256Of(bytes) == file.sha256;
  } catch (_) {
    return false;
  }
}

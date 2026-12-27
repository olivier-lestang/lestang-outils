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
    9880512,
    'd73e0058b7a8086bbd57f3d10b8bcd4ff95363f67e06e2762b5e814fe9c9410e');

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
    21159378,
    '5435fd747c9e0efe15a96d0b378d5bd157e9492ed8fd80edf08f30d02fa24634');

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
    4977468,
    'b53dc00c618e9c77d2602b815527d9c4ac74a4916b54971e4da9643bbc8364cc');

const ocrGpuFp16RecFile = OcrPinnedFile(
    'assets/ocr/ppocrv6_small_rec_fp16.onnx',
    10624362,
    '3d994c22285b8dba95d3e92add80191640054e92c316bb04b6b303a562947743');

/* Keep the benchmark names as aliases of the same verified io32 assets. */
const ocrBenchmarkFp16DetFile = ocrGpuFp16DetFile;
const ocrBenchmarkFp16RecFile = ocrGpuFp16RecFile;

/* Lot 613 diagnostic FP16-I/O control assets. These models have FP16
   graph inputs and outputs and are used only by the explicit io16
   benchmark variant. They stay absent from ocrAllPinnedFiles. */
const ocrBenchmarkFp16Io16DetFile = OcrPinnedFile(
    'assets/ocr/ppocrv6_small_det_fp16_io16.onnx',
    4977051,
    'fd712b173d218e00a8b164c2ed3468ddb9a8762a58f4e28f66a3886c7a8274a5');

const ocrBenchmarkFp16Io16RecFile = OcrPinnedFile(
    'assets/ocr/ppocrv6_small_rec_fp16_io16.onnx',
    10624002,
    '2b9174494c1825d853349b9b6da251afbbebe469fdcdbe74addb0b5ca742ba49');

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
  OcrPack.raw('korean', ['ko'], 13418787,
      '92f0b7785e64fc9090106a241cf4c1eb97472824558272751b88a2a4476d3a08',
      96039,
      'f757fa1c40e99edcf27e9cce879b93eb2a51fa46f5ef39095689b8c37dd75998',
      11945),
  OcrPack.raw('cyrillic', ['ru', 'uk', 'be', 'bg', 'sr', 'mk'], 8048799,
      '5371ee1ddaa7983cc62d0818d99e982b6804638c85e4f960d59a574094e172e5',
      6991,
      '5c76cc91fa98410178a09f498db10050d0ec1634a660053d3005ab7be581f501',
      850),
  OcrPack.raw('arabic', ['ar', 'fa', 'ur', 'ps', 'ku', 'sd'], 7998947,
      '799113ebf267fbe742deb99eb36e8d42c9ddc5291ceacf92add41b4d52a59110',
      6165,
      '21368419e6c016c31db55d316d59e11c128e1913e6e6fe10287084710043d3a6',
      747),
  OcrPack.raw('devanagari', ['hi', 'mr', 'ne', 'sa'], 7912311,
      'cb789212ce96c69d3e74728ae4309d179281d68cb3945d0616b67cafab41c986',
      5027,
      '9bd172dd26440c8ce94d1cde5d5baea6aefdc7cf3c5c8492e0beedef656d4e54',
      568),
  OcrPack.raw('greek', ['el'], 7808735,
      '2acf17fcaea2bc81b878e311e6263b8885f48bb03796f75f9f30ed3242bbaa6d',
      3317,
      '17d85b2fe2d2f24cd4ab07bcbc33e0c126859b956ced36e281dc65e2d0c1f0bf',
      354),
  OcrPack.raw('thai', ['th'], 7891015,
      '27618be66018f8598ac0a526a593f9f1cebf794e7eded93428e8fb016e537f5f',
      4667,
      'f6ba7fefc38ca1ff398ddafa75d67d16e0b3757c4e6c833adffee98a981766c9',
      524),
  OcrPack.raw('tamil', ['ta'], 7885691,
      'c6d2b682d2a0ea4cb1fccdba295976f93fd439964d16cdc666cadef531accbee',
      4579,
      '88a28f5a1bb30cabe38a0985cb5e6619fa4f0c7c78e57a08274674228c5219a6',
      513),
  OcrPack.raw('telugu', ['te'], 7898759,
      '8238bfc46d4cffe720ed6706e3842802467343497428693ff2bfb4e6b3caa36b',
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

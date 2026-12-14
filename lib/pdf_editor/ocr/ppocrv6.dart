/* Lot 337: the constants of the PP-OCRv6 small pipeline the OCR
   button of the convert tab walks ( detection + recognition,
   pure Dart around the two ONNX models ). The weights are pinned
   assets since this lot, the detection thresholds answer the
   PostProcess section of ppocrv6_small_det.yml, the ONNX runner
   of the next lot plugs everything in.
   SPDX-License-Identifier: MIT. */

/// The detection model of PP-OCRv6 small, a pinned asset.
const ppocrv6DetAsset = 'assets/ocr/ppocrv6_small_det.onnx';

/// The recognition model of PP-OCRv6 small, a pinned asset.
const ppocrv6RecAsset = 'assets/ocr/ppocrv6_small_rec.onnx';

/// The yml config of the recognition model, its character_dict
/// section feeds the decoder.
const ppocrv6DictAsset = 'assets/ocr/ppocrv6_small_rec.yml';

/// The detection input: the longer side shrinks to this bound,
/// the aspect is kept ( the DetResizeForTest default ). The lot
/// 398 lifts it from 960 to 1568: a 216 dpi A4 page kept its
/// body text at ~12 px in the input and the detector answered
/// three boxes of headlines on the contract annexe.
const ppocrv6DetMaxSide = 1568;

/// The detection input is padded to a multiple of this, the
/// stride of the backbone.
const ppocrv6DetMultiple = 32;

/// The probability threshold of the binarized mask, thresh of
/// the DBPostProcess of the det yml.
const ppocrv6DetThreshold = 0.2;

/// A component answers only when its mean probability reaches
/// this bound, box_thresh of the det yml.
const ppocrv6DetBoxThreshold = 0.45;

/// The boxes grow by this ratio of their area over their
/// perimeter, unclip_ratio of the det yml.
const ppocrv6DetUnclipRatio = 1.4;

/// The components smaller than this side drop out, in pixels.
const ppocrv6DetMinSide = 3;

/// The recognition input: every crop lands on this height, the
/// image_shape of the rec yml.
const ppocrv6RecHeight = 48;

/// The recognition input: the width keeps the aspect up to this
/// bound, the image_shape of the rec yml. The lot 398 keeps the
/// 320 of the yml: the first draft lifted it to 2304 and the CI
/// falsified the wide bet ( a clean arial line of ~1400 px at 48
/// high read "uu mmmmmmm" ), the head only knows the 320/48 ratio
/// of its training. The wide lines answer their words through
/// the splitter of this lot instead.
const ppocrv6RecMaxWidth = 320;

/// A white gap cuts the line crop between two words when its
/// width reaches this ratio of the height of the crop. The crop
/// wears the unclip margin ( around 1.7 times the line height ):
/// a word space of a quarter of an em sits above the bound, the
/// kerning inside a word never reaches it.
const ppocrv6RecGapRatio = 0.12;

/// A pixel counts ink when its darkest channel walks under this
/// bound: the JPEG noise of a gap between two words stays above.
const ppocrv6RecInkThreshold = 160;

/// The ImageNet statistics both models expect, applied in the
/// BGR order of the DecodeImage of the yml configs ( the first
/// channel reads the blue plane ).
const ppocrv6Mean = [0.485, 0.456, 0.406];
const ppocrv6Std = [0.229, 0.224, 0.225];

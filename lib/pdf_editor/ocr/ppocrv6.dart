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
/// bound. The lot 398 lifts it from 320 ( the image_shape of
/// the rec yml ): a 216 dpi line folded to 320 px was squashed
/// three to one and the head read charpie. The export answers a
/// dynamic width, the smoke of the lot 398 walks it wide.
const ppocrv6RecMaxWidth = 2304;

/// The ImageNet statistics both models expect, applied in the
/// BGR order of the DecodeImage of the yml configs ( the first
/// channel reads the blue plane ).
const ppocrv6Mean = [0.485, 0.456, 0.406];
const ppocrv6Std = [0.229, 0.224, 0.225];

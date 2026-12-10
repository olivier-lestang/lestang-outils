/* Lot 335: the constants of the PP-OCRv6 small pipeline the OCR
   button of the convert tab walks ( detection + recognition,
   pure Dart around the two ONNX models ). The weights themselves
   land with the lot 335b ( a binary asset never travels through a
   text push ), until then the engine answers honestly that the
   models are missing. SPDX-License-Identifier: MIT. */

/// The detection model of PP-OCRv6 small, bundled as an asset.
const ppocrv6DetAsset = 'assets/ocr/PP-OCRv6_small_det.onnx';

/// The recognition model of PP-OCRv6 small, bundled as an asset.
const ppocrv6RecAsset = 'assets/ocr/PP-OCRv6_small_rec.onnx';

/// The character dictionary the recognition model was trained
/// with, one character per line, class 0 stays the CTC blank.
const ppocrv6DictAsset = 'assets/ocr/ppocrv6_dict.txt';

/// The detection input: the longer side shrinks to this bound,
/// the aspect is kept.
const ppocrv6DetMaxSide = 960;

/// The detection input is padded to a multiple of this, the
/// stride of the backbone.
const ppocrv6DetMultiple = 32;

/// The probability threshold of the binarized mask.
const ppocrv6DetThreshold = 0.3;

/// A component answers only when its mean probability reaches
/// this bound.
const ppocrv6DetBoxThreshold = 0.6;

/// The boxes grow by this ratio of their area over their
/// perimeter ( the rectangle walk of the Vatti unclip ).
const ppocrv6DetUnclipRatio = 1.5;

/// The components smaller than this side drop out, in pixels.
const ppocrv6DetMinSide = 3;

/// The recognition input: every crop lands on this height.
const ppocrv6RecHeight = 48;

/// The recognition input: the width never walks past this bound.
const ppocrv6RecMaxWidth = 320;

/// The ImageNet statistics both models expect, RGB order.
const ppocrv6Mean = [0.485, 0.456, 0.406];
const ppocrv6Std = [0.229, 0.224, 0.225];

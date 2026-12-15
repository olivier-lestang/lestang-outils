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

/// The recognition frame: the width the head answers, the
/// image_shape of the rec yml. The lot 398 keeps the 320 of the
/// yml: the first draft lifted it to 2304 and the CI falsified
/// the wide bet ( a clean arial line of ~1400 px read
/// "uu mmmmmmm" ), the head answers the frame of its training.
/// The crop lands at its natural ratio inside the frame and the
/// rest pads white, the wide lines answer their words through
/// the splitter of this lot.
const ppocrv6RecMaxWidth = 320;

/// A white gap cuts the line crop between two words when its
/// width reaches this ratio of the height of the GLYPH BAND of
/// the crop ( the inked rows, not the padded height ). The CI
/// dumps of the lot 398 tuned it: the letter gaps of arial48 at
/// 48 px reach 8 px, its word space walks at 12, the band
/// answers 55, the bound lands at 10, the margin holds on both
/// sides for the body text of the real scans too.
const ppocrv6RecGapRatio = 0.18;

/// A pixel counts ink when its darkest channel walks under this
/// bound: the JPEG noise of a gap between two words stays above.
const ppocrv6RecInkThreshold = 160;


/// The words of a line crop pack into recognition chunks of at
/// most this ratio of the glyph band wide, so a chunk keeps an
/// aspect under the 320/48 frame of the head ( 6.67 ). The lot 399:
/// a lone digit group of aspect ~2 read as quotes at score 1.0 while
/// the letters of the same crop read fine, the chunks keep the
/// multi-word shape of the training snippets.
const ppocrv6RecChunkRatio = 5.5;

/// The ImageNet statistics of the DETECTION head, applied in the
/// BGR order of the DecodeImage of its yml ( the first channel
/// reads the blue plane, the NormalizeImage of the det config ).
///
/// Lot 423: the RECOGNITION head never walks these. Its yml
/// carries a `RecResizeImg` alone, and Paddle's `resize_norm_img`
/// scales `( v / 255 - 0.5 ) / 0.5` there, the -1..1 range of the
/// training. Reading the rec frame through the ImageNet
/// statistics doubled the contrast of every glyph and made the
/// wrong answers MORE confident, not less.
const ppocrv6Mean = [0.485, 0.456, 0.406];
const ppocrv6Std = [0.229, 0.224, 0.225];

/// The scale of the recognition frame: `v / 127.5 - 1`, the same
/// `( v / 255 - 0.5 ) / 0.5` of the `RecResizeImg` of the rec yml
/// ( the native core applies it, the constant stays the contract
/// the tests of the lot 423 read ).
const ppocrv6RecScale = 127.5;

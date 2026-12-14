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
/// 398 lifts the 960 of the lot 337 to 1568: the walk renders at
/// 216 dpi since the lot 397 ( an A4 answers 1785 x 2526 ) and
/// the 960 folded the 11 pt body of the annexe to ~12 px, the
/// detector answered headlines only ( 3 boxes on a full page ).
/// 1568 = 49 x 32, the graph of the yml accepts up to 4000.
const ppocrv6DetMaxSide = 1568;

/// The detection input is padded to a multiple of this, the
/// stride of the backbone.
const ppocrv6DetMultiple = 32;

/// The probability threshold of the binarized mask, thresh of
/// the DBPostProcess of the det yml.
const ppocrv6DetThreshold = 0.2;

/// A chunk answers only when its mean probability reaches this
/// bound, box_thresh of the det yml.
const ppocrv6DetBoxThreshold = 0.45;

/// The boxes grow by this ratio of their area over their
/// perimeter, unclip_ratio of the det yml.
const ppocrv6DetUnclipRatio = 1.4;

/// The components smaller than this side drop out, in pixels.
const ppocrv6DetMinSide = 3;

/// Lot 398: a row of a connected component keeps its band when
/// it holds at least this fraction of the pixels of the fullest
/// row. The rows under the bound cut the bands: a stem or a
/// bleed of the map never glues two text lines into one box.
const ppocrv6DetThinRowRatio = 0.1;

/// Lot 398: a column gap of a band splits its chunks when it
/// reaches this multiple of the height of the band. The columns
/// of an invoice table answer their own boxes, the word spaces
/// of a line never split.
const ppocrv6DetColGapRatio = 2.5;

/// The recognition input: every crop lands on this height, the
/// image_shape of the rec yml.
const ppocrv6RecHeight = 48;

/// The recognition input: the width never walks past this bound.
/// The 320 of the training shape sheared the long lines of the
/// invoices 3.6 to 1, the lot 398 lifts it to 1280: the graph
/// rides a dynamic width ( the crops of the walk already answer
/// every aspect ) and a full line of an A4 at 48 px keeps its
/// ratio.
const ppocrv6RecMaxWidth = 1280;

/// Lot 398: the recognition crop grows by this fraction of the
/// height of its box on every side, clamped to the page. The
/// boxes of the detector cover the shrunk core of the glyphs (
/// the DB training shrinks the text of its ground truth ) and
/// the unclip of the yml regrows them short: a crop edge to edge
/// beheads the ascenders and the head reads charpie. The
/// reference feeds crops that breathe.
const ppocrv6RecPadRatio = 0.35;

/// The ImageNet statistics both models expect, applied in the
/// BGR order of the DecodeImage of the yml configs ( the first
/// channel reads the blue plane ).
const ppocrv6Mean = [0.485, 0.456, 0.406];
const ppocrv6Std = [0.229, 0.224, 0.225];

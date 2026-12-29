/* Lot 402: the native OCR core, the C++ twin of the pure Dart
   pipeline of the lots 335-399. The Dart twins stay the walking
   code of the app until the FFI lot retires them, this core
   answers the audit: the native smoke walks every piece with
   deterministic fakes, the CI compiles and runs it in seconds,
   the slow ONNX smoke leaves the Dart suite. The inference rides
   the two callbacks, the core never links onnxruntime.
    */
#include "pdf_ocr_native.h"
#include "pdf_ocr_checked.h"

#include <algorithm>
#include <chrono>
#include <climits>
#include <cmath>
#include <cstring>
#include <string>
#include <utility>
#include <vector>
#include <cstdio>
#include <exception>

#include "pdf_ocr_native/page_format.h"

using namespace pdfo_checked;

namespace {
#include "pdf_ocr_native/foundation.inc"
}  // namespace
#include "pdf_ocr_native/legacy_exports.inc"
#include "pdf_ocr_native/detection.inc"
#include "pdf_ocr_native/coverage.inc"
#include "pdf_ocr_native/recognition.inc"

/* Lot 512: the JPEG segment walk of the probe.
   SPDX-License-Identifier: MIT. */
#ifndef IMGC_JPEG_SCAN_H
#define IMGC_JPEG_SCAN_H

namespace imgc {

/* Reads the dimensions of the first SOF. Returns 1 and fills w/h, or
   0 when the walk meets no SOF before the bounds. */
int jpegDimensions(const unsigned char* data, int len, int* w, int* h);

/* Measures the bytes that trail the EOI. Returns 1 and fills trailing
   ( the count ) and allZero ( 1 when every trailing byte is padding ),
   or 0 when the stream holds no EOI: the caller raises the NO_EOI
   flag, a re-encode rebuilds a clean file either way. */
int jpegTrailingAfterEoi(const unsigned char* data, int len,
                         int* trailing, int* allZero);

}  // namespace imgc

#endif

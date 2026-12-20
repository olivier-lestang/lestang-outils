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

/* Lot 513: answers the payload of the first segment of the asked
   marker ( 0xE1, 0xE2... ) whose payload starts with signature, or
   null. The payload pointer borrows data, payloadLen answers the
   payload bytes ( the length field included in the walk, excluded of
   the answer ). */
const unsigned char* jpegAppSegment(const unsigned char* data, int len,
                                     int appMarker, const char* signature,
                                     int signatureLen, int* payloadLen);

}  // namespace imgc

#endif

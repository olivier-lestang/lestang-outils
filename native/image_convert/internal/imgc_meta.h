/* Lot 513: the metadata reads of the probe and the pipeline.
   SPDX-License-Identifier: MIT. */
#ifndef IMGC_META_H
#define IMGC_META_H

namespace imgc {

/* The EXIF orientation tag of a JPEG ( 1..8 ), 0 when the file
   carries no EXIF or the tag answers an out-of-range value. The walk
   is bounds-checked, a hostile IFD answers 0, never a read past
   len. */
int jpegExifOrientation(const unsigned char* data, int len);

/* True when a JPEG carries an ICC profile in an APP2 segment. */
bool jpegHasIccProfile(const unsigned char* data, int len);

/* True when a PNG carries an iCCP chunk. */
bool pngHasIccProfile(const unsigned char* data, int len);

}  // namespace imgc

#endif

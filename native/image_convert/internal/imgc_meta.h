/* Lot 513: the metadata reads of the probe and the pipeline.
    */
#ifndef IMGC_META_H
#define IMGC_META_H

#include <string>
#include <vector>

namespace imgc {

/* The metadata a conversion keeps, read from a JPEG source. The ICC
   profile rides the answer so the colors survive the re-encode. The
   rights and description tags of EXIF IFD0 ( ImageDescription 0x010E,
   Artist 0x013B, Copyright 0x8298 ) are kept as text. The EXIF
   resolution ( XResolution 0x011A, YResolution 0x011B,
   ResolutionUnit 0x0128 ) is kept as the fidelity of the source: the
   JFIF density is never read nor rewritten, the EXIF alone carries
   the value. GPS positions, serial numbers, MakerNotes, XMP packets
   and C2PA manifests are never read: they are excluded by
   construction, not filtered after the fact. */
struct ImgcMetadata {
  std::vector<unsigned char> icc;
  std::string description;
  std::string artist;
  std::string copyright;
  unsigned int xNumerator;
  unsigned int xDenominator;
  unsigned int yNumerator;
  unsigned int yDenominator;
  unsigned int resolutionUnit;  /* 2 = inch, 3 = cm, 0 = absent */
  ImgcMetadata()
      : xNumerator(0),
        xDenominator(0),
        yNumerator(0),
        yDenominator(0),
        resolutionUnit(0) {}
  bool hasRights() const {
    return !description.empty() || !artist.empty() || !copyright.empty();
  }
  bool hasResolution() const {
    return xNumerator > 0 && yNumerator > 0 && resolutionUnit != 0;
  }
};

/* Scales the kept EXIF resolution by the resize ratio, in the SOURCE
   unit: output = source * target side / effective source side, rounded
   to the nearest integer and written as N / 1. Without a resize the
   ratio is 1 and the source value is preserved. The physical print
   size stays constant, a half sized image answers half the dpi. */
void scaleMetadataResolution(ImgcMetadata* meta, int targetW, int targetH,
                             int sourceW, int sourceH);

/* Reads the metadata the policy keeps from a JPEG source: the ICC
   profile ( APP2 segments reassembled by sequence number ), the
   rights and description tags of EXIF IFD0 and its resolution. Every
   walk is bounds checked and every count is capped against hostile
   inputs. Returns true when at least one kept block was found. */
bool extractJpegMetadata(const unsigned char* data, int len, ImgcMetadata* out);

/* Builds the APP1 ( rebuilt EXIF carrying the kept tags alone: rights,
   resolution, no orientation tag since the pixels were already
   rotated ) and APP2 ( ICC split into numbered segments ) of the
   policy. */
std::vector<unsigned char> buildJpegMetadataSegments(const ImgcMetadata& meta);

/* Builds the PNG chunks of the same policy: iCCP for the ICC profile,
   pHYs for the EXIF resolution in pixels per metre and eXIf for the
   rebuilt rights and resolution block. The EXIF payload is reused
   from buildJpegMetadataSegments so both routes keep byte-identical
   tags. Returns false when the ICC compression fails. */
bool buildPngMetadataChunks(const ImgcMetadata& meta,
                            std::vector<unsigned char>* out);

/* Inserts policy chunks into an encoded PNG right after IHDR. dst must
   hold pngLen + chunksLen bytes. Answers 0 and the total length, or
   -1 when the answer is not a PNG with a valid IHDR. */
int injectPngMetadata(const unsigned char* png, int pngLen,
                      const unsigned char* chunks, int chunksLen,
                      unsigned char* dst, int* outLen);

/* Inserts policy segments into an encoded JPEG right after SOI and its
   JFIF APP0. dst must hold jpegLen + segmentsLen bytes. Answers 0 and
   the total length, or -1 when the answer is not a JPEG. */
int injectJpegMetadata(const unsigned char* jpeg, int jpegLen,
                       const unsigned char* segments, int segmentsLen,
                       unsigned char* dst, int* outLen);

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

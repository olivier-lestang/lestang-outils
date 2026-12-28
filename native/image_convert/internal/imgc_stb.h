/* Lot 513: the vendored stb surface ( public domain, royalty-free )
   the codecs and the smoke share. The stb symbols never leave
   imgc_stb.cpp: these wrappers own the memory contracts.
    */
#ifndef IMGC_STB_H
#define IMGC_STB_H

#include <vector>

namespace imgc {

/* Decodes any format stb_image answers to packed RGB. Returns false
   when the decoder refuses the bytes. */
bool stbDecodeRgb(const unsigned char* src, int srcLen,
                  std::vector<unsigned char>* out, int* width, int* height);

/* Encodes to a baseline JPEG of the asked quality ( 1..100 ). */
bool stbEncodeJpeg(const unsigned char* rgb, int width, int height,
                   int stride, int quality, std::vector<unsigned char>* out);

/* Encodes to a PNG, miniz answering the DEFLATE stream at level 9. */
bool stbEncodePng(const unsigned char* rgb, int width, int height,
                  int stride, std::vector<unsigned char>* out);

/* Compresses one buffer with the same miniz road, for an iCCP
   chunk. The input is not modified. */
bool stbCompressZlib(const unsigned char* data, int dataLen,
                     std::vector<unsigned char>* out);

}  // namespace imgc

#endif

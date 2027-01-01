/* Bounded native JPEG encoding directly from the C++ BGRA render vector. */
#ifndef LESTANG_NATIVE_PDF_WORKER_PDF_JPEG_ENCODER_H
#define LESTANG_NATIVE_PDF_WORKER_PDF_JPEG_ENCODER_H

#include <cstddef>
#include <string>

namespace lestang::pdf_worker {

bool EncodeBgraMemoryToJpeg(const unsigned char* bgra,
                            std::size_t bgra_bytes,
                            const std::string& output_path, int width,
                            int height, int stride, bool invert, int quality,
                            unsigned long long* encoded_bytes,
                            std::string* error);

int RunPdfJpegEncoderSelfTest();

}  // namespace lestang::pdf_worker

#endif  // LESTANG_NATIVE_PDF_WORKER_PDF_JPEG_ENCODER_H

// Lot 613: executes the native CPU WinML bridge on synthetic tensors.
// This is a probe only; it does not change the OCR application path.
#include "pdf_ocr_winml.h"

#include <filesystem>
#include <fstream>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <string>
#include <vector>

namespace {

std::vector<unsigned char> ReadModel(const std::wstring& path) {
  const std::filesystem::path native_path(path);
  const auto size = std::filesystem::file_size(native_path);
  if (size == 0 ||
      size > static_cast<uintmax_t>(std::numeric_limits<int>::max())) {
    throw std::runtime_error("model size is outside the C ABI");
  }
  std::vector<unsigned char> bytes(static_cast<size_t>(size));
  std::ifstream stream(native_path, std::ios::binary);
  if (!stream) throw std::runtime_error("cannot open the model");
  stream.read(reinterpret_cast<char*>(bytes.data()),
              static_cast<std::streamsize>(size));
  if (!stream) throw std::runtime_error("cannot read the model");
  return bytes;
}

struct SessionGuard {
  explicit SessionGuard(PdfoWinmlSession* value) : session(value) {}
  ~SessionGuard() { pdfo_winml_destroy(session); }
  PdfoWinmlSession* session;
};

int ReportFailure(const char* stage) {
  std::cerr << stage << "=error " << pdfo_winml_last_error() << '\n';
  return 2;
}

}  // namespace

int wmain(int argc, wchar_t* argv[]) {
  try {
    std::wstring det_path;
    std::wstring rec_path;
    for (int i = 1; i < argc; ++i) {
      const std::wstring arg(argv[i]);
      if (arg == L"--det-model" && i + 1 < argc) {
        det_path = argv[++i];
      } else if (arg == L"--rec-model" && i + 1 < argc) {
        rec_path = argv[++i];
      } else {
        std::cerr << "usage: pdf_ocr_winml_backend_probe "
                     "--det-model <path> --rec-model <path>\n";
        return 64;
      }
    }
    if (det_path.empty() || rec_path.empty()) {
      std::cerr << "both model paths are required\n";
      return 64;
    }

    const auto det_model = ReadModel(det_path);
    const auto rec_model = ReadModel(rec_path);
    PdfoWinmlSession* raw_session = pdfo_winml_create(
        det_model.data(), static_cast<int>(det_model.size()),
        rec_model.data(), static_cast<int>(rec_model.size()), "cpu", 0);
    if (!raw_session) return ReportFailure("session");
    SessionGuard guard(raw_session);
    PdfoWinmlSession* session = guard.session;

    const int det_w = 64;
    const int det_h = 64;
    std::vector<float> det_input(
        static_cast<size_t>(3 * det_w * det_h), 0.0f);
    const float* det_out = nullptr;
    int det_length = 0;
    int det_out_w = 0;
    int det_out_h = 0;
    const int det_rc = pdfo_winml_det(
        session, det_input.data(), det_w, det_h, &det_out, &det_length,
        &det_out_w, &det_out_h);
    if (det_rc != 0 || !det_out || det_length <= 0) {
      return ReportFailure("detection");
    }
    std::cout << "det=ok length=" << det_length << " shape=1x1x"
              << det_out_h << 'x' << det_out_w << '\n';

    const int rec_w = 320;
    const int rec_h = 48;
    std::vector<float> rec_input(
        static_cast<size_t>(3 * rec_w * rec_h), 0.0f);
    const float* rec_out = nullptr;
    int rec_length = 0;
    int steps = 0;
    int classes = 0;
    const int rec_rc = pdfo_winml_rec(
        session, rec_input.data(), rec_w, rec_h, &rec_out, &rec_length,
        &steps, &classes);
    if (rec_rc != 0 || !rec_out || rec_length <= 0 || steps <= 0 ||
        classes <= 0) {
      return ReportFailure("recognition");
    }
    std::cout << "rec=ok length=" << rec_length << " shape=" << steps
              << 'x' << classes << '\n';

    pdfo_winml_release_outputs(session);
    std::cout << "backend_probe=ok\n";
    return 0;
  } catch (const std::exception& e) {
    std::cerr << "backend_probe=error " << e.what() << '\n';
    return 2;
  }
}

/* Thin OS library adapters for the portable PDF render core.
   SPDX-License-Identifier: MIT.

   Only dynamic loading, symbol lookup and the default library location live
   here. Document handling, geometry, rotation and BGRA pixels stay in the
   portable core. Paths crossing the C ABI are UTF-8. */
#ifndef LESTANG_NATIVE_COMMON_PDF_RENDER_PLATFORM_H
#define LESTANG_NATIVE_COMMON_PDF_RENDER_PLATFORM_H

#include <filesystem>
#include <string>
#include <system_error>
#include <vector>

#if defined(_WIN32)
#include <windows.h>
#else
#include <dlfcn.h>
#include <unistd.h>
#endif

#if defined(__APPLE__)
#include <cstdint>
#include <mach-o/dyld.h>
#endif

namespace lestang::pdf_render {

// C++20 deprecates u8path and changes u8string to std::u8string. Keep the
// UTF-8 conversion explicit so the same adapters compile as C++17 and C++20.
inline std::filesystem::path FilesystemPathFromUtf8(const std::string& utf8) {
#if defined(__cpp_char8_t)
  std::u8string converted;
  converted.reserve(utf8.size());
  for (const unsigned char byte : utf8) {
    converted.push_back(static_cast<char8_t>(byte));
  }
  return std::filesystem::path(converted);
#else
  return std::filesystem::u8path(utf8);
#endif
}

inline std::string FilesystemPathToUtf8(const std::filesystem::path& path) {
#if defined(__cpp_char8_t)
  const std::u8string utf8 = path.u8string();
  std::string converted;
  converted.reserve(utf8.size());
  for (const char8_t code_unit : utf8) {
    converted.push_back(static_cast<char>(code_unit));
  }
  return converted;
#else
  return path.u8string();
#endif
}

#if defined(_WIN32)

inline std::wstring Utf8ToWide(const std::string& input) {
  if (input.empty()) return std::wstring();
  const int size = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS,
                                      input.data(),
                                      static_cast<int>(input.size()), nullptr, 0);
  if (size <= 0) return std::wstring();
  std::wstring output(static_cast<std::size_t>(size), L'\0');
  if (MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, input.data(),
                          static_cast<int>(input.size()), output.data(), size) !=
      size) {
    return std::wstring();
  }
  return output;
}

inline std::string WideToUtf8(const std::wstring& input) {
  if (input.empty()) return std::string();
  const int size = WideCharToMultiByte(CP_UTF8, 0, input.data(),
                                      static_cast<int>(input.size()), nullptr, 0,
                                      nullptr, nullptr);
  if (size <= 0) return std::string();
  std::string output(static_cast<std::size_t>(size), '\0');
  if (WideCharToMultiByte(CP_UTF8, 0, input.data(),
                          static_cast<int>(input.size()), output.data(), size,
                          nullptr, nullptr) != size) {
    return std::string();
  }
  return output;
}

inline std::string PortableExecutableDirectory() {
  std::wstring path(32768, L'\0');
  const DWORD length = GetModuleFileNameW(nullptr, path.data(),
                                         static_cast<DWORD>(path.size()));
  if (length == 0 || length >= path.size()) return "";
  path.resize(length);
  const std::size_t slash = path.find_last_of(L"\\/");
  if (slash == std::wstring::npos) return "";
  path.resize(slash + 1);
  return WideToUtf8(path);
}

#else

inline std::string PortableExecutableDirectory() {
#if defined(__APPLE__)
  std::vector<char> buffer(4096, '\0');
  std::uint32_t size = static_cast<std::uint32_t>(buffer.size());
  if (_NSGetExecutablePath(buffer.data(), &size) != 0) {
    buffer.resize(size);
    if (_NSGetExecutablePath(buffer.data(), &size) != 0) return "";
  }
  const std::string executable(buffer.data());
#else
  std::vector<char> buffer(4096, '\0');
  const ssize_t length = readlink("/proc/self/exe", buffer.data(),
                                  buffer.size() - 1);
  if (length <= 0 || static_cast<std::size_t>(length) >= buffer.size() - 1) {
    return "";
  }
  const std::string executable(buffer.data(), static_cast<std::size_t>(length));
#endif
  const std::size_t slash = executable.find_last_of('/');
  return slash == std::string::npos ? "" : executable.substr(0, slash + 1);
}

#endif

// Only bundle locations are candidates, never a bare system library name.
// The first existing file is selected once. A loader or symbol failure is
// returned to the caller; it does not try a different PDFium build behind our
// back. Both Flutter bundle layouts used by pdfium_dart are covered on Linux.
inline std::vector<std::string> DefaultPdfiumLibraryPaths() {
  const std::string directory = PortableExecutableDirectory();
  if (directory.empty()) return {};
#if defined(_WIN32)
  return {directory + "pdfium.dll", directory + "../pdfium.dll"};
#elif defined(__APPLE__)
  return {directory + "../Frameworks/libpdfium.dylib",
          directory + "Frameworks/libpdfium.dylib",
          directory + "libpdfium.dylib"};
#elif defined(__linux__)
  return {directory + "lib/libpdfium.so",
          directory + "../lib/libpdfium.so",
          directory + "libpdfium.so"};
#else
  return {};
#endif
}

inline std::string DefaultPdfiumLibraryPath() {
  const std::vector<std::string> candidates = DefaultPdfiumLibraryPaths();
  for (const std::string& candidate : candidates) {
    std::error_code error;
    const bool exists = std::filesystem::exists(
        FilesystemPathFromUtf8(candidate), error);
    if (!error && exists) return candidate;
  }
  return candidates.empty() ? "" : candidates.front();
}

inline bool OpenPlatformLibrary(const std::string& requested_path,
                                void** handle, std::string* error) {
  if (handle == nullptr) return false;
  *handle = nullptr;
  const std::string path = requested_path.empty() ? DefaultPdfiumLibraryPath()
                                                  : requested_path;
  if (path.empty()) {
    if (error != nullptr) {
      *error = "the executable directory and its PDFium bundle are unknown";
    }
    return false;
  }
#if defined(_WIN32)
  const std::wstring wide = Utf8ToWide(path);
  if (wide.empty()) {
    if (error != nullptr) *error = "the PDFium path is not valid UTF-8";
    return false;
  }
  HMODULE library = LoadLibraryW(wide.c_str());
  if (library == nullptr) {
    if (error != nullptr) {
      *error = "LoadLibraryW failed with Windows error " +
               std::to_string(static_cast<unsigned long>(GetLastError())) +
               " for " + path;
    }
    return false;
  }
  *handle = reinterpret_cast<void*>(library);
  return true;
#else
  void* library = dlopen(path.c_str(), RTLD_NOW | RTLD_LOCAL);
  if (library == nullptr) {
    if (error != nullptr) {
      const char* detail = dlerror();
      *error = std::string("dlopen failed for ") + path + ": " +
               (detail == nullptr ? "unknown loader error" : detail);
    }
    return false;
  }
  *handle = library;
  return true;
#endif
}

inline void* ResolvePlatformSymbol(void* handle, const char* name) {
  if (handle == nullptr || name == nullptr) return nullptr;
#if defined(_WIN32)
  return reinterpret_cast<void*>(
      GetProcAddress(reinterpret_cast<HMODULE>(handle), name));
#else
  return dlsym(handle, name);
#endif
}

inline void ClosePlatformLibrary(void* handle) {
  if (handle == nullptr) return;
#if defined(_WIN32)
  FreeLibrary(reinterpret_cast<HMODULE>(handle));
#else
  dlclose(handle);
#endif
}

}  // namespace lestang::pdf_render

#endif  // LESTANG_NATIVE_COMMON_PDF_RENDER_PLATFORM_H

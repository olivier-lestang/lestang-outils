/* Thin OS library adapters for the portable PDF render core.
   SPDX-License-Identifier: MIT.

   Only dynamic loading, symbol lookup and the default library location live
   here. Document handling, geometry, rotation and BGRA pixels stay in the
   portable core. Paths crossing the C ABI are UTF-8. */
#ifndef LESTANG_NATIVE_COMMON_PDF_RENDER_PLATFORM_H
#define LESTANG_NATIVE_COMMON_PDF_RENDER_PLATFORM_H

#include <string>

#if defined(_WIN32)
#include <windows.h>
#else
#include <dlfcn.h>
#include <unistd.h>
#include <vector>
#endif

namespace lestang::pdf_render {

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

inline std::string DefaultPdfiumLibraryPath() {
  std::wstring path(32768, L'\0');
  const DWORD length = GetModuleFileNameW(nullptr, path.data(),
                                         static_cast<DWORD>(path.size()));
  if (length == 0 || length >= path.size()) return "pdfium.dll";
  path.resize(length);
  const std::size_t slash = path.find_last_of(L"\\/");
  if (slash == std::wstring::npos) return "pdfium.dll";
  path.resize(slash + 1);
  path += L"pdfium.dll";
  return WideToUtf8(path);
}

inline bool OpenPlatformLibrary(const std::string& requested_path,
                                void** handle, std::string* error) {
  if (handle == nullptr) return false;
  *handle = nullptr;
  const std::string path = requested_path.empty() ? DefaultPdfiumLibraryPath()
                                                  : requested_path;
  const std::wstring wide = Utf8ToWide(path);
  if (wide.empty()) {
    if (error != nullptr) *error = "the PDFium path is not valid UTF-8";
    return false;
  }
  HMODULE library = LoadLibraryW(wide.c_str());
  if (library == nullptr) {
    if (error != nullptr) {
      *error = "LoadLibraryW failed with Windows error " +
               std::to_string(static_cast<unsigned long>(GetLastError()));
    }
    return false;
  }
  *handle = reinterpret_cast<void*>(library);
  return true;
}

inline void* ResolvePlatformSymbol(void* handle, const char* name) {
  if (handle == nullptr || name == nullptr) return nullptr;
  return reinterpret_cast<void*>(
      GetProcAddress(reinterpret_cast<HMODULE>(handle), name));
}

inline void ClosePlatformLibrary(void* handle) {
  if (handle != nullptr) FreeLibrary(reinterpret_cast<HMODULE>(handle));
}

#else

inline std::string DefaultPdfiumLibraryPath() {
#if defined(__APPLE__)
  return "libpdfium.dylib";
#elif defined(__linux__)
  std::vector<char> buffer(4096, '\0');
  const ssize_t length = readlink("/proc/self/exe", buffer.data(),
                                  buffer.size() - 1);
  if (length <= 0) return "libpdfium.so";
  const std::string executable(buffer.data(), static_cast<std::size_t>(length));
  const std::size_t slash = executable.find_last_of('/');
  if (slash == std::string::npos) return "libpdfium.so";
  return executable.substr(0, slash + 1) + "lib/libpdfium.so";
#else
  return "libpdfium.so";
#endif
}

inline bool OpenPlatformLibrary(const std::string& requested_path,
                                void** handle, std::string* error) {
  if (handle == nullptr) return false;
  *handle = nullptr;
  const std::string path = requested_path.empty() ? DefaultPdfiumLibraryPath()
                                                  : requested_path;
  void* library = dlopen(path.c_str(), RTLD_NOW | RTLD_LOCAL);
  if (library == nullptr) {
    if (error != nullptr) {
      const char* detail = dlerror();
      *error = std::string("dlopen failed: ") +
               (detail == nullptr ? "unknown loader error" : detail);
    }
    return false;
  }
  *handle = library;
  return true;
}

inline void* ResolvePlatformSymbol(void* handle, const char* name) {
  if (handle == nullptr || name == nullptr) return nullptr;
  return dlsym(handle, name);
}

inline void ClosePlatformLibrary(void* handle) {
  if (handle != nullptr) dlclose(handle);
}

#endif

}  // namespace lestang::pdf_render

#endif  // LESTANG_NATIVE_COMMON_PDF_RENDER_PLATFORM_H

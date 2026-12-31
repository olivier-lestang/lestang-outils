#include "appcontainer_path.h"

#include <windows.h>

#include <algorithm>
#include <atomic>
#include <cstddef>
#include <cstdint>
#include <string_view>
#include <vector>

namespace appcontainer_path {
namespace {

using GetFinalPathNameByHandleWFunction = DWORD(WINAPI*)(
    HANDLE file, LPWSTR path, DWORD path_count, DWORD flags);

constexpr DWORD kVolumeNameMask =
    VOLUME_NAME_GUID | VOLUME_NAME_NT | VOLUME_NAME_NONE;
constexpr wchar_t kGlobalRootPrefix[] = L"\\\\?\\GLOBALROOT";
constexpr DWORD kGlobalRootPrefixLength =
    static_cast<DWORD>(sizeof(kGlobalRootPrefix) / sizeof(kGlobalRootPrefix[0]) - 1);
constexpr std::size_t kMaxImportDescriptors = 4096;
constexpr std::size_t kMaxImportThunks = 1024 * 1024;

GetFinalPathNameByHandleWFunction original_get_final_path = nullptr;
std::atomic<unsigned long> fallback_count{0};

DWORD WINAPI GetFinalPathNameByHandleWFallback(HANDLE file, LPWSTR path,
                                                DWORD path_count, DWORD flags) {
  const DWORD direct_result =
      original_get_final_path(file, path, path_count, flags);
  if (direct_result != 0) {
    return direct_result;
  }

  const DWORD direct_error = ::GetLastError();
  if (direct_error != ERROR_ACCESS_DENIED ||
      (flags & kVolumeNameMask) != VOLUME_NAME_DOS) {
    ::SetLastError(direct_error);
    return 0;
  }

  fallback_count.fetch_add(1, std::memory_order_relaxed);
  const DWORD nt_flags = (flags & ~kVolumeNameMask) | VOLUME_NAME_NT;
  std::vector<wchar_t> nt_path(MAX_PATH);
  DWORD nt_length = 0;
  for (;;) {
    const DWORD capacity = static_cast<DWORD>(nt_path.size());
    nt_length = original_get_final_path(file, nt_path.data(), capacity, nt_flags);
    if (nt_length == 0) {
      return 0;
    }
    if (nt_length < capacity) {
      break;
    }
    nt_path.resize(nt_length);
  }

  const std::wstring_view nt_view(nt_path.data(), nt_length);
  if (nt_view.rfind(L"\\Device\\", 0) != 0) {
    ::SetLastError(ERROR_INVALID_DATA);
    return 0;
  }

  const std::size_t output_length =
      static_cast<std::size_t>(kGlobalRootPrefixLength) + nt_length;
  const std::size_t required_with_null = output_length + 1;
  if (required_with_null > MAXDWORD) {
    ::SetLastError(ERROR_INSUFFICIENT_BUFFER);
    return 0;
  }
  if (path == nullptr || path_count < required_with_null) {
    ::SetLastError(ERROR_INSUFFICIENT_BUFFER);
    return static_cast<DWORD>(required_with_null);
  }

  std::copy_n(kGlobalRootPrefix, kGlobalRootPrefixLength, path);
  std::copy_n(nt_path.data(), nt_length + 1, path + kGlobalRootPrefixLength);
  return static_cast<DWORD>(output_length);
}

bool ReplaceImportEntry(ULONG_PTR* entry) {
  const auto original =
      reinterpret_cast<GetFinalPathNameByHandleWFunction>(*entry);
  if (original == nullptr) {
    return false;
  }
  if (original_get_final_path == nullptr) {
    original_get_final_path = original;
  } else if (original_get_final_path != original) {
    return false;
  }

  DWORD old_protect = 0;
  if (!::VirtualProtect(entry, sizeof(*entry), PAGE_READWRITE, &old_protect)) {
    return false;
  }
  *entry = reinterpret_cast<ULONG_PTR>(&GetFinalPathNameByHandleWFallback);
  DWORD ignored_protect = 0;
  const BOOL restored =
      ::VirtualProtect(entry, sizeof(*entry), old_protect, &ignored_protect);
  return restored != 0;
}

}  // namespace

std::size_t InstallFlutterEngineFallback() {
  const HMODULE module = ::GetModuleHandleW(L"flutter_windows.dll");
  if (module == nullptr) {
    return 0;
  }
  const auto base = reinterpret_cast<std::uint8_t*>(module);
  const auto dos = reinterpret_cast<const IMAGE_DOS_HEADER*>(base);
  if (dos->e_magic != IMAGE_DOS_SIGNATURE || dos->e_lfanew <= 0) {
    return 0;
  }
  const auto nt = reinterpret_cast<const IMAGE_NT_HEADERS*>(base + dos->e_lfanew);
  if (nt->Signature != IMAGE_NT_SIGNATURE ||
      nt->OptionalHeader.Magic != IMAGE_NT_OPTIONAL_HDR_MAGIC) {
    return 0;
  }

  const auto& directory =
      nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT];
  if (directory.VirtualAddress == 0 || directory.Size == 0) {
    return 0;
  }
  const auto descriptors = reinterpret_cast<const IMAGE_IMPORT_DESCRIPTOR*>(
      base + directory.VirtualAddress);
  std::size_t patched = 0;
  for (std::size_t descriptor_index = 0;
       descriptor_index < kMaxImportDescriptors; ++descriptor_index) {
    const IMAGE_IMPORT_DESCRIPTOR& descriptor = descriptors[descriptor_index];
    if (descriptor.Name == 0 && descriptor.FirstThunk == 0) {
      break;
    }
    // A bound import table without its original lookup table no longer carries
    // reliable function names, so leave that descriptor untouched.
    if (descriptor.OriginalFirstThunk == 0 || descriptor.FirstThunk == 0) {
      continue;
    }
    const auto names = reinterpret_cast<const IMAGE_THUNK_DATA*>(
        base + descriptor.OriginalFirstThunk);
    const auto entries = reinterpret_cast<IMAGE_THUNK_DATA*>(
        base + descriptor.FirstThunk);
    for (std::size_t thunk_index = 0; thunk_index < kMaxImportThunks;
         ++thunk_index) {
      if (names[thunk_index].u1.AddressOfData == 0) {
        break;
      }
      if (IMAGE_SNAP_BY_ORIGINAL(names[thunk_index].u1.Ordinal)) {
        continue;
      }
      const auto import_name = reinterpret_cast<const IMAGE_IMPORT_BY_NAME*>(
          base + names[thunk_index].u1.AddressOfData);
      const std::string_view name(
          reinterpret_cast<const char*>(import_name->Name));
      if (name != "GetFinalPathNameByHandleW") {
        continue;
      }
      if (ReplaceImportEntry(&entries[thunk_index].u1.Function)) {
        ++patched;
      }
    }
  }
  return patched;
}

unsigned long FallbackCount() {
  return fallback_count.load(std::memory_order_relaxed);
}

}  // namespace appcontainer_path

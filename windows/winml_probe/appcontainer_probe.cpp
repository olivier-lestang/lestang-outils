successfully downloaded text file (SHA: fab4515f910b77967787154e1f50f0faf0e4e391)
// Lot 613: launch the WinML probe in a disposable AppContainer.
// This is a diagnostic launcher only. It does not change the application
// sandbox or grant a capability to a production worker.
#include <windows.h>
#include <securitybaseapi.h>
#include <userenv.h>
#include <sddl.h>

#include <filesystem>
#include <iostream>
#include <string>
#include <system_error>
#include <vector>

namespace {

struct ProfileCleanup {
  std::wstring name;
  bool active = false;
  ~ProfileCleanup() {
    if (active) DeleteAppContainerProfile(name.c_str());
  }
};

struct SidCleanup {
  PSID value = nullptr;
  ~SidCleanup() {
    if (value) FreeSid(value);
  }
};

struct LocalMemoryCleanup {
  void* value = nullptr;
  ~LocalMemoryCleanup() {
    if (value) LocalFree(value);
  }
};

struct AttributeCleanup {
  LPPROC_THREAD_ATTRIBUTE_LIST value = nullptr;
  ~AttributeCleanup() {
    if (value) DeleteProcThreadAttributeList(value);
  }
};

struct StandardHandles {
  HANDLE input = nullptr;
  HANDLE output = nullptr;
  HANDLE error = nullptr;
  ~StandardHandles() {
    if (input) CloseHandle(input);
    if (output) CloseHandle(output);
    if (error) CloseHandle(error);
  }
};

int SetupError(const wchar_t* operation, unsigned long code) {
  std::wcerr << L"appcontainer_setup=error operation=" << operation
             << L" code=" << code << L'\n';
  return 70;
}

void FreeSidArray(PSID* sids, DWORD count) {
  if (!sids) return;
  for (DWORD i = 0; i < count; ++i) {
    if (sids[i]) LocalFree(sids[i]);
  }
  LocalFree(sids);
}

bool GetCapabilitySidFromName(PCWSTR name, PSID* result) {
  PSID* group_sids = nullptr;
  DWORD group_count = 0;
  PSID* capability_sids = nullptr;
  DWORD capability_count = 0;
  if (!DeriveCapabilitySidsFromName(name, &group_sids, &group_count,
                                    &capability_sids, &capability_count)) {
    return false;
  }
  FreeSidArray(group_sids, group_count);
  if (capability_count != 1 || !capability_sids || !capability_sids[0]) {
    FreeSidArray(capability_sids, capability_count);
    return false;
  }
  *result = capability_sids[0];
  LocalFree(capability_sids);
  return true;
}

bool DuplicateStandardHandle(HANDLE source, HANDLE* destination) {
  if (!source || source == INVALID_HANDLE_VALUE) return false;
  return DuplicateHandle(GetCurrentProcess(), source, GetCurrentProcess(),
                         destination, 0, TRUE, DUPLICATE_SAME_ACCESS) != 0;
}

std::wstring QuoteArg(const std::wstring& value) {
  std::wstring result = L"\"";
  size_t backslashes = 0;
  for (const wchar_t c : value) {
    if (c == L'\\') {
      ++backslashes;
      continue;
    }
    if (c == L'\"') {
      result.append(backslashes * 2 + 1, L'\\');
      result += L'\"';
    } else {
      result.append(backslashes, L'\\');
      result += c;
    }
    backslashes = 0;
  }
  result.append(backslashes * 2, L'\\');
  result += L'\"';
  return result;
}

bool CopyProbeRuntime(const std::filesystem::path& source,
                      const std::filesystem::path& destination,
                      const std::filesystem::path& probe_name) {
  std::error_code ec;
  std::filesystem::directory_iterator it(source, ec);
  const std::filesystem::directory_iterator end;
  if (ec) {
    std::wcerr << L"appcontainer_setup=error operation=read_probe_directory\n";
    return false;
  }
  for (; it != end; it.increment(ec)) {
    if (ec) {
      std::wcerr << L"appcontainer_setup=error operation=read_probe_directory\n";
      return false;
    }
    std::error_code type_error;
    if (!it->is_regular_file(type_error) || type_error) continue;
    const auto& path = it->path();
    if (path.filename() != probe_name &&
        path.extension() != std::filesystem::path(L".dll")) {
      continue;
    }
    const auto target = destination / path.filename();
    if (!CopyFileW(path.c_str(), target.c_str(), FALSE)) {
      std::wcerr << L"appcontainer_setup=error operation=copy_runtime_file code="
                 << GetLastError() << L'\n';
      return false;
    }
  }
  return true;
}

}  // namespace

int wmain(int argc, wchar_t* argv[]) {
  if (argc != 4) {
    std::wcerr << L"usage: pdf_ocr_winml_appcontainer_probe <probe.exe> "
                  L"<no-capability|packageQuery> <child-argument>\n";
    return 64;
  }
  const std::wstring probe = argv[1];
  const std::wstring mode = argv[2];
  const std::wstring child_argument = argv[3];
  bool package_query = false;
  if (mode == L"packageQuery") {
    package_query = true;
  } else if (mode != L"no-capability") {
    return 64;
  }
  if (child_argument != L"--list-devices" &&
      child_argument != L"--dml-api-check") {
    return 64;
  }

  std::error_code ec;
  const std::filesystem::path probe_path(probe);
  if (!std::filesystem::is_regular_file(probe_path, ec) || ec) {
    return SetupError(L"probe_not_found", 0);
  }
  const auto probe_directory = probe_path.parent_path();

  PSID package_query_sid = nullptr;
  SID_AND_ATTRIBUTES capability = {};
  LocalMemoryCleanup package_sid_cleanup;
  if (package_query) {
    if (!GetCapabilitySidFromName(L"packageQuery", &package_query_sid)) {
      return SetupError(L"DeriveCapabilitySidsFromName", GetLastError());
    }
    package_sid_cleanup.value = package_query_sid;
    capability.Sid = package_query_sid;
    capability.Attributes = SE_GROUP_ENABLED;
  }

  // Include the mode and a tick count so a stale profile can never be
  // mistaken for a profile with the requested capabilities.
  const std::wstring profile_name =
      L"LestangOutils.WinMlProbe." + mode + L"." +
      std::to_wstring(GetCurrentProcessId()) + L"." +
      std::to_wstring(GetTickCount64());
  PSID app_container_sid = nullptr;
  const HRESULT profile_hr = CreateAppContainerProfile(
      profile_name.c_str(), profile_name.c_str(), L"Lot 613 WinML diagnostic",
      package_query ? &capability : nullptr, package_query ? 1u : 0u,
      &app_container_sid);
  if (FAILED(profile_hr) || !app_container_sid) {
    return SetupError(L"CreateAppContainerProfile",
                      static_cast<unsigned long>(profile_hr));
  }
  ProfileCleanup profile_cleanup{profile_name, true};
  SidCleanup app_sid_cleanup{app_container_sid};

  PWSTR app_sid_text = nullptr;
  if (!ConvertSidToStringSidW(app_container_sid, &app_sid_text) ||
      !app_sid_text) {
    return SetupError(L"ConvertSidToStringSid", GetLastError());
  }
  LocalMemoryCleanup app_sid_text_cleanup{app_sid_text};
  PWSTR container_path_raw = nullptr;
  const HRESULT path_hr =
      GetAppContainerFolderPath(app_sid_text, &container_path_raw);
  if (FAILED(path_hr) || !container_path_raw) {
    return SetupError(L"GetAppContainerFolderPath",
                      static_cast<unsigned long>(path_hr));
  }
  LocalMemoryCleanup container_path_cleanup{container_path_raw};
  const std::filesystem::path child_directory =
      std::filesystem::path(container_path_raw) / L"WinMlProbe";
  std::filesystem::create_directories(child_directory, ec);
  if (ec) return SetupError(L"create_container_directory", ec.value());
  if (!CopyProbeRuntime(probe_directory, child_directory,
                        probe_path.filename())) {
    return 71;
  }
  const auto child_executable = child_directory / probe_path.filename();
  if (!std::filesystem::is_regular_file(child_executable, ec) || ec) {
    return SetupError(L"container_probe_not_found", 0);
  }

  StandardHandles standard_handles;
  if (!DuplicateStandardHandle(GetStdHandle(STD_INPUT_HANDLE),
                               &standard_handles.input) ||
      !DuplicateStandardHandle(GetStdHandle(STD_OUTPUT_HANDLE),
                               &standard_handles.output) ||
      !DuplicateStandardHandle(GetStdHandle(STD_ERROR_HANDLE),
                               &standard_handles.error)) {
    return SetupError(L"DuplicateStandardHandle", GetLastError());
  }

  // Restrict inheritance to the three duplicated standard handles. This
  // keeps the child console visible to the launcher without leaking the
  // launcher's other handles into the AppContainer.
  constexpr DWORD attribute_count = 2;
  SIZE_T attribute_size = 0;
  InitializeProcThreadAttributeList(nullptr, attribute_count, 0,
                                    &attribute_size);
  if (attribute_size == 0) {
    return SetupError(L"InitializeProcThreadAttributeListSize", GetLastError());
  }
  std::vector<BYTE> attribute_buffer(attribute_size);
  auto* attributes = reinterpret_cast<LPPROC_THREAD_ATTRIBUTE_LIST>(
      attribute_buffer.data());
  if (!InitializeProcThreadAttributeList(attributes, attribute_count, 0,
                                         &attribute_size)) {
    return SetupError(L"InitializeProcThreadAttributeList", GetLastError());
  }
  AttributeCleanup attribute_cleanup{attributes};

  SECURITY_CAPABILITIES capabilities = {};
  capabilities.AppContainerSid = app_container_sid;
  capabilities.Capabilities = package_query ? &capability : nullptr;
  capabilities.CapabilityCount = package_query ? 1u : 0u;
  capabilities.Reserved = 0;
  if (!UpdateProcThreadAttribute(
          attributes, 0, PROC_THREAD_ATTRIBUTE_SECURITY_CAPABILITIES,
          &capabilities, sizeof(capabilities), nullptr, nullptr)) {
    return SetupError(L"UpdateProcThreadAttributeCapabilities", GetLastError());
  }
  HANDLE inherited_handles[] = {standard_handles.input,
                                standard_handles.output,
                                standard_handles.error};
  if (!UpdateProcThreadAttribute(
          attributes, 0, PROC_THREAD_ATTRIBUTE_HANDLE_LIST,
          inherited_handles, sizeof(inherited_handles), nullptr, nullptr)) {
    return SetupError(L"UpdateProcThreadAttributeHandles", GetLastError());
  }

  STARTUPINFOEXW startup = {};
  startup.StartupInfo.cb = sizeof(startup);
  startup.StartupInfo.dwFlags = STARTF_USESTDHANDLES;
  startup.StartupInfo.hStdInput = standard_handles.input;
  startup.StartupInfo.hStdOutput = standard_handles.output;
  startup.StartupInfo.hStdError = standard_handles.error;
  startup.lpAttributeList = attributes;
  std::wstring command_line =
      QuoteArg(child_executable.wstring()) + L" " + QuoteArg(child_argument);
  PROCESS_INFORMATION process = {};
  const BOOL created = CreateProcessW(
      child_executable.c_str(), command_line.data(), nullptr, nullptr, TRUE,
      EXTENDED_STARTUPINFO_PRESENT, nullptr, child_directory.c_str(),
      reinterpret_cast<LPSTARTUPINFOW>(&startup), &process);
  if (!created) {
    return SetupError(L"CreateProcessW", GetLastError());
  }
  CloseHandle(process.hThread);
  std::wcout << L"appcontainer_launch=ok mode=" << mode << L'\n';
  // A confined child must never hold the diagnostic job until the
  // workflow timeout. Terminate it and preserve a distinctive exit code.
  const DWORD wait_result = WaitForSingleObject(process.hProcess, 60000);
  if (wait_result == WAIT_TIMEOUT) {
    TerminateProcess(process.hProcess, 124);
    CloseHandle(process.hProcess);
    return SetupError(L"WaitForSingleObjectTimeout", 124);
  }
  if (wait_result != WAIT_OBJECT_0) {
    CloseHandle(process.hProcess);
    return SetupError(L"WaitForSingleObject", GetLastError());
  }
  DWORD exit_code = 0;
  const BOOL exit_ok = GetExitCodeProcess(process.hProcess, &exit_code);
  CloseHandle(process.hProcess);
  if (!exit_ok) return SetupError(L"GetExitCodeProcess", GetLastError());
  std::wcout << L"appcontainer_child_exit=" << exit_code << L'\n';
  return static_cast<int>(exit_code);
}

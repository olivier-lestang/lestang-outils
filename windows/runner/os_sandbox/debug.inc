// Fragment of windows/runner/os_sandbox.cpp: ordered loader diagnostics.
// Included inside the anonymous namespace after core.inc. This is temporary
// lot 645 evidence; it changes no token, capability, ACL or Job limit.
// Only the thread that attaches to a process can wait for and continue its
// debug events. Each worker therefore owns one dedicated debugger thread.
struct DebugAttachResult {
  bool attached;
  DWORD error;
};

std::string DebugHex(ULONG_PTR value) {
  char buffer[32];
  std::snprintf(buffer, sizeof(buffer), "0x%llX",
                static_cast<unsigned long long>(value));
  return std::string(buffer);
}

std::string ReadDebugText(HANDLE process, ULONG_PTR address, bool unicode) {
  if (process == nullptr || address == 0) return std::string();
  if (unicode) {
    std::wstring result;
    for (int offset = 0; offset < 1024; offset += 64) {
      wchar_t buffer[64] = {};
      SIZE_T bytes = 0;
      if (!ReadProcessMemory(
              process,
              reinterpret_cast<LPCVOID>(address + offset * sizeof(wchar_t)),
              buffer, sizeof(buffer), &bytes)) {
        break;
      }
      for (const wchar_t c : buffer) {
        if (c == L'\0') return ToUtf8(result);
        result.push_back(c);
      }
      if (bytes < sizeof(buffer)) break;
    }
    return ToUtf8(result);
  }
  std::string result;
  for (int offset = 0; offset < 1024; offset += 128) {
    char buffer[128] = {};
    SIZE_T bytes = 0;
    if (!ReadProcessMemory(process,
                           reinterpret_cast<LPCVOID>(address + offset), buffer,
                           sizeof(buffer), &bytes)) {
      break;
    }
    for (const char c : buffer) {
      if (c == '\0') return result;
      result.push_back(c);
    }
    if (bytes < sizeof(buffer)) break;
  }
  return result;
}

std::string ReadLoadDllName(HANDLE process,
                            const LOAD_DLL_DEBUG_INFO& info) {
  ULONG_PTR address = 0;
  SIZE_T bytes = 0;
  if (process != nullptr && info.lpImageName != nullptr &&
      ReadProcessMemory(process, info.lpImageName, &address, sizeof(address),
                        &bytes) &&
      bytes == sizeof(address)) {
    const std::string name =
        ReadDebugText(process, address, info.fUnicode != 0);
    if (!name.empty()) return name;
  }
  return ReadDebugText(process,
                       reinterpret_cast<ULONG_PTR>(info.lpImageName),
                       info.fUnicode != 0);
}

constexpr DWORD kDebugPathCapacity = 4096;

std::string ReadMappedName(HANDLE process, ULONG_PTR address,
                           DWORD* error) {
  wchar_t path[kDebugPathCapacity] = {};
  const DWORD length = GetMappedFileNameW(
      process, reinterpret_cast<LPVOID>(address), path, kDebugPathCapacity);
  if (length == 0) {
    *error = GetLastError();
    return std::string();
  }
  *error = ERROR_SUCCESS;
  return ToUtf8(std::wstring(path, length));
}

void LogModuleSnapshot(HANDLE process, DWORD pid,
                       ULONG_PTR exceptionAddress) {
  HMODULE modules[512] = {};
  DWORD bytes = 0;
  if (!EnumProcessModules(process, modules, sizeof(modules), &bytes)) {
    AppendDebugLog("snapshot| pid=" + std::to_string(pid) +
                   " error=" + std::to_string(GetLastError()));
    return;
  }
  const DWORD count = bytes / sizeof(modules[0]);
  AppendDebugLog("snapshot| pid=" + std::to_string(pid) +
                 " count=" + std::to_string(count));
  for (DWORD i = 0; i < count; ++i) {
    MODULEINFO info = {};
    if (!GetModuleInformation(process, modules[i], &info, sizeof(info))) {
      continue;
    }
    const ULONG_PTR base = reinterpret_cast<ULONG_PTR>(info.lpBaseOfDll);
    wchar_t path[kDebugPathCapacity] = {};
    const DWORD length =
        GetModuleFileNameExW(process, modules[i], path, kDebugPathCapacity);
    const std::string name =
        length == 0 ? std::string() : ToUtf8(std::wstring(path, length));
    const bool containsException =
        exceptionAddress >= base &&
        exceptionAddress < base + info.SizeOfImage;
    const bool interesting =
        containsException || name.find("bundle-") != std::string::npos ||
        name.find("icu") != std::string::npos ||
        name.find("ntdll") != std::string::npos ||
        name.find("MSVCP") != std::string::npos ||
        name.find("VCRUNTIME") != std::string::npos ||
        name.find("ucrt") != std::string::npos;
    if (!interesting) continue;
    AppendDebugLog(std::string(containsException ? "exception-module| "
                                                 : "module| ") +
                   "pid=" + std::to_string(pid) + " base=" + DebugHex(base) +
                   " offset=" +
                   (containsException ? DebugHex(exceptionAddress - base)
                                      : std::string("-")) +
                   " name=" + name);
  }
}

struct DebugProcessBasicInformation {
  PVOID reserved1;
  PVOID pebBaseAddress;
  PVOID reserved2[2];
  ULONG_PTR uniqueProcessId;
  PVOID reserved3;
};

using DebugQueryInformationProcess =
    LONG(WINAPI*)(HANDLE, ULONG, PVOID, ULONG, PULONG);

void EnableLoaderSnaps(HANDLE process, DWORD pid) {
  const HMODULE ntdll = GetModuleHandleW(L"ntdll.dll");
  const DebugQueryInformationProcess query =
      ntdll == nullptr
          ? nullptr
          : reinterpret_cast<DebugQueryInformationProcess>(
                GetProcAddress(ntdll, "NtQueryInformationProcess"));
  if (query == nullptr) {
    AppendDebugLog("loader-snaps| pid=" + std::to_string(pid) +
                   " query-unavailable");
    return;
  }
  DebugProcessBasicInformation info = {};
  const LONG status = query(process, 0, &info, sizeof(info), nullptr);
  if (status != 0 || info.pebBaseAddress == nullptr) {
    AppendDebugLog("loader-snaps| pid=" + std::to_string(pid) +
                   " query-status=" + DebugHex(static_cast<ULONG>(status)));
    return;
  }
#if defined(_WIN64)
  constexpr ULONG_PTR kNtGlobalFlagOffset = 0xBC;
#else
  constexpr ULONG_PTR kNtGlobalFlagOffset = 0x68;
#endif
  const ULONG_PTR address =
      reinterpret_cast<ULONG_PTR>(info.pebBaseAddress) + kNtGlobalFlagOffset;
  ULONG flags = 0;
  SIZE_T bytes = 0;
  if (!ReadProcessMemory(process, reinterpret_cast<LPCVOID>(address), &flags,
                         sizeof(flags), &bytes) ||
      bytes != sizeof(flags)) {
    const DWORD error = GetLastError();
    AppendDebugLog("loader-snaps| pid=" + std::to_string(pid) +
                   " read-error=" + std::to_string(error));
    return;
  }
  const ULONG updated = flags | 0x2;
  bytes = 0;
  if (!WriteProcessMemory(process, reinterpret_cast<LPVOID>(address), &updated,
                          sizeof(updated), &bytes) ||
      bytes != sizeof(updated)) {
    const DWORD error = GetLastError();
    AppendDebugLog("loader-snaps| pid=" + std::to_string(pid) +
                   " write-error=" + std::to_string(error));
    return;
  }
  AppendDebugLog("loader-snaps| pid=" + std::to_string(pid) +
                 " old=" + DebugHex(flags) + " new=" + DebugHex(updated));
}

void DebuggerLoop(DWORD pid, HANDLE process,
                  std::promise<DebugAttachResult> result) {
  const BOOL attached = DebugActiveProcess(pid);
  const DWORD attachError = attached ? ERROR_SUCCESS : GetLastError();
  AppendDebugLog("debugger| attach pid=" + std::to_string(pid) +
                 " ok=" + (attached ? "true" : "false") +
                 " code=" + std::to_string(attachError));
  if (attached && !DebugSetProcessKillOnExit(FALSE)) {
    AppendDebugLog("debugger| kill-on-exit refusal pid=" +
                   std::to_string(pid) + " code=" +
                   std::to_string(GetLastError()));
  }
  result.set_value(DebugAttachResult{attached == TRUE, attachError});
  if (!attached) {
    CloseHandle(process);
    return;
  }

  for (;;) {
    DEBUG_EVENT event = {};
    if (!WaitForDebugEvent(&event, INFINITE)) {
      AppendDebugLog("debugger| wait failed pid=" + std::to_string(pid) +
                     " code=" + std::to_string(GetLastError()));
      DebugActiveProcessStop(pid);
      CloseHandle(process);
      return;
    }
    const DWORD eventPid = event.dwProcessId;
    DWORD continueStatus = DBG_CONTINUE;
    bool exited = false;
    switch (event.dwDebugEventCode) {
      case EXCEPTION_DEBUG_EVENT: {
        const EXCEPTION_DEBUG_INFO& info = event.u.Exception;
        const DWORD code = info.ExceptionRecord.ExceptionCode;
        const ULONG_PTR address = reinterpret_cast<ULONG_PTR>(
            info.ExceptionRecord.ExceptionAddress);
        DWORD mapError = ERROR_SUCCESS;
        const std::string module = ReadMappedName(process, address, &mapError);
        AppendDebugLog(
            "exception| pid=" + std::to_string(eventPid) +
            " firstChance=" + std::to_string(info.dwFirstChance) +
            " code=" + DebugHex(code) + " address=" + DebugHex(address) +
            " module=" + module + " mapError=" + std::to_string(mapError));
        if (code == EXCEPTION_BREAKPOINT) {
          LogModuleSnapshot(process, eventPid, address);
        }
        if (code != EXCEPTION_BREAKPOINT || info.dwFirstChance == 0) {
          continueStatus = DBG_EXCEPTION_NOT_HANDLED;
        }
        break;
      }
      case CREATE_PROCESS_DEBUG_EVENT: {
        const CREATE_PROCESS_DEBUG_INFO& info = event.u.CreateProcessInfo;
        AppendDebugLog("process| pid=" + std::to_string(eventPid) +
                       " base=" +
                       DebugHex(reinterpret_cast<ULONG_PTR>(info.lpBaseOfImage)));
        if (info.hFile != nullptr) CloseHandle(info.hFile);
        if (info.hProcess != nullptr) CloseHandle(info.hProcess);
        if (info.hThread != nullptr) CloseHandle(info.hThread);
        break;
      }
      case CREATE_THREAD_DEBUG_EVENT: {
        const CREATE_THREAD_DEBUG_INFO& info = event.u.CreateThread;
        AppendDebugLog("thread| pid=" + std::to_string(eventPid) +
                       " tid=" + std::to_string(event.dwThreadId));
        if (info.hThread != nullptr) CloseHandle(info.hThread);
        break;
      }
      case EXIT_THREAD_DEBUG_EVENT:
        AppendDebugLog("thread-exit| pid=" + std::to_string(eventPid) +
                       " tid=" + std::to_string(event.dwThreadId) +
                       " code=" + DebugHex(event.u.ExitThread.dwExitCode));
        break;
      case LOAD_DLL_DEBUG_EVENT: {
        const LOAD_DLL_DEBUG_INFO& info = event.u.LoadDll;
        DWORD mapError = ERROR_SUCCESS;
        std::string name = ReadMappedName(
            process, reinterpret_cast<ULONG_PTR>(info.lpBaseOfDll), &mapError);
        if (name.empty()) name = ReadLoadDllName(process, info);
        AppendDebugLog("load| pid=" + std::to_string(eventPid) +
                       " base=" +
                       DebugHex(reinterpret_cast<ULONG_PTR>(info.lpBaseOfDll)) +
                       " name=" + name +
                       " mapError=" + std::to_string(mapError));
        if (info.hFile != nullptr) CloseHandle(info.hFile);
        break;
      }
      case UNLOAD_DLL_DEBUG_EVENT: {
        const UNLOAD_DLL_DEBUG_INFO& info = event.u.UnloadDll;
        AppendDebugLog("unload| pid=" + std::to_string(eventPid) +
                       " base=" +
                       DebugHex(reinterpret_cast<ULONG_PTR>(info.lpBaseOfDll)));
        break;
      }
      case OUTPUT_DEBUG_STRING_EVENT: {
        const OUTPUT_DEBUG_STRING_INFO& info = event.u.DebugString;
        const std::string message = ReadDebugText(
            process,
            reinterpret_cast<ULONG_PTR>(info.lpDebugStringData),
            info.fUnicode != 0);
        AppendDebugLog("debug| pid=" + std::to_string(eventPid) + " " + message);
        break;
      }
      case EXIT_PROCESS_DEBUG_EVENT:
        AppendDebugLog("exit| pid=" + std::to_string(eventPid) +
                       " code=" + DebugHex(event.u.ExitProcess.dwExitCode));
        exited = true;
        break;
      case RIP_EVENT:
        AppendDebugLog("rip| pid=" + std::to_string(eventPid) +
                       " code=" + std::to_string(event.u.RipInfo.dwError));
        break;
      default:
        AppendDebugLog("event| pid=" + std::to_string(eventPid) +
                       " code=" + std::to_string(event.dwDebugEventCode));
        break;
    }
    if (!ContinueDebugEvent(eventPid, event.dwThreadId, continueStatus)) {
      AppendDebugLog("continue| pid=" + std::to_string(eventPid) +
                     " failed code=" + std::to_string(GetLastError()));
    }
    if (exited) {
      CloseHandle(process);
      return;
    }
  }
}

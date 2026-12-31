successfully downloaded text file (SHA: b43e989d345928ed875bfcf1d2394a533e19c46c)// Fragment of windows/runner/os_sandbox.cpp: ordered loader diagnostics.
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

struct DebugModuleRange {
  ULONG_PTR base;
  ULONG_PTR size;
  std::string name;
};

std::string DebugBaseName(const std::string& path) {
  const size_t slash = path.find_last_of("\\/");
  return slash == std::string::npos ? path : path.substr(slash + 1);
}

std::vector<DebugModuleRange> ReadDebugModuleRanges(HANDLE process) {
  std::vector<DebugModuleRange> ranges;
  HMODULE modules[512] = {};
  DWORD bytes = 0;
  if (!EnumProcessModules(process, modules, sizeof(modules), &bytes)) {
    return ranges;
  }
  const DWORD count = bytes / sizeof(modules[0]);
  for (DWORD i = 0; i < count; ++i) {
    MODULEINFO info = {};
    if (!GetModuleInformation(process, modules[i], &info, sizeof(info))) {
      continue;
    }
    wchar_t path[kDebugPathCapacity] = {};
    const DWORD length =
        GetModuleFileNameExW(process, modules[i], path, kDebugPathCapacity);
    ranges.push_back(DebugModuleRange{
        reinterpret_cast<ULONG_PTR>(info.lpBaseOfDll), info.SizeOfImage,
        length == 0 ? std::string() : ToUtf8(std::wstring(path, length))});
  }
  return ranges;
}

void LogExceptionStack(HANDLE process, DWORD pid, DWORD tid) {
  HANDLE thread = OpenThread(THREAD_GET_CONTEXT, FALSE, tid);
  if (thread == nullptr) {
    AppendDebugLog("stack| pid=" + std::to_string(pid) +
                   " tid=" + std::to_string(tid) +
                   " open-error=" + std::to_string(GetLastError()));
    return;
  }
  CONTEXT context = {};
  context.ContextFlags = CONTEXT_CONTROL | CONTEXT_INTEGER;
  if (!GetThreadContext(thread, &context)) {
    AppendDebugLog("stack| pid=" + std::to_string(pid) +
                   " tid=" + std::to_string(tid) +
                   " context-error=" + std::to_string(GetLastError()));
    CloseHandle(thread);
    return;
  }
#if defined(_M_X64)
  const ULONG_PTR ip = context.Rip;
  const ULONG_PTR sp = context.Rsp;
  const ULONG_PTR fp = context.Rbp;
#elif defined(_M_ARM64)
  const ULONG_PTR ip = context.Pc;
  const ULONG_PTR sp = context.Sp;
  const ULONG_PTR fp = context.Fp;
#else
  CloseHandle(thread);
  AppendDebugLog("stack| pid=" + std::to_string(pid) +
                 " tid=" + std::to_string(tid) + " unsupported-architecture");
  return;
#endif
  AppendDebugLog("context| pid=" + std::to_string(pid) +
                 " tid=" + std::to_string(tid) + " ip=" + DebugHex(ip) +
                 " sp=" + DebugHex(sp) + " fp=" + DebugHex(fp));
  ULONG_PTR words[128] = {};
  SIZE_T bytes = 0;
  if (!ReadProcessMemory(process, reinterpret_cast<LPCVOID>(sp), words,
                         sizeof(words), &bytes) ||
      bytes == 0) {
    AppendDebugLog("stack| pid=" + std::to_string(pid) +
                   " tid=" + std::to_string(tid) +
                   " read-error=" + std::to_string(GetLastError()));
    CloseHandle(thread);
    return;
  }
  const std::vector<DebugModuleRange> modules = ReadDebugModuleRanges(process);
  const SIZE_T count = bytes / sizeof(words[0]);
  for (SIZE_T i = 0; i < count; ++i) {
    for (const DebugModuleRange& module : modules) {
      if (words[i] < module.base ||
          words[i] >= module.base + module.size) {
        continue;
      }
      AppendDebugLog("stack| pid=" + std::to_string(pid) +
                     " tid=" + std::to_string(tid) +
                     " slot=" + std::to_string(i) +
                     " value=" + DebugHex(words[i]) +
                     " module=" + DebugBaseName(module.name) +
                     " offset=" + DebugHex(words[i] - module.base));
      break;
    }
  }
  CloseHandle(thread);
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
        std::string parameters;
        const DWORD parameterCount =
            info.ExceptionRecord.NumberParameters > 4
                ? 4
                : info.ExceptionRecord.NumberParameters;
        for (DWORD i = 0; i < parameterCount; ++i) {
          parameters += " info" + std::to_string(i) + "=" +
                        DebugHex(info.ExceptionRecord.ExceptionInformation[i]);
        }
        AppendDebugLog("exception-detail| pid=" + std::to_string(eventPid) +
                       " flags=" + DebugHex(info.ExceptionRecord.ExceptionFlags) +
                       " parameters=" + std::to_string(parameterCount) +
                       parameters);
        if (code == EXCEPTION_BREAKPOINT) {
          LogExceptionStack(process, eventPid, event.dwThreadId);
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

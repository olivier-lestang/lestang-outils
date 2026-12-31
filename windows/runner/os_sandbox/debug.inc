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
        AppendDebugLog(
            "exception| pid=" + std::to_string(eventPid) +
            " firstChance=" + std::to_string(info.dwFirstChance) +
            " code=" + DebugHex(code) +
            " address=" +
            DebugHex(reinterpret_cast<ULONG_PTR>(
                info.ExceptionRecord.ExceptionAddress)));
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
        const std::string name = ReadLoadDllName(process, info);
        AppendDebugLog("load| pid=" + std::to_string(eventPid) +
                       " base=" +
                       DebugHex(reinterpret_cast<ULONG_PTR>(info.lpBaseOfDll)) +
                       " name=" + name);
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

#include "os_sandbox.h"

#include <flutter/method_call.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <windows.h>

#include <string>
#include <vector>

namespace {

HANDLE g_job = nullptr;

std::wstring ToWide(const std::string &s) {
  if (s.empty()) return std::wstring();
  int n = MultiByteToWideChar(CP_UTF8, 0, s.c_str(), -1, nullptr, 0);
  if (n <= 1) return std::wstring();
  std::wstring w(static_cast<size_t>(n) - 1, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, s.c_str(), -1, w.data(), n);
  return w;
}

// The sandbox of the child: one process, no UI of its own, killed
// when the job handle closes ( the app dies ), a memory cap.
void EnsureJob() {
  if (g_job) return;
  g_job = CreateJobObjectW(nullptr, nullptr);
  if (!g_job) return;
  JOBOBJECT_EXTENDED_LIMIT_INFORMATION ext = {};
  ext.BasicLimitInformation.LimitFlags =
      JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE |
      JOB_OBJECT_LIMIT_ACTIVE_PROCESS |
      JOB_OBJECT_LIMIT_JOB_MEMORY |
      JOB_OBJECT_UILIMIT_HANDLES |
      JOB_OBJECT_UILIMIT_DESKTOP |
      JOB_OBJECT_UILIMIT_EXITWINDOWS |
      JOB_OBJECT_UILIMIT_DISPLAYSETTINGS |
      JOB_OBJECT_UILIMIT_GLOBALATOMS |
      JOB_OBJECT_UILIMIT_SYSTEMPARAMETERS |
      JOB_OBJECT_UILIMIT_READCLIPBOARD |
      JOB_OBJECT_UILIMIT_WRITECLIPBOARD;
  ext.BasicLimitInformation.ActiveProcessLimit = 1;
  ext.BasicLimitInformation.JobMemoryLimit = 512ull * 1024 * 1024;
  SetInformationJobObject(g_job, JobObjectExtendedLimitInformation, &ext,
                          sizeof(ext));
}

// A low integrity token: the child cannot write outside the low
// integrity locations ( its temp folder ) nor touch other apps.
HANDLE LowIntegrityToken() {
  HANDLE token = nullptr;
  if (!OpenProcessToken(GetCurrentProcess(), TOKEN_DUPLICATE, &token)) {
    return nullptr;
  }
  HANDLE primary = nullptr;
  if (!DuplicateTokenEx(token, 0, nullptr, SecurityIdentification,
                        TokenPrimary, &primary)) {
    CloseHandle(token);
    return nullptr;
  }
  CloseHandle(token);
  PSID lowSid = nullptr;
  if (!ConvertStringSidToSidW(L"S-1-16-4096", &lowSid)) {
    CloseHandle(primary);
    return nullptr;
  }
  const DWORD sidLen = GetSidLengthSid(lowSid);
  const DWORD bufSize = static_cast<DWORD>(sizeof(TOKEN_MANDATORY_LABEL)) + sidLen;
  std::vector<BYTE> buf(bufSize);
  auto *tml = reinterpret_cast<TOKEN_MANDATORY_LABEL *>(buf.data());
  tml->Label.Attributes = SE_GROUP_INTEGRITY;
  tml->Label.Sid = reinterpret_cast<PSID>(buf.data() + sizeof(TOKEN_MANDATORY_LABEL));
  CopySid(sidLen, tml->Label.Sid, lowSid);
  const BOOL set = SetTokenInformation(primary, TokenIntegrityLevel,
                                       buf.data(), bufSize);
  LocalFree(lowSid);
  if (!set) {
    CloseHandle(primary);
    return nullptr;
  }
  return primary;
}

// Spawns the child, tries the low integrity token first, falls back
// to a plain CreateProcess confined by the Job Object alone.
DWORD Spawn(const std::string &exe, const std::vector<std::string> &args,
            const std::string &workDir, bool *usedLowIntegrity) {
  EnsureJob();
  std::wstring cmd = L"\"" + ToWide(exe) + L"\"";
  for (const auto &a : args) {
    cmd += L" \"" + ToWide(a) + L"\"";
  }
  const std::wstring dir = workDir.empty() ? std::wstring() : ToWide(workDir);
  STARTUPINFOW si = {};
  si.cb = sizeof(si);
  PROCESS_INFORMATION pi = {};
  HANDLE primary = LowIntegrityToken();
  BOOL ok = FALSE;
  if (primary) {
    ok = CreateProcessWithTokenW(primary, 0, ToWide(exe).c_str(), cmd.data(),
                                 0, nullptr, dir.empty() ? nullptr : dir.c_str(),
                                 &si, &pi);
  }
  if (!ok) {
    CloseHandle(primary);
    primary = nullptr;
    ok = CreateProcessW(nullptr, cmd.data(), nullptr, nullptr, FALSE, 0,
                        nullptr, dir.empty() ? nullptr : dir.c_str(), &si,
                        &pi);
  }
  if (!ok) return 0;
  if (usedLowIntegrity) *usedLowIntegrity = primary != nullptr;
  if (primary) CloseHandle(primary);
  if (g_job) AssignProcessToJobObject(g_job, pi.hProcess);
  CloseHandle(pi.hThread);
  CloseHandle(pi.hProcess);
  return pi.dwProcessId;
}

void HandleCall(
    const flutter::MethodCall<flutter::EncodableValue> &call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  if (call.method_name() == "spawn") {
    const auto *args = std::get_if<flutter::EncodableMap>(call.arguments());
    std::string exe, workDir;
    std::vector<std::string> argv;
    if (args) {
      for (const auto &kv : *args) {
        const auto *k = std::get_if<std::string>(&kv.first);
        if (!k) continue;
        if (*k == "exe") {
          if (const auto *v = std::get_if<std::string>(&kv.second)) exe = *v;
        } else if (*k == "workDir") {
          if (const auto *v = std::get_if<std::string>(&kv.second)) workDir = *v;
        } else if (*k == "args") {
          if (const auto *v = std::get_if<flutter::EncodableList>(&kv.second)) {
            for (const auto &e : *v) {
              if (const auto *s = std::get_if<std::string>(&e)) argv.push_back(*s);
            }
          }
        }
      }
    }
    bool low = false;
    const DWORD pid = Spawn(exe, argv, workDir, &low);
    if (pid == 0) {
      result->Error("spawn_failed", "CreateProcess failed");
      return;
    }
    flutter::EncodableMap r;
    r[flutter::EncodableValue("pid")] = flutter::EncodableValue(static_cast<int>(pid));
    r[flutter::EncodableValue("lowIntegrity")] = flutter::EncodableValue(low);
    result->Success(flutter::EncodableValue(r));
  } else if (call.method_name() == "kill") {
    const auto *args = std::get_if<flutter::EncodableMap>(call.arguments());
    int pid = 0;
    if (args) {
      for (const auto &kv : *args) {
        const auto *k = std::get_if<std::string>(&kv.first);
        if (k && *k == "pid") {
          if (const auto *v = std::get_if<int32_t>(&kv.second)) pid = *v;
        }
      }
    }
    bool ok = false;
    if (pid > 0) {
      HANDLE h = OpenProcess(PROCESS_TERMINATE, FALSE, static_cast<DWORD>(pid));
      if (h) {
        ok = TerminateProcess(h, 1) != FALSE;
        CloseHandle(h);
      }
    }
    result->Success(flutter::EncodableValue(ok));
  } else {
    result->NotImplemented();
  }
}

}  // namespace

void RegisterOsSandboxChannel(flutter::FlutterEngine *engine) {
  if (!engine) return;
  auto channel =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          engine->messenger(), "os_sandbox",
          &flutter::StandardMethodCodec::GetInstance());
  channel->SetMethodCallHandler(
      [](const flutter::MethodCall<flutter::EncodableValue> &call,
         std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
             result) { HandleCall(call, std::move(result)); });
  // the channel must outlive the registration: a static keeps it
  static auto *keep = channel.release();
  (void)keep;
}

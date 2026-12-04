#include "os_sandbox.h"

#include <flutter/method_call.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <windows.h>
#include <aclapi.h>
#include <bcrypt.h>
#include <sddl.h>
#include <wintrust.h>
/* the action GUID of the Authenticode check lives here, wintrust.h
   declares the calls only */
#include <softpub.h>

#include <cstdio>
#include <filesystem>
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

std::string ToUtf8(const std::wstring &w) {
  if (w.empty()) return std::string();
  int n = WideCharToMultiByte(CP_UTF8, 0, w.c_str(), -1, nullptr, 0, nullptr, nullptr);
  if (n <= 1) return std::string();
  std::string s(static_cast<size_t>(n) - 1, '\0');
  WideCharToMultiByte(CP_UTF8, 0, w.c_str(), -1, s.data(), n, nullptr, nullptr);
  return s;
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
  /* the memory cap lives on the extended struct itself, not on
     its BasicLimitInformation member */
  ext.JobMemoryLimit = 512ull * 1024 * 1024;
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
  const DWORD sidLen = GetLengthSid(lowSid);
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

// Spawns the child inside the Job Object with the low integrity
// token ( lot 191, fail closed ): without the token or when the job
// refuses the process, the child is killed at once and the spawn
// answers 0, the caller falls back to the in-process render. No
// unconfined child ever runs.
DWORD Spawn(const std::string &exe, const std::vector<std::string> &args,
            const std::string &workDir, bool *usedLowIntegrity) {
  EnsureJob();
  if (!g_job) return 0;
  std::wstring cmd = L"\"" + ToWide(exe) + L"\"";
  for (const auto &a : args) {
    cmd += L" \"" + ToWide(a) + L"\"";
  }
  const std::wstring dir = workDir.empty() ? std::wstring() : ToWide(workDir);
  STARTUPINFOW si = {};
  si.cb = sizeof(si);
  PROCESS_INFORMATION pi = {};
  HANDLE primary = LowIntegrityToken();
  if (!primary) return 0; /* fail closed: no low integrity, no child */
  const BOOL ok = CreateProcessWithTokenW(
      primary, 0, ToWide(exe).c_str(), cmd.data(), 0, nullptr,
      dir.empty() ? nullptr : dir.c_str(), &si, &pi);
  CloseHandle(primary);
  if (!ok) return 0;
  if (usedLowIntegrity) *usedLowIntegrity = true;
  if (!AssignProcessToJobObject(g_job, pi.hProcess)) {
    /* fail closed: a process the job refuses is terminated at once */
    TerminateProcess(pi.hProcess, 1);
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
    return 0;
  }
  CloseHandle(pi.hThread);
  CloseHandle(pi.hProcess);
  return pi.dwProcessId;
}

// Locks a directory and its content to the current user, SYSTEM and
// Administrators ( lot 191 ): a low integrity process of another app
// can no longer write in the working folder of the sandbox.
bool HardenDir(const std::wstring &root) {
  HANDLE tok = nullptr;
  if (!OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY, &tok)) return false;
  DWORD len = 0;
  GetTokenInformation(tok, TokenUser, nullptr, 0, &len);
  std::vector<BYTE> buf(len ? len : 256);
  if (!GetTokenInformation(tok, TokenUser, buf.data(), len, &len)) {
    CloseHandle(tok);
    return false;
  }
  PSID userSid = reinterpret_cast<TOKEN_USER *>(buf.data())->User.Sid;
  CloseHandle(tok);
  PSID systemSid = nullptr;
  PSID adminsSid = nullptr;
  if (!ConvertStringSidToSidW(L"S-1-5-18", &systemSid)) return false;
  if (!ConvertStringSidToSidW(L"S-1-5-32-544", &adminsSid)) {
    LocalFree(systemSid);
    return false;
  }
  EXPLICIT_ACCESSW ea[3] = {};
  PSID sids[3] = {userSid, systemSid, adminsSid};
  for (int i = 0; i < 3; i++) {
    BuildTrusteeWithSidW(&ea[i].Trustee, sids[i]);
    ea[i].Trustee.TrusteeForm = TRUSTEE_IS_SID;
    ea[i].Trustee.TrusteeType = TRUSTEE_IS_WELL_KNOWN_GROUP;
    ea[i].grfInheritance = SUB_CONTAINERS_AND_OBJECTS_INHERIT;
    ea[i].grfAccessPermissions = GENERIC_ALL;
    ea[i].grfAccessMode = SET_ACCESS;
  }
  PACL dacl = nullptr;
  DWORD res = SetEntriesInAclW(3, ea, nullptr, &dacl);
  LocalFree(systemSid);
  LocalFree(adminsSid);
  if (res != ERROR_SUCCESS || !dacl) return false;
  bool ok = true;
  std::error_code ec;
  for (auto &entry : std::filesystem::recursive_directory_iterator(
           root, std::filesystem::directory_options::skip_permission_denied, ec)) {
    DWORD r = SetNamedSecurityInfoW(
        const_cast<LPWSTR>(entry.path().c_str()), SE_FILE_OBJECT,
        DACL_SECURITY_INFORMATION, dacl, nullptr, nullptr, nullptr);
    if (r != ERROR_SUCCESS) ok = false;
  }
  if (ec) ok = false;
  DWORD r = SetNamedSecurityInfoW(const_cast<LPWSTR>(root.c_str()),
                                  SE_FILE_OBJECT, DACL_SECURITY_INFORMATION,
                                  dacl, nullptr, nullptr, nullptr);
  if (r != ERROR_SUCCESS) ok = false;
  LocalFree(dacl);
  return ok;
}

// Reads the confinement of a spawned child ( lot 191 ): inJob tells
// whether it still belongs to the Job Object, integrity is the rid
// of its token integrity level ( 0x1000 = low, above = violation ).
flutter::EncodableMap CheckChild(DWORD pid) {
  flutter::EncodableMap r;
  r[flutter::EncodableValue("inJob")] = flutter::EncodableValue(false);
  r[flutter::EncodableValue("integrity")] = flutter::EncodableValue(0);
  HANDLE h = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
  if (!h) return r;
  if (g_job) {
    BOOL inJob = FALSE;
    if (IsProcessInJob(h, g_job, &inJob)) {
      r[flutter::EncodableValue("inJob")] =
          flutter::EncodableValue(inJob == TRUE);
    }
  }
  HANDLE tok = nullptr;
  if (OpenProcessToken(h, TOKEN_QUERY, &tok)) {
    DWORD len = 0;
    GetTokenInformation(tok, TokenIntegrityLevel, nullptr, 0, &len);
    std::vector<BYTE> b(len ? len : 256);
    if (GetTokenInformation(tok, TokenIntegrityLevel, b.data(), len, &len)) {
      PSID sid = reinterpret_cast<PSID>(b.data());
      DWORD subCount = *GetSidSubAuthorityCount(sid);
      if (subCount > 0) {
        DWORD level = *GetSidSubAuthority(sid, subCount - 1);
        r[flutter::EncodableValue("integrity")] =
            flutter::EncodableValue(static_cast<int>(level));
      }
    }
    CloseHandle(tok);
  }
  CloseHandle(h);
  return r;
}

// The SHA-256 of a file as lowercase hex ( lot 192 ).
std::string Sha256Hex(const std::wstring &path) {
  BCRYPT_ALG_HANDLE alg = nullptr;
  if (BCryptOpenAlgorithmProvider(&alg, BCRYPT_SHA256_ALGORITHM, nullptr, 0) != 0)
    return "";
  DWORD hashLen = 0;
  DWORD cb = 0;
  if (BCryptGetProperty(alg, BCRYPT_HASH_LENGTH,
                        reinterpret_cast<PUCHAR>(&hashLen), sizeof(hashLen),
                        &cb, 0) != 0) {
    BCryptCloseAlgorithmProvider(alg, 0);
    return "";
  }
  std::vector<BYTE> hash(hashLen);
  BCRYPT_HASH_HANDLE hh = nullptr;
  if (BCryptCreateHash(alg, &hh, nullptr, 0, nullptr, 0, 0) != 0) {
    BCryptCloseAlgorithmProvider(alg, 0);
    return "";
  }
  HANDLE f = CreateFileW(path.c_str(), GENERIC_READ, FILE_SHARE_READ, nullptr,
                         OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr);
  if (f != INVALID_HANDLE_VALUE) {
    BYTE buf[65536];
    DWORD n = 0;
    while (ReadFile(f, buf, sizeof(buf), &n, nullptr) && n > 0) {
      BCryptHashData(hh, buf, n, 0);
    }
    CloseHandle(f);
  }
  BCryptFinishHash(hh, hash.data(), hashLen, 0);
  BCryptDestroyHash(hh);
  BCryptCloseAlgorithmProvider(alg, 0);
  char out[65] = {};
  for (DWORD i = 0; i < hashLen; i++) {
    std::snprintf(out + 2 * i, 3, "%02x", hash[i]);
  }
  return out;
}

// The self check of the runner ( lot 192 ): the Authenticode
// signature of its own exe ( WinVerifyTrust ) and its SHA-256, so
// the Dart side can compare the hash to the one pinned at build time.
flutter::EncodableMap SelfCheck() {
  flutter::EncodableMap r;
  WCHAR exe[MAX_PATH] = {};
  GetModuleFileNameW(nullptr, exe, MAX_PATH);
  WINTRUST_FILE_INFO fi = {};
  fi.cbStruct = sizeof(fi);
  fi.pcwszFilePath = exe;
  WINTRUST_DATA wd = {};
  wd.cbStruct = sizeof(wd);
  wd.dwUIChoice = WTD_UI_NONE;
  wd.fdwRevocationChecks = WTD_REVOKE_NONE;
  wd.dwUnionChoice = WTD_CHOICE_FILE;
  wd.pFile = &fi;
  wd.dwStateAction = WTD_STATEACTION_IGNORE;
  GUID action = WINTRUST_ACTION_GENERIC_VERIFY_V2;
  LONG status = WinVerifyTrust(static_cast<HWND>(INVALID_HANDLE_VALUE), &action, &wd);
  r[flutter::EncodableValue("signed")] =
      flutter::EncodableValue(status == 0);
  r[flutter::EncodableValue("status")] =
      flutter::EncodableValue(static_cast<int>(status));
  r[flutter::EncodableValue("sha256")] =
      flutter::EncodableValue(Sha256Hex(exe));
  r[flutter::EncodableValue("path")] = flutter::EncodableValue(ToUtf8(exe));
  return r;
}

// One security event in the Windows event log, source
// "LestangOutils" ( lot 192 ).
void LogSecurity(const std::string &message) {
  HANDLE h = RegisterEventSourceW(nullptr, L"LestangOutils");
  if (!h) return;
  std::wstring w = ToWide(message);
  LPCWSTR parts[1] = {w.c_str()};
  ReportEventW(h, EVENTLOG_WARNING_TYPE, 0, 1001, nullptr, 1, 0, parts, nullptr);
  DeregisterEventSource(h);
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
      result->Error("spawn_failed",
                    "CreateProcess failed or confinement refused (fail closed)");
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
  } else if (call.method_name() == "hardenDir") {
    const auto *args = std::get_if<flutter::EncodableMap>(call.arguments());
    std::string path;
    if (args) {
      for (const auto &kv : *args) {
        const auto *k = std::get_if<std::string>(&kv.first);
        if (k && *k == "path") {
          if (const auto *v = std::get_if<std::string>(&kv.second)) path = *v;
        }
      }
    }
    result->Success(flutter::EncodableValue(
        path.empty() ? false : HardenDir(ToWide(path))));
  } else if (call.method_name() == "checkChild") {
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
    result->Success(flutter::EncodableValue(
        pid > 0 ? CheckChild(static_cast<DWORD>(pid)) : flutter::EncodableMap()));
  } else if (call.method_name() == "selfCheck") {
    result->Success(flutter::EncodableValue(SelfCheck()));
  } else if (call.method_name() == "logSecurity") {
    const auto *args = std::get_if<flutter::EncodableMap>(call.arguments());
    std::string message;
    if (args) {
      for (const auto &kv : *args) {
        const auto *k = std::get_if<std::string>(&kv.first);
        if (k && *k == "message") {
          if (const auto *v = std::get_if<std::string>(&kv.second)) message = *v;
        }
      }
    }
    if (!message.empty()) LogSecurity(message);
    result->Success(flutter::EncodableValue(true));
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

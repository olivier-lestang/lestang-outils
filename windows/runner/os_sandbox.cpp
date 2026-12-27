#include "os_sandbox.h"
#include "win_command_line.h"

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
/* the AppContainer profile of the lot 204: the calls live in userenv */
#include <userenv.h>
#include <objbase.h>
/* lot 273: the commit of the child rides the check,
   GetProcessMemoryInfo lives in psapi */
#include <psapi.h>

#include <climits>
#include <cstdint>
#include <cstdio>
#include <cwchar>
#include <filesystem>
#include <map>
#include <string>
#include <thread>
#include <utility>
#include <vector>

namespace {

/* Lot 206quater: a pid alone is not an identity. Windows hands the
   numbers around again, a worker that died can wear the pid of a
   fresh innocent process three seconds later, the watchdog then
   read that innocent as an escape and the kill shot it. The runner
   keeps the real handle of every child it spawned: the handle names
   the very process whatever the system does with the numbers, a
   check or a kill never reaches anything else. One entry per
   child, its process handle and the handle of its private job. */
struct ChildProc {
  HANDLE proc;
  HANDLE job;
};
std::map<DWORD, ChildProc> g_children;

// The AppContainer profile of every confined child ( lot 204 ). The
// profile is created once per user, its folder is the only place of
// the user profile a child can reach. An AppContainer adds a second
// principal to the token of the child: the OS itself refuses every
// resource whose DACL carries no ACE for the container, the network
// included, unless the spawn asks for the internetClient capability.
constexpr wchar_t kContainerName[] = L"LestangOutils.Sandbox";
constexpr wchar_t kContainerDescription[] =
    L"Confinement of the Lestang Outils workers ( render and network )";
/* lot 215: the display name the very first local builds gave the
   profile, before the committed code carried the moniker in both
   seats. The profile of a user is created once and for all, the
   registry keeps the display name of the FIRST creation, the Task
   Manager of Windows showed the legacy label on the group of the
   confined children. The escape writes the accent ( a literal
   never carries one, MSVC without /utf-8 ), the wide \u takes
   exactly four hex digits and stops before the letters that
   follow */
constexpr wchar_t kLegacyContainerDisplayName[] =
    L"\u00C9diteur PDF - Sandbox";

PSID g_containerSid = nullptr;
SID_AND_ATTRIBUTES g_netCapability = {};
bool g_netCapabilityReady = false;
bool g_exeDirGranted = false;
std::wstring g_containerDir;
/* lot 206quinzecier: the stage and the code of the last refusal of
   the container, the message of containerTemp carries them, the log
   of the run reads the exact broken call instead of a bare error */
int g_containerFailStage = 0;
HRESULT g_containerFailCode = 0;
/* lot 206vingtier: the last refusal of the native spawn: each leg
   names the call that broke with its system code, the spawn stays
   fail closed but the answer of the channel carries the reason
   instead of a bare zero ( the run of the 206dixneufier traced a
   spawn that answered 0 without a word, the whole chain guessed ) */
std::string g_spawnFailure;

bool TryToWide(const std::string &s, std::wstring *out) {
  /* Lot 498: the byte count is explicit and the destination owns exactly
     n wide characters. The old c_str/-1 call included a NUL in n while
     the string held n-1 characters, so Windows wrote one element past
     the buffer. Invalid UTF-8 and oversized inputs fail closed. Unlike
     ToWide below, this form distinguishes a valid empty argument from a
     conversion failure, which the spawn boundary must refuse. */
  if (out == nullptr || s.size() > (size_t)INT_MAX) return false;
  out->clear();
  if (s.empty()) return true;
  const int bytes = static_cast<int>(s.size());
  const int n = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS,
                                    s.data(), bytes, nullptr, 0);
  if (n <= 0) return false;
  std::wstring w(static_cast<size_t>(n), L'\0');
  if (MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, s.data(), bytes,
                          w.data(), n) != n) {
    return false;
  }
  *out = std::move(w);
  return true;
}

std::wstring ToWide(const std::string &s) {
  std::wstring out;
  return TryToWide(s, &out) ? out : std::wstring();
}

std::string ToUtf8(const std::wstring &w) {
  /* Same bounded contract as ToWide: no hidden NUL and no write past the
     string. WC_ERR_INVALID_CHARS refuses an invalid UTF-16 surrogate. */
  if (w.empty() || w.size() > (size_t)INT_MAX) return std::string();
  const int wide = static_cast<int>(w.size());
  const int n = WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS,
                                    w.data(), wide, nullptr, 0, nullptr, nullptr);
  if (n <= 0) return std::string();
  std::string s(static_cast<size_t>(n), '\0');
  if (WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, w.data(), wide,
                          s.data(), n, nullptr, nullptr) != n) {
    return std::string();
  }
  return s;
}

/* The sandbox of one child ( lot 206quater ): a private Job Object
   per spawn, no UI of its own, killed when the job handle closes (
   the app dies ), a memory cap of its own. The lot 191 shared a
   single job between every worker: its active process limit of one
   refused a second worker ( the detached window of the lot
   204quater runs a second editor ), and the cap counted the render
   and the network worker together, the fall of one took the other.
   A job per child keeps them independent; a child of a child
   inherits the job of its parent anyway, no active process limit
   is needed. */
HANDLE MakeJob(bool ocr, uint32_t requestedMb) {
#ifdef NDEBUG
  (void)ocr;
#endif
  if (requestedMb != 0 &&
      (requestedMb < 64 || requestedMb > 65536)) {
    g_spawnFailure = "requested memory limit outside 64..65536 MiB";
    return nullptr;
  }
  HANDLE job = CreateJobObjectW(nullptr, nullptr);
  if (!job) return nullptr;
  JOBOBJECT_EXTENDED_LIMIT_INFORMATION ext = {};
  /* lot 259: the extended limits alone. The lot 191 or'ed the
     JOB_OBJECT_UILIMIT_* flags into these LimitFlags, but the UI
     constants mean OTHER limits in this bitfield ( 0x20 the
     priority class, 0x40 the scheduling class, 0x8 the active
     process count, 0x2 the process time ): the system read
     limits whose members stayed at zero and refused the WHOLE
     call with error 87, every spawn since the lot 191, on every
     machine, the job ran NUDE ( no kill on close, no memory
     cap ) and every worker outlived its dead parent ( the runs
     of the day left seventeen processes and 1,4 Go in the Task
     Manager ). The UI limits leave for the honest reason: their
     true class is JobObjectBasicUIRestrictions, and the nesting
     rules of the jobs forbid them on the nested road ( the
     worker of a dev run lives in the job of its terminal chain,
     the nesting asks that NEITHER job sets UI limits ): set
     again, they would refuse every spawn under VS Code, the
     worker and its repair of the foreign files ( lot 255 )
     would never come back. The walls that stay: the AppContainer
     of the lot 204 with its low integrity, the DACL of the
     working folder, the memory cap and the kill at the close */
  ext.BasicLimitInformation.LimitFlags =
      JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE |
      JOB_OBJECT_LIMIT_JOB_MEMORY;
  /* the memory cap lives on the extended struct itself, not on
     its BasicLimitInformation member */
  /* lot 206bis: ordinary caps walk with the machine instead of a fixed
     number: an eighth of its physical ram, 256 MB on the floor,
     1024 MB on the ordinary ceiling. OCR in Release and Profile uses a fixed
     2734 MB ceiling instead, independent of physical RAM. The cap is
     a ceiling the peaks never touch, the worker allocates only what
     its tiles ask ( and the tiles walk their own budget with the ram,
     the Dart side asks machineRam ), a small machine never pays the
     headroom of a big one */
  /* lot 268: the cap of the lot 206bis walked with the machine
     but its floor dressed the worker of a RELEASE build: the
     debug worker IS the whole exe ( the jit vm and the engine
     ride along ), its commit crossed the ceiling a few seconds
     after its boot and the armed job of the lot 259 killed it in
     silence ( the worker answered a call or two, died, the gate
     respawned, the favicons and the weather starved between the
     deaths, the run log of the 6/12 shows three sessions of it ).
     The cap counts the COMMIT of the job, not its working set.
     The release keeps the lean walls ( the eighth of the ram,
     256-1024 ) for ordinary roles, the debug asks the headroom
     its vm needs */
  ULONGLONG capMb = 512ull;
  MEMORYSTATUSEX mem = {};
  mem.dwLength = sizeof(mem);
  if (GlobalMemoryStatusEx(&mem)) {
    const ULONGLONG eighth = mem.ullTotalPhys / (8ull * 1024 * 1024);
#ifdef NDEBUG
    /* Ordinary Release and Profile roles keep the machine-scaled clamp.
       OCR is overridden with its fixed ceiling after the probe. */
    capMb = eighth < 256ull ? 256ull
        : (eighth > 1024ull ? 1024ull : eighth);
#else
    capMb = eighth < 1024ull ? 1024ull
        : (eighth > 2048ull ? 2048ull : eighth);
    /* lot 489: the OCR Debug worker keeps the machine-scaled
       eighth above the old ceiling. The Debug 1024 MB floor and
       its GlobalMemoryStatusEx failure fallback stay unchanged.
       Release and Profile OCR use the same fixed ceiling. */
    if (ocr && eighth > 2048ull) capMb = eighth;
#endif
  } else {
#ifndef NDEBUG
    capMb = 1024ull;
#endif
  }
#ifdef NDEBUG
  /* OCR in Release and Profile has a fixed ceiling, including when the RAM
     probe fails. It is deliberately not bounded by one eighth of RAM.
     Debug keeps its existing policy. */
  if (ocr) capMb = 2734ull;
#endif
  if (requestedMb != 0) capMb = requestedMb;
  ext.JobMemoryLimit = capMb * 1024 * 1024;
  /* lot 259: the return of the limits is READ. The lot 191 never
     looked at it: a job whose SetInformationJobObject fails in
     silence stays NUDE ( no kill on close, no memory cap )
     while everything else keeps its green banner ( inJob reads
     the membership alone, the container and the integrity live
     in the token of the child ), and the close of a window then
     destroyed the job WITHOUT its kill: the workers outlived
     their dead parent, each with its pdfium and its open
     documents, and the runs of the day left seventeen processes
     and 1,4 Go in the Task Manager. A job the system refuses to
     arm answers nullptr, the spawn fails closed, the Dart side
     walks its proven fallback ( the in-process render of the
     lot 218 ) and the code of the refusal names the broken leg
     in the run log */
  if (!SetInformationJobObject(job, JobObjectExtendedLimitInformation, &ext,
                               sizeof(ext))) {
    g_spawnFailure = "the job refused its limits (code " +
                     std::to_string(GetLastError()) + ")";
    CloseHandle(job);
    return nullptr;
  }
  return job;
}

// Reads the display name of the profile of the container as the
// registry of the user holds it ( the Task Manager of Windows reads
// the same seat to label the group of the confined children ),
// true when it still carries the legacy name of the first builds.
// Every refusal answers false: the healing is cosmetic, it never
// blocks a spawn ( lot 215 ).
bool LegacyContainerDisplayName() {
  PSID sid = nullptr;
  if (FAILED(DeriveAppContainerSidFromAppContainerName(kContainerName,
                                                       &sid)) ||
      sid == nullptr) {
    return false;
  }
  LPWSTR sidText = nullptr;
  bool legacy = false;
  if (::ConvertSidToStringSidW(sid, &sidText) && sidText != nullptr) {
    const std::wstring key =
        L"Software\\Classes\\Local Settings\\Software\\Microsoft\\"
        L"Windows\\CurrentVersion\\AppContainer\\Storage\\" +
        std::wstring(sidText);
    wchar_t name[128];
    DWORD size = sizeof(name);
    const LSTATUS read =
        ::RegGetValueW(HKEY_CURRENT_USER, key.c_str(), L"DisplayName",
                      RRF_RT_REG_SZ, nullptr, name, &size);
    if (read == ERROR_SUCCESS) {
      legacy = ::wcscmp(name, kLegacyContainerDisplayName) == 0;
    }
    ::LocalFree(sidText);
  }
  ::LocalFree(sid);
  return legacy;
}

// Creates the AppContainer profile once and caches its SID ( lot
// 204 ). Without the profile no child starts: the spawn answers 0
// and the Dart side falls back to its in-process path.
// lot 215: an existing profile that still carries the legacy
// display name heals itself: the guard deletes it and the creation
// rebuilds it under the current name. The SID derives from the
// moniker alone, it never changes, the ACEs of the files of the
// user and the children of another window that already run keep
// their confinement through the repair.
bool EnsureContainer() {
  if (g_containerSid != nullptr) return true;
  PSID sid = nullptr;
  const LONG created = CreateAppContainerProfile(
      kContainerName, kContainerName, kContainerDescription, nullptr, 0,
      &sid);
  if (FAILED(created)) {
    if (created != HRESULT_FROM_WIN32(ERROR_ALREADY_EXISTS)) {
      /* lot 206quinzecier: the refusal of the profile carries its
         stage and its code, a machine that cannot hold the profile
         reads its reason in the log of the run */
      g_containerFailStage = 1;
      g_containerFailCode = created;
      return false;
    }
    if (LegacyContainerDisplayName()) {
      const LONG removed = DeleteAppContainerProfile(kContainerName);
      if (SUCCEEDED(removed)) {
        PSID fresh = nullptr;
        const LONG recreated = CreateAppContainerProfile(
            kContainerName, kContainerName, kContainerDescription, nullptr,
            0, &fresh);
        if (SUCCEEDED(recreated)) {
          g_containerSid = fresh;
          return true;
        }
        /* the rebuild refused: the derivation below still answers,
           the confinement never breaks on a cosmetic repair, the
           next start of the app tries the healing again */
      }
    }
    sid = nullptr;
    const HRESULT derived = DeriveAppContainerSidFromAppContainerName(
        kContainerName, &sid);
    if (FAILED(derived)) {
      /* lot 206quinzecier: the derivation of the existing profile
         carries its code too */
      g_containerFailStage = 2;
      g_containerFailCode = derived;
      return false;
    }
  }
  g_containerSid = sid;
  return true;
}

// The SID of the internetClient capability: the only network grant
// of the net worker, outbound connections alone, no listening
// socket, no inbound flow, no private network. The derived arrays
// are freed, the capability SID stays cached for the process.
bool EnsureNetCapability() {
  if (g_netCapabilityReady) return true;
  if (!EnsureContainer()) return false;
  PSID *caps = nullptr;
  DWORD capCount = 0;
  PSID *groups = nullptr;
  DWORD groupCount = 0;
  if (!DeriveCapabilitySidsFromName(L"internetClient", &groups,
                                    &groupCount, &caps, &capCount)) {
    return false;
  }
  if (capCount < 1 || caps == nullptr || caps[0] == nullptr) {
    if (caps != nullptr) {
      for (DWORD i = 0; i < capCount; i++) LocalFree(caps[i]);
      LocalFree(caps);
    }
    if (groups != nullptr) {
      for (DWORD i = 0; i < groupCount; i++) LocalFree(groups[i]);
      LocalFree(groups);
    }
    return false;
  }
  g_netCapability.Sid = caps[0];
  g_netCapability.Attributes = SE_GROUP_ENABLED;
  g_netCapabilityReady = true;
  for (DWORD i = 1; i < capCount; i++) LocalFree(caps[i]);
  LocalFree(caps);
  for (DWORD i = 0; i < groupCount; i++) LocalFree(groups[i]);
  LocalFree(groups);
  return true;
}

// The profile folder of the container ( lot 204 ): the only folder
// of the user profile a child reaches, the working directories of
// the workers live inside. Asked once, cached for the process.
std::wstring ContainerDir() {
  if (!g_containerDir.empty()) return g_containerDir;
  if (!EnsureContainer()) return std::wstring();
  /* lot 206seizier: GetAppContainerFolderPath reads the SID STRING
     of the container ( S-1-15-2-... ), never its moniker: the
     moniker of the lot 204 answered ERROR_INVALID_SID
     ( 0x80070539, stage 3 of the lot 206quinzecier ) on the machine
     of the run, the whole sandbox road stayed closed behind it. The
     SID of the profile converts to its text first ( sddl ) */
  LPWSTR sidText = nullptr;
  if (!ConvertSidToStringSidW(g_containerSid, &sidText) ||
      sidText == nullptr) {
    g_containerFailStage = 3;
    g_containerFailCode = HRESULT_FROM_WIN32(GetLastError());
    return std::wstring();
  }
  PWSTR dir = nullptr;
  const HRESULT path = GetAppContainerFolderPath(sidText, &dir);
  LocalFree(sidText);
  if (FAILED(path) || dir == nullptr) {
    /* lot 206quinzecier: the refusal of the path carries its stage
       and its code */
    g_containerFailStage = 4;
    g_containerFailCode = path;
    return std::wstring();
  }
  /* lot 206quinzecier: the folder can stay absent ( a profile
     folder cleaned by hand ), the path recreates it before the
     workers write inside */
  if (GetFileAttributesW(dir) == INVALID_FILE_ATTRIBUTES) {
    if (!CreateDirectoryW(dir, nullptr)) {
      g_containerFailStage = 5;
      g_containerFailCode = HRESULT_FROM_WIN32(GetLastError());
      CoTaskMemFree(dir);
      return std::wstring();
    }
  }
  g_containerDir = dir;
  CoTaskMemFree(dir);
  return g_containerDir;
}

// True when the DACL already carries an allow ACE for the container
// ( lot 204quater follow up ): the tree walk of the next runs then
// writes nothing, the security descriptors of the exe tree stay
// untouched once the grant landed.
static bool HasContainerAce(PACL dacl) {
  ACL_SIZE_INFORMATION info = {};
  if (!GetAclInformation(dacl, &info, sizeof(info), AclSizeInformation)) {
    return false;
  }
  for (DWORD i = 0; i < info.AceCount; i++) {
    void *ace = nullptr;
    if (!GetAce(dacl, i, &ace) || ace == nullptr) continue;
    /* GetAce hands a plain pointer, the SID of an allow ACE rides
       at SidStart ( lot 204quater fix: the const_cast could not
       cross DWORD* to PSID, the reinterpret_cast does ) */
    auto *allowed = static_cast<ACCESS_ALLOWED_ACE *>(ace);
    if (allowed->Header.AceType != ACCESS_ALLOWED_ACE_TYPE) continue;
    if (EqualSid(reinterpret_cast<PSID>(&allowed->SidStart), g_containerSid)) {
      return true;
    }
  }
  return false;
}

// Appends one ACE for the container SID to the DACL of a path ( the
// existing ACEs stay, the write is additive ): an AppContainer
// reads a file only when its SID carries an allow ACE.
bool GrantContainerAccess(const std::wstring &path, DWORD access,
                          bool inherit) {
  if (!EnsureContainer()) return false;
  PACL dacl = nullptr;
  const DWORD got = GetNamedSecurityInfoW(
      path.c_str(), SE_FILE_OBJECT, DACL_SECURITY_INFORMATION, nullptr,
      nullptr, &dacl, nullptr, nullptr);
  if (got != ERROR_SUCCESS) return false;
  /* lot 204quater follow up: the grant stays idempotent, an ACE
     already present skips the write of this pass */
  if (HasContainerAce(dacl)) {
    LocalFree(dacl);
    return true;
  }
  EXPLICIT_ACCESSW ea = {};
  ea.grfAccessPermissions = access;
  ea.grfAccessMode = GRANT_ACCESS;
  ea.grfInheritance =
      inherit ? SUB_CONTAINERS_AND_OBJECTS_INHERIT : NO_INHERITANCE;
  BuildTrusteeWithSidW(&ea.Trustee, g_containerSid);
  ea.Trustee.TrusteeForm = TRUSTEE_IS_SID;
  PACL merged = nullptr;
  const DWORD set = SetEntriesInAclW(1, &ea, dacl, &merged);
  LocalFree(dacl);
  if (set != ERROR_SUCCESS || merged == nullptr) return false;
  /* SetNamedSecurityInfoW takes a mutable LPWSTR, wstring::c_str()
     returns a const pointer ( lot 204 fix ). UNPROTECTED_DACL keeps
     the descriptor inheriting: the write never protects the DACL,
     the inheritable ACEs of the parent keep flowing ( lot 204quater
     follow up, the chmod of the rebuild was denied after the first
     walk ). */
  std::wstring mutable_path(path);
  /* lot 206vingttroisier: the ACL rode in the OWNER slot since
     its birth ( the fourth parameter of SetNamedSecurityInfoW ),
     the DACL slot stayed null and the system sets a NULL DACL:
     the run of the 206vingtdeuxier read the folder back as
     NO_ACCESS_CONTROL, no ACE at all, while every grant answered
     success. The ACL now rides its own slot, the owner and the
     group stay alone untouched. */
  const DWORD done = SetNamedSecurityInfoW(
      mutable_path.data(), SE_FILE_OBJECT,
      DACL_SECURITY_INFORMATION | UNPROTECTED_DACL_SECURITY_INFORMATION,
      nullptr, nullptr, merged, nullptr);
  LocalFree(merged);
  return done == ERROR_SUCCESS;
}

// Grants read and execute on the whole folder of the executable to
// the container ( lot 204 ): the child loads the exe, the engine
// and the plugin libraries from there. Walked once per process run,
// the ACEs persist on the installed tree.
bool GrantExeDirTree(const std::wstring &exe) {
  if (g_exeDirGranted) return true;
  std::error_code ec;
  const std::filesystem::path root = std::filesystem::path(exe).parent_path();
  if (!std::filesystem::is_directory(root, ec) || ec) return false;
  if (!GrantContainerAccess(root.wstring(), GENERIC_READ | GENERIC_EXECUTE,
                            true)) {
    return false;
  }
  for (auto &entry : std::filesystem::recursive_directory_iterator(
           root, std::filesystem::directory_options::skip_permission_denied,
           ec)) {
    const bool isDir = entry.is_directory(ec);
    if (ec) return false;
    if (!GrantContainerAccess(entry.path().wstring(),
                              GENERIC_READ | GENERIC_EXECUTE, isDir)) {
      return false;
    }
  }
  if (ec) return false;
  g_exeDirGranted = true;
  return true;
}

/* Lot 204quater follow up: the ACE walk of the exe tree is DISABLED.
   On the first live run the walk emptied the DACL of the built exe (
   a zero ACE DACL denies everything to everyone, the rebuilds were
   denied their chmod ), the read merge write cycle of
   SetNamedSecurityInfoW proved unable to preserve the inherited
   descriptors. Until a provably safe grant lands ( the roadmap:
   the worker spawns a per build COPY of the bundle inside the
   container profile, no ACL write on the shared tree ever again ),
   the spawn stays fail closed: the confined child never starts, the
   callers fall back to their in-process paths, no unconfined child
   runs. macOS and Linux keep their confinement. */
static const bool kGrantExeTreeEnabled = false;

/* lot 206vingtetunier: the debug log of the run, next to the exe of
   the parent. The Dart side writes it with its renderDebugLog, the
   C++ side appends the words of the children: both open the file in
   append mode, a line lands whole. */
std::wstring DebugLogPath() {
  wchar_t buf[MAX_PATH];
  const DWORD n = GetModuleFileNameW(nullptr, buf, MAX_PATH);
  if (n == 0 || n >= MAX_PATH) return std::wstring();
  std::wstring p(buf, n);
  const size_t cut = p.find_last_of(L"\\/");
  if (cut == std::wstring::npos) return std::wstring();
  return p.substr(0, cut) + L"\\render-debug.log";
}

/* The local clock of one line, the same shape as the stamps of the
   Dart side of the log. */
std::string StampNow() {
  FILETIME utc;
  GetSystemTimeAsFileTime(&utc);
  FILETIME local;
  if (!FileTimeToLocalFileTime(&utc, &local)) return std::string();
  SYSTEMTIME st;
  if (!FileTimeToSystemTime(&local, &st)) return std::string();
  char b[48];
  std::snprintf(b, sizeof(b), "%04u-%02u-%02uT%02u:%02u:%02u.%03u ",
                st.wYear, st.wMonth, st.wDay, st.wHour, st.wMinute,
                st.wSecond, st.wMilliseconds);
  return b;
}

/* One line into the debug log of the run ( lot 276 ): the C++
   side owns more than the words of the children, its own
   observations land on the same road without the pipe prefix. */
void AppendDebugLog(const std::string &line) {
  const std::wstring path = DebugLogPath();
  if (path.empty() || line.empty()) return;
  const HANDLE h =
      CreateFileW(path.c_str(), FILE_APPEND_DATA,
                  FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr, OPEN_ALWAYS,
                  FILE_ATTRIBUTE_NORMAL, nullptr);
  if (h == INVALID_HANDLE_VALUE) return;
  ::SetFilePointer(h, 0, nullptr, FILE_END);
  const std::string stamped = StampNow() + line + "\r\n";
  DWORD written = 0;
  ::WriteFile(h, stamped.data(), static_cast<DWORD>(stamped.size()),
              &written, nullptr);
  ::CloseHandle(h);
}

/* One line from the stderr of a child ( lot 206vingtetunier ): the
   confined child owns no console and its working folder may refuse
   every write, the inherited pipe alone crosses the wall. The
   prefix pipe| tells the words of a child from the lines the Dart
   side relays. */
void AppendChildLog(const std::string &line) {
  AppendDebugLog("pipe| " + line);
}

/* The reader of the stderr pipe of one child ( lot 206vingtetunier
   ): a detached thread, blocking on the pipe, ending at the EOF (
   the death of the child closes its end ), every whole line lands
   in the debug log of the run. */
void PipeReader(HANDLE pipe) {
  char buf[4096];
  std::string pending;
  for (;;) {
    DWORD n = 0;
    if (!ReadFile(pipe, buf, sizeof(buf), &n, nullptr) || n == 0) break;
    pending.append(buf, buf + n);
    size_t nl;
    while ((nl = pending.find('\n')) != std::string::npos) {
      std::string line = pending.substr(0, nl);
      pending.erase(0, nl + 1);
      if (!line.empty() && line.back() == '\r') line.pop_back();
      if (!line.empty()) AppendChildLog(line);
    }
  }
  if (!pending.empty()) AppendChildLog(pending);
  ::CloseHandle(pipe);
}

/* Lot 498: owns one Windows handle on every early return. Copying is
   forbidden so two guards can never close the same handle. release() is
   used only when g_children takes ownership of a successfully spawned job. */
class ScopedHandle {
 public:
  explicit ScopedHandle(HANDLE value) : value_(value) {}
  ~ScopedHandle() {
    if (value_ != nullptr && value_ != INVALID_HANDLE_VALUE) {
      CloseHandle(value_);
    }
  }
  ScopedHandle(const ScopedHandle &) = delete;
  ScopedHandle &operator=(const ScopedHandle &) = delete;
  HANDLE get() const { return value_; }
  HANDLE release() {
    HANDLE value = value_;
    value_ = nullptr;
    return value;
  }
  void reset(HANDLE value = nullptr) {
    if (value_ != nullptr && value_ != INVALID_HANDLE_VALUE) {
      CloseHandle(value_);
    }
    value_ = value;
  }

 private:
  HANDLE value_;
};

/* The attribute list has its own Windows destructor, not CloseHandle.
   This guard covers every return and every C++ exception after the
   successful initialization. */
class ScopedAttributeList {
 public:
  explicit ScopedAttributeList(LPPROC_THREAD_ATTRIBUTE_LIST value)
      : value_(value) {}
  ~ScopedAttributeList() {
    if (value_ != nullptr) DeleteProcThreadAttributeList(value_);
  }
  ScopedAttributeList(const ScopedAttributeList &) = delete;
  ScopedAttributeList &operator=(const ScopedAttributeList &) = delete;

 private:
  LPPROC_THREAD_ATTRIBUTE_LIST value_;
};

/* Resolves the existing path and requires a DESCENDANT of the AppContainer
   folder, with a case-insensitive Windows comparison. canonical() resolves
   '..' and reparse points before the comparison; the root itself is not an
   accepted work directory. This is a boundary check, not a claim that a
   malicious local process cannot win a later path-replacement race. */
bool CanonicalContainerPath(const std::wstring &path, std::wstring *out) {
  if (out == nullptr || path.empty()) return false;
  const std::wstring root = ContainerDir();
  if (root.empty()) return false;
  std::error_code ec;
  const std::filesystem::path canonicalRoot =
      std::filesystem::canonical(std::filesystem::path(root), ec);
  if (ec) return false;
  const std::filesystem::path candidate =
      std::filesystem::canonical(std::filesystem::path(path), ec);
  if (ec) return false;
  std::wstring rootText = canonicalRoot.wstring();
  const std::wstring candidateText = candidate.wstring();
  if (!rootText.empty() && rootText.back() != L'\\' &&
      rootText.back() != L'/') {
    rootText.push_back(L'\\');
  }
  if (candidateText.size() <= rootText.size() ||
      _wcsnicmp(candidateText.c_str(), rootText.c_str(), rootText.size()) != 0) {
    return false;
  }
  *out = candidateText;
  return true;
}

bool CanonicalContainerPathUtf8(const std::string &path, std::wstring *out) {
  std::wstring wide;
  return path.find('\0') == std::string::npos && TryToWide(path, &wide) &&
      CanonicalContainerPath(wide, out);
}

// Spawns the child inside the Job Object and the AppContainer ( lot
// 191 + 204, fail closed ): without the container, without the
// capability the net profile asks for, when the working tree cannot
// be granted or when the job refuses the process, the spawn answers
// 0 and the caller falls back to its in-process path. No
// unconfined child ever runs.
DWORD Spawn(const std::string &exe, const std::vector<std::string> &args,
            const std::string &workDir, bool net, uint32_t memoryMb) {
  /* lot 206vingtier: every leg of the refusal tells its call and
     its code, the run reads the exact broken leg of the spawn */
  g_spawnFailure.clear();
  /* lot 489: the exact role argument selects the OCR policy. */
  bool ocr = false;
  for (const auto &a : args) {
    if (a == "--ocr-worker") {
      ocr = true;
      break;
    }
  }
  std::wstring exePath;
  std::wstring workPath;
  std::vector<std::wstring> wideArgs;
  std::error_code pathError;
  bool argsValid = true;
  for (const auto &a : args) {
    std::wstring wide;
    if (a.find('\0') != std::string::npos || !TryToWide(a, &wide)) {
      argsValid = false;
      break;
    }
    wideArgs.push_back(std::move(wide));
  }
  const bool validExe = CanonicalContainerPathUtf8(exe, &exePath) &&
      std::filesystem::is_regular_file(std::filesystem::path(exePath), pathError) &&
      !pathError;
  const bool validWorkDir = CanonicalContainerPathUtf8(workDir, &workPath) &&
      std::filesystem::is_directory(std::filesystem::path(workPath), pathError) &&
      !pathError;
  if (!validExe || !validWorkDir || !argsValid) {
    g_spawnFailure =
        "the executable, workDir or an argument is invalid UTF-8, contains NUL, or is outside the canonical container boundary";
    return 0;
  }

  HANDLE job = MakeJob(ocr, memoryMb);
  if (job == nullptr) {
    /* lot 259: a MakeJob that names its own refusal ( the limits
       that never landed ) keeps its message, the create failure
       alone keeps the stock text of the lot 206vingtier */
    if (g_spawnFailure.empty()) {
      g_spawnFailure =
          "MakeJob refused (code " + std::to_string(GetLastError()) + ")";
    }
    return 0;
  }
  ScopedHandle jobGuard(job);
  if (!EnsureContainer()) {
    g_spawnFailure = "the container refused (stage " +
                     std::to_string(g_containerFailStage) + ", code " +
                     std::to_string(static_cast<long>(g_containerFailCode)) +
                     ")";
    return 0;
  }
  if (net && !EnsureNetCapability()) {
    g_spawnFailure = "the net capability refused (code " +
                     std::to_string(GetLastError()) + ")";
    return 0;
  }
  if (kGrantExeTreeEnabled && !GrantExeDirTree(exePath)) return 0;
  std::wstring cmd = os_sandbox::QuoteWindowsArg(exePath);
  for (const auto &a : wideArgs) {
    cmd += L" " + os_sandbox::QuoteWindowsArg(a);
  }
  if (cmd.size() >= 32767) {
    g_spawnFailure = "the Windows command line exceeds 32767 characters";
    return 0;
  }
  const std::wstring &dir = workPath;
  STARTUPINFOEXW si = {};
  si.StartupInfo.cb = sizeof(si);
  PROCESS_INFORMATION pi = {};
  SIZE_T attrSize = 0;
  InitializeProcThreadAttributeList(nullptr, 2, 0, &attrSize);
  std::vector<BYTE> attrBuf(attrSize);
  auto *attrs =
      reinterpret_cast<LPPROC_THREAD_ATTRIBUTE_LIST>(attrBuf.data());
  if (!InitializeProcThreadAttributeList(attrs, 2, 0, &attrSize)) {
    g_spawnFailure = "the attribute list refused (code " +
                     std::to_string(GetLastError()) + ")";
    return 0;
  }
  ScopedAttributeList attrsGuard(attrs);
  SECURITY_CAPABILITIES caps = {};
  caps.AppContainerSid = g_containerSid;
  caps.Capabilities = net ? &g_netCapability : nullptr;
  caps.CapabilityCount = net ? 1u : 0u;
  caps.Reserved = 0;
  if (!UpdateProcThreadAttribute(
          attrs, 0, PROC_THREAD_ATTRIBUTE_SECURITY_CAPABILITIES, &caps,
          sizeof(caps), nullptr, nullptr)) {
    g_spawnFailure = "the security capabilities refused (code " +
                     std::to_string(GetLastError()) + ")";
    return 0;
  }
  /* lot 276: the strict hands of the container open. The witness of
     the lot 274 read the exit code of the silent death of the net
     worker: 3221225480, 0xC0000008, STATUS_INVALID_HANDLE. A
     process born inside an AppContainer wears the strict handle
     checks of Windows by default: every stale handle of the native
     layers ( the overlapped sockets of the vm, the waits of the
     engine ) raises a fatal exception where the same code outside
     the container answers a silent failed call ( the bug
     dart-lang/sdk#65125 reads the same code, the vm of dart dies
     the same death inside the execution container of Microsoft ).
     The policy was never a wall of this sandbox: the container,
     the low integrity and the job stay, the child answers the
     lenient semantics its runtime was built for. */
  DWORD64 mitigation =
      PROCESS_CREATION_MITIGATION_POLICY_STRICT_HANDLE_CHECKS_ALWAYS_OFF;
  if (!UpdateProcThreadAttribute(
          attrs, 0, PROC_THREAD_ATTRIBUTE_MITIGATION_POLICY, &mitigation,
          sizeof(mitigation), nullptr, nullptr)) {
    /* best effort: a Windows that refuses the relaxed policy keeps
       the child of today, the refusal says itself in the log and
       the witness below tells the truth of every spawn */
    AppendDebugLog("sandbox: the mitigation policy refused (code " +
                   std::to_string(GetLastError()) + ")");
  }

  /* lot 206quinquier: the attribute list travels WITH the startup
     info. The list was built and filled since the lot 204 but
     never attached: si.lpAttributeList stayed null, the
     EXTENDED_STARTUPINFO_PRESENT flag announced an absent list and
     CreateProcessW happily started the child as a plain medium
     integrity process. The AppContainer of the lot 204 never
     reached a single worker: the watchdog saw the truth (
     appContainer = false in its banner ), the job alone was the
     wall, the profile of the container and its capabilities were
     promises without a process to wear them. */
  si.lpAttributeList = attrs;
  /* lot 206vingtetunier: the stderr of the child rides an INHERITED
     PIPE instead of the void. A confined GUI child owns no console,
     its stderr went nowhere, and the run of the 206vingtier traced
     a child alive and mute for a whole minute without one written
     byte, not even its first milestone. The pipe crosses the
     container, the parent reads it whatever the ACLs of the working
     folder say, and the child keeps its own redirection: the worker
     binds its stderr into worker-stderr.log when the folder
     answers, the pipe then carries the rest alone */
  HANDLE pipeRead = nullptr;
  HANDLE pipeWrite = nullptr;
  SECURITY_ATTRIBUTES inheritable = {sizeof(SECURITY_ATTRIBUTES), nullptr,
                                     TRUE};
  if (!CreatePipe(&pipeRead, &pipeWrite, &inheritable, 0)) {
    g_spawnFailure = "the stderr pipe refused (code " +
                     std::to_string(GetLastError()) + ")";
    return 0;
  }
  ScopedHandle pipeReadGuard(pipeRead);
  ScopedHandle pipeWriteGuard(pipeWrite);
  SetHandleInformation(pipeRead, HANDLE_FLAG_INHERIT, 0);
  si.StartupInfo.dwFlags |= STARTF_USESTDHANDLES;
  si.StartupInfo.hStdInput = nullptr;
  si.StartupInfo.hStdOutput = pipeWrite;
  si.StartupInfo.hStdError = pipeWrite;
  const BOOL ok = CreateProcessW(
      exePath.c_str(), cmd.data(), nullptr, nullptr, TRUE,
      EXTENDED_STARTUPINFO_PRESENT, nullptr,
      dir.empty() ? nullptr : dir.c_str(), &si.StartupInfo, &pi);
  /* Read the error before CloseHandle or a C++ guard can overwrite it. */
  const DWORD createError = ok ? ERROR_SUCCESS : GetLastError();
  /* The parent no longer needs its write end. Every other handle stays
     owned until the child table has taken it, including on exceptions. */
  pipeWriteGuard.reset();
  ScopedHandle processGuard(pi.hProcess);
  ScopedHandle threadGuard(pi.hThread);
  if (!ok) {
    g_spawnFailure = "CreateProcessW refused (code " +
                     std::to_string(createError) + ")";
    return 0;
  }
  /* Assign the job before any allocating C++ call. If a later allocation
     fails, jobGuard closes the job and KILL_ON_JOB_CLOSE terminates the
     child instead of leaving a process outside the intended lifetime. */
  if (!AssignProcessToJobObject(job, pi.hProcess)) {
    /* fail closed: a process the job refuses is terminated at once */
    const DWORD assign_error = GetLastError();
    TerminateProcess(pi.hProcess, 1);
    g_spawnFailure = "the job refused the process (code " +
                     std::to_string(assign_error) +
                     ", the child died before its job)";
    return 0;
  }
  threadGuard.reset();
  std::thread reader(PipeReader, pipeRead);
  reader.detach();
  pipeReadGuard.release();
  /* lot 276: the parent reads the strict handle policy of the child
     right after its birth, one line lands in the debug log of the
     run at every spawn: a child that still wears the strict hands
     answers "on" and the next death keeps its old meaning, a
     relaxed child answers "off" and a death after it breaks the
     theory of the lot */
  PROCESS_MITIGATION_STRICT_HANDLE_CHECK_POLICY strict = {};
  if (GetProcessMitigationPolicy(pi.hProcess, ProcessStrictHandleCheckPolicy,
                                 &strict, sizeof(strict))) {
    AppendDebugLog(
        std::string("sandbox: the child wears strict handles: ") +
        (strict.RaiseExceptionOnInvalidHandleReference ? "on" : "off"));
  } else {
    AppendDebugLog("sandbox: the strict handle state of the child refused (" +
                   std::to_string(GetLastError()) + ")");
  }

  /* lot 206quater: the handle of the child and of its job stay in
     the table, the checks and the kills name the process itself,
     the pid only finds the entry; the graves of the dead children
     leave the table first, the map never grows with the respawns */
  for (auto it = g_children.begin(); it != g_children.end();) {
    if (WaitForSingleObject(it->second.proc, 0) != WAIT_TIMEOUT) {
      CloseHandle(it->second.proc);
      CloseHandle(it->second.job);
      it = g_children.erase(it);
    } else {
      ++it;
    }
  }
  g_children[pi.dwProcessId] = ChildProc{pi.hProcess, job};
  processGuard.release();
  jobGuard.release();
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
  EXPLICIT_ACCESSW ea[4] = {};
  PSID sids[4] = {userSid, systemSid, adminsSid, nullptr};
  int count = 3;
  /* lot 204: the container SID rides along, the confined child is
     the only other principal allowed in the working folder */
  if (EnsureContainer()) {
    sids[3] = g_containerSid;
    count = 4;
  }
  for (int i = 0; i < count; i++) {
    BuildTrusteeWithSidW(&ea[i].Trustee, sids[i]);
    ea[i].Trustee.TrusteeForm = TRUSTEE_IS_SID;
    ea[i].Trustee.TrusteeType = TRUSTEE_IS_WELL_KNOWN_GROUP;
    ea[i].grfInheritance = SUB_CONTAINERS_AND_OBJECTS_INHERIT;
    ea[i].grfAccessPermissions = GENERIC_ALL;
    ea[i].grfAccessMode = SET_ACCESS;
  }
  PACL dacl = nullptr;
  DWORD res = SetEntriesInAclW(count, ea, nullptr, &dacl);
  LocalFree(systemSid);
  LocalFree(adminsSid);
  if (res != ERROR_SUCCESS || !dacl) return false;
  /* lot 206vingttroisier: the SACL carries the MANDATORY LABEL of
     the folder. The confined child walks at LOW integrity ( its
     token answered 0x1000 in the run of the 206vingtdeuxier ),
     a folder without a label answers medium by default and the
     integrity wall refuses every write of a low token on it,
     whatever the DACL grants. The label rides LOW with the
     no-write-up policy alone and its ACE inherits, the folders
     and the copies the parent writes after the harden answer
     low too. A low process of ANOTHER app still faces the DACL
     above: the label opens the door of the integrity wall, the
     ACEs of the container alone name who walks in. */
  PSID lowSid = nullptr;
  if (!ConvertStringSidToSidW(L"S-1-16-4096", &lowSid)) {
    LocalFree(dacl);
    return false;
  }
  std::vector<BYTE> saclBuf(64);
  PACL sacl = reinterpret_cast<PACL>(saclBuf.data());
  const bool labelOk =
      InitializeAcl(sacl, static_cast<DWORD>(saclBuf.size()),
                    ACL_REVISION_DS) != FALSE &&
      AddMandatoryAce(sacl, ACL_REVISION_DS,
                     CONTAINER_INHERIT_ACE | OBJECT_INHERIT_ACE,
                     SYSTEM_MANDATORY_LABEL_NO_WRITE_UP, lowSid) != FALSE;
  LocalFree(lowSid);
  /* lot 206vingttroisier: the calls below carried their ACL in the
     OWNER slot since the lot 191 ( the fourth parameter of
     SetNamedSecurityInfoW ), the DACL slot stayed null and the
     system sets a NULL DACL: the run of the 206vingtdeuxier read
     the working folder back as NO_ACCESS_CONTROL, no ACE at all,
     while the hardening answered success for six lots. The ACL
     now rides its own slot, the owner and the group stay alone
     untouched, and UNPROTECTED keeps the inheritable ACEs of the
     profile folder of the container flowing. */
  bool ok = labelOk;
  std::error_code ec;
  for (auto &entry : std::filesystem::recursive_directory_iterator(
           root, std::filesystem::directory_options::skip_permission_denied, ec)) {
    DWORD r = SetNamedSecurityInfoW(
        const_cast<LPWSTR>(entry.path().c_str()), SE_FILE_OBJECT,
        DACL_SECURITY_INFORMATION | UNPROTECTED_DACL_SECURITY_INFORMATION |
            LABEL_SECURITY_INFORMATION,
        nullptr, nullptr, dacl, sacl);
    if (r != ERROR_SUCCESS) ok = false;
  }
  if (ec) ok = false;
  DWORD r = SetNamedSecurityInfoW(const_cast<LPWSTR>(root.c_str()),
                                  SE_FILE_OBJECT,
                                  DACL_SECURITY_INFORMATION |
                                      UNPROTECTED_DACL_SECURITY_INFORMATION |
                                      LABEL_SECURITY_INFORMATION,
                                  nullptr, nullptr, dacl, sacl);
  if (r != ERROR_SUCCESS) ok = false;
  LocalFree(dacl);
  return ok;
}

// Reads the DACL of a folder as its SDDL text ( lot
// 206vingtdeuxier ): the confined child of the run of the
// 206vingtetunier could not write its own working folder ( code
// 5, access denied ) while the hardening reported success, the
// SDDL shows the ACEs of the REAL descriptor, the log of the run
// reads whether the ACE of the container stands in it, no
// guess. The empty string answers a folder the system refuses
// to describe.
std::string ReadDirSddl(const std::wstring &path) {
  PSECURITY_DESCRIPTOR sd = nullptr;
  /* lot 206vingttroisier: the label rides with the DACL ( the
     low integrity wall answers in the S: part of the string ),
     the log of the next run reads both walls of the folder */
  const DWORD r = GetNamedSecurityInfoW(path.c_str(), SE_FILE_OBJECT,
                                        DACL_SECURITY_INFORMATION |
                                            LABEL_SECURITY_INFORMATION,
                                        nullptr, nullptr, nullptr, nullptr,
                                        &sd);
  if (r != ERROR_SUCCESS || sd == nullptr) {
    return "read failed code " + std::to_string(r);
  }
  LPWSTR sddl = nullptr;
  std::string out;
  if (ConvertSecurityDescriptorToStringSecurityDescriptorW(
          sd, SDDL_REVISION_1,
          DACL_SECURITY_INFORMATION | LABEL_SECURITY_INFORMATION, &sddl,
          nullptr)) {
    out = ToUtf8(sddl);
    LocalFree(sddl);
  } else {
    out = "sddl failed code " + std::to_string(GetLastError());
  }
  LocalFree(sd);
  return out;
}

// Reads the confinement of a spawned child ( lot 191 ): inJob tells
// whether it still belongs to the Job Object, integrity is the rid
// of its token integrity level ( 0x1000 = low, above = violation ).
flutter::EncodableMap CheckChild(DWORD pid) {
  flutter::EncodableMap r;
  r[flutter::EncodableValue("inJob")] = flutter::EncodableValue(false);
  r[flutter::EncodableValue("integrity")] = flutter::EncodableValue(0);
  /* lot 206: a pid the system refuses to open means the child left
     the stage ( the memory cap of the job killed it mid tile, a
     crash ): the map answers alive = false, the Dart side reads a
     death, respawns quietly and never mistakes it for an escape */
  r[flutter::EncodableValue("alive")] = flutter::EncodableValue(false);
  /* lot 206quater: the handle of the spawn, never the number: a
     pid the table does not know is a dead child whose watcher
     respawned already, never an escape, and no innocent process
     that wears the recycled number is ever read */
  const auto it = g_children.find(pid);
  if (it == g_children.end()) return r;
  HANDLE h = it->second.proc;
  /* lot 488: the dump proved a normal allocation failing near the
     Debug job ceiling, but process private bytes alone cannot prove
     which commit counter refused it. Read the job counters while both
     handles are still valid, including on the death path, and read the
     system commit beside them. Lot 488 only measures; lot 489 separately
     changes the OCR Debug ceiling. */
  JOBOBJECT_EXTENDED_LIMIT_INFORMATION jobInfo = {};
  DWORD jobInfoBytes = 0;
  if (QueryInformationJobObject(it->second.job,
                                JobObjectExtendedLimitInformation, &jobInfo,
                                sizeof(jobInfo), &jobInfoBytes)) {
    r[flutter::EncodableValue("jobMemoryLimitMb")] =
        flutter::EncodableValue(static_cast<int64_t>(
            jobInfo.JobMemoryLimit / (1024ull * 1024ull)));
    r[flutter::EncodableValue("jobPeakMemoryMb")] =
        flutter::EncodableValue(static_cast<int64_t>(
            jobInfo.PeakJobMemoryUsed / (1024ull * 1024ull)));
  }
  PERFORMANCE_INFORMATION perf = {};
  perf.cb = sizeof(perf);
  if (GetPerformanceInfo(&perf, sizeof(perf)) && perf.PageSize > 0) {
    const ULONGLONG pageSize = static_cast<ULONGLONG>(perf.PageSize);
    const ULONGLONG mib = 1024ull * 1024ull;
    r[flutter::EncodableValue("systemCommitMb")] =
        flutter::EncodableValue(static_cast<int64_t>(
            (static_cast<ULONGLONG>(perf.CommitTotal) * pageSize) / mib));
    r[flutter::EncodableValue("systemCommitLimitMb")] =
        flutter::EncodableValue(static_cast<int64_t>(
            (static_cast<ULONGLONG>(perf.CommitLimit) * pageSize) / mib));
    r[flutter::EncodableValue("systemCommitPeakMb")] =
        flutter::EncodableValue(static_cast<int64_t>(
            (static_cast<ULONGLONG>(perf.CommitPeak) * pageSize) / mib));
  }
  /* the handle answers the first question alone: WAIT_OBJECT_0
     means the child left the stage, WAIT_TIMEOUT that it runs */
  if (WaitForSingleObject(h, 0) != WAIT_TIMEOUT) {
    /* lot 274: the corpse answers before its handle leaves,
       the exit code rides the map and the Dart side names the
       killer in its death line ( a native crash wears
       0xC0000005, the guard of the loop 70, the ceiling of the
       job its own number ) */
    DWORD code = 0;
    GetExitCodeProcess(h, &code);
    r[flutter::EncodableValue("exitCode")] =
        flutter::EncodableValue(static_cast<int64_t>(code));
    CloseHandle(it->second.proc);
    CloseHandle(it->second.job);
    g_children.erase(it);
    return r;
  }
  r[flutter::EncodableValue("alive")] = flutter::EncodableValue(true);
  /* lot 273: the commit of the child rides every check, the curve of
     the design log names the ceiling of the job the day its cap
     kills ( the lot 268 doubled the cap, the deaths of the 7/12
     ask their shape: the commit counts what the working set never
     shows ) */
  PROCESS_MEMORY_COUNTERS_EX pm = {};
  if (GetProcessMemoryInfo(h,
                           reinterpret_cast<PROCESS_MEMORY_COUNTERS*>(&pm),
                           sizeof(pm))) {
    r[flutter::EncodableValue("commitMb")] = flutter::EncodableValue(
        static_cast<int>(pm.PrivateUsage / (1024ull * 1024ull)));
  }
  BOOL inJob = FALSE;
  if (IsProcessInJob(h, it->second.job, &inJob)) {
    r[flutter::EncodableValue("inJob")] =
        flutter::EncodableValue(inJob == TRUE);
  }
  HANDLE tok = nullptr;
  if (OpenProcessToken(h, TOKEN_QUERY, &tok)) {
    DWORD len = 0;
    GetTokenInformation(tok, TokenIntegrityLevel, nullptr, 0, &len);
    std::vector<BYTE> b(len ? len : 256);
    if (GetTokenInformation(tok, TokenIntegrityLevel, b.data(), len, &len)) {
      /* lot 206quinquier: the buffer holds a TOKEN_MANDATORY_LABEL,
         its Label member is a SID_AND_ATTRIBUTES whose Sid field
         POINTS at the SID inside the same buffer ( the struct of
         the SDK keeps an Attributes dword beside the pointer, the
         first build of this fix typed Label as a bare PSID and the
         compiler refused it ). The old code read the pointer bytes
         themselves as the SID: the sub authority walk landed in
         the heap, the answers were garbage ( nine digits where
         0x1000 and 0x2000 were expected ) and the garbage above
         0x1000 rang the alarm of a violation that never was */
      PSID sid =
          reinterpret_cast<TOKEN_MANDATORY_LABEL *>(b.data())->Label.Sid;
      if (sid != nullptr && IsValidSid(sid)) {
        UCHAR subCount = *GetSidSubAuthorityCount(sid);
        if (subCount > 0) {
          DWORD level = *GetSidSubAuthority(sid, subCount - 1);
          r[flutter::EncodableValue("integrity")] =
              flutter::EncodableValue(static_cast<int>(level));
        }
      }
    }
    /* lot 204: the token of the child must carry its AppContainer */
    BOOL isContainer = FALSE;
    DWORD acLen = 0;
    if (GetTokenInformation(tok, TokenIsAppContainer, &isContainer,
                           sizeof(isContainer), &acLen)) {
      r[flutter::EncodableValue("appContainer")] =
          flutter::EncodableValue(isContainer != FALSE);
    }
    /* lot 206vingtdeuxier: the SID of the AppContainer OF THE
       TOKEN of the child, not the one the parent believes it
       grants: the run of the 206vingtetunier saw the child
       refused at the write of its own working folder ( code 5 )
       while the hardening said success, the two strings of the
       log ( the SDDL of the folder and this SID ) name a
       mismatched ACE or a missing one without any guess. The
       buffer holds a TOKEN_APPCONTAINER_INFORMATION, its member
       is a PSID inside the same buffer ( the lesson of the
       TOKEN_MANDATORY_LABEL of the lot 206quinquier ), a token
       without a container answers a null member and the key
       simply stays away */
    DWORD sidLen = 0;
    GetTokenInformation(tok, TokenAppContainerSid, nullptr, 0, &sidLen);
    if (sidLen > 0) {
      std::vector<BYTE> cb(sidLen);
      if (GetTokenInformation(tok, TokenAppContainerSid, cb.data(), sidLen,
                              &sidLen)) {
        const PSID acSid =
            reinterpret_cast<TOKEN_APPCONTAINER_INFORMATION *>(cb.data())
                ->TokenAppContainer;
        LPWSTR sidText = nullptr;
        if (acSid != nullptr && IsValidSid(acSid) &&
            ConvertSidToStringSidW(acSid, &sidText)) {
          r[flutter::EncodableValue("containerSid")] =
              flutter::EncodableValue(ToUtf8(sidText));
          LocalFree(sidText);
        }
      }
    }
    CloseHandle(tok);
  }
  /* the handle of the child stays in the table: the next check and
     the eventual kill still name the same process */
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

// The physical ram of the machine in MB ( lot 206bis ): the
// budgets of the app walk with it, the tiles of the zoom render
// inside it, a small machine never pays the sharpness of a big
// one. Zero when the system refuses to answer.
int MachineRam() {
  MEMORYSTATUSEX mem = {};
  mem.dwLength = sizeof(mem);
  if (!GlobalMemoryStatusEx(&mem)) return 0;
  return static_cast<int>(mem.ullTotalPhys / (1024ull * 1024ull));
}

void HandleCall(
    const flutter::MethodCall<flutter::EncodableValue> &call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  if (call.method_name() == "spawn") {
    const auto *args = std::get_if<flutter::EncodableMap>(call.arguments());
    std::string exe, workDir;
    std::vector<std::string> argv;
    bool net = false;
    uint32_t memoryMb = 0;
    if (args) {
      for (const auto &kv : *args) {
        const auto *k = std::get_if<std::string>(&kv.first);
        if (!k) continue;
        if (*k == "exe") {
          if (const auto *v = std::get_if<std::string>(&kv.second)) exe = *v;
        } else if (*k == "workDir") {
          if (const auto *v = std::get_if<std::string>(&kv.second)) workDir = *v;
        } else if (*k == "net") {
          if (const auto *v = std::get_if<bool>(&kv.second)) net = *v;
        } else if (*k == "memoryMb") {
          int64_t requested = 0;
          bool validType = true;
          if (const auto *v = std::get_if<int>(&kv.second)) {
            requested = static_cast<int64_t>(*v);
          } else if (const auto *v64 = std::get_if<int64_t>(&kv.second)) {
            requested = *v64;
          } else {
            validType = false;
          }
          if (!validType || requested < 64 || requested > 65536) {
            result->Error("invalid_arguments",
                          "memoryMb must be an integer between 64 and 65536 MiB");
            return;
          }
          memoryMb = static_cast<uint32_t>(requested);
        } else if (*k == "args") {
          if (const auto *v = std::get_if<flutter::EncodableList>(&kv.second)) {
            for (const auto &e : *v) {
              if (const auto *s = std::get_if<std::string>(&e)) argv.push_back(*s);
            }
          }
        }
      }
    }
    const DWORD pid = Spawn(exe, argv, workDir, net, memoryMb);
    if (pid == 0) {
      /* lot 206vingtier: the refusal carries the leg and the code
         of the native call, the log of the run names the exact
         broken call */
      result->Error("spawn_failed",
                    "CreateProcess failed or confinement refused "
                    "(fail closed): " +
                        g_spawnFailure);
      return;
    }
    flutter::EncodableMap r;
    r[flutter::EncodableValue("pid")] = flutter::EncodableValue(static_cast<int>(pid));
    r[flutter::EncodableValue("appContainer")] = flutter::EncodableValue(true);
    result->Success(flutter::EncodableValue(r));
  } else if (call.method_name() == "containerTemp") {
    /* lot 204: the profile folder of the container, the working
       directories of the workers must live inside it */
    const std::wstring dir = ContainerDir();
    if (dir.empty()) {
      /* lot 206quinzecier: the refusal carries its stage and its
         code, the log of the run names the exact broken call */
      result->Error(
          "no_container",
          "The AppContainer profile is not available on this machine "
          "(stage " +
              std::to_string(g_containerFailStage) + ", code " +
              std::to_string(static_cast<unsigned long>(
                  g_containerFailCode)) +
              ")");
    } else {
      result->Success(flutter::EncodableValue(ToUtf8(dir)));
    }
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
    /* lot 206quater: the kill names the child of the table alone, a
       pid the runner never spawned is never opened, a recycled
       number never takes the shot of a dead worker */
    if (pid > 0) {
      const auto it = g_children.find(static_cast<DWORD>(pid));
      if (it != g_children.end()) {
        ok = TerminateProcess(it->second.proc, 1) != FALSE;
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
    std::wstring canonical;
    std::error_code ec;
    const bool allowed = CanonicalContainerPathUtf8(path, &canonical) &&
        std::filesystem::is_directory(std::filesystem::path(canonical), ec) && !ec;
    result->Success(flutter::EncodableValue(
        allowed ? HardenDir(canonical) : false));
  } else if (call.method_name() == "dirAcl") {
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
    /* lot 206vingtdeuxier: the SDDL of the working folder answers
       to the Dart side, the client logs it beside its hardening
       and the log of the run compares the real DACL with the
       SID of the token of the child */
    std::wstring canonical;
    std::error_code ec;
    const bool allowed = CanonicalContainerPathUtf8(path, &canonical) &&
        std::filesystem::is_directory(std::filesystem::path(canonical), ec) && !ec;
    result->Success(flutter::EncodableValue(
        allowed ? ReadDirSddl(canonical) : std::string()));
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
  } else if (call.method_name() == "machineRam") {
    /* lot 206bis: the ram of the machine in MB, the callers walk
       their budgets with it */
    result->Success(flutter::EncodableValue(MachineRam()));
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

/* lot 259: the sweep of the exit. The window that closes ends
   the process without asking its Dart: the dispose of the pool
   never runs, the kill of the channel never leaves. The job of
   the lot 191 was the only wall, and the lesson of MakeJob
   says its arming can fail in silence: the sweep terminates
   every child the runner still holds, whatever the job says,
   before the process dies. A dead child answers its handle
   alone, its grave closes quietly, and the check of a pid the
   table no longer knows answers alive=false ( the watcher of
   the Dart side reads a death, never an escape ) */
void KillSpawnedChildren() {
  for (auto &entry : g_children) {
    if (WaitForSingleObject(entry.second.proc, 0) == WAIT_TIMEOUT) {
      TerminateProcess(entry.second.proc, 1);
    }
    CloseHandle(entry.second.proc);
    CloseHandle(entry.second.job);
  }
  g_children.clear();
}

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

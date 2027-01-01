// Fragment of windows/runner/os_sandbox.cpp: Windows sandbox state, job and AppContainer setup, logging, and path validation.
//
// Textually included inside the anonymous namespace; not a standalone translation unit.
// Keep the original statement order when editing this fragment.

/* Lot 206quater: a pid alone is not an identity. Windows hands the
   numbers around again, a worker that died can wear the pid of a
   fresh innocent process three seconds later, the watchdog then
   read that innocent as an escape and the kill shot it. The runner
   keeps the real handle of every child it spawned: the handle names
   the very process whatever the system does with the numbers, a
   check or a kill never reaches anything else. One entry per
   child, its process handle and the handle of its private job. */
struct ChildProc {
  HANDLE proc = nullptr;
  HANDLE job = nullptr;
  HDESK desktop = nullptr;
  std::string desktop_name;
  std::string desktop_sddl;
  std::string station_sddl;
};
std::map<DWORD, ChildProc> g_children;

void CloseChildProc(ChildProc& child) {
  if (child.proc != nullptr) CloseHandle(child.proc);
  if (child.job != nullptr) CloseHandle(child.job);
  if (child.desktop != nullptr) CloseDesktop(child.desktop);
  child = ChildProc{};
}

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


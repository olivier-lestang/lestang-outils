// Fragment of windows/runner/os_sandbox.cpp: child spawning, directory hardening, child inspection, and the method-call handler.
//
// Textually included inside the anonymous namespace, before its closing brace; not a standalone translation unit.
// Keep the original statement order when editing this fragment.
// Spawns the child inside the Job Object and the AppContainer ( lot
// 191 + 204, fail closed ): without the container, without the
// capability the net profile asks for, when the working tree cannot
// be granted or when the job refuses the process, the spawn answers
// 0 and the caller falls back to its in-process path. No
// unconfined child ever runs.
DWORD Spawn(const std::string &exe, const std::vector<std::string> &args,
            const std::string &workDir, bool net, uint32_t memoryMb,
            uint32_t loaderDebugMode,
            const std::vector<HANDLE>& extraInheritedHandles = {}) {
  /* lot 206vingtier: every leg of the refusal tells its call and
     its code, the run reads the exact broken leg of the spawn */
  g_spawnFailure.clear();
  if (loaderDebugMode > 2) {
    g_spawnFailure = "the loader diagnostic mode is invalid";
    return 0;
  }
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
  /* The dedicated C++ worker keeps the Windows strict-handle default.
     Only the Flutter/Dart children need the legacy relaxed policy. The
     executable name distinguishes them because both use --pdf-worker. */
  const std::wstring exe_name =
      std::filesystem::path(exePath).filename().wstring();
  const bool native_pdf_worker =
      _wcsicmp(exe_name.c_str(), L"LestangPdfWorker.exe") == 0;
  bool native_pdf_startup_smoke = false;
  for (const auto& a : args) {
    if (a == "--pdf-worker-startup-smoke") {
      native_pdf_startup_smoke = true;
      break;
    }
  }
  const bool needs_private_desktop =
      native_pdf_worker && !native_pdf_startup_smoke;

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
  InitializeProcThreadAttributeList(nullptr, 3, 0, &attrSize);
  std::vector<BYTE> attrBuf(attrSize);
  auto *attrs =
      reinterpret_cast<LPPROC_THREAD_ATTRIBUTE_LIST>(attrBuf.data());
  if (!InitializeProcThreadAttributeList(attrs, 3, 0, &attrSize)) {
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
  if (!native_pdf_worker) {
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
  } else {
    AppendDebugLog("sandbox: the native PDF worker keeps strict handles");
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
  HANDLE inputRead = nullptr;
  HANDLE inputWrite = nullptr;
  SECURITY_ATTRIBUTES inheritable = {sizeof(SECURITY_ATTRIBUTES), nullptr,
                                     TRUE};
  if (!CreatePipe(&pipeRead, &pipeWrite, &inheritable, 0)) {
    g_spawnFailure = "the stdout/stderr pipe refused (code " +
                     std::to_string(GetLastError()) + ")";
    return 0;
  }
  ScopedHandle pipeReadGuard(pipeRead);
  ScopedHandle pipeWriteGuard(pipeWrite);
  if (!CreatePipe(&inputRead, &inputWrite, &inheritable, 0)) {
    g_spawnFailure = "the stdin pipe refused (code " +
                     std::to_string(GetLastError()) + ")";
    return 0;
  }
  ScopedHandle inputReadGuard(inputRead);
  ScopedHandle inputWriteGuard(inputWrite);
  /* Only the two child ends are inheritable. stdout and stderr share
     one pipe, so the explicit list contains that handle exactly once:
     duplicate entries make CreateProcessW fail with ERROR_INVALID_PARAMETER. */
  if (!SetHandleInformation(pipeRead, HANDLE_FLAG_INHERIT, 0) ||
      !SetHandleInformation(inputWrite, HANDLE_FLAG_INHERIT, 0) ||
      !SetHandleInformation(inputRead, HANDLE_FLAG_INHERIT,
                            HANDLE_FLAG_INHERIT) ||
      !SetHandleInformation(pipeWrite, HANDLE_FLAG_INHERIT,
                            HANDLE_FLAG_INHERIT)) {
    g_spawnFailure = "the standard handle inheritance refused (code " +
                     std::to_string(GetLastError()) + ")";
    return 0;
  }
  DWORD inputFlags = 0;
  DWORD outputFlags = 0;
  if (!GetHandleInformation(inputRead, &inputFlags) ||
      !GetHandleInformation(pipeWrite, &outputFlags) ||
      (inputFlags & HANDLE_FLAG_INHERIT) == 0 ||
      (outputFlags & HANDLE_FLAG_INHERIT) == 0 ||
      GetFileType(inputRead) != FILE_TYPE_PIPE ||
      GetFileType(pipeWrite) != FILE_TYPE_PIPE) {
    g_spawnFailure = "the standard handle contract is invalid";
    return 0;
  }
  std::vector<HANDLE> inheritedHandles = {inputRead, pipeWrite};
  for (const HANDLE handle : extraInheritedHandles) {
    DWORD flags = 0;
    bool duplicate = handle == nullptr || handle == INVALID_HANDLE_VALUE;
    for (const HANDLE existing : inheritedHandles) {
      duplicate = duplicate || handle == existing;
    }
    if (duplicate || !GetHandleInformation(handle, &flags) ||
        (flags & HANDLE_FLAG_INHERIT) == 0) {
      g_spawnFailure = "an additional inherited handle is invalid, duplicate or not inheritable";
      return 0;
    }
    inheritedHandles.push_back(handle);
  }
  if (!UpdateProcThreadAttribute(
          attrs, 0, PROC_THREAD_ATTRIBUTE_HANDLE_LIST,
          inheritedHandles.data(),
          inheritedHandles.size() * sizeof(HANDLE), nullptr, nullptr)) {
    g_spawnFailure = "the explicit handle list refused (code " +
                     std::to_string(GetLastError()) + ")";
    return 0;
  }
  si.StartupInfo.dwFlags |= STARTF_USESTDHANDLES;
  si.StartupInfo.hStdInput = inputRead;
  si.StartupInfo.hStdOutput = pipeWrite;
  si.StartupInfo.hStdError = pipeWrite;
  DWORD creationFlags = EXTENDED_STARTUPINFO_PRESENT | CREATE_SUSPENDED;
  /* The dedicated headless worker must not inherit or allocate the parent
     console. This isolates console initialization from process entry while
     the explicit standard pipes and every confinement wall stay unchanged. */
  if (native_pdf_worker) creationFlags |= DETACHED_PROCESS;
  NativeDesktopPreparation desktopPreparation;
  ScopedDesktop desktopGuard(nullptr);
  if (needs_private_desktop) {
    desktopPreparation = PrepareNativeWorkerDesktopOnThread();
    if (!desktopPreparation.ok) {
      g_spawnFailure =
          "the private worker desktop refused at " +
          desktopPreparation.stage + " (code " +
          std::to_string(desktopPreparation.error) + ")";
      return 0;
    }
    desktopGuard.reset(desktopPreparation.desktop.handle);
    si.StartupInfo.lpDesktop =
        desktopPreparation.desktop.launch_name.data();
    AppendDebugLog("desktop| name=" + desktopPreparation.desktop.name +
                   " sddl=" + desktopPreparation.desktop.sddl +
                   " stationSddl=" +
                   desktopPreparation.desktop.station_sddl);
  }
  const BOOL ok = CreateProcessW(
      exePath.c_str(), cmd.data(), nullptr, nullptr, TRUE, creationFlags,
      nullptr, dir.empty() ? nullptr : dir.c_str(), &si.StartupInfo, &pi);
  /* Read the error before CloseHandle or a C++ guard can overwrite it. */
  const DWORD createError = ok ? ERROR_SUCCESS : GetLastError();
  /* The parent no longer needs any child end. Every other handle stays
     owned until the child table has taken it, including on exceptions. */
  inputReadGuard.reset();
  inputWriteGuard.reset();
  pipeWriteGuard.reset();
  if (ok) {
    AppendDebugLog("stdio| pid=" + std::to_string(pi.dwProcessId) +
                   " input=pipe output=pipe error=pipe inherited=2 strict=" +
                   (native_pdf_worker ? "default" : "legacy") + " console=" +
                   (native_pdf_worker ? "detached" : "inherited"));
  }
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
  AppendDebugLog("loader-mode|" + std::to_string(pi.dwProcessId) + "|" +
                 std::to_string(loaderDebugMode));
  if (loaderDebugMode != 0) {
    HANDLE debugProcess = nullptr;
    if (!DuplicateHandle(GetCurrentProcess(), pi.hProcess,
                         GetCurrentProcess(), &debugProcess, 0, FALSE,
                         DUPLICATE_SAME_ACCESS)) {
      const DWORD debugError = GetLastError();
      TerminateProcess(pi.hProcess, 1);
      g_spawnFailure = "the loader debugger handle refused (code " +
                       std::to_string(debugError) + ")";
      return 0;
    }
    ScopedHandle debugGuard(debugProcess);
    std::promise<DebugAttachResult> attachPromise;
    auto attachFuture = attachPromise.get_future();
    std::thread(DebuggerLoop, pi.dwProcessId, debugProcess,
                std::move(attachPromise)).detach();
    debugGuard.release();
    if (attachFuture.wait_for(std::chrono::seconds(10)) !=
        std::future_status::ready) {
      TerminateProcess(pi.hProcess, 1);
      g_spawnFailure = "the loader debugger attach timed out";
      return 0;
    }
    const DebugAttachResult attach = attachFuture.get();
    if (!attach.attached) {
      TerminateProcess(pi.hProcess, 1);
      g_spawnFailure = "the loader debugger attach refused (code " +
                       std::to_string(attach.error) + ")";
      return 0;
    }
    if (loaderDebugMode == 2) {
      EnableLoaderSnaps(pi.hProcess, pi.dwProcessId);
    }
  }
  if (ResumeThread(pi.hThread) == static_cast<DWORD>(-1)) {
    const DWORD resumeError = GetLastError();
    TerminateProcess(pi.hProcess, 1);
    g_spawnFailure = "the loader debugger resume refused (code " +
                     std::to_string(resumeError) + ")";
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
  /* Lot 645: record the loader-related policies without changing them.
     PDFium imports USER32 and GDI32, so a win32k or low-integrity image
     restriction must be visible before any loader flag is reconsidered. */
  PROCESS_MITIGATION_SYSTEM_CALL_DISABLE_POLICY system_calls = {};
  PROCESS_MITIGATION_IMAGE_LOAD_POLICY image_load = {};
  const BOOL system_calls_ok = GetProcessMitigationPolicy(
      pi.hProcess, ProcessSystemCallDisablePolicy, &system_calls,
      sizeof(system_calls));
  const DWORD system_calls_error =
      system_calls_ok ? ERROR_SUCCESS : GetLastError();
  const BOOL image_load_ok = GetProcessMitigationPolicy(
      pi.hProcess, ProcessImageLoadPolicy, &image_load, sizeof(image_load));
  const DWORD image_load_error = image_load_ok ? ERROR_SUCCESS : GetLastError();
  AppendDebugLog(
      "sandbox: child mitigation systemCalls=" +
      (system_calls_ok ? std::to_string(system_calls.Flags)
                       : "error-" + std::to_string(system_calls_error)) +
      " imageLoad=" +
      (image_load_ok ? std::to_string(image_load.Flags)
                     : "error-" + std::to_string(image_load_error)));

  /* lot 206quater: the handle of the child and of its job stay in
     the table, the checks and the kills name the process itself,
     the pid only finds the entry; the graves of the dead children
     leave the table first, the map never grows with the respawns */
  for (auto it = g_children.begin(); it != g_children.end();) {
    if (WaitForSingleObject(it->second.proc, 0) != WAIT_TIMEOUT) {
      CloseChildProc(it->second);
      it = g_children.erase(it);
    } else {
      ++it;
    }
  }
  const auto inserted = g_children.emplace(
      pi.dwProcessId,
      ChildProc{pi.hProcess, job, desktopGuard.get(),
                desktopPreparation.desktop.name,
                desktopPreparation.desktop.sddl,
                desktopPreparation.desktop.station_sddl});
  if (!inserted.second) {
    g_spawnFailure = "the child table refused a duplicate pid";
    TerminateProcess(pi.hProcess, 1);
    return 0;
  }
  processGuard.release();
  jobGuard.release();
  desktopGuard.release();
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
  r[flutter::EncodableValue("integrityKnown")] = flutter::EncodableValue(false);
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
  r[flutter::EncodableValue("privateDesktop")] =
      flutter::EncodableValue(it->second.desktop != nullptr);
  if (it->second.desktop != nullptr) {
    r[flutter::EncodableValue("desktopName")] =
        flutter::EncodableValue(it->second.desktop_name);
    r[flutter::EncodableValue("desktopSddl")] =
        flutter::EncodableValue(it->second.desktop_sddl);
    r[flutter::EncodableValue("stationSddl")] =
        flutter::EncodableValue(it->second.station_sddl);
  }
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
    CloseChildProc(it->second);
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
          r[flutter::EncodableValue("integrityKnown")] =
              flutter::EncodableValue(true);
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
    const DWORD pid = Spawn(exe, argv, workDir, net, memoryMb, 0);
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
  } else if (call.method_name() == "duplicateHandle") {
    const auto *args = std::get_if<flutter::EncodableMap>(call.arguments());
    std::int64_t pid = 0;
    std::int64_t handle = 0;
    if (args) {
      for (const auto &kv : *args) {
        const auto *k = std::get_if<std::string>(&kv.first);
        if (!k) continue;
        std::int64_t *target = nullptr;
        if (*k == "pid") {
          target = &pid;
        } else if (*k == "handle") {
          target = &handle;
        }
        if (target == nullptr) continue;
        if (const auto *v = std::get_if<std::int32_t>(&kv.second)) {
          *target = *v;
        } else if (const auto *v64 = std::get_if<std::int64_t>(&kv.second)) {
          *target = *v64;
        } else {
          *target = 0;
        }
      }
    }
    if (pid <= 0 || pid > static_cast<std::int64_t>(MAXDWORD) || handle <= 0) {
      result->Error("invalid_arguments", "pid must fit DWORD and handle must be a positive int64");
      return;
    }
    const auto child = g_children.find(static_cast<DWORD>(pid));
    if (child == g_children.end() ||
        WaitForSingleObject(child->second.proc, 0) != WAIT_TIMEOUT) {
      result->Error("duplicate_failed", "the pid is not a live child of this runner");
      return;
    }
    const HANDLE source = reinterpret_cast<HANDLE>(
        static_cast<UINT_PTR>(static_cast<std::uint64_t>(handle)));
    HANDLE duplicated = nullptr;
    if (!DuplicateHandle(GetCurrentProcess(), source, child->second.proc,
                         &duplicated, 0, FALSE, DUPLICATE_SAME_ACCESS)) {
      result->Error("duplicate_failed",
                    "DuplicateHandle refused (code " +
                        std::to_string(GetLastError()) + ")");
      return;
    }
    const UINT_PTR value = reinterpret_cast<UINT_PTR>(duplicated);
    if (value == 0 || value > static_cast<UINT_PTR>(INT64_MAX)) {
      CloseHandle(duplicated);
      result->Error("duplicate_failed", "the child handle cannot cross the Dart int64 channel");
      return;
    }
    flutter::EncodableMap r;
    r[flutter::EncodableValue("handle")] =
        flutter::EncodableValue(static_cast<std::int64_t>(value));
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



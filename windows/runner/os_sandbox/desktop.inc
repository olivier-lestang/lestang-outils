// Fragment of windows/runner/os_sandbox.cpp: the private desktop of the
// native PDF worker. Included inside the anonymous namespace after core.inc.
// PDFium imports USER32. A service window station does not grant its default
// desktop to an AppContainer SID, so USER32 initialization can fail before
// main. The broker grants only the derived worker SID the station rights needed
// by USER32 and creates a new protected desktop for that one worker. The startup
// smoke does not opt in and remains a no-desktop control.

constexpr ACCESS_MASK kWorkerStationAccess =
    READ_CONTROL | WINSTA_ACCESSGLOBALATOMS;
constexpr ACCESS_MASK kWorkerDesktopAccess =
    DESKTOP_READOBJECTS | DESKTOP_CREATEWINDOW | DESKTOP_WRITEOBJECTS;
constexpr ACCESS_MASK kDesktopOwnerAccess = 0xf01ff;

struct NativeWorkerDesktop {
  HDESK handle = nullptr;
  std::wstring launch_name;
  std::string name;
  std::string sddl;
  std::string station_sddl;
};

struct NativeDesktopPreparation {
  bool ok = false;
  DWORD error = ERROR_SUCCESS;
  std::string stage;
  NativeWorkerDesktop desktop;
};

class ScopedLocalFree {
 public:
  explicit ScopedLocalFree(void* value) : value_(value) {}
  ~ScopedLocalFree() {
    if (value_ != nullptr) LocalFree(value_);
  }
  ScopedLocalFree(const ScopedLocalFree&) = delete;
  ScopedLocalFree& operator=(const ScopedLocalFree&) = delete;
  void* release() {
    void* value = value_;
    value_ = nullptr;
    return value;
  }

 private:
  void* value_;
};

class ScopedWindowStation {
 public:
  explicit ScopedWindowStation(HWINSTA value) : value_(value) {}
  ~ScopedWindowStation() {
    if (value_ != nullptr) CloseWindowStation(value_);
  }
  ScopedWindowStation(const ScopedWindowStation&) = delete;
  ScopedWindowStation& operator=(const ScopedWindowStation&) = delete;

 private:
  HWINSTA value_;
};

class ScopedDesktop {
 public:
  explicit ScopedDesktop(HDESK value) : value_(value) {}
  ~ScopedDesktop() {
    if (value_ != nullptr) CloseDesktop(value_);
  }
  ScopedDesktop(const ScopedDesktop&) = delete;
  ScopedDesktop& operator=(const ScopedDesktop&) = delete;
  HDESK get() const { return value_; }
  HDESK release() {
    HDESK value = value_;
    value_ = nullptr;
    return value;
  }
  void reset(HDESK value = nullptr) {
    if (value_ != nullptr) CloseDesktop(value_);
    value_ = value;
  }

 private:
  HDESK value_;
};

bool DesktopFailure(DWORD error, const std::string& stage, DWORD* out_error,
                    std::string* out_stage) {
  if (out_error != nullptr) *out_error = error;
  if (out_stage != nullptr) *out_stage = stage;
  return false;
}

bool DerivedAppContainerSid(PSID sid) {
  if (sid == nullptr || !IsValidSid(sid) ||
      GetSidSubAuthorityCount(sid) != 8 ||
      *GetSidSubAuthority(sid, 0) != 2) {
    return false;
  }
  const SID_IDENTIFIER_AUTHORITY* authority =
      GetSidIdentifierAuthority(sid);
  if (authority == nullptr) return false;
  for (int i = 0; i < 5; ++i) {
    if (authority->Value[i] != 0) return false;
  }
  return authority->Value[5] == 15;
}

bool ReadObjectSecurity(HANDLE object, PSECURITY_DESCRIPTOR* descriptor,
                        std::string* sddl, DWORD* error,
                        std::string* stage) {
  if (descriptor == nullptr || sddl == nullptr) {
    return DesktopFailure(ERROR_INVALID_PARAMETER,
                          "ReadObjectSecurity arguments", error, stage);
  }
  *descriptor = nullptr;
  sddl->clear();
  PACL dacl = nullptr;
  const DWORD read = GetSecurityInfo(
      object, SE_WINDOW_OBJECT, DACL_SECURITY_INFORMATION, nullptr, nullptr,
      &dacl, nullptr, descriptor);
  if (read != ERROR_SUCCESS) {
    return DesktopFailure(read, "GetSecurityInfo", error, stage);
  }
  ScopedLocalFree descriptor_guard(*descriptor);
  if (dacl == nullptr) {
    return DesktopFailure(ERROR_INVALID_DATA, "NULL object DACL", error, stage);
  }
  LPWSTR text = nullptr;
  if (!ConvertSecurityDescriptorToStringSecurityDescriptorW(
          *descriptor, SDDL_REVISION_1, DACL_SECURITY_INFORMATION, &text,
          nullptr)) {
    return DesktopFailure(GetLastError(), "ConvertSecurityDescriptorToString",
                          error, stage);
  }
  ScopedLocalFree text_guard(text);
  *sddl = ToUtf8(text);
  if (sddl->empty()) {
    return DesktopFailure(ERROR_INVALID_DATA, "empty object SDDL", error, stage);
  }
  descriptor_guard.release();
  return true;
}

PACL DescriptorDacl(PSECURITY_DESCRIPTOR descriptor) {
  if (descriptor == nullptr) return nullptr;
  BOOL present = FALSE;
  BOOL defaulted = FALSE;
  PACL dacl = nullptr;
  if (!GetSecurityDescriptorDacl(descriptor, &present, &dacl, &defaulted) ||
      !present) {
    return nullptr;
  }
  return dacl;
}

struct AceSecurity {
  DWORD type = 0;
  DWORD flags = 0;
  ACCESS_MASK mask = 0;
  PSID sid = nullptr;
};

bool ReadAceSecurity(void* ace, AceSecurity* out) {
  if (ace == nullptr || out == nullptr) return false;
  const auto* header = static_cast<ACE_HEADER*>(ace);
  out->type = header->AceType;
  out->flags = header->AceFlags;
  switch (header->AceType) {
    case ACCESS_ALLOWED_ACE_TYPE:
    case ACCESS_DENIED_ACE_TYPE: {
      const auto* value = static_cast<ACCESS_ALLOWED_ACE*>(ace);
      out->mask = value->Mask;
      out->sid = reinterpret_cast<PSID>(&value->SidStart);
      return true;
    }
    default:
      // Object ACEs have a variable SID offset. They are not expected on a
      // window station or this desktop, so readback refuses them instead of
      // guessing where the SID starts.
      return false;
  }
}

bool ValidateStationContainerAce(PSECURITY_DESCRIPTOR descriptor) {
  PACL dacl = DescriptorDacl(descriptor);
  if (dacl == nullptr) return false;
  ACL_SIZE_INFORMATION info = {};
  if (!GetAclInformation(dacl, &info, sizeof(info), AclSizeInformation)) {
    return false;
  }
  int matching = 0;
  for (DWORD i = 0; i < info.AceCount; ++i) {
    void* ace = nullptr;
    AceSecurity security = {};
    if (!GetAce(dacl, i, &ace) || !ReadAceSecurity(ace, &security) ||
        security.sid == nullptr ||
        !EqualSid(security.sid, g_containerSid)) {
      continue;
    }
    ++matching;
    if (security.type != ACCESS_ALLOWED_ACE_TYPE || security.flags != 0 ||
        security.mask != kWorkerStationAccess) {
      return false;
    }
  }
  return matching == 1;
}

bool ValidateDesktopAcl(PSECURITY_DESCRIPTOR descriptor, PSID owner_sid,
                        PSID system_sid) {
  SECURITY_DESCRIPTOR_CONTROL control = 0;
  DWORD revision = 0;
  if (!GetSecurityDescriptorControl(descriptor, &control, &revision) ||
      (control & SE_DACL_PROTECTED) == 0) {
    return false;
  }
  PACL dacl = DescriptorDacl(descriptor);
  if (dacl == nullptr) return false;
  ACL_SIZE_INFORMATION info = {};
  if (!GetAclInformation(dacl, &info, sizeof(info), AclSizeInformation)) {
    return false;
  }

  PSID expected_sids[3] = {system_sid, owner_sid, g_containerSid};
  ACCESS_MASK expected_masks[3] = {kDesktopOwnerAccess, kDesktopOwnerAccess,
                                   kWorkerDesktopAccess};
  int expected_count = 2;
  if (!EqualSid(owner_sid, system_sid)) expected_count = 3;
  if (expected_count == 2) {
    expected_sids[1] = g_containerSid;
    expected_masks[1] = kWorkerDesktopAccess;
  }
  if (info.AceCount != static_cast<DWORD>(expected_count)) return false;
  bool seen[3] = {false, false, false};
  for (DWORD i = 0; i < info.AceCount; ++i) {
    void* ace = nullptr;
    AceSecurity security = {};
    if (!GetAce(dacl, i, &ace) || !ReadAceSecurity(ace, &security) ||
        security.type != ACCESS_ALLOWED_ACE_TYPE || security.flags != 0 ||
        security.sid == nullptr) {
      return false;
    }
    bool matched = false;
    for (int j = 0; j < expected_count; ++j) {
      if (!seen[j] && security.mask == expected_masks[j] &&
          EqualSid(security.sid, expected_sids[j])) {
        seen[j] = true;
        matched = true;
        break;
      }
    }
    if (!matched) return false;
  }
  for (int i = 0; i < expected_count; ++i) {
    if (!seen[i]) return false;
  }
  return true;
}

bool ReadProcessOwnerSid(std::vector<BYTE>* storage, PSID* sid, DWORD* error,
                         std::string* stage) {
  HANDLE token = nullptr;
  if (!OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY, &token)) {
    return DesktopFailure(GetLastError(), "OpenProcessToken", error, stage);
  }
  ScopedHandle token_guard(token);
  DWORD bytes = 0;
  GetTokenInformation(token, TokenUser, nullptr, 0, &bytes);
  if (bytes == 0) {
    return DesktopFailure(GetLastError(), "GetTokenInformation size", error,
                          stage);
  }
  storage->assign(bytes, 0);
  if (!GetTokenInformation(token, TokenUser, storage->data(), bytes, &bytes)) {
    return DesktopFailure(GetLastError(), "GetTokenInformation user", error,
                          stage);
  }
  *sid = reinterpret_cast<TOKEN_USER*>(storage->data())->User.Sid;
  if (*sid == nullptr || !IsValidSid(*sid)) {
    return DesktopFailure(ERROR_INVALID_SID, "process owner SID", error, stage);
  }
  return true;
}

bool SidText(PSID sid, std::wstring* out, DWORD* error,
             std::string* stage) {
  LPWSTR text = nullptr;
  if (!ConvertSidToStringSidW(sid, &text) || text == nullptr) {
    return DesktopFailure(GetLastError(), "ConvertSidToStringSidW", error,
                          stage);
  }
  ScopedLocalFree text_guard(text);
  *out = text;
  return true;
}

bool RandomDesktopName(std::wstring* out, DWORD* error, std::string* stage) {
  unsigned char bytes[16] = {};
  if (BCryptGenRandom(nullptr, bytes, static_cast<ULONG>(sizeof(bytes)),
                      BCRYPT_USE_SYSTEM_PREFERRED_RNG) != 0) {
    return DesktopFailure(ERROR_GEN_FAILURE, "BCryptGenRandom", error, stage);
  }
  constexpr char kHex[] = "0123456789abcdef";
  std::string name = "LestangPdfWorker-";
  name.resize(17 + sizeof(bytes) * 2, '0');
  for (std::size_t i = 0; i < sizeof(bytes); ++i) {
    name[17 + 2 * i] = kHex[bytes[i] >> 4];
    name[18 + 2 * i] = kHex[bytes[i] & 0x0f];
  }
  *out = ToWide(name);
  if (out->empty()) {
    return DesktopFailure(ERROR_INVALID_DATA, "desktop name UTF-8", error,
                          stage);
  }
  return true;
}

std::mutex g_nativeWorkerDesktopMutex;

bool PrepareNativeWorkerDesktop(NativeWorkerDesktop* out, DWORD* error,
                                std::string* stage) {
  if (out == nullptr || !DerivedAppContainerSid(g_containerSid)) {
    return DesktopFailure(ERROR_INVALID_SID, "derived AppContainer SID", error,
                          stage);
  }
  std::lock_guard<std::mutex> lock(g_nativeWorkerDesktopMutex);
  HWINSTA process_station = GetProcessWindowStation();
  if (process_station == nullptr) {
    return DesktopFailure(GetLastError(), "GetProcessWindowStation", error,
                          stage);
  }
  wchar_t station_buffer[256] = {};
  DWORD station_bytes = 0;
  if (!GetUserObjectInformationW(process_station, UOI_NAME, station_buffer,
                                 sizeof(station_buffer), &station_bytes)) {
    return DesktopFailure(GetLastError(), "GetUserObjectInformation station",
                          error, stage);
  }
  const std::wstring station_name(station_buffer);
  HWINSTA station = OpenWindowStationW(station_name.c_str(), FALSE,
                                       READ_CONTROL | WRITE_DAC);
  if (station == nullptr) {
    return DesktopFailure(GetLastError(), "OpenWindowStationW", error, stage);
  }
  ScopedWindowStation station_guard(station);

  PSECURITY_DESCRIPTOR current_descriptor = nullptr;
  PACL current_dacl = nullptr;
  DWORD result = GetSecurityInfo(
      station, SE_WINDOW_OBJECT, DACL_SECURITY_INFORMATION, nullptr, nullptr,
      &current_dacl, nullptr, &current_descriptor);
  if (result != ERROR_SUCCESS) {
    return DesktopFailure(result, "GetSecurityInfo station", error, stage);
  }
  ScopedLocalFree current_guard(current_descriptor);
  if (current_dacl == nullptr) {
    return DesktopFailure(ERROR_INVALID_DATA, "NULL station DACL", error, stage);
  }
  EXPLICIT_ACCESSW station_entry = {};
  station_entry.grfAccessPermissions = kWorkerStationAccess;
  station_entry.grfAccessMode = SET_ACCESS;
  station_entry.grfInheritance = NO_INHERITANCE;
  BuildTrusteeWithSidW(&station_entry.Trustee, g_containerSid);
  station_entry.Trustee.TrusteeForm = TRUSTEE_IS_SID;
  PACL updated_dacl = nullptr;
  result = SetEntriesInAclW(1, &station_entry, current_dacl, &updated_dacl);
  if (result != ERROR_SUCCESS || updated_dacl == nullptr) {
    return DesktopFailure(result == ERROR_SUCCESS ? ERROR_INVALID_DATA : result,
                          "SetEntriesInAclW station", error, stage);
  }
  ScopedLocalFree updated_guard(updated_dacl);
  result = SetSecurityInfo(station, SE_WINDOW_OBJECT, DACL_SECURITY_INFORMATION,
                           nullptr, nullptr, updated_dacl, nullptr);
  if (result != ERROR_SUCCESS) {
    return DesktopFailure(result, "SetSecurityInfo station", error, stage);
  }

  PSECURITY_DESCRIPTOR station_descriptor = nullptr;
  std::string station_sddl;
  if (!ReadObjectSecurity(station, &station_descriptor, &station_sddl, error, stage)) {
    *stage = "read back station: " + *stage;
    return false;
  }
  ScopedLocalFree station_descriptor_guard(station_descriptor);
  if (!ValidateStationContainerAce(station_descriptor)) {
    return DesktopFailure(ERROR_ACCESS_DENIED,
                          "station container ACE readback", error, stage);
  }

  std::vector<BYTE> owner_storage;
  PSID owner_sid = nullptr;
  if (!ReadProcessOwnerSid(&owner_storage, &owner_sid, error, stage)) {
    *stage = "process owner: " + *stage;
    return false;
  }
  PSID system_sid = nullptr;
  if (!ConvertStringSidToSidW(L"S-1-5-18", &system_sid) ||
      system_sid == nullptr) {
    return DesktopFailure(GetLastError(), "SYSTEM SID", error, stage);
  }
  ScopedLocalFree system_guard(system_sid);
  std::wstring owner_text;
  std::wstring container_text;
  if (!SidText(owner_sid, &owner_text, error, stage) ||
      !SidText(g_containerSid, &container_text, error, stage)) {
    *stage = "desktop SID text: " + *stage;
    return false;
  }
  std::wstring desktop_name;
  if (!RandomDesktopName(&desktop_name, error, stage)) {
    *stage = "desktop name: " + *stage;
    return false;
  }

  std::wstring descriptor_text =
      L"D:P(A;;0xf01ff;;;SY)";
  if (!EqualSid(owner_sid, system_sid)) {
    descriptor_text += L"(A;;0xf01ff;;;" + owner_text + L")";
  }
  descriptor_text += L"(A;;0x83;;;" + container_text + L")";
  PSECURITY_DESCRIPTOR desktop_security = nullptr;
  if (!ConvertStringSecurityDescriptorToSecurityDescriptorW(
          descriptor_text.c_str(), SDDL_REVISION_1, &desktop_security,
          nullptr)) {
    return DesktopFailure(GetLastError(), "desktop security descriptor", error,
                          stage);
  }
  ScopedLocalFree desktop_security_guard(desktop_security);
  SECURITY_ATTRIBUTES attributes = {sizeof(SECURITY_ATTRIBUTES),
                                    desktop_security, FALSE};
  HDESK desktop = CreateDesktopW(
      desktop_name.c_str(), nullptr, nullptr, 0,
      READ_CONTROL | kWorkerDesktopAccess, &attributes);
  if (desktop == nullptr) {
    return DesktopFailure(GetLastError(), "CreateDesktopW", error, stage);
  }
  ScopedDesktop desktop_guard(desktop);
  PSECURITY_DESCRIPTOR desktop_descriptor = nullptr;
  std::string desktop_sddl;
  if (!ReadObjectSecurity(desktop, &desktop_descriptor, &desktop_sddl, error, stage)) {
    *stage = "read back desktop: " + *stage;
    return false;
  }
  ScopedLocalFree desktop_descriptor_guard(desktop_descriptor);
  if (!ValidateDesktopAcl(desktop_descriptor, owner_sid, system_sid)) {
    return DesktopFailure(ERROR_ACCESS_DENIED, "desktop ACL readback", error,
                          stage);
  }

  out->launch_name = station_name + L"\\" + desktop_name;
  out->name = ToUtf8(out->launch_name);
  out->sddl = std::move(desktop_sddl);
  out->station_sddl = std::move(station_sddl);
  if (out->name.empty()) {
    return DesktopFailure(ERROR_INVALID_DATA, "desktop launch name UTF-8", error,
                          stage);
  }
  out->handle = desktop_guard.release();
  return true;
}

NativeDesktopPreparation PrepareNativeWorkerDesktopOnThread() {
  NativeDesktopPreparation result;
  // CreateDesktop assigns the new desktop to its calling thread. A short-lived
  // native thread keeps that assignment away from the Flutter UI thread.
  std::thread worker([&result]() {
    try {
      result.ok = PrepareNativeWorkerDesktop(&result.desktop, &result.error,
                                             &result.stage);
    } catch (const std::exception& error) {
      result.ok = false;
      result.error = ERROR_GEN_FAILURE;
      result.stage = std::string("desktop exception: ") + error.what();
    } catch (...) {
      result.ok = false;
      result.error = ERROR_GEN_FAILURE;
      result.stage = "unknown desktop exception";
    }
  });
  worker.join();
  return result;
}

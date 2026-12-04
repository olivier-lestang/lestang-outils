/* The Windows identity of the PDF editor ( lot 212, lot 213 ):
   the taskbar of Windows groups the windows by AppUserModel ID and
   the Task Manager by process. The editor rides the same
   executable as the toolbox ( one binary, the lots 197 and 198
   proved it ), so its separation rides an explicit AppUserModel ID
   set on the editor process alone: since the lot 213 the editor is
   the main app ( the default launch ), the toolbox ( --toolbox )
   keeps the default ID, its pinned shortcut and its taskbar button
   never move. The red icon of the editor never rides a .ico
   compiled into the resources: the bytes of the icon pipeline live
   in editor_icon_data.cpp, they land once in the roaming folder of
   the user, and the caption, the taskbar, the alt tab, a pin and a
   jump list all read the same file.
   SPDX-License-Identifier: MIT. */
#include "app_identity.h"

#include <propidl.h>      // PropVariantInit, PropVariantClear
#include <propkey.h>       // PKEY_AppUserModel_*
#include <propvarutil.h>  // InitPropVariantFromString
#include <propsys.h>       // the property store of a window
#include <shobjidl.h>     // SHGetPropertyStoreForWindow

#include "editor_icon_data.h"

namespace app_identity {

/* The arguments that keep the default ( blue ) identity of the
   process: the toolbox since the lot 213 and the workers, which
   never show a window of the app. Kept in sync with the Dart
   layer: kToolboxArg and kNetWorkerArg of
   lib/core/launch_modes.dart, kBootCheckArg of
   lib/features/pdf_default ( the pdf worker never reaches this
   call, wWinMain returns before ). */
const char kToolboxArg[] = "--toolbox";
const char kNetWorkerArg[] = "--net-worker";
const char kBootCheckArg[] = "--pdf-default-check";

namespace {

/* The AppUserModel ID of the editor, unique on the machine. The
   same string names the bundle of the macOS launcher of the editor
   ( kEditorLauncherBundleId of editor_launcher.dart ) and the
   application id of the editor launch on Linux ( my_application.cc
   ): one identity of the editor, three platforms. */
const wchar_t kEditorAumid[] = L"com.example.lestangOutils.PdfEditor";

/* The display name of the editor group of the taskbar, the name
   the desktop shortcut of the editor already carries. */
const wchar_t kEditorDisplayName[] = L"Lestang - \u00C9diteur PDF";

/* The folder of the app inside the roaming data of the user and
   the icon file the editor windows share. The roaming folder rides
   the documented APPDATA variable: the folder of
   FOLDERID_RoamingAppData without the uuid linkage of its GUID. */
const wchar_t kEditorIconFolder[] = L"\\Lestang Outils";
const wchar_t kEditorIconName[] = L"editor_icon.ico";

/* The path of the editor icon inside the roaming data of the
   user, empty when the environment tells no roaming folder. The
   folder is created when missing ( ERROR_ALREADY_EXISTS is not an
   error for CreateDirectory ). */
std::wstring EditorIconPath() {
  const DWORD capacity = ::GetEnvironmentVariableW(L"APPDATA", nullptr, 0);
  if (capacity == 0) return std::wstring();
  std::wstring base(capacity, L'\0');
  if (::GetEnvironmentVariableW(L"APPDATA", &base[0], capacity) == 0) {
    return std::wstring();
  }
  base.resize(capacity - 1);
  const std::wstring folder = base + kEditorIconFolder;
  ::CreateDirectoryW(folder.c_str(), nullptr);
  return folder + L"\\" + kEditorIconName;
}

/* Writes the embedded icon into the roaming folder once: the file
   lands only when missing or when its size moved ( an icon of a
   new version replaces itself ). Returns the path, empty when the
   write refused: the editor keeps the default icon, the launch
   never fails on a folder that says no. */
std::wstring EnsureEditorIconFile() {
  const std::wstring path = EditorIconPath();
  if (path.empty()) return std::wstring();
  WIN32_FILE_ATTRIBUTE_DATA info = {};
  if (::GetFileAttributesExW(path.c_str(), GetFileExInfoStandard, &info) &&
      info.nFileSizeHigh == 0 &&
      info.nFileSizeLow == static_cast<DWORD>(kEditorIconIcoSize)) {
    return path;
  }
  const HANDLE file = ::CreateFileW(
      path.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS,
      FILE_ATTRIBUTE_NORMAL, nullptr);
  if (file == INVALID_HANDLE_VALUE) return std::wstring();
  DWORD written = 0;
  const BOOL ok = ::WriteFile(
      file, kEditorIconIco, static_cast<DWORD>(kEditorIconIcoSize), &written,
      nullptr);
  ::CloseHandle(file);
  if (!ok || written != static_cast<DWORD>(kEditorIconIcoSize)) {
    return std::wstring();
  }
  return path;
}

/* One string property of the store of the window, a refusal of the
   variant skips the property alone. */
void SetProperty(IPropertyStore* store, REFPROPERTYKEY key,
                 const wchar_t* value) {
  PROPVARIANT variant;
  ::PropVariantInit(&variant);
  if (SUCCEEDED(::InitPropVariantFromString(value, &variant))) {
    store->SetValue(key, variant);
    ::PropVariantClear(&variant);
  }
}

}  // namespace

bool IsEditorLaunch(const std::vector<std::string>& args) {
  /* lot 213: the editor is the main app, every launch is an editor
     launch unless it asks for the toolbox or for a worker */
  for (const auto& arg : args) {
    if (arg == kToolboxArg || arg == kNetWorkerArg || arg == kBootCheckArg) {
      return false;
    }
  }
  return true;
}

void ApplyEditorProcessIdentity() {
  /* the explicit AppUserModel ID of the editor process: the
     taskbar and the Task Manager group its windows apart from the
     toolbox, the call sits before any window exists so the window
     of the editor is born inside its own group */
  ::SetCurrentProcessExplicitAppUserModelID(kEditorAumid);
}

void DressEditorWindow(HWND window) {
  /* the red icon of the editor: the caption, the taskbar and the
     alt tab read the icon of the window, the shell sizes it for
     the small slot and the big slot */
  const std::wstring icon_path = EnsureEditorIconFile();
  if (!icon_path.empty()) {
    const HICON small = static_cast<HICON>(::LoadImageW(
        nullptr, icon_path.c_str(), IMAGE_ICON,
        ::GetSystemMetrics(SM_CXSMICON),
        ::GetSystemMetrics(SM_CYSMICON), LR_LOADFROMFILE));
    const HICON big = static_cast<HICON>(::LoadImageW(
        nullptr, icon_path.c_str(), IMAGE_ICON,
        ::GetSystemMetrics(SM_CXICON), ::GetSystemMetrics(SM_CYICON),
        LR_LOADFROMFILE));
    if (small != nullptr) {
      ::SendMessageW(window, WM_SETICON, ICON_SMALL,
                     static_cast<LPARAM>(reinterpret_cast<ULONG_PTR>(small)));
    }
    if (big != nullptr) {
      ::SendMessageW(window, WM_SETICON, ICON_BIG,
                     static_cast<LPARAM>(reinterpret_cast<ULONG_PTR>(big)));
    }
  }
  /* the relaunch identity of the group: a pin or a jump list
     relaunches the editor ( the default launch, no argument since
     the lot 213 ), under its name and its icon, the toolbox never
     owns the group */
  IPropertyStore* store = nullptr;
  if (FAILED(::SHGetPropertyStoreForWindow(
          window, __uuidof(IPropertyStore),
          reinterpret_cast<void**>(&store))) ||
      store == nullptr) {
    return;
  }
  wchar_t exe[1024];
  const DWORD exe_len = ::GetModuleFileNameW(nullptr, exe, 1024);
  if (exe_len > 0 && exe_len < 1024) {
    const std::wstring quoted =
        L"\"" + std::wstring(exe, exe_len) + L"\"";
    SetProperty(store, PKEY_AppUserModel_RelaunchCommand, quoted.c_str());
    SetProperty(store, PKEY_AppUserModel_RelaunchDisplayName,
                kEditorDisplayName);
    /* the icon of a pin: the stable file of the roaming folder, the
       same bytes the window shows ( a resource id of the exe would
       need the icon compiled into the resources, the bytes of the
       pipeline never pass through ) */
    if (!icon_path.empty()) {
      SetProperty(store, PKEY_AppUserModel_RelaunchIcon, icon_path.c_str());
    }
  }
  store->Commit();
  store->Release();
}

}  // namespace app_identity

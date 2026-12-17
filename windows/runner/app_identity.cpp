/* The Windows identity of the two roles ( lot 212, lot 213, lot
   214 ): the taskbar of Windows groups the windows by AppUserModel
   ID and the Task Manager by process. The editor and the tools
   ride the same executable ( one binary, the lots 197 and 198
   proved it, and since the lot 214 the file is LestangPdfEditor.exe
   ), so their separation rides an explicit AppUserModel ID set on
   each role process: the editor ( the main app, the default launch
   ) under com.example.lestangOutils.PdfEditor, the tools (
   --tools ) under com.example.lestangOutils.Tools, so the taskbar
   shows the two applications apart and a pin of one never moves
   the other. The red icon of the editor never rides a .ico
   compiled into the resources: the bytes of the icon pipeline live
   in editor_icon_data.cpp, they land once in the roaming folder of
   the user, and the caption, the taskbar button and the alt tab
   read the same file. A taskbar pin or a jump list rides the
   RELAUNCH properties instead, and their icon key
   ( PKEY_AppUserModel_RelaunchIconResource ) reads a PATH
   ( a resource of the exe or a direct .ico file with its index ),
   never the '@' of the indirect strings: the lot 214 wrote the
   key with the '@' of the display names, the shell never resolved
   the icon and the taskbar buttons of the two windows stayed
   EMPTY. The lot 215 points the editor at its red .ico of the
   roaming folder in the direct file format: the group icon and
   the pin of the editor turn red, the tools keep the blue icon
   compiled into the exe resources ( the window class already
   wears it ). The lot 468 writes the AppUserModel ID on the
   window property store too: the doc of the relaunch keys
   applies them only under a window level ID, the process level
   call alone let the taskbar melt the two roles into one default
   button of the exe. SPDX-License-Identifier: MIT. */
#include "app_identity.h"

#include <propidl.h>      // PropVariantInit, PropVariantClear
#include <propkey.h>       // PKEY_AppUserModel_*
#include <propvarutil.h>  // InitPropVariantFromString
#include <propsys.h>       // the property store of a window
#include <shobjidl.h>     // SHGetPropertyStoreForWindow

#include "editor_icon_data.h"
#include "resource.h"

namespace app_identity {

/* The argument of the tools role since the lot 213 ( --tools ),
   and the arguments of the workers, which never show a window of
   the app. Kept in sync with the Dart layer: kToolsArg and
   kNetWorkerArg of lib/core/launch_modes.dart, kBootCheckArg of
   lib/features/pdf_default ( the pdf worker never reaches this
   call, wWinMain returns before ). */
const char kToolsArg[] = "--tools";
const char kNetWorkerArg[] = "--net-worker";
const char kBootCheckArg[] = "--pdf-default-check";

namespace {

/* The AppUserModel ID of the editor, unique on the machine. The
   same string names the bundle of the macOS launcher of the editor
   ( kEditorLauncherBundleId of editor_launcher.dart ) and the
   application id of the editor launch on Linux ( my_application.cc
   ): one identity of the editor, three platforms. */
const wchar_t kEditorAumid[] = L"com.example.lestangOutils.PdfEditor";

/* lot 214 fix: the display names of the two taskbar groups live in
   the STRINGTABLE of Runner.rc ( IDS_APP_DISPLAY_NAME_* ), read
   through the indirect string of PKEY_AppUserModel_Relaunch-
   DisplayNameResource: the plain PKEY_AppUserModel_Relaunch-
   DisplayName of the lot 212 exists in no SDK header and never
   compiled. The accent of the French name rides the resource
   script ( code page 65001 ), a C++ literal never carries an
   accent ( MSVC without /utf-8 ). */

/* The AppUserModel ID of the tools role ( lot 214 ): unique on the
   machine, the same string as the bundle id of the macOS tools
   launcher ( kToolsLauncherBundleId of editor_launcher.dart ) and
   the application id of the tools launch on Linux
   ( my_application.cc ). */
const wchar_t kToolsAumid[] = L"com.example.lestangOutils.Tools";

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
     launch unless it asks for the tools or for a worker */
  for (const auto& arg : args) {
    if (arg == kToolsArg || arg == kNetWorkerArg || arg == kBootCheckArg) {
      return false;
    }
  }
  return true;
}

bool IsToolsLaunch(const std::vector<std::string>& args) {
  /* lot 214: the tools role asks for --tools explicitly */
  for (const auto& arg : args) {
    if (arg == kToolsArg) return true;
  }
  return false;
}

void ApplyEditorProcessIdentity() {
  /* the explicit AppUserModel ID of the editor process: the
     taskbar and the Task Manager group its windows apart from the
     tools, the call sits before any window exists so the window
     of the editor is born inside its own group */
  ::SetCurrentProcessExplicitAppUserModelID(kEditorAumid);
}

void ApplyToolsProcessIdentity() {
  /* lot 214: the tools process gets its own explicit AppUserModel
     ID too: the exe is LestangPdfEditor.exe, the default ID of the
     process would name the editor. The call sits before any window
     exists, the tools window is born inside its own group */
  ::SetCurrentProcessExplicitAppUserModelID(kToolsAumid);
}

void DressEditorWindow(HWND window) {
  /* the red icon of the editor: the caption, the taskbar and the
     alt tab read the icon of the window, the shell sizes it for
     the small slot and the big slot. The variables never ride the
     word small alone: rpcndr.h ( pulled by the property headers
     through objbase ) defines small as char, a variable of that
     name would not compile */
  const std::wstring icon_path = EnsureEditorIconFile();
  if (!icon_path.empty()) {
    const HICON icon_small = static_cast<HICON>(::LoadImageW(
        nullptr, icon_path.c_str(), IMAGE_ICON,
        ::GetSystemMetrics(SM_CXSMICON),
        ::GetSystemMetrics(SM_CYSMICON), LR_LOADFROMFILE));
    const HICON icon_big = static_cast<HICON>(::LoadImageW(
        nullptr, icon_path.c_str(), IMAGE_ICON,
        ::GetSystemMetrics(SM_CXICON), ::GetSystemMetrics(SM_CYICON),
        LR_LOADFROMFILE));
    if (icon_small != nullptr) {
      ::SendMessageW(window, WM_SETICON, ICON_SMALL,
                     static_cast<LPARAM>(reinterpret_cast<ULONG_PTR>(icon_small)));
    }
    if (icon_big != nullptr) {
      ::SendMessageW(window, WM_SETICON, ICON_BIG,
                     static_cast<LPARAM>(reinterpret_cast<ULONG_PTR>(icon_big)));
    }
  }
  /* the relaunch identity of the group: a pin or a jump list
     relaunches the editor ( the default launch, no argument since
     the lot 213 ), under its name and its icon, the tools never
     owns the group */
  IPropertyStore* store = nullptr;
  if (FAILED(::SHGetPropertyStoreForWindow(
          window, __uuidof(IPropertyStore),
          reinterpret_cast<void**>(&store))) ||
      store == nullptr) {
    return;
  }
  /* lot 468: the window claims its explicit AppUserModel ID at
     the WINDOW level too. The lots 212 to 215 rode the process
     level call alone and the dressing below never wrote the ID
     here: the documented relaunch keys of this store apply only
     when the window itself carries System.AppUserModel.ID ( the
     doc of RelaunchIconResource says the window without it groups
     as if it were part of its owning process ), and the taskbar
     of the machine fell back to that default again: ONE blue
     button of the exe for the two roles, and the jump list of
     the right click disappeared. The ID is the same string as
     the process level one, the group, the pin and the jump list
     of the editor come back apart from the tools */
  SetProperty(store, PKEY_AppUserModel_ID, kEditorAumid);
  wchar_t exe[1024];
  const DWORD exe_len = ::GetModuleFileNameW(nullptr, exe, 1024);
  if (exe_len > 0 && exe_len < 1024) {
    const std::wstring quoted =
        L"\"" + std::wstring(exe, exe_len) + L"\"";
    SetProperty(store, PKEY_AppUserModel_RelaunchCommand, quoted.c_str());
    /* the name of the pin: an indirect string of the STRINGTABLE
       of the exe, the documented key ( the plain RelaunchDisplayName
       of the lot 212 exists in no SDK header ) */
    const std::wstring name = L"@" + std::wstring(exe, exe_len) + L",-" +
                              std::to_wstring(IDS_APP_DISPLAY_NAME_EDITOR);
    SetProperty(store, PKEY_AppUserModel_RelaunchDisplayNameResource,
                name.c_str());
    /* lot 215: the icon of the group and of the pin. The key reads
       a path, never the '@' of the indirect strings ( the lot 214
       wrote it with the '@' of the display names, the shell never
       resolved the icon and the taskbar buttons stayed empty ):
       the editor points at its red .ico of the roaming folder in
       the direct file format ( the dress above just wrote the
       file ), the icon resource of the exe answers only when the
       folder refused the write, the group icon never stays empty */
    const std::wstring group_icon = !icon_path.empty()
                                        ? icon_path + L",0"
                                        : std::wstring(exe, exe_len) + L",-" +
                                              std::to_wstring(IDI_APP_ICON);
    SetProperty(store, PKEY_AppUserModel_RelaunchIconResource,
                group_icon.c_str());
  }
  store->Commit();
  store->Release();
}

void DressToolsWindow(HWND window) {
  /* lot 214: the tools window keeps the blue icon of the window
     class ( the exe resources ), it only claims the relaunch
     identity of its own taskbar group: a pin or a jump list
     relaunches the tools ( the exe with --tools ), under the
     tools name and the blue icon of the exe */
  IPropertyStore* store = nullptr;
  if (FAILED(::SHGetPropertyStoreForWindow(
          window, __uuidof(IPropertyStore),
          reinterpret_cast<void**>(&store))) ||
      store == nullptr) {
    return;
  }
  /* lot 468: the tools window claims its explicit AppUserModel ID
     at the window level for the same reason as the editor window
     above: the relaunch keys of this store apply only under a
     window level ID, the process level call alone let the
     taskbar melt the two roles into the default button of the
     exe */
  SetProperty(store, PKEY_AppUserModel_ID, kToolsAumid);
  wchar_t exe[1024];
  const DWORD exe_len = ::GetModuleFileNameW(nullptr, exe, 1024);
  if (exe_len > 0 && exe_len < 1024) {
    const std::wstring quoted =
        L"\"" + std::wstring(exe, exe_len) + L"\" --tools";
    SetProperty(store, PKEY_AppUserModel_RelaunchCommand, quoted.c_str());
    /* the name and the icon of the pin: the indirect resources of
       the exe, the documented relaunch keys ( lot 214 fix: the
       plain keys of the lot 212 exist in no SDK header ) */
    const std::wstring name = L"@" + std::wstring(exe, exe_len) + L",-" +
                              std::to_wstring(IDS_APP_DISPLAY_NAME_TOOLS);
    SetProperty(store, PKEY_AppUserModel_RelaunchDisplayNameResource,
                name.c_str());
    /* the icon of a pin: the resource of the exe itself, the blue
       app icon compiled into the Runner.rc ( lot 215: the key
       reads a path, the '@' of the lot 214 never resolved ) */
    const std::wstring icon = std::wstring(exe, exe_len) + L",-" +
                              std::to_wstring(IDI_APP_ICON);
    SetProperty(store, PKEY_AppUserModel_RelaunchIconResource, icon.c_str());
  }
  store->Commit();
  store->Release();
}

}  // namespace app_identity

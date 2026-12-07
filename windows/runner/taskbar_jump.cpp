#include "taskbar_jump.h"

#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <objbase.h>
#include <propidl.h>      // PropVariantInit, PropVariantClear
#include <propkey.h>      // PKEY_Title
#include <propvarutil.h>  // InitPropVariantFromString
#include <propsys.h>      // IPropertyStore
#include <shlguid.h>      // CLSID_ShellLink
#include <shlobj.h>       // SHCreateItemFromParsingName
#include <shobjidl.h>     // ICustomDestinationList, IObjectCollection
#include <windows.h>

#include <string>

namespace {

/* The wide copy of an utf 8 string of the channel: the labels and
   the paths of the Dart side arrive utf 8, the shell wants them
   wide. The conversion of MultiByteToWideChar answers whatever
   the code page of the compiler says, the accents of the French
   labels live in the payload, never in a literal. */
std::wstring WideOf(const std::string& narrow) {
  if (narrow.empty()) return std::wstring();
  const int n = ::MultiByteToWideChar(CP_UTF8, 0, narrow.c_str(), -1,
                                      nullptr, 0);
  if (n <= 0) return std::wstring();
  std::wstring wide(static_cast<size_t>(n), L'\0');
  ::MultiByteToWideChar(CP_UTF8, 0, narrow.c_str(), -1, wide.data(), n);
  wide.resize(static_cast<size_t>(n) - 1);
  return wide;
}

/* One string of a payload map, empty when the key stays absent or
   null ( a command entry carries no path, an empty argument line
   opens the default window ). */
std::string StringOf(const flutter::EncodableMap& map, const char* key) {
  const auto it = map.find(flutter::EncodableValue(key));
  if (it == map.end()) return std::string();
  const auto* value = std::get_if<std::string>(&it->second);
  return value == nullptr ? std::string() : *value;
}

/* The red icon of the editor inside the roaming data of the
   user: the lot 212 writes it there before the Dart runs ( the
   bytes of editor_icon_data.cpp ), the path mirrors
   EditorIconPath of app_identity.cpp. Empty when the environment
   tells no roaming folder. */
std::wstring EditorIconPath() {
  const DWORD capacity = ::GetEnvironmentVariableW(L"APPDATA", nullptr, 0);
  if (capacity == 0) return std::wstring();
  std::wstring base(capacity, L'\0');
  if (::GetEnvironmentVariableW(L"APPDATA", &base[0], capacity) == 0) {
    return std::wstring();
  }
  base.resize(capacity - 1);
  return base + L"\\Lestang Outils\\editor_icon.ico";
}

/* One command entry: a shortcut on the exe with its argument
   line. The display name walks the property store of the link
   ( PKEY_Title ), the editor line ( an empty argument, the
   default window ) wears the red icon of the roaming folder when
   it exists, the toolbox lines keep the blue icon of the exe. */
void AddCommandEntry(IObjectCollection* collection, const std::wstring& exe,
                     const std::wstring& label,
                     const std::wstring& arguments) {
  IShellLinkW* link = nullptr;
  if (FAILED(::CoCreateInstance(CLSID_ShellLink, nullptr,
                                CLSCTX_INPROC_SERVER,
                                IID_PPV_ARGS(&link))) ||
      link == nullptr) {
    return;
  }
  std::wstring icon = exe;
  if (arguments.empty()) {
    const std::wstring red = EditorIconPath();
    if (!red.empty() &&
        ::GetFileAttributesW(red.c_str()) != INVALID_FILE_ATTRIBUTES) {
      icon = red;
    }
  }
  link->SetPath(exe.c_str());
  link->SetArguments(arguments.c_str());
  link->SetIconLocation(icon.c_str(), 0);
  IPropertyStore* store = nullptr;
  if (SUCCEEDED(link->QueryInterface(IID_PPV_ARGS(&store))) &&
      store != nullptr) {
    PROPVARIANT variant;
    ::PropVariantInit(&variant);
    if (SUCCEEDED(::InitPropVariantFromString(label.c_str(), &variant))) {
      store->SetValue(PKEY_Title, variant);
      store->Commit();
      ::PropVariantClear(&variant);
    }
    store->Release();
  }
  collection->AddObject(link);
  link->Release();
}

/* One file entry: the shell item of the path, the name and the
   icon of the file walk along. A path the shell refuses ( the
   file moved or left ) stays out, the menu keeps its other
   lines. */
void AddFileEntry(IObjectCollection* collection, const std::wstring& path) {
  IShellItem* item = nullptr;
  if (FAILED(::SHCreateItemFromParsingName(path.c_str(), nullptr,
                                           IID_PPV_ARGS(&item))) ||
      item == nullptr) {
    return;
  }
  collection->AddObject(item);
  item->Release();
}

/* The AppUserModel ID of the process: the lot 214 dressed the two
   roles before any window, the jump list hangs on the group of
   the running role. Empty when the identity never landed: the
   menu waits, nothing else moves. */
std::wstring CurrentAumid() {
  PWSTR aumid = nullptr;
  if (FAILED(::GetCurrentProcessExplicitAppUserModelID(&aumid)) ||
      aumid == nullptr) {
    return std::wstring();
  }
  std::wstring wide(aumid);
  ::CoTaskMemFree(aumid);
  return wide;
}

/* The install call: the payload carries the sections, the list
   commits under the AUMID of the process. Every section becomes
   a named category ( the shell keeps the payload order, the
   recent files hang first, the pin stays free on every line ),
   an empty section stays away. Every refusal answers
   an error, the Dart side logs the code and walks on: the menu
   decorates the icon, a shell that refuses it loses nothing. */
void Install(const flutter::EncodableList& sections,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
  const std::wstring aumid = CurrentAumid();
  if (aumid.empty()) {
    result->Error("taskbar", "the process wears no AppUserModel ID");
    return;
  }
  wchar_t exe[1024] = {};
  ::GetModuleFileNameW(nullptr, exe, 1024);
  ICustomDestinationList* list = nullptr;
  HRESULT hr = ::CoCreateInstance(CLSID_DestinationList, nullptr,
                                  CLSCTX_INPROC_SERVER,
                                  IID_PPV_ARGS(&list));
  if (FAILED(hr) || list == nullptr) {
    result->Error("taskbar", "the destination list refused to come");
    return;
  }
  IObjectArray* removed = nullptr;
  UINT slots = 0;
  hr = list->SetAppID(aumid.c_str());
  if (SUCCEEDED(hr)) {
    hr = list->BeginList(&slots, IID_PPV_ARGS(&removed));
  }
  if (FAILED(hr)) {
    list->Release();
    result->Error("taskbar", "the list refused to open");
    return;
  }
  int added = 0;
  for (const auto& section_value : sections) {
    const auto* section = std::get_if<flutter::EncodableMap>(&section_value);
    if (section == nullptr) continue;
    const std::wstring label = WideOf(StringOf(*section, "label"));
    const auto entries_it = section->find(flutter::EncodableValue("entries"));
    if (label.empty() || entries_it == section->end()) continue;
    const auto* entries =
        std::get_if<flutter::EncodableList>(&entries_it->second);
    if (entries == nullptr) continue;
    IObjectCollection* collection = nullptr;
    if (FAILED(::CoCreateInstance(CLSID_EnumerableObjectCollection, nullptr,
                                  CLSCTX_INPROC_SERVER,
                                  IID_PPV_ARGS(&collection))) ||
        collection == nullptr) {
      continue;
    }
    int kept = 0;
    for (const auto& entry_value : *entries) {
      const auto* entry = std::get_if<flutter::EncodableMap>(&entry_value);
      if (entry == nullptr) continue;
      const std::wstring entry_label = WideOf(StringOf(*entry, "label"));
      const std::string path = StringOf(*entry, "path");
      if (entry_label.empty()) continue;
      if (!path.empty()) {
        AddFileEntry(collection, WideOf(path));
        ++kept;
      } else {
        AddCommandEntry(collection, exe, entry_label,
                        WideOf(StringOf(*entry, "argument")));
        ++kept;
      }
    }
    /* an empty section ( no recent file yet ) keeps the shell
       menu clean, the category of a section that carries nothing
       stays away */
    if (kept > 0 &&
        SUCCEEDED(list->AppendCategory(label.c_str(), collection))) {
      ++added;
    }
    collection->Release();
  }
  hr = list->CommitList();
  if (removed != nullptr) removed->Release();
  list->Release();
  if (FAILED(hr)) {
    result->Error("taskbar", "the list refused to commit");
    return;
  }
  result->Success(flutter::EncodableValue(added));
}

/* The door of the channel: one method, install, one payload of
   sections. Anything else answers not implemented. */
void HandleCall(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
        result) {
  if (call.method_name() != "install") {
    result->NotImplemented();
    return;
  }
  const auto* arguments = call.arguments();
  const auto* sections =
      arguments == nullptr
          ? nullptr
          : std::get_if<flutter::EncodableList>(arguments);
  if (sections == nullptr) {
    result->Error("taskbar", "the payload carries no sections");
    return;
  }
  Install(*sections, std::move(result));
}

}  // namespace

void RegisterTaskbarChannel(flutter::FlutterEngine *engine) {
  if (engine == nullptr) return;
  auto channel =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          engine->messenger(), "lestang/taskbar",
          &flutter::StandardMethodCodec::GetInstance());
  channel->SetMethodCallHandler(
      [](const flutter::MethodCall<flutter::EncodableValue>& call,
         std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
             result) { HandleCall(call, std::move(result)); });
  // the channel must outlive the registration: a static keeps it
  static auto *keep = channel.release();
  (void)keep;
}

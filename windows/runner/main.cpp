// The entry of the runner: the main window walks the stock path (
// a FlutterWindow with its view controller ), the children that
// never show a window walk a HEADLESS engine since the lot
// 206dixneufier ( the confined render worker, --pdf-worker ) and
// the lot 215 ( the confined network worker --net-worker and the
// boot check --pdf-default-check of the default reader ). The
// worker never draws a frame, the stock path
// still built it a ghost window with a full view controller, a
// D3D surface born inside the AppContainer of the confinement: the
// run of the 206dixhuitier traced a child that stayed alive and
// mute for a whole minute, its instrumented Dart never wrote its
// first line. The headless branch owns no window, no view and no
// D3D device, the engine runs on the pump of ProcessMessages.
// The confined child also owns no console, its stderr rides the
// inherited pipe of the spawn since the lot 206vingtetunier: the
// worker branch writes its own milestones into worker-cpp.log at
// the root of the working folder, the refused ones echo through
// the pipe by a raw WriteFile on the OS handle ( the lot
// 206vingtdeuxier tells why the CRT is never touched ), the
// parent relays everything next to its own debug log ( a mute
// child costs no guess anymore ).

#include <flutter/dart_project.h>
#include <flutter/flutter_engine.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <chrono>
#include <cstdio>
#include <filesystem>
#include <string>
#include <vector>

#include "app_identity.h"
#include "appcontainer_path.h"
#include "flutter/generated_plugin_registrant.h"
#include "flutter_window.h"
#include "os_sandbox.h"
#include "pdf_worker_probe.h"
#include "utils.h"

namespace {

/* One line into worker-cpp.log at the root of the working folder:
   the parent relays it into its own debug log, the milestones of
   the runner tell the legs of the boot that the Dart of the child
   cannot tell ( an engine that hangs or fails dies before any
   line of the Dart ). A plain HANDLE append keeps it simple, the
   log never blocks the boot. */
void WorkerCppLog(const std::wstring& work_dir, const std::string& line) {
  if (work_dir.empty()) return;
  const std::wstring path = work_dir + L"\\worker-cpp.log";
  const HANDLE h =
      ::CreateFileW(path.c_str(), FILE_APPEND_DATA, FILE_SHARE_READ, nullptr,
                    OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, nullptr);
  if (h == INVALID_HANDLE_VALUE) {
    /* lot 206vingtdeuxier: the folder refused the write, the
       milestone rides the inherited stderr pipe instead: the
       parent reads the pipe whatever the ACLs of the folder say,
       and the refusal carries its system code. The echo goes
       through the RAW handle of the OS, never through the CRT:
       the run of the 206vingtetunier proved that the CRT of the
       confined child adopted the inherited pipe ( the first
       line of the log arrived ), but the failed redirection
       below closed its stderr and the next fprintf raised the
       assertion of the UCRT ( lowio write.cpp ), its modal
       dialog froze the child until the human clicked. The code
       of the refusal is read before any other call, a raw
       WriteFile cannot assert */
    const DWORD refusal = ::GetLastError();
    const std::string echo =
        "cpp " + line + " [file refused code " +
        std::to_string(static_cast<unsigned long>(refusal)) + "]\r\n";
    const HANDLE err = ::GetStdHandle(STD_ERROR_HANDLE);
    if (err != nullptr && err != INVALID_HANDLE_VALUE) {
      DWORD written = 0;
      ::WriteFile(err, echo.data(), static_cast<DWORD>(echo.size()),
                  &written, nullptr);
    }
    return;
  }
  ::SetFilePointer(h, 0, nullptr, FILE_END);
  const std::string stamped = line + "\r\n";
  DWORD written = 0;
  ::WriteFile(h, stamped.data(), static_cast<DWORD>(stamped.size()),
              &written, nullptr);
  ::CloseHandle(h);
}

/* The wide copy of an argument of the command line: the working
   folder rides as utf 8 on the args of the engine, the files of
   Windows want it wide. */
std::wstring WideOf(const std::string& narrow) {
  if (narrow.empty()) return std::wstring();
  const int n = ::MultiByteToWideChar(CP_UTF8, 0, narrow.c_str(), -1, nullptr,
                                      0);
  std::wstring wide(static_cast<size_t>(n), L'\0');
  ::MultiByteToWideChar(CP_UTF8, 0, narrow.c_str(), -1, wide.data(), n);
  wide.resize(static_cast<size_t>(n) - 1);
  return wide;
}

/* Lot 645: record the project resources as the confined child sees them.
   FlutterEngineInitialize refuses a missing or unreadable kernel before any
   Dart line runs, so the parent cannot distinguish a bad bundle copy from an
   AppContainer ACL refusal without these observations. */
void LogProjectResource(const std::wstring& work_dir,
                        const std::filesystem::path& executable_dir,
                        const wchar_t* relative, const std::string& name) {
  const std::filesystem::path path = executable_dir / relative;
  std::error_code ec;
  const bool exists = std::filesystem::exists(path, ec);
  ec.clear();
  const uintmax_t size = std::filesystem::file_size(path, ec);
  const bool hasSize = !ec;
  const HANDLE file = ::CreateFileW(
      path.c_str(), GENERIC_READ,
      FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, nullptr,
      OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL | FILE_FLAG_BACKUP_SEMANTICS,
      nullptr);
  const DWORD openError =
      file == INVALID_HANDLE_VALUE ? ::GetLastError() : ERROR_SUCCESS;
  if (file != INVALID_HANDLE_VALUE) ::CloseHandle(file);
  WorkerCppLog(work_dir,
               "cpp project " + name + " exists=" + (exists ? "true" : "false") +
                   " bytes=" + (hasSize ? std::to_string(size) : "unknown") +
                   " openError=" +
                   std::to_string(static_cast<unsigned long>(openError)) +
                   " path=" + Utf8FromUtf16(path.c_str()));
}

/* Reproduce the exact Flutter asset-bundle chain for the debug kernel.
   CreateFileW alone cannot distinguish a bad final handle path from a
   read, file-mapping or view-mapping refusal inside the AppContainer. */
void LogFlutterKernelMapping(const std::wstring& work_dir,
                             const std::filesystem::path& executable_dir) {
  const std::filesystem::path assets =
      executable_dir / L"data\\flutter_assets";
  const HANDLE directory = ::CreateFileW(
      assets.c_str(), GENERIC_READ,
      FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, nullptr,
      OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL | FILE_FLAG_BACKUP_SEMANTICS,
      nullptr);
  const DWORD directoryError =
      directory == INVALID_HANDLE_VALUE ? ::GetLastError() : ERROR_SUCCESS;
  WorkerCppLog(work_dir,
               "cpp flutter directory openError=" +
                   std::to_string(static_cast<unsigned long>(directoryError)) +
                   " path=" + Utf8FromUtf16(assets.c_str()));
  if (directory == INVALID_HANDLE_VALUE) return;

  BY_HANDLE_FILE_INFORMATION information = {};
  const BOOL informationOk =
      ::GetFileInformationByHandle(directory, &information);
  const DWORD informationError =
      informationOk ? ERROR_SUCCESS : ::GetLastError();
  WorkerCppLog(work_dir,
               "cpp flutter directory infoOk=" +
                   std::string(informationOk ? "true" : "false") +
                   " error=" +
                   std::to_string(static_cast<unsigned long>(informationError)) +
                   " attributes=" +
                   std::to_string(static_cast<unsigned long>(
                       information.dwFileAttributes)));

  wchar_t finalPath[MAX_PATH] = {};
  const DWORD finalLength = ::GetFinalPathNameByHandleW(
      directory, finalPath, MAX_PATH, FILE_NAME_NORMALIZED);
  const DWORD finalError =
      finalLength == 0 ? ::GetLastError() : ERROR_SUCCESS;
  WorkerCppLog(work_dir,
               "cpp flutter finalPath length=" +
                   std::to_string(static_cast<unsigned long>(finalLength)) +
                   " error=" +
                   std::to_string(static_cast<unsigned long>(finalError)) +
                   " path=" +
                   (finalLength > 0 && finalLength < MAX_PATH
                        ? Utf8FromUtf16(finalPath)
                        : "unavailable"));
  std::wstring kernelPath;
  if (finalLength > 0 && finalLength < MAX_PATH) {
    kernelPath = std::wstring(finalPath, finalLength) + L"\\kernel_blob.bin";
  } else {
    /* AppContainer can refuse the DOS volume lookup while the NT name of the
       same handle remains readable. Measure whether GLOBALROOT gives Flutter
       a usable absolute path without relaxing the container or its ACLs. */
    wchar_t ntPath[MAX_PATH] = {};
    const DWORD ntLength = ::GetFinalPathNameByHandleW(
        directory, ntPath, MAX_PATH, FILE_NAME_NORMALIZED | VOLUME_NAME_NT);
    const DWORD ntError = ntLength == 0 ? ::GetLastError() : ERROR_SUCCESS;
    WorkerCppLog(work_dir,
                 "cpp flutter ntPath length=" +
                     std::to_string(static_cast<unsigned long>(ntLength)) +
                     " error=" +
                     std::to_string(static_cast<unsigned long>(ntError)) +
                     " path=" +
                     (ntLength > 0 && ntLength < MAX_PATH
                          ? Utf8FromUtf16(ntPath)
                          : "unavailable"));
    if (ntLength > 0 && ntLength < MAX_PATH) {
      kernelPath = L"\\\\?\\GLOBALROOT" +
                   std::wstring(ntPath, ntLength) + L"\\kernel_blob.bin";
    }
  }
  ::CloseHandle(directory);
  if (kernelPath.empty()) return;

  const DWORD attributes = ::GetFileAttributesW(kernelPath.c_str());
  const DWORD attributesError =
      attributes == INVALID_FILE_ATTRIBUTES ? ::GetLastError() : ERROR_SUCCESS;
  WorkerCppLog(work_dir,
               "cpp flutter kernel attributes=" +
                   std::to_string(static_cast<unsigned long>(attributes)) +
                   " error=" +
                   std::to_string(static_cast<unsigned long>(attributesError)) +
                   " path=" + Utf8FromUtf16(kernelPath.c_str()));

  const HANDLE file = ::CreateFileW(
      kernelPath.c_str(), GENERIC_READ,
      FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, nullptr,
      OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr);
  const DWORD openError =
      file == INVALID_HANDLE_VALUE ? ::GetLastError() : ERROR_SUCCESS;
  WorkerCppLog(work_dir,
               "cpp flutter kernel openError=" +
                   std::to_string(static_cast<unsigned long>(openError)));
  if (file == INVALID_HANDLE_VALUE) return;

  unsigned char prefix[16] = {};
  DWORD prefixBytes = 0;
  const BOOL readOk =
      ::ReadFile(file, prefix, sizeof(prefix), &prefixBytes, nullptr);
  const DWORD readError = readOk ? ERROR_SUCCESS : ::GetLastError();
  WorkerCppLog(work_dir,
               "cpp flutter kernel readOk=" +
                   std::string(readOk ? "true" : "false") + " bytes=" +
                   std::to_string(static_cast<unsigned long>(prefixBytes)) +
                   " error=" +
                   std::to_string(static_cast<unsigned long>(readError)));

  const DWORD fileSize = ::GetFileSize(file, nullptr);
  const DWORD sizeError =
      fileSize == INVALID_FILE_SIZE ? ::GetLastError() : ERROR_SUCCESS;
  WorkerCppLog(work_dir,
               "cpp flutter kernel size=" +
                   std::to_string(static_cast<unsigned long>(fileSize)) +
                   " error=" +
                   std::to_string(static_cast<unsigned long>(sizeError)));

  const HANDLE mapping = ::CreateFileMappingW(
      file, nullptr, PAGE_READONLY, 0, 0, nullptr);
  const DWORD mappingError =
      mapping == nullptr ? ::GetLastError() : ERROR_SUCCESS;
  WorkerCppLog(work_dir,
               "cpp flutter kernel mappingError=" +
                   std::to_string(static_cast<unsigned long>(mappingError)));
  if (mapping != nullptr) {
    const void* view = ::MapViewOfFile(mapping, FILE_MAP_READ, 0, 0, fileSize);
    const DWORD viewError = view == nullptr ? ::GetLastError() : ERROR_SUCCESS;
    WorkerCppLog(work_dir,
                 "cpp flutter kernel viewOk=" +
                     std::string(view != nullptr ? "true" : "false") +
                     " error=" +
                     std::to_string(static_cast<unsigned long>(viewError)) +
                     " bytes=" +
                     std::to_string(static_cast<unsigned long>(fileSize)));
    if (view != nullptr) ::UnmapViewOfFile(view);
    ::CloseHandle(mapping);
  }
  ::CloseHandle(file);
}

void LogProjectResources(const std::wstring& work_dir) {
  wchar_t executable[MAX_PATH] = {};
  const DWORD length = ::GetModuleFileNameW(nullptr, executable, MAX_PATH);
  if (length == 0 || length >= MAX_PATH) {
    WorkerCppLog(work_dir, "cpp project executable path unavailable");
    return;
  }
  const std::filesystem::path executablePath(
      std::wstring(executable, length));
  const std::filesystem::path executableDir = executablePath.parent_path();
  wchar_t currentDirectory[MAX_PATH] = {};
  const DWORD currentLength =
      ::GetCurrentDirectoryW(MAX_PATH, currentDirectory);
  WorkerCppLog(work_dir,
               "cpp project executable=" + Utf8FromUtf16(executable) +
                   " cwd=" +
                   (currentLength > 0 && currentLength < MAX_PATH
                        ? Utf8FromUtf16(currentDirectory)
                        : "unavailable"));
  LogProjectResource(work_dir, executableDir, L"data\\flutter_assets",
                     "assets");
  LogProjectResource(work_dir, executableDir,
                     L"data\\flutter_assets\\kernel_blob.bin", "kernel");
  LogProjectResource(work_dir, executableDir, L"data\\icudtl.dat", "icu");
  LogFlutterKernelMapping(work_dir, executableDir);
}

/* The headless engine of the render worker ( lot 206dixneufier ):
   the Dart of the worker loops on the in/ and out/ folders of its
   working directory, the parent kills the job when the app closes.
   The pump never waits on a window: it wakes at the delay of the
   next engine event, an idle worker ( no event before long ) wakes
   at most twice a second, the energy of the laptop stays with the
   work. */
int RunHeadlessWorker(const std::vector<std::string>& args) {
  /* the working folder rides right after the flag, the token of
     the session follows it, the Dart reads both */
  std::string work_dir;
  for (size_t i = 0; i + 1 < args.size(); ++i) {
    /* lot 215: the two workers carry their working folder right
       after their flag ( the boot check of the default reader
       rides alone, its empty folder skips the log ) */
    if (args[i] == "--pdf-worker" || args[i] == "--net-worker") {
      work_dir = args[i + 1];
      break;
    }
  }
  const std::wstring wide_work = WideOf(work_dir);
  WorkerCppLog(wide_work, "cpp up: worker mode, " +
                              std::to_string(args.size()) + " args");
  /* lot 276: the child says the state of its own strict hands at
     its boot, the parent relays the words at its death ( the
     design log of the run never reaches a confined child ): the
     witness of the lot 274 read the exit code of the silent
     death, 3221225480, 0xC0000008, and the lot 276 relaxes the
     strict handle checks at the spawn. A death after an "off"
     breaks the theory of the lot, a death after an "on" tells
     that the spawn never relaxed them */
  PROCESS_MITIGATION_STRICT_HANDLE_CHECK_POLICY strict = {};
  if (GetProcessMitigationPolicy(GetCurrentProcess(),
                                 ProcessStrictHandleCheckPolicy, &strict,
                                 sizeof(strict))) {
    WorkerCppLog(
        wide_work,
        std::string("cpp strict handles: ") +
            (strict.RaiseExceptionOnInvalidHandleReference ? "on" : "off"));
  }
  /* lot 206vingtdeuxier: the stderr of the confined child rides
     the inherited pipe of the spawn alone, the CRT of the child
     adopted its handles at its birth and the engine, the Dart VM
     and the echoes of the milestones flow through it to the
     parent. The redirection of the lot 206vingtetunier into
     worker-stderr.log is GONE with it: a _wfreopen_s that
     cannot open its file CLOSES the stream it wanted to rebind,
     the run of the 206vingtetunier saw worker-cpp.log refused
     ( code 5, the working folder denied its own child ), the
     freopen closed the stderr of the CRT, the next milestone
     raised the assertion dialog of the UCRT and froze the child
     until the human clicked: no stream of the child is ever
     closed on a refused file anymore */
  LogProjectResources(wide_work);
  flutter::DartProject project(L"data");
  project.set_dart_entrypoint_arguments(args);
  flutter::FlutterEngine engine(project);
  const std::size_t path_hooks = appcontainer_path::InstallFlutterEngineFallback();
  WorkerCppLog(wide_work, "cpp path hooks=" + std::to_string(path_hooks));
  if (!engine.Run()) {
    /* the engine that never starts tells it here, the Dart of the
       child never runs */
    WorkerCppLog(wide_work, "cpp engine run failed path fallbacks=" +
                               std::to_string(appcontainer_path::FallbackCount()));
    return EXIT_FAILURE;
  }
  WorkerCppLog(wide_work, "cpp engine run ok path fallbacks=" +
                              std::to_string(appcontainer_path::FallbackCount()));
  /* the plugins and the sandbox channel of the runner register on
     the headless engine exactly like the window path does */
  RegisterPlugins(&engine);
  RegisterOsSandboxChannel(&engine);
  WorkerCppLog(wide_work, "cpp plugins registered, pumping");
  ::MSG msg;
  for (;;) {
    const std::chrono::nanoseconds next = engine.ProcessMessages();
    const long long ms =
        std::chrono::duration_cast<std::chrono::milliseconds>(next).count();
    const DWORD wait = ms <= 0 ? 0 : (ms > 500 ? 500 : static_cast<DWORD>(ms));
    ::MsgWaitForMultipleObjectsEx(0, nullptr, wait, QS_ALLINPUT,
                                 MWMO_INPUTAVAILABLE);
    while (::PeekMessage(&msg, nullptr, 0, 0, PM_REMOVE)) {
      if (msg.message == WM_QUIT) {
        WorkerCppLog(wide_work, "cpp quit");
        engine.ShutDown();
        /* lot 259: a headless worker that spawned children of its
           own takes them along, the sweep covers its exit the
           same way the window path does */
        KillSpawnedChildren();
        return EXIT_SUCCESS;
      }
      ::TranslateMessage(&msg);
      ::DispatchMessage(&msg);
    }
  }
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  std::vector<std::string> command_line_arguments = GetCommandLineArguments();

  /* lot 206dixneufier: the confined render worker never shows a
     frame, the headless branch answers before any window, any view
     and any console attach.
     lot 215: the confined network worker and the boot check of the
     default reader walk the same branch. The stock window path
     built EVERY child without a window of its own: a hidden
     FlutterWindow, its view controller and a D3D surface born
     inside the sandbox for the net worker, a hidden window held
     alive for the whole sleep of the boot check at every start of
     Windows. The Task Manager counted the ghosts, the laptop paid
     them. The headless branch owns none of it: the engine runs,
     the pump of ProcessMessages feeds it */
  /* Lot 645: the dedicated worker probe is native from parent to child.
     It returns before any Flutter engine, view, isolate or Dart entrypoint. */
  for (const auto& arg : command_line_arguments) {
    if (arg == "--portable-pdf-render-probe") {
      const int code = RunPortablePdfWorkerProbe();
      ::CoUninitialize();
      return code;
    }
  }
  for (const auto& arg : command_line_arguments) {
    if (arg == "--pdf-worker" || arg == "--net-worker" ||
        arg == "--pdf-default-check" ||
        arg == "--portable-pdf-production-probe") {
      const int code = RunHeadlessWorker(command_line_arguments);
      ::CoUninitialize();
      return code;
    }
  }

  /* lot 212, lot 213, lot 214: each role tells its own identity to
     the shell: the taskbar and the Task Manager of Windows group
     the windows by AppUserModel ID, the editor ( the main app since
     the lot 213, the default launch ) gets its own group under
     com.example.lestangOutils.PdfEditor and the tools ( --tools )
     theirs under com.example.lestangOutils.Tools ( lot 214: the exe
     is LestangPdfEditor.exe, the default ID of the process would
     name the editor for both roles ). The calls sit before any
     window exists, each window is born inside its own group. */
  const bool editor_launch =
      app_identity::IsEditorLaunch(command_line_arguments);
  const bool tools_launch =
      app_identity::IsToolsLaunch(command_line_arguments);
  if (editor_launch) {
    app_identity::ApplyEditorProcessIdentity();
  } else if (tools_launch) {
    app_identity::ApplyToolsProcessIdentity();
  }

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  flutter::DartProject project(L"data");

  /* lot 206vingtseptier: Impeller stays off on the window path of
     Windows ( the switch of the lot 206vingtsixier rides again ).
     The sky icons of the weather never drew since the first lot:
     the folder assets/icon/ of the pubspec never covers its
     sub-folders, the 37 svg of assets/icon/meteo/ sat out of the
     bundle ( the lot 206vingtsixier blamed the gradients of
     Impeller, the assets entry of the pubspec of this lot names
     the real root ). The switch stays down anyway: the raster of
     the gradients of Impeller on Windows still reads broken on
     several drivers, Skia keeps the window path of the run */
  project.set_impeller_switch(flutter::ImpellerSwitch::Disabled);

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  /* lot 214: the class of the window carries the name of the
     binary, LestangPdfEditor */
  if (!window.Create(L"LestangPdfEditor", origin, size)) {
    ::CoUninitialize();
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  /* lot 212, lot 213, lot 214: the window dresses itself with the
     identity of its role: the editor wears the red icon of the
     editor and its relaunch identity ( a pin or a jump list
     relaunches the editor, the default launch, never the tools ),
     the tools window claims the relaunch identity of its own group
     ( the exe with --tools, the blue icon of the exe ) */
  if (editor_launch) {
    app_identity::DressEditorWindow(window.GetHandle());
  } else if (tools_launch) {
    app_identity::DressToolsWindow(window.GetHandle());
  }

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  /* lot 259: the loop ends, the window left. The children of the
     runner ( the render and net workers ) die with it, whatever
     the job of their spawn says: the Dart of the app never hears
     the close of the window, its dispose never runs, the sweep
     owns the kill */
  KillSpawnedChildren();

  ::CoUninitialize();
  return EXIT_SUCCESS;
}


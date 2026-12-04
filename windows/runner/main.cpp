// The entry of the runner: the main window walks the stock path (
// a FlutterWindow with its view controller ), the confined render
// worker ( --pdf-worker ) walks a HEADLESS engine since the lot
// 206dixneufier. The worker never draws a frame, the stock path
// still built it a ghost window with a full view controller, a
// D3D surface born inside the AppContainer of the confinement: the
// run of the 206dixhuitier traced a child that stayed alive and
// mute for a whole minute, its instrumented Dart never wrote its
// first line. The headless branch owns no window, no view and no
// D3D device, the engine runs on the pump of ProcessMessages.
// The confined child also owns no console, its stderr used to
// land nowhere: the worker branch writes its own milestones into
// worker-cpp.log and binds the stderr of the whole process into
// worker-stderr.log, both at the root of the working folder the
// parent hands over, the parent relays them next to its own
// debug log ( a mute child costs no guess anymore ).

#include <flutter/dart_project.h>
#include <flutter/flutter_engine.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <chrono>
#include <cstdio>
#include <string>
#include <vector>

#include "flutter/generated_plugin_registrant.h"
#include "flutter_window.h"
#include "os_sandbox.h"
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
    /* lot 206vingtetunier: the folder refused the write: the
       milestone rides the inherited stderr pipe instead, the
       parent reads the pipe whatever the ACLs of the folder say,
       and the refusal carries its system code */
    fprintf(stderr, "cpp %s [file refused code %lu]\n", line.c_str(),
            static_cast<unsigned long>(::GetLastError()));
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
    if (args[i] == "--pdf-worker") {
      work_dir = args[i + 1];
      break;
    }
  }
  const std::wstring wide_work = WideOf(work_dir);
  WorkerCppLog(wide_work, "cpp up: worker mode, " +
                              std::to_string(args.size()) + " args");
  /* the stderr of the confined child lands in its working folder:
     the engine and the Dart VM tell their failures there ( a
     kernel that never loads, an isolate that dies at its start ),
     words that used to cost the whole minute of a mute timeout */
  const std::wstring err_path = wide_work + L"\\worker-stderr.log";
  FILE* err_file = nullptr;
  if (work_dir.empty() ||
      _wfreopen_s(&err_file, err_path.c_str(), L"a", stderr) != 0) {
    WorkerCppLog(wide_work, "cpp stderr capture failed");
  } else {
    FILE* out_file = nullptr;
    _wfreopen_s(&out_file, err_path.c_str(), L"a", stdout);
    WorkerCppLog(wide_work, "cpp stderr captured");
  }
  flutter::DartProject project(L"data");
  project.set_dart_entrypoint_arguments(args);
  flutter::FlutterEngine engine(project);
  if (!engine.Run()) {
    /* the engine that never starts tells it here, the Dart of the
       child never runs */
    WorkerCppLog(wide_work, "cpp engine run failed");
    return EXIT_FAILURE;
  }
  WorkerCppLog(wide_work, "cpp engine run ok");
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
     and any console attach */
  for (const auto& arg : command_line_arguments) {
    if (arg == "--pdf-worker") {
      const int code = RunHeadlessWorker(command_line_arguments);
      ::CoUninitialize();
      return code;
    }
  }

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  flutter::DartProject project(L"data");

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"lestang_outils", origin, size)) {
    ::CoUninitialize();
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}

#include "os_sandbox.h"
#include "win_command_line.h"

#include <flutter/method_call.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <windows.h>
#include <dbghelp.h>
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

#include <chrono>
#include <climits>
#include <cstdint>
#include <cstdio>
#include <cwchar>
#include <filesystem>
#include <future>
#include <map>
#include <mutex>
#include <string>
#include <thread>
#include <utility>
#include <vector>

namespace {
#include "os_sandbox/core.inc"
#include "os_sandbox/debug.inc"
#include "os_sandbox/spawn.inc"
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

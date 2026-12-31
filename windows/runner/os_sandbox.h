#ifndef RUNNER_OS_SANDBOX_H_
#define RUNNER_OS_SANDBOX_H_

#include "os_sandbox_native.h"

#include <flutter/flutter_engine.h>

// Registers the "os_sandbox" method channel on the engine ( lot 181 ).
// "spawn" launches a child process inside the sandbox Job Object and
// the AppContainer of the lot 204 ( no UI of its own, killed when the
// app dies, memory capped, low integrity by nature of the container,
// no network unless the internetClient capability is asked for ),
// fail closed: a process the job refuses is killed at once and the
// spawn answers an error, and answers its pid, "kill" terminates it.
// The lot 191 adds "hardenDir" ( the DACL of the working folder locked
// to the current user and the container ) and "checkChild" ( the job,
// the integrity level and the AppContainer flag of a spawned child ).
// The lot 192 adds "selfCheck" ( the Authenticode signature and the
// SHA-256 of the exe ) and "logSecurity" ( the Windows event log ).
// The lot 204 adds "containerTemp" ( the profile folder of the
// container, the only user path the children reach ). Copy
// os_sandbox.cpp/.h together with this header into another Flutter
// Windows runner to reuse the sandbox.
// The lot 259 adds KillSpawnedChildren: the exit of the runner
// ( the window that closes, the quit of a headless worker )
// terminates every child it still holds. The Dart side never
// hears the close of the window, its dispose never runs, the
// sweep owns the kill before the process dies.
void RegisterOsSandboxChannel(flutter::FlutterEngine *engine);

// The sweep of the exit ( lot 259 ): terminates every spawned
// child of the runner and closes its handles. Call it on every
// exit path of the process.
void KillSpawnedChildren();

#endif  // RUNNER_OS_SANDBOX_H_

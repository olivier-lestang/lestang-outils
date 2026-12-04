#ifndef RUNNER_OS_SANDBOX_H_
#define RUNNER_OS_SANDBOX_H_

#include <flutter/flutter_engine.h>

// Registers the "os_sandbox" method channel on the engine ( lot 181 ).
// "spawn" launches a child process inside the sandbox Job Object (
// no UI of its own, killed when the app dies, memory capped, low
// integrity token ), fail closed: a process the job refuses is
// killed at once and the spawn answers an error, and answers its pid,
// "kill" terminates it. The lot 191 adds "hardenDir" ( the DACL of
// the working folder locked to the current user ) and "checkChild"
// ( the job and the integrity level of a spawned child ). The lot
// 192 adds "selfCheck" ( the Authenticode signature and the SHA-256
// of the exe ) and "logSecurity" ( the Windows event log ). Copy
// os_sandbox.cpp/.h together with this header into another Flutter
// Windows runner to reuse the sandbox.
void RegisterOsSandboxChannel(flutter::FlutterEngine *engine);

#endif  // RUNNER_OS_SANDBOX_H_

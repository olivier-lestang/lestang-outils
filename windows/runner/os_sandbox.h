#ifndef RUNNER_OS_SANDBOX_H_
#define RUNNER_OS_SANDBOX_H_

#include <flutter/flutter_engine.h>

// Registers the "os_sandbox" method channel on the engine ( lot 181 ).
// "spawn" launches a child process inside the sandbox Job Object (
// no UI of its own, killed when the app dies, memory capped, low
// integrity token when the privilege allows it ) and answers its pid,
// "kill" terminates it. Copy os_sandbox.cpp/.h together with this
// header into another Flutter Windows runner to reuse the sandbox.
void RegisterOsSandboxChannel(flutter::FlutterEngine *engine);

#endif  // RUNNER_OS_SANDBOX_H_

/* The jump list of the taskbar ( lot 281 ): the Windows answer of
   the lestang/taskbar channel of the lot 262. The Dart side sends
   its sections ( one label plus its entries ), the runner hangs
   them on the icon of the running role under the AppUserModel ID
   of the process ( the lot 214 dressed the two roles before any
   window: com.example.lestangOutils.PdfEditor and
   com.example.lestangOutils.Tools ). A file entry opens through
   the file association of the shell and the single instance hand
   over of the lot 178 carries it to the living window, a command
   entry relaunches the exe with its argument line ( the toolbox
   with --card <id>, the editor with an empty line ). Every
   section keeps its own named category, the shell holds the
   payload order ( the recent files hang first ) and the pin
   stays free on every line. The call
   rides the platform thread, COM lives in the apartment the
   runner entered at its birth.
   SPDX-License-Identifier: MIT. */
#ifndef RUNNER_TASKBAR_JUMP_H_
#define RUNNER_TASKBAR_JUMP_H_

#include <flutter/flutter_engine.h>

// Registers the "lestang/taskbar" method channel on the engine
// ( lot 281 ): the "install" method builds the jump list of the
// AppUserModel ID of the process. Copy taskbar_jump.cpp/.h
// together with this header into another Flutter Windows runner
// to reuse the door.
void RegisterTaskbarChannel(flutter::FlutterEngine *engine);

#endif  // RUNNER_TASKBAR_JUMP_H_

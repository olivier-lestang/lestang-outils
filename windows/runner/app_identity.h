/* The identity of the standalone PDF editor window ( lot 212 ): the
   taskbar of Windows and the Task Manager group the windows of one
   executable, the editor opens as its own application there. This
   module owns the Windows half: an explicit AppUserModel ID for the
   editor process ( the main app keeps its default, its pinned
   shortcut never moves ) and the red icon of the editor on its
   window, read from the roaming folder where the embedded bytes of
   editor_icon_data.cpp land. The macOS half lives in Dart, the
   launcher bundle of lib/core/window_spawn/infrastructure/
   editor_launcher.dart.
   SPDX-License-Identifier: MIT. */
#ifndef RUNNER_APP_IDENTITY_H_
#define RUNNER_APP_IDENTITY_H_

#include <windows.h>

#include <string>
#include <vector>

namespace app_identity {

/* True when the command line asks for the standalone editor
   window ( the argument of kPdfEditorArg of the Dart layer ). */
bool IsEditorLaunch(const std::vector<std::string>& args);

/* Gives the editor process its own AppUserModel ID, so the taskbar
   and the Task Manager group the editor windows apart from the
   main app. Call once, before the first window exists. */
void ApplyEditorProcessIdentity();

/* Dresses the editor window [window]: the red editor icon on the
   caption, the taskbar and the alt tab, plus the relaunch identity
   ( command, display name, icon ) that a pin or a jump list
   reuses. Call after the window is created. A step that refuses
   leaves the window with the default identity: the editor opens,
   whatever the roaming folder says. */
void DressEditorWindow(HWND window);

}  // namespace app_identity

#endif  // RUNNER_APP_IDENTITY_H_

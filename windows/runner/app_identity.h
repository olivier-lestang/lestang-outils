/* The identity of the two roles of the app on Windows ( lot 212,
   lot 213, lot 214 ): the taskbar of Windows and the Task Manager
   group the windows of one executable, and since the lot 214 the
   executable is LestangPdfEditor.exe, one file for the two roles.
   The editor is the main app ( the default launch ), the tools
   ( --toolbox ) are the secondary one, and EACH role rides its own
   explicit AppUserModel ID, so the taskbar shows two applications:
   the editor under com.example.lestangOutils.PdfEditor with the red
   icon of the roaming folder ( the bytes of editor_icon_data.cpp
   land there ), the tools under com.example.lestangOutils.Tools
   with the blue icon of the exe resources. This module owns the
   Windows half. The macOS half lives in Dart, the two launcher
   bundles of lib/core/window_spawn/infrastructure/
   editor_launcher.dart, the Linux half in the runner of linux/.
   SPDX-License-Identifier: MIT. */
#ifndef RUNNER_APP_IDENTITY_H_
#define RUNNER_APP_IDENTITY_H_

#include <windows.h>

#include <string>
#include <vector>

namespace app_identity {

/* True when the command line asks for the editor ( the main app
   since the lot 213 ): every launch is an editor launch unless it
   asks for the tools ( --toolbox ) or for a worker. */
bool IsEditorLaunch(const std::vector<std::string>& args);

/* True when the command line asks for the tools ( --toolbox,
   lot 213, lot 214 ). */
bool IsToolsLaunch(const std::vector<std::string>& args);

/* Gives the editor process its own AppUserModel ID, so the taskbar
   and the Task Manager group the editor windows apart from the
   tools. Call once, before the first window exists. */
void ApplyEditorProcessIdentity();

/* Gives the tools process its own AppUserModel ID ( lot 214: the
   exe is LestangPdfEditor.exe, the default ID of the process would
   name the editor ). Call once, before the first window exists. */
void ApplyToolsProcessIdentity();

/* Dresses the editor window [window]: the red editor icon on the
   caption, the taskbar and the alt tab, plus the relaunch identity
   ( command, display name, icon ) that a pin or a jump list
   reuses. Call after the window is created. A step that refuses
   leaves the window with the default identity: the editor opens,
   whatever the roaming folder says. */
void DressEditorWindow(HWND window);

/* Dresses the tools window [window] ( lot 214 ): the relaunch
   identity of its own taskbar group ( the exe with --toolbox, the
   tools name, the blue icon of the exe resources ). The caption
   keeps the icon of the window class, the blue app icon already
   compiled into the exe. Call after the window is created. */
void DressToolsWindow(HWND window);

}  // namespace app_identity

#endif  // RUNNER_APP_IDENTITY_H_

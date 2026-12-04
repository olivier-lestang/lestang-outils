/* The window the app shows ( lot 199 ): the shape shared by the main
   window and the standalone PDF editor windows, extracted from the
   root so every window of the app reads the same rule. The close
   guard stays in the app ( it walks to the navigator ), this file
   only grows and shows the window.
   SPDX-License-Identifier: MIT. */
import 'package:screen_retriever/legacy.dart';
import 'package:window_manager/legacy.dart';

import '../domain/window_geometry.dart';

/// Prepares and shows the window of the app with its [title]: the
/// size follows the geometry of the module, a screen that stays
/// silent falls back to the template size.
Future<void> prepareAppWindow({required String title}) async {
  var size = kWindowDefaultSize;
  try {
    final display = await ScreenRetriever.instance.getPrimaryDisplay();
    size = windowSizeFor(display.visibleSize);
  } catch (_) {
    /* the screen stays silent: the template size answers */
  }
  final options = WindowOptions(
      /* the native title of the window: without it the runner shows
         the name of the generated project, the MaterialApp title
         alone only answers the task bar of the platform; the
         standalone editor window ( lot 193 ) wears its own title */
      title: title,
      size: size,
      minimumSize: kWindowMinSize,
      center: true);
  await windowManager.waitUntilReadyToShow(options, () async {
    await windowManager.show();
  });
}

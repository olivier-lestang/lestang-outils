/* Windows implementation of the notifier port ( lot 185 ): a toast
   through the WinRT types called from PowerShell, the Flutter
   engine is not running in the mini module.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import '../application/ports.dart';
import '../domain/pdf_association.dart';

class WindowsToastNotifier implements SystemNotifier {
  @override
  Future<void> showToast(String title, String body) async {
    try {
      await Process.run('powershell', [
        '-NoProfile',
        '-NonInteractive',
        '-Command',
        toastPowerShellScript(title, body),
      ]);
    } catch (_) {
      /* a machine without toast support stays silent, the app
         checks again at its own start */
    }
  }
}

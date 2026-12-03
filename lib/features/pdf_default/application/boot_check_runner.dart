/* The mini module that runs at the boot of Windows ( lot 185 ):
   the Run key launches the exe with kBootCheckArg, this runner
   sleeps ( one minute on an SSD, two on a plain disk, the boot of
   a slow machine is not a priority ), reads the registry and shows
   a toast when the app lost its place of default PDF viewer. It
   never starts the Flutter engine, it stays a light process.
   The sleep is injectable so the tests run without waiting.
   SPDX-License-Identifier: MIT. */
import 'dart:async';

import '../domain/pdf_association.dart';
import 'check_pdf_default.dart';
import 'ports.dart';

/// The signature of the injectable sleep.
typedef Sleep = Future<void> Function(Duration d);

class BootCheckRunner {
  BootCheckRunner({
    required this.check,
    required this.notifier,
    required this.disks,
    this.sleep,
  });

  final CheckPdfDefaultUseCase check;
  final SystemNotifier notifier;
  final DiskTypeReader disks;
  final Sleep? sleep;

  /// Sleeps the boot delay, checks the association, toasts when the
   /// app is no longer the default viewer.
  Future<void> run(
    String exe, {
    required String toastTitle,
    required String toastBody,
  }) async {
    final ssd = await disks.isPrimaryDiskSsd();
    final delay = Duration(seconds: bootDelaySeconds(ssd: ssd));
    if (sleep != null) {
      await sleep!(delay);
    } else {
      await Future.delayed(delay);
    }
    final state = await check(exe);
    if (state == PdfDefaultState.notDefault) {
      await notifier.showToast(toastTitle, toastBody);
    }
  }
}

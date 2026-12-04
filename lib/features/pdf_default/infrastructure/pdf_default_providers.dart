/* The provider of the default PDF viewer feature ( lot 185 ): the
   Windows implementations on Windows, silent stubs on the other
   platforms where the registry of the user does not exist.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import '../application/ports.dart';
import 'windows_boot_scheduler.dart';
import 'windows_disk_reader.dart';
import 'windows_registry_reader.dart';
import 'windows_toast_notifier.dart';

/// The four ports of the feature bundled for the callers.
class PdfDefaultPorts {
  const PdfDefaultPorts({
    required this.registry,
    required this.scheduler,
    required this.notifier,
    required this.disks,
  });

  final RegistryReader registry;
  final BootScheduler scheduler;
  final SystemNotifier notifier;
  final DiskTypeReader disks;
}

class _StubRegistry implements RegistryReader {
  const _StubRegistry();

  @override
  Future<String?> readDefaultValue(String keyPath) async => null;
}

class _StubScheduler implements BootScheduler {
  const _StubScheduler();

  @override
  Future<bool> isScheduled(String valueName) async => false;
  @override
  Future<void> schedule(String valueName, String command) async {}
  @override
  Future<void> unschedule(String valueName) async {}
}

class _StubNotifier implements SystemNotifier {
  const _StubNotifier();

  @override
  Future<void> showToast(String title, String body) async {}
}

class _StubDisks implements DiskTypeReader {
  const _StubDisks();

  @override
  Future<bool> isPrimaryDiskSsd() async => true;
}

/// The ports of the current platform.
PdfDefaultPorts pdfDefaultPorts() {
  if (!Platform.isWindows) {
    return const PdfDefaultPorts(
      registry: _StubRegistry(),
      scheduler: _StubScheduler(),
      notifier: _StubNotifier(),
      disks: _StubDisks(),
    );
  }
  return PdfDefaultPorts(
    registry: WindowsRegistryReader(),
    scheduler: WindowsBootScheduler(),
    notifier: WindowsToastNotifier(),
    disks: WindowsDiskReader(),
  );
}

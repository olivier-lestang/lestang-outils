/* Application ports of the default PDF viewer feature ( lot 185 ):
   the use cases talk to the machine through these interfaces, the
   Windows implementations live in infrastructure/, the tests
   drive fakes. SPDX-License-Identifier: MIT. */

/// Reads the default value of a registry key of the user.
abstract interface class RegistryReader {
  Future<String?> readDefaultValue(String keyPath);
}

/// Schedules a command in the Run key of the current user.
abstract interface class BootScheduler {
  Future<bool> isScheduled(String valueName);
  Future<void> schedule(String valueName, String command);
  Future<void> unschedule(String valueName);
}

/// Shows a toast notification of the system.
abstract interface class SystemNotifier {
  Future<void> showToast(String title, String body);
}

/// Tells whether the primary disk of the machine is an SSD.
abstract interface class DiskTypeReader {
  Future<bool> isPrimaryDiskSsd();
}

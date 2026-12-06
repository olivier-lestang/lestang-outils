/* The ports of the integrity check ( lot 192 ): the real ones on a
   desktop with the native channel, quiet stubs elsewhere. The app
   never calls the channel directly, it walks the ports, the tests
   inject fakes.
   SPDX-License-Identifier: MIT. */
import 'dart:io' show Platform;

import '../application/check_app_integrity.dart';
import 'windows_integrity.dart';

/// The two doors of the feature: the self check of the binary and
/// the security log.
class IntegrityPorts {
  const IntegrityPorts({required this.selfCheck, required this.logEvent});

  final NativeSelfCheck selfCheck;

  /// Appends one line to the security log of the system.
  final Future<void> Function(String message) logEvent;
}

/// The real ports: the os_sandbox native channel where it exists.
IntegrityPorts integrityPorts() {
  if (Platform.isWindows) {
    return const IntegrityPorts(
        selfCheck: selfCheckNative, logEvent: logSecurityEventNative);
  }
  /* no native channel: a dev or non Windows build, the check
     answers trusted and the log stays quiet */
  return IntegrityPorts(
      selfCheck: () async => null, logEvent: (_) async {});
}

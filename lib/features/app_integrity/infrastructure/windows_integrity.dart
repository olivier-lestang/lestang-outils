/* The Windows infrastructure of the integrity check ( lot 192 ): the
   selfCheck and logSecurity methods of the os_sandbox native
   channel. The runner verifies the Authenticode signature of its
   own exe ( WinVerifyTrust ), hashes it ( SHA-256 through BCrypt )
   and logs security events in the Windows event log.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/services.dart';

import 'package:lestang_outils/core/os_sandbox/os_sandbox.dart'
    show osSandboxChannel;

/// The native self check: the signature and the SHA-256 of the exe,
/// null when the channel is absent ( other platforms, old runner ).
Future<Map<String, dynamic>?> selfCheckNative() async {
  try {
    final r = await osSandboxChannel.invokeMethod<Map>('selfCheck');
    return r?.cast<String, dynamic>();
  } catch (_) {
    return null;
  }
}

/// One security event in the Windows event log ( source
/// "LestangOutils" ), a silent no-op where the channel is absent.
Future<void> logSecurityEventNative(String message) async {
  try {
    await osSandboxChannel.invokeMethod(
        'logSecurity', {'message': message});
  } catch (_) {
    /* the log never blocks the app */
  }
}

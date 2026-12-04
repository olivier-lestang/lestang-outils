/* The integrity check of the app at start ( lot 192 ): the runner
   verifies the Authenticode signature of its own exe and its
   SHA-256 against the hash pinned at build time
   ( --dart-define=APP_BUILD_SHA256=... ), a disagreement is logged
   in the Windows event log and shown as a blocking dialog. A
   modified or replaced binary cannot run silently. The layers:
   domain ( pure, tested ), application ( the use case ),
   infrastructure ( the native channel through its ports ).
   SPDX-License-Identifier: MIT. */
export 'application/check_app_integrity.dart';
export 'domain/integrity.dart';
export 'infrastructure/providers.dart';
export 'infrastructure/windows_integrity.dart';

/* Lot 256: the design traces of the view package ride the house
   design log ( lib/core/design_log.dart, lot 244 ): the debug
   runs alone write, the release never touches the disk, the tree
   shake keeps the release lean. The paths never travel whole:
   the events carry file names only, the folders of the user stay
   private. */
// SPDX-License-Identifier: MIT.

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:lestang_outils/core/design_log.dart';

/// Logs a design event of the ribbon or the backstage: one short
/// line in design-debug.log next to the executable, debug runs
/// alone, no full path inside [event].
void pdfViewLog(String event) {
  if (!kDebugMode) return;
  designDebugLog('pdf_editor_view: $event');
}

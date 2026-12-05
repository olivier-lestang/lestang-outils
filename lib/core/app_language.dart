/* The language of the interface as the visible artifacts of the
   shell read it ( lot 215 ): the explicit choice of the settings
   wins, a system without a choice reads its own locale, and an
   unknown locale answers English ( the systematic fallback of the
   app ). The desktop shortcuts, the macOS launcher bundles and the
   file association all read this one helper, they never disagree
   with the screens nor between themselves.
   SPDX-License-Identifier: MIT. */
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n.dart';

/// The language of the interface: the stored choice of the
/// settings, else the language of the system.
Future<String> appLanguage() async {
  try {
    return (await SharedPreferences.getInstance()).getString('langue') ??
        systemLanguage();
  } catch (_) {
    /* a store that refuses never blocks the caller: the system
       language answers alone */
    return systemLanguage();
  }
}

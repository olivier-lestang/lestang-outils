/* The door of the menu toward the platforms ( lot 262 ): the
   sections travel through one method channel, lestang/taskbar, the
   runner of Windows answers first ( the lot 281 writes the COM
   side, ICustomDestinationList under the AppUserModel ID of the
   two roles ), macOS reads the same channel for its dock menu,
   Linux keeps its .desktop Actions ( static text, the launcher
   owns the file ), Android and iOS read their own shortcut
   services. Until the native side lands the channel answers
   MissingPluginException, the installer logs the phase in the
   design log and never breaks the startup: the menu decorates the
   icon, a platform that refuses it loses nothing.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lestang_outils/core/app_language.dart';
import 'package:lestang_outils/core/design_log.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/features/pdf_reading/domain/recent_files.dart'
    show kRecentPrefKey, recentDecode;
import 'package:lestang_outils/features/taskbar/taskbar_menu.dart';

/// The channel of the runner contract: one call, 'install', one
/// payload of sections, the native side owns its platform.
const String kTaskbarChannel = 'lestang/taskbar';

/// Sends [sections] to the platform: the runner of Windows ( the
/// lot 281 ) and the delegate of macOS answer, a platform without
/// a native door logs the phase and returns.
Future<void> installTaskbarMenu(List<TaskbarSection> sections) async {
  if (kIsWeb) return;
  try {
    await const MethodChannel(kTaskbarChannel).invokeMethod(
      'install',
      <Map<String, Object?>>[
        for (final section in sections)
          <String, Object?>{
            'label': section.label,
            'entries': <Map<String, Object?>>[
              for (final entry in section.entries)
                <String, Object?>{
                  'label': entry.label,
                  'path': entry.path,
                  'argument': entry.argument,
                },
            ],
          },
      ],
    );
    designDebugLog('taskbar: the platform took the menu, '
        '${sections.length} sections');
  } on MissingPluginException {
    designDebugLog('taskbar: no native door yet, the menu waits');
  } on PlatformException catch (e) {
    designDebugLog('taskbar: the platform refused the menu (${e.code})');
  } catch (_) {
    /* the menu decorates the icon, a broken door never breaks the
       startup */
  }
}

/// Builds and installs the menu of the running role: the recent
/// files of the reader, the labels of the display language. The
/// startup calls it once, the editor and the toolbox both hang
/// their own menu under their own AppUserModel ID.
Future<void> installTaskbarMenuFromPrefs() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final recents = recentDecode(prefs.getString(kRecentPrefKey) ?? '');
    final t = Translator(await appLanguage());
    await installTaskbarMenu(taskbarMenuOf(t, recents));
  } catch (_) {
    /* a store that refuses never blocks the startup */
  }
}

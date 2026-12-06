/* The power of the machine ( lot 242 ): the source ( battery or
   mains ) and the energy saver switch of the settings. The probes
   ask the operating system through Process on the desktop, the
   parsers stay pure and the test suite walks them without a
   process. Android and iOS answer unknown: no plugin, the app
   sandbox already throttles the child.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

/// Where the machine takes its power.
enum PowerSource { battery, mains, unknown }

/// The preference key of the energy saver switch of the settings.
const String kEnergySaverPref = 'mode-eco';

/// The energy saver switch of the settings ( lot 242 ): true when
/// the user asked for the small budgets of the render pool.
Future<bool> energySaverOn() async {
  final p = await SharedPreferences.getInstance();
  return p.getBool(kEnergySaverPref) ?? false;
}

/// The power source of the machine: the sysfs of Linux, pmset on
/// macOS, the PowerStatus of Windows, unknown anywhere else. Every
/// failure ( no battery, a missing tool, no permission ) answers
/// unknown, never an exception: the callers keep their default.
Future<PowerSource> powerSource() async {
  try {
    if (Platform.isLinux) return await _linuxPower();
    if (Platform.isMacOS) return await _macPower();
    if (Platform.isWindows) return await _winPower();
  } catch (_) {
    /* a probe that breaks answers unknown */
  }
  return PowerSource.unknown;
}

/// Linux: the status file of the first BAT entry of the sysfs,
/// a machine without a battery entry is a desktop on mains.
Future<PowerSource> _linuxPower() async {
  final dir = Directory('/sys/class/power_supply');
  if (!dir.existsSync()) return PowerSource.unknown;
  for (final e in dir.listSync(followLinks: true)) {
    if (e is! Directory) continue;
    if (!e.path.split('/').last.startsWith('BAT')) continue;
    final f = File('${e.path}/status');
    if (!f.existsSync()) continue;
    return parseSysStatus(f.readAsStringSync());
  }
  return PowerSource.mains;
}

/// Parses one status file of the sysfs: Discharging walks the
/// battery, everything else ( Charging, Full, Not charging )
/// walks the mains.
PowerSource parseSysStatus(String s) =>
    s.trim() == 'Discharging' ? PowerSource.battery : PowerSource.mains;

/// macOS: the bracketed source of the battery line of pmset.
Future<PowerSource> _macPower() async {
  final r = await Process.run('pmset', ['-g', 'batt']);
  return parsePmsetBatt(r.stdout is String ? r.stdout as String : '');
}

/// Parses the output of pmset -g batt: AC Power walks the mains,
/// Battery Power walks the battery.
PowerSource parsePmsetBatt(String s) {
  if (s.contains('AC Power')) return PowerSource.mains;
  if (s.contains('Battery Power')) return PowerSource.battery;
  return PowerSource.unknown;
}

/// Windows: the PowerLineStatus of the PowerStatus of the forms
/// assembly, Online walks the mains, Offline the battery.
Future<PowerSource> _winPower() async {
  final r = await Process.run('powershell', [
    '-NoProfile',
    '-Command',
    'Add-Type -AssemblyName System.Windows.Forms; '
        '[System.Windows.Forms.SystemInformation]::PowerStatus'
        '.PowerLineStatus',
  ]);
  return parseWinPowerLine(r.stdout is String ? r.stdout as String : '');
}

/// Parses the PowerLineStatus line: Online is the mains, Offline
/// is the battery, anything else stays unknown.
PowerSource parseWinPowerLine(String s) {
  final v = s.trim();
  if (v.contains('Online')) return PowerSource.mains;
  if (v.contains('Offline')) return PowerSource.battery;
  return PowerSource.unknown;
}

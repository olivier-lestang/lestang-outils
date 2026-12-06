/* The power of the machine ( lot 242 ): the source ( battery or
   mains ) and the energy saver switch of the settings. The probes
   ask the operating system through Process on the desktop, the
   parsers stay pure and the test suite walks them without a
   process. Android and iOS answer unknown: no plugin, the app
   sandbox already throttles the child.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:lestang_outils/core/os_sandbox/os_sandbox.dart'
    show osSandboxChannel;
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

/// The battery of the machine ( lot 246 ): the level in percent
/// and whether the machine charges. Null where nobody answers.
class BatteryInfo {
  const BatteryInfo(this.level, this.charging);

  /// The level in percent, 0 to 100.
  final int level;

  /// True when the machine charges ( on mains ).
  final bool charging;
}

/// The auto energy saver floor ( lot 246 ): a machine on battery
/// under this level walks the energy saver budgets whatever the
/// switch of the settings says.
const int kLowBatteryEcoPercent = 20;

/// True when [b] walks the auto energy saver ( lot 246 ).
bool lowBattery(BatteryInfo? b) =>
    b != null && !b.charging && b.level < kLowBatteryEcoPercent;

/// True when the machine runs on battery under the floor: the
/// render pool walks its small budgets then ( lot 246 ).
Future<bool> lowBatteryEco() async {
  final b = await batteryInfo();
  return lowBattery(b);
}

/// The battery of the machine ( lot 246 ): the native channel on
/// Android, the sysfs on Linux, pmset on macOS, the WMI plus the
/// PowerStatus on Windows, null anywhere else. Every failure
/// answers null, never an exception.
Future<BatteryInfo?> batteryInfo() async {
  try {
    if (Platform.isAndroid) return await _androidBattery();
    if (Platform.isLinux) return await _linuxBattery();
    if (Platform.isMacOS) return await _macBattery();
    if (Platform.isWindows) return await _winBattery();
  } catch (_) {
    /* a probe that breaks answers null */
  }
  return null;
}

/// Android: the os_sandbox channel answers the map of the battery.
Future<BatteryInfo?> _androidBattery() async {
  final r = await osSandboxChannel.invokeMethod<Map>('battery');
  return parseBatteryMap(r?.cast<String, dynamic>());
}

/// Parses the map of the native battery call: level 0-100 and
/// charging, anything else answers null.
BatteryInfo? parseBatteryMap(Map<String, dynamic>? m) {
  if (m == null) return null;
  final level = m['level'];
  final charging = m['charging'];
  if (level is! int || charging is! bool) return null;
  if (level < 0 || level > 100) return null;
  return BatteryInfo(level, charging);
}

/// Linux: the capacity and the status of the first BAT entry.
Future<BatteryInfo?> _linuxBattery() async {
  final dir = Directory('/sys/class/power_supply');
  if (!dir.existsSync()) return null;
  for (final e in dir.listSync(followLinks: true)) {
    if (e is! Directory) continue;
    if (!e.path.split('/').last.startsWith('BAT')) continue;
    final cap = File('${e.path}/capacity');
    if (!cap.existsSync()) continue;
    final level = parseSysCapacity(cap.readAsStringSync());
    if (level == null) continue;
    final st = File('${e.path}/status');
    final charging = st.existsSync() &&
        parseSysStatus(st.readAsStringSync()) == PowerSource.mains;
    return BatteryInfo(level, charging);
  }
  return null;
}

/// Parses one capacity file of the sysfs: a bare percent.
int? parseSysCapacity(String s) {
  final v = int.tryParse(s.trim());
  if (v == null || v < 0 || v > 100) return null;
  return v;
}

/// macOS: the percent and the source of the battery line of pmset.
Future<BatteryInfo?> _macBattery() async {
  final r = await Process.run('pmset', ['-g', 'batt']);
  final out = r.stdout is String ? r.stdout as String : '';
  final level = parsePmsetPercent(out);
  if (level == null) return null;
  return BatteryInfo(level,
      parsePmsetBatt(out) == PowerSource.mains);
}

/// Parses the percent of the battery line of pmset -g batt.
int? parsePmsetPercent(String s) {
  final m = RegExp(r'(\d+)%').firstMatch(s);
  if (m == null) return null;
  final v = int.tryParse(m.group(1)!);
  if (v == null || v > 100) return null;
  return v;
}

/// Windows: the EstimatedChargeRemaining of the WMI and the
/// PowerLineStatus of the forms assembly.
Future<BatteryInfo?> _winBattery() async {
  final r = await Process.run('powershell', [
    '-NoProfile',
    '-Command',
    'Add-Type -AssemblyName System.Windows.Forms; '
        '(Get-CimInstance Win32_Battery).EstimatedChargeRemaining; '
        '[System.Windows.Forms.SystemInformation]::PowerStatus'
        '.PowerLineStatus',
  ]);
  final out = r.stdout is String ? r.stdout as String : '';
  final level = parseWinChargeRemaining(out);
  if (level == null) return null;
  return BatteryInfo(level,
      parseWinPowerLine(out) == PowerSource.mains);
}

/// Parses the EstimatedChargeRemaining line of the WMI output.
int? parseWinChargeRemaining(String s) {
  final first = s.trim().split('\n').first.trim();
  final v = int.tryParse(first);
  if (v == null || v < 0 || v > 100) return null;
  return v;
}

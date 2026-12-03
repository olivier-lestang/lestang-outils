/* Domain of the default PDF viewer feature ( lot 185 ): pure code,
   no Flutter and no dart:io import, the test suite walks it.
   The feature answers one question: is this app still the default
   PDF viewer of Windows, and if not, tell the user.
   SPDX-License-Identifier: MIT. */

/// The verdict of a check against the registry of the user.
enum PdfDefaultState { isDefault, notDefault, unknown }

/// The ProgId the association of the app writes.
const String kPdfProgId = 'LestangOutils.pdf';

/// The registry key of the .pdf extension in the hive of the user.
const String kPdfExtensionKey = r'HKCU\Software\Classes\.pdf';

/// The registry key of the open command of the ProgId.
const String kPdfOpenCommandKey =
    r'HKCU\Software\Classes\LestangOutils.pdf\shell\open\command';

/// The Run key of the current user, where the boot check schedules.
const String kBootRunKey =
    r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run';

/// The name of the value the boot check writes in the Run key.
const String kBootRunValue = 'LestangOutilsPdfCheck';

/// The argument that wakes the mini module at the boot of Windows.
const String kBootCheckArg = '--pdf-default-check';

/// The texts of the boot toast: the mini module runs without the
/// Flutter engine, it cannot read the glossary, the texts stay
/// constants ( French then English, the app of the author is
/// French ).
const String kBootToastTitle = 'Visionneuse PDF / PDF viewer';
const String kBootToastBody =
    'Lestang Outils n\'est plus la visionneuse PDF par défaut. '
    'Lestang Outils is no longer the default PDF viewer.';

/// Parses the value of a `reg query <key> /ve` output: the line
/// that carries REG_SZ holds it after the type, null when the key
/// or the value does not exist.
String? parseRegQueryValue(String stdout) {
  for (final raw in stdout.split('\n')) {
    final line = raw.trim();
    final i = line.indexOf('REG_SZ');
    if (i < 0) continue;
    final v = line.substring(i + 'REG_SZ'.length).trim();
    return v.isEmpty ? null : v;
  }
  return null;
}

/// Whether the open command of the ProgId launches the given exe:
/// the quotes and the case do not matter on Windows, the command
/// may carry the "%1" of the file behind the exe.
bool commandMatches(String command, String exe) {
  final c = command.replaceAll('"', '').trim().toLowerCase();
  final e = exe.trim().toLowerCase();
  return c.startsWith(e);
}

/// The delay of the boot check: one minute on an SSD, two minutes
/// on a plain disk, the boot of a slow machine is not a priority.
int bootDelaySeconds({required bool ssd}) => ssd ? 60 : 120;

/// The command line the Run key stores for the boot check.
String bootRunCommand(String exe) => '"$exe" $kBootCheckArg';

/// The PowerShell script of a toast notification ( Windows 10/11
/// through the WinRT types ). The texts are constants of the app,
/// no shell injection rides them.
String toastPowerShellScript(String title, String body) {
  String esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
  final xml = '<toast><visual><binding template="ToastGeneric">'
      '<text>${esc(title)}</text><text>${esc(body)}</text>'
      '</binding></visual></toast>';
  return r'''
$ErrorActionPreference = 'SilentlyContinue'
[Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] | Out-Null
[Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime] | Out-Null
$template = @"
''' + xml + r'''
"@
$doc = New-Object Windows.Data.Xml.Dom.XmlDocument
$doc.LoadXml($template)
$toast = New-Object Windows.UI.Notifications.ToastNotification $doc
[Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier('LestangOutils').Show($toast)
''';
}

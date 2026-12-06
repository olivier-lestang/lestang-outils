/* The macOS launcher bundles of the two roles ( lot 212, lot 214,
   lot 215 ): the Dock of macOS groups the windows by bundle, a
   window born from the executable of the main app would sit under
   the icon of the main app. Each role then rides a small launcher
   bundle of its own, written in ~/Applications at its first spawn:
   the editor bundle ( the red icon, the bundle id
   com.example.lestangOutils.PdfEditor, lot 212 ) and, since the lot
   214, the tools bundle ( the blue icon, the bundle id
   com.example.lestangOutils.Tools, so the windows of the tools role
   group under their own blue icon in the Dock ). Since the lot 215
   the display names follow the language of the interface (
   appLanguage ): "Lestang - Éditeur de PDF" / "Lestang - Outils"
   in French, "Lestang - PDF Editor" / "Lestang - Tools" anywhere
   else, the bundle of the other language leaves when its plist
   proves it belongs to this app. Both bundles borrow the main
   bundle: the executable is a symlink to the binary of the main
   app ( argv 0 points at the launcher, AppKit reads the bundle
   around it ), the frameworks and the flutter assets are symlinks
   to the main bundle, and the icon is decoded from its base64
   asset ( the repository transports text only ). The Dart layer is
   pure on purpose: the paths, the plist and the link targets are
   functions the test suite walks, only the provisioning touches
   the disk. When anything refuses ( a read only home, a locked
   folder ), the spawn falls back to the bare executable of today:
   a window that still opens, grouped like before.
   SPDX-License-Identifier: MIT. */
import 'dart:convert' show base64Decode;
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show rootBundle;

import '../../app_language.dart';
import '../../launch_modes.dart' show pdfEditorTitle, toolboxTitle;

/// The display name of the editor launcher bundle in [lang] ( the
/// Dock shows it ), the same name the desktop shortcut of the
/// editor and the taskbar group of Windows carry ( lot 214: the
/// rename, lot 215: the name follows the language of the interface,
/// appLanguage, French alone reads the French name, every other
/// language falls back to the English one ).
String editorLauncherName(String lang) => pdfEditorTitle(lang);

/// The display name of the tools launcher bundle in [lang] ( lot
/// 214: the toolbox becomes the tools, lot 215: the name follows
/// the language of the interface like the editor one ).
String toolsLauncherName(String lang) => toolboxTitle(lang);

/// The executable inside a launcher bundle, ASCII on purpose: the
/// stem of the binary itself ( lot 214: LestangPdfEditor on every
/// platform ), a name the scripts of the shell type without an
/// accent.
const String kEditorLauncherExecutable = 'LestangPdfEditor';
const String kToolsLauncherExecutable = 'LestangPdfEditor';

/// The bundle identifier of the editor launcher, the same string as
/// the AppUserModel ID the Windows runner gives to the editor
/// process and the application id of the editor launch on Linux:
/// one identity of the editor, three platforms.
const String kEditorLauncherBundleId = 'com.example.lestangOutils.PdfEditor';

/// The bundle identifier of the tools launcher ( lot 214 ): the same
/// string as the AppUserModel ID the Windows runner gives to the
/// tools process and the application id of the tools launch on
/// Linux.
const String kToolsLauncherBundleId = 'com.example.lestangOutils.Tools';

/// The icon file of the editor launcher bundle ( the red editor
/// icon ).
const String kEditorLauncherIconFile = 'AppIconEditor.icns';

/// The icon file of the tools launcher bundle ( the blue app icon,
/// lot 214 ).
const String kToolsLauncherIconFile = 'AppIcon.icns';

/// The asset that carries the bytes of the editor icon, base64: the
/// repository transports text, dart:convert unfolds it into the icns
/// file of the bundle at the provisioning.
const String kEditorLauncherIconAsset =
    'assets/icon/app-icon-editor.icns.b64';

/// The asset that carries the bytes of the tools icon, base64
/// ( lot 214: the blue app icon rendered into an icns ).
const String kToolsLauncherIconAsset = 'assets/icon/app-icon.icns.b64';

/// The name of the editor launcher bundle before the lot 214: the
/// provisioning of the lot 214 removes it once, when its plist
/// proves it was written by this app ( never a folder it does not
/// own ).
const String kLegacyEditorLauncherName = 'Lestang - Éditeur PDF';

/// The root of the .app bundle that carries the executable [exe]
/// on macOS ( `<bundle>/Contents/MacOS/<binary>` ), null when the
/// path does not walk the bundle layout.
String? macAppBundleRootOf(String exe) {
  final List<String> parts = exe.split('/');
  /* the binary, the MacOS folder, the Contents folder, then the
     bundle: at least four parts above the root of the path */
  if (parts.length < 5) return null;
  if (parts[parts.length - 2] != 'MacOS' ||
      parts[parts.length - 3] != 'Contents') {
    return null;
  }
  return parts.sublist(0, parts.length - 3).join('/');
}

/// The path of the executable of the launcher whose bundle is
/// [name].app under [home] ( ~/Applications ).
String launcherExecutableOf(String home, String name, String executable) =>
    '$home/Applications/$name.app/Contents/MacOS/$executable';

/// The path of the executable of the editor launcher when its bundle
/// lives under [home] ( ~/Applications ), under the name of [lang]
/// ( lot 215 ).
String editorLauncherExecutableOf(String home, String lang) =>
    launcherExecutableOf(home, editorLauncherName(lang),
        kEditorLauncherExecutable);

/// The path of the executable of the tools launcher when its bundle
/// lives under [home] ( ~/Applications, lot 214 ), under the name
/// of [lang] ( lot 215 ).
String toolsLauncherExecutableOf(String home, String lang) =>
    launcherExecutableOf(home, toolsLauncherName(lang),
        kToolsLauncherExecutable);

/// The Info.plist of a launcher bundle: the identity the Dock reads,
/// a bundle of its own with its own icon, its own name and its own
/// identifier.
String launcherInfoPlist(
        {required String name,
        required String bundleId,
        required String executable,
        required String iconFile}) =>
    '''
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleDevelopmentRegion</key>
	<string>fr</string>
	<key>CFBundleDisplayName</key>
	<string>$name</string>
	<key>CFBundleExecutable</key>
	<string>$executable</string>
	<key>CFBundleIconFile</key>
	<string>$iconFile</string>
	<key>CFBundleIdentifier</key>
	<string>$bundleId</string>
	<key>CFBundleInfoDictionaryVersion</key>
	<string>6.0</string>
	<key>CFBundleName</key>
	<string>$name</string>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>CFBundleShortVersionString</key>
	<string>1.0.0</string>
	<key>CFBundleVersion</key>
	<string>1</string>
	<key>LSMinimumSystemVersion</key>
	<string>10.14</string>
	<key>NSHighResolutionCapable</key>
	<true/>
	<key>NSSupportsAutomaticGraphicsSwitching</key>
	<true/>
</dict>
</plist>
''';

/// The Info.plist of the editor launcher bundle under the name of
/// [lang] ( lot 215 ).
String editorLauncherInfoPlist(String lang) => launcherInfoPlist(
    name: editorLauncherName(lang),
    bundleId: kEditorLauncherBundleId,
    executable: kEditorLauncherExecutable,
    iconFile: kEditorLauncherIconFile);

/// The Info.plist of the tools launcher bundle under the name of
/// [lang] ( lot 214, lot 215 ).
String toolsLauncherInfoPlist(String lang) => launcherInfoPlist(
    name: toolsLauncherName(lang),
    bundleId: kToolsLauncherBundleId,
    executable: kToolsLauncherExecutable,
    iconFile: kToolsLauncherIconFile);

/* One provisioning per role per process: the second window of a
   role walks the bundle the first one wrote. */
bool _editorEnsured = false;
String? _editorLauncherExecutable;
bool _toolsEnsured = false;
String? _toolsLauncherExecutable;

/// Ensures the launcher bundle of the editor exists in
/// ~/Applications, returns the executable to spawn. Null when the
/// platform needs no bundle ( Windows dresses its window itself in
/// the runner, the Linux runner and the mobile have no bundle )
/// or when the provisioning refused: the spawn falls back to the
/// bare executable, the editor window always opens. Lot 215: the
/// name of the bundle follows the language of the interface, the
/// bundle of the other language leaves when the plist proves it
/// belongs to this app; a switch of the language lands at the next
/// start ( one provisioning per role per process ).
Future<String?> ensureEditorLauncherBundle(String exe) async {
  if (!Platform.isMacOS) return null;
  if (_editorEnsured) return _editorLauncherExecutable;
  _editorEnsured = true;
  final lang = await appLanguage();
  await _removeBundleIfOurs(kLegacyEditorLauncherName,
      kEditorLauncherBundleId);
  await _removeBundleIfOurs(
      lang == 'fr' ? editorLauncherName('en') : editorLauncherName('fr'),
      kEditorLauncherBundleId);
  _editorLauncherExecutable = await _provisionLauncherBundle(exe,
      name: editorLauncherName(lang),
      bundleId: kEditorLauncherBundleId,
      executable: kEditorLauncherExecutable,
      iconFile: kEditorLauncherIconFile,
      iconAsset: kEditorLauncherIconAsset);
  return _editorLauncherExecutable;
}

/// Ensures the launcher bundle of the tools role exists in
/// ~/Applications ( lot 214 ), returns the executable to spawn. Null
/// outside macOS or when the provisioning refused: the tools window
/// then opens from the bare executable, grouped under the main
/// bundle like before. Lot 215: the name follows the language of
/// the interface like the editor one.
Future<String?> ensureToolsLauncherBundle(String exe) async {
  if (!Platform.isMacOS) return null;
  if (_toolsEnsured) return _toolsLauncherExecutable;
  _toolsEnsured = true;
  final lang = await appLanguage();
  await _removeBundleIfOurs(
      lang == 'fr' ? toolsLauncherName('en') : toolsLauncherName('fr'),
      kToolsLauncherBundleId);
  _toolsLauncherExecutable = await _provisionLauncherBundle(exe,
      name: toolsLauncherName(lang),
      bundleId: kToolsLauncherBundleId,
      executable: kToolsLauncherExecutable,
      iconFile: kToolsLauncherIconFile,
      iconAsset: kToolsLauncherIconAsset);
  return _toolsLauncherExecutable;
}

/* Removes a launcher bundle this app wrote under another name or
   another language: only when its Info.plist carries the bundle id
   of the role ( never a folder the app does not own ). A refusal
   changes nothing, the new bundle lands next to the old one. */
Future<void> _removeBundleIfOurs(String name, String bundleId) async {
  try {
    final String? home = Platform.environment['HOME'];
    if (home == null || home.isEmpty) return;
    final Directory gone = Directory('$home/Applications/$name.app');
    final File plist = File('${gone.path}/Contents/Info.plist');
    if (!plist.existsSync()) return;
    if (!plist.readAsStringSync().contains(bundleId)) return;
    await gone.delete(recursive: true);
  } catch (e) {
    debugPrint('the launcher bundle refused to be removed: $e');
  }
}

Future<String?> _provisionLauncherBundle(String exe,
    {required String name,
    required String bundleId,
    required String executable,
    required String iconFile,
    required String iconAsset}) async {
  try {
    final String? mainRoot = macAppBundleRootOf(exe);
    if (mainRoot == null) return null;
    final String? home = Platform.environment['HOME'];
    if (home == null || home.isEmpty) return null;
    /* the launcher borrows the frameworks and the flutter assets of
       the main bundle: a launcher without them never starts */
    final Directory frameworks = Directory('$mainRoot/Contents/Frameworks');
    final Directory flutterAssets =
        Directory('$mainRoot/Contents/Resources/flutter_assets');
    if (!frameworks.existsSync() || !flutterAssets.existsSync()) return null;

    final String contents = '$home/Applications/$name.app/Contents';
    await Directory('$contents/MacOS').create(recursive: true);
    await Directory('$contents/Resources').create(recursive: true);

    /* the identity of the bundle: its plist and its icon, written
       only when they differ ( the provisioning is idempotent, the
       icon of a new version replaces itself ) */
    await _writeWhenDifferent(
        '$contents/Info.plist',
        launcherInfoPlist(
            name: name,
            bundleId: bundleId,
            executable: executable,
            iconFile: iconFile));
    final String iconData = await rootBundle.loadString(iconAsset);
    final List<int> iconBytes =
        base64Decode(iconData.replaceAll(RegExp(r'\s'), ''));
    await _writeBytesWhenDifferent('$contents/Resources/$iconFile', iconBytes);

    /* the borrowed parts: the executable, the frameworks and the
       flutter assets of the main bundle, links so one binary serves
       the two identities ( no copy, an update of the app updates
       both roles too ) */
    await _linkWhenDifferent('$contents/MacOS/$executable', exe);
    await _linkWhenDifferent('$contents/Frameworks', frameworks.path);
    await _linkWhenDifferent('$contents/Resources/flutter_assets',
        flutterAssets.path);
    return '$contents/MacOS/$executable';
  } catch (e) {
    /* a provisioning that refuses never blocks the role: the
       console of the debug run tells why, the window opens like
       before the lot 212 */
    debugPrint('the launcher bundle refused: $e');
    return null;
  }
}

Future<void> _writeWhenDifferent(String path, String content) async {
  final File file = File(path);
  if (!file.existsSync() || file.readAsStringSync() != content) {
    await file.writeAsString(content, flush: true);
  }
}

Future<void> _writeBytesWhenDifferent(String path, List<int> bytes) async {
  final File file = File(path);
  if (!file.existsSync() || file.lengthSync() != bytes.length) {
    await file.writeAsBytes(bytes, flush: true);
  }
}

Future<void> _linkWhenDifferent(String path, String target) async {
  final Link link = Link(path);
  final FileSystemEntityType kind =
      FileSystemEntity.typeSync(path, followLinks: false);
  if (kind == FileSystemEntityType.link) {
    if (link.targetSync() == target) return;
    await link.delete();
  } else if (kind != FileSystemEntityType.notFound) {
    /* something that is not a link lives here: the provisioning
       never deletes a file it does not own, it falls back */
    throw StateError('$path is not a link');
  }
  await link.create(target);
}

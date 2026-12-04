/* The macOS launcher bundle of the standalone PDF editor ( lot 212 ):
   the Dock of macOS groups the windows by bundle, an editor window
   born from the executable of the main app would sit under the icon
   of the main app. The editor window then rides a small launcher
   bundle of its own, written in ~/Applications at its first spawn:
   its executable is a symlink to the binary of the main app ( argv
   0 points at the launcher, AppKit reads the bundle around it ),
   its frameworks and its flutter assets are symlinks to the main
   bundle, and its icon is the red editor icon. The Dart layer is
   pure on purpose: the paths, the plist and the link targets are
   functions the test suite walks, only the provisioning touches
   the disk. When anything refuses ( a read only home, a locked
   folder ), the spawn falls back to the bare executable of today:
   a window that still opens, grouped like before the lot 212.
   SPDX-License-Identifier: MIT. */
import 'dart:convert' show base64Decode;
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show rootBundle;

/// The display name of the launcher bundle ( the Dock shows it ),
/// the same name the desktop shortcut of the editor and the
/// taskbar group of Windows carry.
const String kEditorLauncherName = 'Lestang - Éditeur PDF';

/// The executable inside the launcher bundle, ASCII on purpose: a
/// name the scripts of the shell type without an accent.
const String kEditorLauncherExecutable = 'lestang_editeur_pdf';

/// The bundle identifier of the launcher, the same string as the
/// AppUserModel ID the Windows runner gives to the editor process:
/// one identity of the editor, two platforms.
const String kEditorLauncherBundleId = 'com.example.lestangOutils.PdfEditor';

/// The icon file of the launcher bundle ( the red editor icon ).
const String kEditorLauncherIconFile = 'AppIconEditor.icns';

/// The asset that carries the bytes of the icon, base64: the
/// repository transports text, dart:convert unfolds it into the
/// icns file of the bundle at the provisioning.
const String kEditorLauncherIconAsset = 'assets/icon/app-icon-editor.icns.b64';

/// The root of the .app bundle that carries the executable [exe]
/// on macOS ( <bundle>/Contents/MacOS/<binary> ), null when the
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

/// The path of the executable of the launcher when its bundle
/// lives under [home] ( ~/Applications ).
String editorLauncherExecutableOf(String home) =>
    '$home/Applications/$kEditorLauncherName.app/Contents/MacOS/'
    '$kEditorLauncherExecutable';

/// The Info.plist of the launcher bundle: the identity the Dock
/// reads, a bundle of its own with its own icon, its own name and
/// its own identifier.
String editorLauncherInfoPlist() => '''
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleDevelopmentRegion</key>
	<string>fr</string>
	<key>CFBundleDisplayName</key>
	<string>$kEditorLauncherName</string>
	<key>CFBundleExecutable</key>
	<string>$kEditorLauncherExecutable</string>
	<key>CFBundleIconFile</key>
	<string>$kEditorLauncherIconFile</string>
	<key>CFBundleIdentifier</key>
	<string>$kEditorLauncherBundleId</string>
	<key>CFBundleInfoDictionaryVersion</key>
	<string>6.0</string>
	<key>CFBundleName</key>
	<string>$kEditorLauncherName</string>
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

/* The provisioning runs once per process: the second editor window
   walks the bundle the first one wrote. */
bool _launcherEnsured = false;
String? _launcherExecutable;

/// Ensures the launcher bundle of the editor exists in
/// ~/Applications, returns the executable to spawn. Null when the
/// platform needs no bundle ( Windows dresses its window itself in
/// the runner, the Linux runner and the mobile have no bundle )
/// or when the provisioning refused: the spawn falls back to the
/// bare executable, the editor window always opens.
Future<String?> ensureEditorLauncherBundle(String exe) async {
  if (!Platform.isMacOS) return null;
  if (_launcherEnsured) return _launcherExecutable;
  _launcherEnsured = true;
  _launcherExecutable = await _provisionLauncherBundle(exe);
  return _launcherExecutable;
}

Future<String?> _provisionLauncherBundle(String exe) async {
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

    final String contents =
        '$home/Applications/$kEditorLauncherName.app/Contents';
    await Directory('$contents/MacOS').create(recursive: true);
    await Directory('$contents/Resources').create(recursive: true);

    /* the identity of the bundle: its plist and its icon, written
       only when they differ ( the provisioning is idempotent, the
       icon of a new version replaces itself ) */
    await _writeWhenDifferent(
        '$contents/Info.plist', editorLauncherInfoPlist());
    final String iconData =
        await rootBundle.loadString(kEditorLauncherIconAsset);
    final List<int> iconBytes =
        base64Decode(iconData.replaceAll(RegExp(r'\s'), ''));
    await _writeBytesWhenDifferent(
        '$contents/Resources/$kEditorLauncherIconFile', iconBytes);

    /* the borrowed parts: the executable, the frameworks and the
       flutter assets of the main bundle, links so one binary serves
       the two identities ( no copy, an update of the app updates
       the editor too ) */
    await _linkWhenDifferent('$contents/MacOS/$kEditorLauncherExecutable', exe);
    await _linkWhenDifferent('$contents/Frameworks', frameworks.path);
    await _linkWhenDifferent('$contents/Resources/flutter_assets',
        flutterAssets.path);
    return '$contents/MacOS/$kEditorLauncherExecutable';
  } catch (e) {
    /* a provisioning that refuses never blocks the editor: the
       console of the debug run tells why, the window opens like
       before the lot 212 */
    debugPrint('the editor launcher bundle refused: $e');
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

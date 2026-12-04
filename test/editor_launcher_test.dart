/* The pure half of the macOS launcher bundle ( lot 212 ): the
   bundle root of an executable, the paths of the launcher, the
   identity of its plist and the icns its asset carries. Pure code,
   the provisioning of ~/Applications never runs here.
   SPDX-License-Identifier: MIT. */
import 'dart:convert' show base64Decode;
import 'dart:io' show File;

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/window_spawn/window_spawn.dart';

void main() {
  test('the bundle root of a macOS executable walks three levels up', () {
    expect(
        macAppBundleRootOf(
            '/Applications/Lestang Outils.app/Contents/MacOS/lestang_outils'),
        '/Applications/Lestang Outils.app');
    expect(
        macAppBundleRootOf(
            '/Users/oliv/Applications/Lestang Outils.app/Contents/MacOS/'
            'lestang_outils'),
        '/Users/oliv/Applications/Lestang Outils.app');
  });

  test('a path outside a bundle layout has no root', () {
    expect(macAppBundleRootOf(r'C:\lestang_outils.exe'), isNull);
    expect(macAppBundleRootOf('/usr/local/bin/lestang_outils'), isNull);
    expect(macAppBundleRootOf('/Applications/Lestang.app/Contents'), isNull);
    /* a bundle without its executable name never answers either */
    expect(
        macAppBundleRootOf('/Applications/Lestang.app/Contents/NotMacOS/x'),
        isNull);
  });

  test('the launcher executable lives in ~/Applications of its own', () {
    expect(
        editorLauncherExecutableOf('/Users/oliv'),
        '/Users/oliv/Applications/Lestang - Éditeur PDF.app/Contents/MacOS/'
        'lestang_editeur_pdf');
  });

  test('the plist carries the identity of the editor alone', () {
    final String plist = editorLauncherInfoPlist();
    /* the bundle id, the same string as the AppUserModel ID of the
       Windows runner of the editor */
    expect(plist, contains('<string>$kEditorLauncherBundleId</string>'));
    expect(plist, contains('<string>$kEditorLauncherExecutable</string>'));
    expect(plist, contains('<string>$kEditorLauncherIconFile</string>'));
    expect(plist, contains('<string>$kEditorLauncherName</string>'));
    expect(plist, contains('<key>CFBundlePackageType</key>'));
    expect(plist, contains('<string>APPL</string>'));
    /* the Dock never draws the editor at half resolution */
    expect(plist, contains('<key>NSHighResolutionCapable</key>'));
  });

  test('the icns asset decodes into a well formed icns', () {
    /* the file of the asset walks the filesystem of the test, the
       provisioning reads the same bytes through rootBundle */
    final String encoded =
        File('assets/icon/app-icon-editor.icns.b64').readAsStringSync();
    /* the asset rides in 76 char lines ( git friendly ), the
       provisioning strips the whitespace before the decode, the
       test reads the same way */
    final List<int> bytes =
        base64Decode(encoded.replaceAll(RegExp(r'\s'), ''));
    /* the icns magic, then the total size the header announces */
    expect(String.fromCharCodes(bytes.sublist(0, 4)), 'icns');
    final int announced =
        (bytes[4] << 24) | (bytes[5] << 16) | (bytes[6] << 8) | bytes[7];
    expect(announced, bytes.length);
    /* at least one icon entry rides inside ( a tag, its size, a
       png: the 1024 of the editor draws the Dock of a retina ) */
    expect(bytes.length, greaterThan(1024));
    expect(String.fromCharCodes(bytes.sublist(8, 12)), 'ic10');
  });
}

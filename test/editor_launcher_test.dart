/* The pure half of the macOS launcher bundles ( lot 212, lot 214 ):
   the bundle root of an executable, the paths of the two launchers
   ( the editor and the tools ), the identity of their plists and
   the icns their assets carry. Pure code, the provisioning of
   ~/Applications never runs here.
   SPDX-License-Identifier: MIT. */
import 'dart:convert' show base64Decode;
import 'dart:io' show File;

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/window_spawn/window_spawn.dart';

/* The tags of every icon entry of an icns payload, in file order
   ( the 8 byte header comes first: the magic, the announced size ). */
List<String> icnsTagsOf(List<int> bytes) {
  final List<String> tags = [];
  int off = 8;
  while (off + 8 <= bytes.length) {
    tags.add(String.fromCharCodes(bytes.sublist(off, off + 4)));
    final int size = (bytes[off + 4] << 24) |
        (bytes[off + 5] << 16) |
        (bytes[off + 6] << 8) |
        bytes[off + 7];
    off += size;
  }
  return tags;
}

void main() {
  test('the bundle root of a macOS executable walks three levels up', () {
    /* lot 214: the main bundle is LestangPdfEditor.app, its
       executable LestangPdfEditor ( the PRODUCT_NAME of the
       AppInfo.xcconfig ) */
    expect(
        macAppBundleRootOf(
            '/Applications/LestangPdfEditor.app/Contents/MacOS/LestangPdfEditor'),
        '/Applications/LestangPdfEditor.app');
    expect(
        macAppBundleRootOf(
            '/Users/oliv/Applications/LestangPdfEditor.app/Contents/MacOS/'
            'LestangPdfEditor'),
        '/Users/oliv/Applications/LestangPdfEditor.app');
  });

  test('a path outside a bundle layout has no root', () {
    expect(macAppBundleRootOf(r'C:\LestangPdfEditor.exe'), isNull);
    expect(macAppBundleRootOf('/usr/local/bin/LestangPdfEditor'), isNull);
    expect(macAppBundleRootOf('/Applications/Lestang.app/Contents'), isNull);
    /* a bundle without its executable name never answers either */
    expect(
        macAppBundleRootOf('/Applications/Lestang.app/Contents/NotMacOS/x'),
        isNull);
  });

  test('the launchers live in ~/Applications of their own', () {
    /* lot 214: the editor launcher renamed, the tools launcher
       added, both carry the ASCII stem of the binary; lot 215: the
       bundle names follow the language of the interface */
    expect(
        editorLauncherExecutableOf('/Users/oliv', 'fr'),
        '/Users/oliv/Applications/Lestang - Éditeur de PDF.app/Contents/'
        'MacOS/LestangPdfEditor');
    expect(
        editorLauncherExecutableOf('/Users/oliv', 'en'),
        '/Users/oliv/Applications/Lestang - PDF Editor.app/Contents/'
        'MacOS/LestangPdfEditor');
    expect(
        toolsLauncherExecutableOf('/Users/oliv', 'fr'),
        '/Users/oliv/Applications/Lestang - Outils.app/Contents/'
        'MacOS/LestangPdfEditor');
    expect(
        toolsLauncherExecutableOf('/Users/oliv', 'en'),
        '/Users/oliv/Applications/Lestang - Tools.app/Contents/'
        'MacOS/LestangPdfEditor');
    /* the generic helper walks both */
    expect(
        launcherExecutableOf('/Users/oliv', 'X', 'LestangPdfEditor'),
        '/Users/oliv/Applications/X.app/Contents/MacOS/LestangPdfEditor');
  });

  test('the plist of the editor carries its own identity', () {
    final String plist = editorLauncherInfoPlist('fr');
    /* the bundle id, the same string as the AppUserModel ID of the
       Windows runner of the editor */
    expect(plist, contains('<string>$kEditorLauncherBundleId</string>'));
    expect(plist, contains('<string>$kEditorLauncherExecutable</string>'));
    expect(plist, contains('<string>$kEditorLauncherIconFile</string>'));
    /* lot 214: the renamed display name, lot 215: the name of the
       language, English anywhere else */
    expect(plist, contains('<string>${editorLauncherName('fr')}</string>'));
    expect(editorLauncherName('fr'), 'Lestang - Éditeur de PDF');
    expect(editorLauncherName('en'), 'Lestang - PDF Editor');
    expect(plist, contains('<key>CFBundlePackageType</key>'));
    expect(plist, contains('<string>APPL</string>'));
    /* the Dock never draws the editor at half resolution */
    expect(plist, contains('<key>NSHighResolutionCapable</key>'));
  });

  test('the plist of the tools carries its own identity ( lot 214 )', () {
    final String plist = toolsLauncherInfoPlist('fr');
    /* the bundle id of the tools role: the same string as the
       AppUserModel ID of the Windows runner of the tools and the
       application id of the tools launch on Linux */
    expect(plist, contains('<string>$kToolsLauncherBundleId</string>'));
    expect(plist, contains('<string>$kToolsLauncherExecutable</string>'));
    expect(plist, contains('<string>$kToolsLauncherIconFile</string>'));
    expect(plist, contains('<string>${toolsLauncherName('fr')}</string>'));
    expect(toolsLauncherName('fr'), 'Lestang - Outils');
    expect(toolsLauncherName('en'), 'Lestang - Tools');
    expect(kToolsLauncherBundleId, 'com.example.lestangOutils.Tools');
    /* the two roles never share a bundle id */
    expect(kToolsLauncherBundleId, isNot(kEditorLauncherBundleId));
  });

  test('the red icns asset decodes into a well formed icns', () {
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
    /* the six entries ride inside ( a tag, its size, a png each:
       the 1024 of the editor draws the Dock of a retina ) */
    expect(bytes.length, greaterThan(1024));
    expect(icnsTagsOf(bytes),
        containsAll(['ic11', 'ic12', 'ic07', 'ic08', 'ic09', 'ic10']));
  });

  test('the blue icns asset of the tools decodes too ( lot 214 )', () {
    final String encoded =
        File('assets/icon/app-icon.icns.b64').readAsStringSync();
    final List<int> bytes =
        base64Decode(encoded.replaceAll(RegExp(r'\s'), ''));
    expect(String.fromCharCodes(bytes.sublist(0, 4)), 'icns');
    final int announced =
        (bytes[4] << 24) | (bytes[5] << 16) | (bytes[6] << 8) | bytes[7];
    expect(announced, bytes.length);
    expect(bytes.length, greaterThan(1024));
    /* the same six entries as the editor icon */
    expect(icnsTagsOf(bytes),
        containsAll(['ic11', 'ic12', 'ic07', 'ic08', 'ic09', 'ic10']));
  });
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final project = File('macos/Runner.xcodeproj/project.pbxproj').readAsStringSync();
  final documents = File('macos/DocumentsXPC/DocumentsXPC.entitlements').readAsStringSync();
  final network = File('macos/NetworkXPC/NetworkXPC.entitlements').readAsStringSync();
  final helper = File('macos/Helper/Helper.entitlements').readAsStringSync();
  final service = File('macos/XPCCommon/XPCWorkerService.swift').readAsStringSync();
  final supervisor = File('macos/XPCCommon/ProcessTreeSupervisor.swift').readAsStringSync();
  final bridging = File('macos/XPCCommon/XPCCommon-Bridging-Header.h').readAsStringSync();
  final bookmark = File('macos/XPCCommon/PowerBoxBookmark.swift').readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('lot 591 embeds two signed XPC services', () {
    expect(project, contains('com.apple.product-type.xpc-service'));
    expect(project, contains('DocumentsXPC.xpc'));
    expect(project, contains('NetworkXPC.xpc'));
    expect(project, contains('dstSubfolderSpec = 16'));
    expect(project, contains(r'$(CONTENTS_FOLDER_PATH)/XPCServices'));
    expect(project, contains('CodeSignOnCopy'));
  });

  test('network and document entitlements stay separated', () {
    expect(documents, contains('com.apple.security.app-sandbox'));
    expect(documents, contains('com.apple.security.files.bookmarks.document-scope'));
    expect(documents, isNot(contains('network.client')));
    expect(documents, isNot(contains('network.server')));
    expect(network, contains('com.apple.security.network.client'));
    expect(network, isNot(contains('network.server')));
    expect(network, isNot(contains('bookmarks.document-scope')));
    expect(helper, contains('com.apple.security.app-sandbox'));
    expect(helper, contains('com.apple.security.inherit'));
    expect(helper, isNot(contains('network.client')));
    expect(helper, isNot(contains('bookmarks.document-scope')));
  });

  test('production jobs remain fail closed and process limits use no RLIMIT_NPROC', () {
    expect(service, contains('sandbox_backend_unavailable'));
    expect(service, isNot(contains('RLIMIT_NPROC')));
    expect(supervisor, contains('makeProcessSource'));
    expect(supervisor, contains('.fork'));
    expect(supervisor, contains('SIGKILL'));
    expect(supervisor, isNot(contains('RLIMIT_NPROC')));
    expect(bridging, contains('proc_listchildpids'));
    expect(bridging, contains('proc_pidinfo'));
  });

  test('PowerBox uses explicit security scoped access', () {
    expect(bookmark, contains('.withSecurityScope'));
    expect(bookmark, contains('.withoutImplicitStartAccessing'));
    expect(bookmark, contains('startAccessingSecurityScopedResource'));
    expect(bookmark, contains('stopAccessingSecurityScopedResource'));
  });

  test('CI validates the XPC bundle on macOS', () {
    expect(ci, contains('311-591'));
    expect(ci, contains('tools/ci/test_macos_xpc.sh'));
    expect(ci.split('    needs: [changes, runners]').length - 1, 9);
  });
}

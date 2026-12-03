/* Windows implementation of the registry port ( lot 185 ): the
   `reg` command reads the default value of a key, the parsing of
   its output lives in the domain.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import '../application/ports.dart';
import '../domain/pdf_association.dart';

class WindowsRegistryReader implements RegistryReader {
  @override
  Future<String?> readDefaultValue(String keyPath) async {
    try {
      final r = await Process.run('reg', ['query', keyPath, '/ve']);
      if (r.exitCode != 0) return null;
      return parseRegQueryValue(r.stdout as String);
    } catch (_) {
      return null;
    }
  }
}

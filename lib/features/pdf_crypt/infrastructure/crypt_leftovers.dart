/* Lot 408: the ciphertext the file-to-file pass leaves behind.
   The lot 405 renames the sandbox copy of an encrypted document to
   '<path>.cipher' before the core rewrites '<path>' in the clear ( and the
   bytes fallback writes the same file, lot 372 ). Nothing in the worker
   needs it at the NEXT boot: the state of the crypt (`encState` ) is built
   per run, a document opened again is read as the clear copy it now is,
   and a ciphertext nobody names holds the encrypted content of a document
   on the disk for nothing.
   A crash, a watchdog restart or a session that ends on a kill leaves
   those files in the working folder: this sweep deletes them before the
   worker answers anything.
   What it can lose: a document whose OWN name ends in '.cipher'. Its
   ciphertext leaves at the next boot, the clear copy stays and the
   document still opens ( the signature check of that one file falls back
   on the clear copy, the rule of the lot 405 ). The failure is benign by
   construction, which is why the sweep may be that simple.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

/// The suffix the worker appends to the sandbox copy it encrypts in place.
const String kCipherSuffix = '.cipher';

/// Either separator, the working folder of the worker is the only place
/// this sweep reads and the platform decides how it spells it.
final RegExp _kSep = RegExp(r'[\\/]');

/// The folders a ciphertext never lives in: the tiles of the render and the
/// request files. Walking them would cost a stat per tile for nothing.
const Set<String> _kSkippedDirs = {'out', 'in'};

/// True for a path that ends with [kCipherSuffix], in either case.
bool isCipherLeftover(String path) =>
    path.toLowerCase().endsWith(kCipherSuffix);

/// Deletes every ciphertext leftover of [root], [depth] folders deep, and
/// answers how many files left. A folder it cannot list, a file it cannot
/// delete: the sweep counts nothing and keeps walking, it never throws at
/// the boot of the worker.
int sweepCipherLeftovers(Directory root, {int depth = 4}) {
  var swept = 0;
  void walk(Directory dir, int level) {
    if (level > depth) return;
    List<FileSystemEntity> entries;
    try {
      entries = dir.listSync(followLinks: false);
    } catch (_) {
      return;
    }
    for (final e in entries) {
      /* the name alone, on either separator: the sweep reads a working
         folder the platform spells its own way, and a test writes '/'
         on a machine that answers '\\' */
      final name = e.path.split(_kSep).last;
      if (e is Directory) {
        if (_kSkippedDirs.contains(name)) continue;
        walk(e, level + 1);
        continue;
      }
      if (e is! File) continue;
      if (!isCipherLeftover(name)) continue;
      try {
        e.deleteSync();
        swept++;
      } catch (_) {
        /* a file another process holds stays; the next boot asks again */
      }
    }
  }

  walk(root, 0);
  return swept;
}

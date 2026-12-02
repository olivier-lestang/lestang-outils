/* The vocabulary of the HSK 3.0, the official word lists of the 2021
   standard ( GF 0025-2021 ): the words live in their own database
   ( assets/db/hsk.db, table hsk_words, written by tools/migrate_dbs.py
   and tools/build_db.py ), the screen loads every level once at its
   first opening
   and keeps it sorted by plain pinyin. One word carries its level,
   the simplified hanzi, its pinyin reading, the radical of its first
   character and its English meaning ( CC-CEDICT, CC BY-SA 4.0, via
   the complete-hsk-vocabulary repository of drkameleon, licence MIT;
   the lists of words themselves are facts ). A word with several
   readings keeps its everyday form, the first lowercase reading of
   the source; the proper nouns keep their capital in the source (
   the first form of the dictionary is often the surname reading )
   but the app folds it: the pinyin reads lowercase everywhere. The
   seventh level
   gathers the words of the three advanced levels, the seventh list
   of the source lumps levels 7, 8 and 9 together.
   SPDX-License-Identifier: MIT. */
import 'package:sqlite3/sqlite3.dart' show Database, SqliteException;

import 'package:lestang_outils/core/database.dart';
import 'package:lestang_outils/features/chinese/hanzi_strokes.dart';
import 'package:lestang_outils/features/chinese/hsk_french.dart';

/* one class per word: its level, the hanzi, its pinyin ( lowercase
   as loaded ), the same pinyin folded to the plain letters for the
   search and the sort, its radical, its meaning */
class HskWord {
  final int level; // 1 to 7, the seventh lumps the advanced band
  final String hanzi;
  final String pinyin;
  final String plain;
  final String radical;
  final String meaning;
  HskWord(this.level, this.hanzi, this.pinyin, this.radical, this.meaning)
      : plain = pinyinPlain(pinyin);
}

/* the tone marks and the capitals fold back to their plain letter so
   that the word list and its letter bar follow the plain a to z
   order: the accented vowels of the pinyin would otherwise sort
   after the z of Unicode, and the capitals of the proper nouns
   before the a */
const _plain = {
  '\u0101': 'a', '\u00e1': 'a', '\u01ce': 'a', '\u00e0': 'a',
  '\u0113': 'e', '\u00e9': 'e', '\u011b': 'e', '\u00e8': 'e',
  '\u00ea': 'e',
  '\u012b': 'i', '\u00ed': 'i', '\u01d0': 'i', '\u00ec': 'i',
  '\u014d': 'o', '\u00f3': 'o', '\u01d2': 'o', '\u00f2': 'o',
  '\u016b': 'u', '\u00fa': 'u', '\u01d4': 'u', '\u00f9': 'u',
  '\u01d6': 'u', '\u01d8': 'u', '\u01da': 'u', '\u01dc': 'u',
  '\u00fc': 'u',
  '\u0144': 'n', '\u0148': 'n', '\u01f9': 'n',
};

String pinyinPlain(String pinyin) {
  final b = StringBuffer();
  for (final c in pinyin.toLowerCase().split('')) {
    b.write(_plain[c] ?? c);
  }
  return b.toString();
}

/* the seven levels once loaded from the database, one cache for the
   whole run */
final Map<int, List<HskWord>> _levels = {};
bool _loaded = false;

/* loads every Chinese table of the database in one pass: the words
   here, the French meanings and the stroke medians in their own
   files. False when the base is too old to carry the Chinese tables,
   the screen then says how to fill them */
Future<bool> hskLoadAll() async {
  if (_loaded) return true;
  final db = await openAssetDb('hsk.db');
  if (!await hskLoadWords(db)) return false;
  /* the French meanings and the medians degrade to an empty cache on
     an old base: the words stay readable, they fall back to English
     and render as plain text */
  await hskLoadFrench(db);
  await hskLoadStrokes(db);
  _loaded = true;
  return true;
}

/* loads the words table, every level sorted by plain pinyin once and
   for all, the raw pinyin breaking the ties; false when the table is
   missing */
Future<bool> hskLoadWords(Database db) async {
  final levels = <int, List<HskWord>>{};
  try {
    final rows =
        db.select('SELECT level, hanzi, pinyin, radical, meaning'
            ' FROM hsk_words');
    for (final row in rows) {
      /* the pinyin folds to the lowercase: the capitals of the
         proper nouns stay in the source, never on the screen */
      levels.putIfAbsent(row['level'] as int, () => <HskWord>[]).add(
          HskWord(row['level'] as int, row['hanzi'] as String,
              (row['pinyin'] as String).toLowerCase(),
              row['radical'] as String, row['meaning'] as String));
    }
  } on SqliteException {
    return false;
  }
  for (final e in levels.entries) {
    e.value.sort((a, b) {
      final k = a.plain.compareTo(b.plain);
      return k != 0 ? k : a.pinyin.compareTo(b.pinyin);
    });
  }
  _levels
    ..clear()
    ..addAll(levels);
  return true;
}

/* the words of one tab ( 1 to 7 ), sorted by plain pinyin, the raw
   pinyin breaking the ties */
List<HskWord> hskWords(int level) => _levels[level] ?? const [];

/* the idle trim of the caches ( lot 140 ): the words of the standard
   leave the memory when the user works on another screen, the next
   visit decodes them again */
void hskUnload() => _levels.clear();

/* the words of the whole standard, the seven levels merged in one
   plain alphabetical order: the search of the screen looks across
   every level at once, and the letter bar of the flat list keeps
   its single pass from a to z */
List<HskWord> hskAllWords() {
  final out = [for (var l = 1; l <= 7; l++) ...hskWords(l)];
  out.sort((a, b) {
    final k = a.plain.compareTo(b.plain);
    return k != 0 ? k : a.level.compareTo(b.level);
  });
  return out;
}

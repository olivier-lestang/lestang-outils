/* The HSK tables of the database: the words, the French meanings and
   the stroke medians load in one pass, the medians flip their y axis
   ( the source points up ). The test builds its own tables in memory;
   a host without the sqlite3 native library skips silently.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/chinois/hanzi_strokes.dart';
import 'package:lestang_outils/features/chinois/hsk_data.dart';
import 'package:lestang_outils/features/chinois/hsk_french.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  final Database db;
  try {
    db = sqlite3.openInMemory();
  } catch (_) {
    /* no sqlite3 native library on this host: nothing to test */
    return;
  }
  db.execute('CREATE TABLE hsk_words(level INTEGER, hanzi TEXT, '
      'pinyin TEXT, radical TEXT, meaning TEXT, PRIMARY KEY(level, hanzi))');
  db.execute('CREATE TABLE hsk_french(hanzi TEXT PRIMARY KEY, meaning TEXT)');
  db.execute('CREATE TABLE hsk_strokes(character TEXT PRIMARY KEY, '
      'strokes TEXT)');
  /* the everyday reading of 白 is bái, the surname form of 三 reads
     Sān: the capitals fold, the plain pinyin sorts bai before san */
  db.execute("INSERT INTO hsk_words VALUES(1, '三', 'Sān', '一', 'three')");
  db.execute("INSERT INTO hsk_words VALUES(1, '白', 'bái', '白', 'white')");
  db.execute("INSERT INTO hsk_words VALUES(2, '水', 'Shuǐ', '水', 'water')");
  db.execute("INSERT INTO hsk_french VALUES('白', 'blanc')");
  db.execute("INSERT INTO hsk_strokes VALUES('一', '3dax5dacblb6mzc2pkb5')");

  test('the HSK tables load from the database', () async {
    expect(await hskLoadWords(db), true);
    final first = hskWords(1);
    expect(first.length, 2);
    expect(first.first.hanzi, '白');
    expect(first.first.meaning, 'white');
    /* the capitals of the proper nouns fold: the pinyin loads
       lowercase, its plain form carries the level of the word */
    expect(hskWords(2).single.pinyin, 'shuǐ');
    expect(hskWords(2).single.plain, 'shui');
    expect(hskWords(2).single.level, 2);
    for (var l = 1; l <= 7; l++) {
      for (final w in hskWords(l)) {
        expect(w.pinyin, w.pinyin.toLowerCase(),
            reason: '${w.hanzi}: the pinyin reads lowercase');
      }
    }
    expect(hskWords(1).first.plain, 'bai');
    /* an unknown level answers an empty list */
    expect(hskWords(5), isEmpty);
    /* the merged list of the whole standard keeps the plain
       alphabetical order: bai ( 1 ) then san ( 1 ) then shui ( 2 ) */
    expect(
        hskAllWords().map((w) => w.hanzi).toList(), ['白', '三', '水']);

    await hskLoadFrench(db);
    expect(hskFrench('白'), 'blanc');
    expect(hskFrench('三'), isNull);

    await hskLoadStrokes(db);
    final strokes = hanziStrokes('一')!;
    expect(strokes.length, 1);
    expect(strokes.first.length, 5);
    /* the first point decodes x = 3*36+13 = 121 and y = 10*36+33 =
       393, flipped to 900 - 393 = 507: the y axis of the source
       points up */
    expect(strokes.first.first.dx, 121);
    expect(strokes.first.first.dy, 507);
    expect(hanziStrokes('二'), isNull);
  });
}

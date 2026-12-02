import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/conjugation/engines.dart';
import 'package:lestang_outils/features/conjugation/verb_pdf.dart';
import 'package:lestang_outils/core/l10n.dart';

void main() {
  test('the conjugation engines', _verify);
  test('every cell is clean', _cleanScan);
  test('the verb lands in a PDF', _pdfCheck);
}

/* the document of the verb builds for the nine languages and opens
   with the header of a PDF; the system font carries the caron and
   the stroke when the platform has one, the built-in fonts of the
   format answer for the rest */
Future<void> _pdfCheck() async {
  final data =
      jsonDecode(File('test/data.json').readAsStringSync()) as Map<String, dynamic>;
  final tr = Translator('fr');
  for (final l in ['fr', 'en', 'es', 'de', 'it', 'pt', 'pl', 'cs', 'ro']) {
    final d = data[l] as Map<String, dynamic>;
    final j = ConjugTables.from(l, d['tpl'] as String, d['verbs'] as String,
        d['defs'] as String, d['vsrc'] as String);
    final v = j.set.verbs.first;
    final bytes = await verbPdf(j, tr, v);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-',
        reason: '$l $v : the header of a PDF');
    expect(bytes.length, greaterThan(2000), reason: '$l $v : the pages');
  }
}

void _cleanScan() {
  final data =
      jsonDecode(File('test/data.json').readAsStringSync()) as Map<String, dynamic>;
  final langs = ['fr', 'es', 'it', 'pt', 'de', 'pl', 'cs', 'ro'];
  var bad = <String>[];
  for (final l in langs) {
    final d = data[l] as Map<String, dynamic>;
    final t = ConjugTables.from(l, d['tpl'] as String, d['verbs'] as String,
        d['defs'] as String, d['vsrc'] as String);
    for (final v in t.set.verbs) {
      for (final m in t.render(v)) {
        for (final tn in m.tenses) {
          for (final x in tn.val) {
            if (x == '-' || x != x.trim()) {
              bad.add('$l $v ${m.name}|${tn.name}: "$x"');
            }
            // the Italian generator must not leave its dictionary
            // stress marks on the non-final syllables
            if (l == 'it' && RegExp(r'[àèìòùéó][A-Za-z]').hasMatch(x)) {
              bad.add('it $v ${m.name}|${tn.name} stress: "$x"');
            }
            // the Spanish diaeresis is legal only in güe/güi
            // ( also güé, güéis, güía... )
            if (l == 'es') {
              for (var i = x.indexOf('ü');
                  i >= 0;
                  i = x.indexOf('ü', i + 1)) {
                if (i == 0 ||
                    x[i - 1] != 'g' ||
                    i + 1 >= x.length ||
                    !'eéií'.contains(x[i + 1])) {
                  bad.add('es $v ${m.name}|${tn.name} diaeresis: "$x"');
                  break;
                }
              }
            }
            // ĕ ( e with a breve ) is not a letter of Czech : only ě
            // ( the caron ) exists
            if (l == 'cs' && x.contains('ĕ')) {
              bad.add('cs $v ${m.name}|${tn.name} breve: "$x"');
            }
          }
        }
      }
    }
  }
  expect(bad, isEmpty, reason: 'dash or untrimmed cells: ${bad.take(20).join(' ; ')}');
  // English : the grid of every verb ( preterit, pp ) must be filled,
  // trimmed and free of the doubled stems the truncated entries of
  // the old Wiktionary extraction produced
  {
    final d = data['en'] as Map<String, dynamic>;
    final t = ConjugTables.from('en', d['tpl'] as String, d['verbs'] as String,
        d['defs'] as String, d['vsrc'] as String);
    final seen = <String>{};
    for (final v in t.set.verbs) {
      for (final row in t.englishGrid(v)) {
        final w = row['verbe']!;
        if (!seen.add(w)) continue;
        for (final e in ['preterit', 'pp']) {
          final x = row[e]!;
          if (x.isEmpty || x != x.trim()) {
            bad.add('en $w $e: "$x"');
          }
          if (x.startsWith(w + w)) {
            bad.add('en $w $e doubled: "$x"');
          }
        }
      }
    }
    expect(bad, isEmpty,
        reason: 'english grid issues: ${bad.take(20).join(' ; ')}');
  }
}

void _verify() {
  final data =
      jsonDecode(File('test/data.json').readAsStringSync()) as Map<String, dynamic>;
  final games = <String, ConjugTables>{};
  for (final l in ['fr', 'en', 'es', 'de', 'it', 'pt', 'pl', 'cs', 'ro']) {
    final d = data[l] as Map<String, dynamic>;
    games[l] = ConjugTables.from(l, d['tpl'] as String, d['verbs'] as String,
        d['defs'] as String, d['vsrc'] as String);
  }
  int ok = 0;
  void expect_(bool cond, String label) {
    // fail() makes the suite fail : a FAILURE must never go unnoticed.
    if (!cond) fail(label);
    ok++;
  }

  String? cell(String l, String v, String moodName, String tenseName, int i,
      {bool clit = false}) {
    for (final m in games[l]!.render(v, clitic: clit)) {
      if (m.name != moodName) continue;
      for (final t in m.tenses) {
        if (t.name == tenseName) return i < t.val.length ? t.val[i] : null;
      }
    }
    return null;
  }

  // FR
  final pcFr = cell('fr', 'aimer', 'Indicatif', 'passé composé', 0);
  expect_(pcFr == 'ai aimé', 'fr aimer PC (got: $pcFr)');
  // the participle stays invariable with avoir in every compound tense
  final pcFr4 = cell('fr', 'aimer', 'Indicatif', 'passé composé', 3);
  expect_(pcFr4 == 'avons aimé', 'fr aimer PC nous (got: $pcFr4)');
  final etrePc4 = cell('fr', 'aller', 'Indicatif', 'passé composé', 3);
  expect_(etrePc4 == 'sommes allés (allées)',
      'fr aller PC nous agrees (got: $etrePc4)');
  final avoirPc4 = cell('fr', 'avoir', 'Indicatif', 'passé composé', 3);
  expect_(avoirPc4 == 'avons eu', 'fr avoir PC nous (got: $avoirPc4)');
  final etrePc = cell('fr', 'être', 'Indicatif', 'passé composé', 3);
  expect_(etrePc == 'avons été', 'fr être PC nous (got: $etrePc)');
  expect_(cell('fr', 'aimer', 'Indicatif', 'présent', 0) == 'aime',
      'fr aimer présent');
  expect_(
      games['fr']!.header('aimer')['auxiliaire'] == 'avoir', 'fr aux avoir');
  expect_(games['fr']!.definition('aimer').isNotEmpty, 'fr def aimer');
  final cl = cell('fr', 'laver', 'Indicatif', 'présent', 0, clit: true);
  expect_(cl == 'me lave', 'fr se laver présent (got: $cl)');
  // defective verbs: an empty participle yields an empty cell, never a
  // trailing space after the auxiliary
  final chInf = cell('fr', 'chaloir', 'Infinitif', 'passé', 0);
  expect_(chInf == '', 'fr chaloir infinitif passé vide (got: "$chInf")');
  expect_(
      cell('fr', 'éclore', 'Indicatif', 'passé composé', 0) ==
          'suis éclos (éclose)',
      'fr éclore passé composé');
  expect_(
      games['fr']!.header('aller')['auxiliaire'] == 'être', 'fr aller être');

  // EN
  final g = games['en']!.englishGrid('understand');
  expect_(g.length == 7, 'en grid 7 (${g.length})');
  final row = g.firstWhere((x) => x['verbe'] == 'understand');
  expect_(row['preterit'] == 'understood' && row['pp'] == 'understood',
      'en understand (got: ${row['preterit']}/${row['pp']})');
  // double -ed (US) / -t (GB) forms and a cleaned lexicon
  final gb = games['en']!
      .englishGrid('burn')
      .firstWhere((x) => x['verbe'] == 'burn', orElse: () => {});
  expect_(gb['preterit'] == 'burned (US) · burnt (GB)' &&
      gb['pp'] == 'burned (US) · burnt (GB)',
      'en burn (got: ${gb['preterit']}/${gb['pp']})');
  final sp = games['en']!
      .englishGrid('spell')
      .firstWhere((x) => x['verbe'] == 'spell', orElse: () => {});
  expect_(sp['pp'] == 'spelled (US) · spelt (GB)', 'en spell (got: ${sp['pp']})');
  final kn = games['en']!
      .englishGrid('kneel')
      .firstWhere((x) => x['verbe'] == 'kneel', orElse: () => {});
  expect_(kn['pp'] == 'kneeled (US) · knelt (GB)', 'en kneel (got: ${kn['pp']})');
  expect_(!games['en']!.set.verbs.any((v) => v.contains('-')),
      'en no verb with a hyphen');
  expect_(games['en']!.set.verbs.toSet().length == games['en']!.set.verbs.length,
      'en no duplicate');
  final longest = games['en']!.set.verbs
      .firstWhere((v) => v.length > 20, orElse: () => '.');
  expect_(longest == '.', 'en no verb longer than 20 letters ($longest)');

  // ES
  expect_(cell('es', 'amar', 'Indicativo', 'presente', 0) == 'amo', 'es amo');
  expect_(
      games['es']!.header('amar')['auxiliaire'] == 'haber' &&
          games['es']!.header('amar')['groupe'] == '1ª',
      'es haber 1ª');
  expect_(games['es']!.header('freír')['groupe'] == '3ª',
      'es freir 3ª (got: ${games['es']!.header('freír')['groupe']})');
  final pc = cell('es', 'amar', 'Indicativo', 'pretérito perfecto compuesto', 0);
  expect_(pc == 'he amado', 'es he amado (got: $pc)');
  final lvl = cell('es', 'alegrarse', 'Indicativo', 'presente', 0);
  expect_(lvl == 'me alegro', 'es me levanto (got: $lvl)');
  // the gerund keeps the stem
  expect_(
      cell('es', 'llegar', 'Participio', 'presente', 0) == 'llegando',
      'es gerundio llegar');
  expect_(
      cell('es', 'dormir', 'Participio', 'presente', 0) == 'durmiendo',
      'es gerundio dormir');
  expect_(
      cell('es', 'ser', 'Participio', 'presente', 0) == 'siendo',
      'es gerundio ser');
  // pronominal gerund: written accent on the suffix + attached clitic
  expect_(
      cell('es', 'alegrarse', 'Participio', 'presente', 0) == 'alegrándose',
      'es gerundio alegrarse');
  expect_(
      cell('es', 'teñir', 'Participio', 'presente', 0) == 'tiñendo',
      'es gerundio teñir (endo after ñ)');
  // the pronominal imperative the template left empty is derived
  final impTu = cell('es', 'alegrarse', 'Imperativo', 'presente', 0);
  expect_(impTu == 'alégrate', 'es alégrate (got: $impTu)');
  expect_(
      cell('es', 'alegrarse', 'Imperativo', 'presente', 1) == 'alegrémonos' &&
          cell('es', 'alegrarse', 'Imperativo', 'presente', 2) == 'alegraos' &&
          cell('es', 'alegrarse', 'Imperativo', 'presente', 3) == 'alégrese' &&
          cell('es', 'alegrarse', 'Imperativo', 'presente', 4) == 'alégrense',
      'es alegrarse imperative persons');
  expect_(
      cell('es', 'dignarse', 'Imperativo', 'presente', 0) == 'dígnate' &&
          cell('es', 'iluminarse', 'Imperativo', 'presente', 0) == 'ilumínate',
      'es dignarse/iluminarse tú');
  // the infinitivo compuesto carries haber itself (+ the clitic)
  expect_(
      cell('es', 'amar', 'Infinitivo', 'compuesto', 0) == 'haber amado' &&
          cell('es', 'ser', 'Infinitivo', 'compuesto', 0) == 'haber sido',
      'es compuesto haber');
  expect_(
      cell('es', 'alegrarse', 'Infinitivo', 'compuesto', 0) ==
          'haberse alegrado',
      'es compuesto pronominal');
  expect_(
      cell('es', 'chingarle', 'Infinitivo', 'compuesto', 0) ==
          'haberle chingado' &&
          cell('es', 'chingarle', 'Indicativo', 'pretérito perfecto compuesto', 0) == 'le he chingado',
      'es chingarle compounds');
  expect_(
      cell('es', 'freírsela', 'Infinitivo', 'compuesto', 0) ==
          'habérsela freído' &&
          cell('es', 'freírsela', 'Indicativo', 'pretérito perfecto compuesto', 0) == 'me la he freído' &&
          cell('es', 'freírsela', 'Indicativo', 'pretérito perfecto compuesto', 4) == 'os la habéis freído',
      'es freírsela compounds');

  // IT
  expect_(cell('it', 'capire', 'Indicativo', 'presente', 1) == 'capisci',
      'it capisci');
  expect_(
      games['it']!.header('capire')['groupe'] == '3ª' &&
          games['it']!.header('venire')['auxiliaire'] == 'essere',
      'it venire essere 3ª');
  final pnIt = cell('it', 'venire', 'Indicativo', 'passato prossimo', 0);
  expect_(pnIt == 'sono venuto', 'it sono venuto (got: $pnIt)');
  // whole-form fields keep every person, no stem glued in front
  expect_(
      cell('it', 'avere', 'Indicativo', 'presente', 1) == 'hai' &&
          cell('it', 'avere', 'Indicativo', 'presente', 5) == 'hanno',
      'it avere present');
  expect_(
      cell('it', 'parlare', 'Indicativo', 'passato prossimo', 3) ==
          'abbiamo parlato',
      'it parlare passato prossimo noi');
  expect_(
      cell('it', 'essere', 'Indicativo', 'presente', 1) == 'sei',
      'it essere present');
  expect_(cell('it', 'bere', 'Indicativo', 'presente', 1) == 'bevi',
      'it bere present');
  // no dictionary-style stress marks on non-final syllables
  final vz = cell('it', 'viziare', 'Indicativo', 'presente', 0);
  expect_(vz == 'vizio', 'it viziare vizio (got: $vz)');
  final sc = cell('it', 'scomparire', 'Indicativo', 'presente', 0);
  expect_(sc == 'scompaio', 'it scomparire scompaio (got: $sc)');
  // plural agreement with essere in compound tenses
  final scPp = cell('it', 'scomparire', 'Indicativo', 'passato prossimo', 3);
  expect_(scPp == 'siamo scomparsi',
      'it scomparire pp noi plural (got: $scPp)');
  // the clitic compounds of the pronominal verbs
  expect_(
      cell('it', 'lavarsi', 'Indicativo', 'passato prossimo', 0) == 'mi sono lavato' &&
          cell('it', 'lavarsi', 'Indicativo', 'passato prossimo', 3) == 'ci siamo lavati',
      'it lavarsi compounds');
  expect_(
      cell('it', 'andarsene', 'Indicativo', 'passato prossimo', 0) == 'me ne sono andato' &&
          cell('it', 'andarsene', 'Indicativo', 'passato prossimo', 3) == 'ce ne siamo andati',
      'it andarsene compounds');
  expect_(
      cell('it', 'cavarsela', 'Indicativo', 'passato prossimo', 0) == 'me la sono cavata' &&
          cell('it', 'cavarsela', 'Indicativo', 'passato prossimo', 3) == 'ce la siamo cavate',
      'it cavarsela compounds');
  expect_(
      cell('it', 'fargliela', 'Indicativo', 'passato prossimo', 0) == 'gliel\u2019ho fatta',
      'it fargliela compound (got: ${cell('it', 'fargliela', 'Indicativo', 'passato prossimo', 0)})');
  // the passato infinitive carries the auxiliary infinitive
  expect_(
      cell('it', 'parlare', 'Infinito', 'passato', 0) == 'avere parlato' &&
          cell('it', 'venire', 'Infinito', 'passato', 0) == 'essere venuto',
      'it infinito passato');
  expect_(
      cell('it', 'lavarsi', 'Infinito', 'passato', 0) == 'essersi lavato' &&
          cell('it', 'cavarsela', 'Infinito', 'passato', 0) == 'essersela cavata' &&
          cell('it', 'fargliela', 'Infinito', 'passato', 0) == 'avergliela fatta',
      'it infinito passato clitic');
  // the participles the generator left empty
  expect_(
      cell('it', 'volvere', 'Participio', 'passato', 0) == 'volto' &&
          cell('it', 'volvere', 'Indicativo', 'passato prossimo', 3) == 'abbiamo volto',
      'it volvere participle');
  expect_(
      cell('it', 'stridere', 'Participio', 'passato', 0) == 'striso' &&
          cell('it', 'esimersi', 'Participio', 'passato', 0) == 'esimo',
      'it participle overrides');

  // PT
  final pnPt =
      cell('pt', 'falar', 'Indicativo', 'pretérito perfeito composto', 0);
  expect_(pnPt == 'tenho falado', 'pt tenho falado (got: $pnPt)');
  expect_(
      games['pt']!.header('falar')['auxiliaire'] == 'ter' &&
          games['pt']!.header('falar')['groupe'] == '1ª',
      'pt ter 1ª');
  expect_(
      cell('pt', 'ser', 'Indicativo', 'presente', 1) == 'és' &&
          cell('pt', 'ser', 'Indicativo', 'presente', 5) == 'são',
      'pt ser present');
  expect_(
      cell('pt', 'dormir', 'Indicativo', 'presente', 1) == 'dormes' &&
          cell('pt', 'dormir', 'Conjuntivo', 'presente', 1) == 'durmas',
      'pt dormir stem change');
  expect_(cell('pt', 'haver', 'Indicativo', 'presente', 1) == 'hás',
      'pt haver present');
  // você/vocês imperative follows the present subjunctive
  expect_(
      cell('pt', 'tocar', 'Imperativo', 'presente', 1) == 'toque' &&
          cell('pt', 'tocar', 'Imperativo', 'presente', 4) == 'toquem',
      'pt tocar imperative voce/voces');
  expect_(
      cell('pt', 'ir', 'Imperativo', 'presente', 1) == 'vá' &&
          cell('pt', 'ir', 'Imperativo', 'presente', 4) == 'vão',
      'pt ir imperative');
  // the infinitivo composto carries ter itself
  expect_(
      cell('pt', 'falar', 'Infinitivo', 'composto', 0) == 'ter falado' &&
          cell('pt', 'ser', 'Infinitivo', 'composto', 0) == 'ter sido',
      'pt composto ter');
  expect_(games['pt']!.definition('falar').isNotEmpty, 'pt def falar');

  // DE
  final pnDe = cell('de', 'verstehen', 'Indikativ', 'Perfekt', 2);
  expect_(pnDe == 'hat verstanden', 'de hat verstanden (got: $pnDe)');
  expect_(
      games['de']!.header('verstehen')['auxiliaire'] == 'haben' &&
          !games['de']!.header('verstehen').containsKey('groupe'),
      'de haben ohne Gruppe');
  final pnDe2 = cell('de', 'bringen', 'Indikativ', 'Perfekt', 2);
  expect_(pnDe2 == 'hat gebracht', 'de hat gebracht (got: $pnDe2)');
  expect_(cell('de', 'sein', 'Indikativ', 'Präsens', 0) == 'bin', 'de ich bin');
  expect_(games['de']!.definition('verstehen').isNotEmpty, 'de def verstehen');
  // the Konjunktiv II is the "wuerde" periphrasis, never a copy of Futur I
  expect_(
      cell('de', 'sprechen', 'Konjunktiv II', 'Präsens', 1) ==
          'würdest sprechen',
      'de sprechen Konjunktiv II');
  // the old 2sg of the Präteritum gives way to the modern forms
  expect_(
      cell('de', 'lesen', 'Indikativ', 'Präteritum', 1) == 'last' &&
          cell('de', 'essen', 'Indikativ', 'Präteritum', 1) == 'aßt',
      'de lesen/essen modern 2sg');

  // FR: "été" fills the four cells of the participle row
  expect_(
      cell('fr', 'être', 'Participe', 'passé', 0) == 'été' &&
          cell('fr', 'être', 'Participe', 'passé', 1) == 'été' &&
          cell('fr', 'être', 'Participe', 'passé', 3) == 'été',
      'fr être participe invariable');

  // Lot 101 : the imperative of cogliere/togliere and the imperfect of
  // trazer lost the whole-form markers of their templates
  expect_(
      cell('it', 'cogliere', 'Imperativo', 'presente', 0) == 'cogli' &&
          cell('it', 'cogliere', 'Imperativo', 'presente', 1) == 'cogliamo' &&
          cell('it', 'cogliere', 'Imperativo', 'presente', 2) == 'cogliete' &&
          cell('it', 'cogliere', 'Imperativo', 'presente', 3) == 'colga' &&
          cell('it', 'cogliere', 'Imperativo', 'presente', 4) == 'colgano',
      'it cogliere imperative');
  expect_(
      cell('it', 'togliere', 'Imperativo', 'presente', 0) == 'togli' &&
          cell('it', 'togliere', 'Imperativo', 'presente', 1) == 'togliamo' &&
          cell('it', 'togliere', 'Imperativo', 'presente', 2) == 'togliete' &&
          cell('it', 'togliere', 'Imperativo', 'presente', 3) == 'tolga' &&
          cell('it', 'togliere', 'Imperativo', 'presente', 4) == 'tolgano',
      'it togliere imperative');
  expect_(
      cell('pt', 'trazer', 'Indicativo', 'pretérito imperfeito', 0) ==
              'trazia' &&
          cell('pt', 'trazer', 'Indicativo', 'pretérito imperfeito', 3) ==
              'trazíamos' &&
          cell('pt', 'trazer', 'Indicativo', 'pretérito imperfeito', 5) ==
              'traziam',
      'pt trazer imperfeito');

  // the archaic des/den of dar read with the modern spelling, dé stays
  expect_(
      cell('es', 'dar', 'Subjuntivo', 'presente', 0) == 'dé' &&
          cell('es', 'dar', 'Subjuntivo', 'presente', 1) == 'des' &&
          cell('es', 'dar', 'Subjuntivo', 'presente', 5) == 'den' &&
          cell('es', 'dar', 'Imperativo', 'presente', 3) == 'dé' &&
          cell('es', 'dar', 'Imperativo', 'presente', 4) == 'den',
      'es dar des/den with dé kept');
  expect_(
      cell('es', 'dar de mamar', 'Subjuntivo', 'presente', 1) ==
          'des de mamar',
      'es dar de mamar des');
  // estar and prever keep their accented forms ( anti-regression )
  expect_(
      cell('es', 'estar', 'Subjuntivo', 'presente', 1) == 'estés' &&
          cell('es', 'estar', 'Subjuntivo', 'presente', 5) == 'estén' &&
          cell('es', 'prever', 'Indicativo', 'presente', 1) == 'prevés' &&
          cell('es', 'entrever', 'Indicativo', 'presente', 1) == 'entrevés',
      'es estar/prever intact');

  // the diaeresis : descollar conjugates on cue ( descüello was a typo
  // of the source ), degollar keeps it ( degüello ), -guar verbs write
  // u before a/o and ü before e/é/i
  expect_(
      cell('es', 'descollar', 'Indicativo', 'presente', 0) == 'descuello' &&
          cell('es', 'descollar', 'Subjuntivo', 'presente', 0) ==
              'descuelle' &&
          cell('es', 'descollar', 'Imperativo', 'presente', 4) ==
              'descuellen',
      'es descollar descue');
  expect_(
      cell('es', 'degollar', 'Indicativo', 'presente', 0) == 'degüello' &&
          cell('es', 'degollar', 'Subjuntivo', 'presente', 0) == 'degüelle',
      'es degollar degüe');
  expect_(
      cell('es', 'aguar', 'Indicativo', 'presente', 0) == 'aguo' &&
          cell('es', 'aguar', 'Indicativo', 'presente', 2) == 'agua' &&
          cell('es', 'aguar', 'Imperativo', 'presente', 0) == 'agua' &&
          cell('es', 'aguar', 'Subjuntivo', 'presente', 0) == 'agüe' &&
          cell('es', 'aguar', 'Subjuntivo', 'presente', 4) == 'agüéis' &&
          cell('es', 'aguar', 'Indicativo', 'pretérito perfecto simple', 0) ==
              'agüé',
      'es aguar u and ü kept apart');

  // the duplicate spellings of the databases are dropped, the modern
  // verbs stay
  expect_(
      !games['fr']!.set.verbs.contains('prætendre') &&
          games['fr']!.set.verbs.contains('prétendre') &&
          !games['pt']!.set.verbs.contains('agüentar') &&
          !games['pt']!.set.verbs.contains('agùentar') &&
          games['pt']!.set.verbs.contains('aguentar') &&
          !games['es']!.set.verbs.contains('almorçar') &&
          !games['es']!.set.verbs.contains('çabullir') &&
          games['es']!.set.verbs.contains('almorzar') &&
          games['es']!.set.verbs.contains('zabullir'),
      'duplicates dropped');

  // the Czech data wrote the caron of těžknout with a breve : the
  // engine fixes the letter at load
  expect_(cell('cs', 'těžknout', 'Oznamovací způsob', 'přítomný', 0) ==
      'těžknu', 'cs těžknout caron');

  // counts
  final counts = {
    'fr': 8467,
    'en': 17147,
    'es': 8721,
    'de': 4117,
    'it': 11968,
    'pt': 5809,
    'pl': 9049,
    'cs': 4134,
    'ro': 6640
  };
  for (final e in counts.entries) {
    expect_(games[e.key]!.set.verbs.length == e.value,
        '${e.key}: ${games[e.key]!.set.verbs.length} verbs (expected ${e.value})');
  }

  // source of each verb : 'w' Wiktionary, 'g' project generator
  expect_(games['fr']!.verbSource('être') == 'g', 'fr être generator');
  expect_(games['fr']!.verbSource('refaire') == 'w', 'fr refaire wiktionary');
  expect_(games['en']!.verbSource('be') == 'g', 'en be generator');
  expect_(games['es']!.verbSource('haber') == 'g', 'es haber generator');
  expect_(games['it']!.verbSource('essere') == 'g', 'it essere generator');
  expect_(games['pt']!.verbSource('ser') == 'g', 'pt ser generator');
  expect_(games['de']!.verbSource('machen') == 'g', 'de machen generator');
  expect_(games['pl']!.verbSource('być') == 'w', 'pl być wiktionary');

  // Polish and Czech : forms computed by the engines
  expect_(cell('pl', 'pracować', 'Tryb oznajmujący', 'czas teraźniejszy', 1) == 'pracujesz',
      'pl pracujesz');
  expect_(cell('pl', 'pracować', 'Tryb oznajmujący', 'czas przyszły', 0) == 'będę pracować',
      'pl będę pracować');
  expect_(cell('pl', 'pracować', 'Tryb oznajmujący', 'czas przeszły', 4) == 'pracował' &&
      cell('pl', 'pracować', 'Tryb oznajmujący', 'czas przeszły', 11) == 'pracowali' &&
      cell('pl', 'pracować', 'Tryb oznajmujący', 'czas przeszły', 12) == 'pracowały',
      'pl past pracować');
  expect_(cell('pl', 'pracować', 'Tryb rozkazujący', 'czas teraźniejszy', 1) == 'pracujmy' &&
      cell('pl', 'pracować', 'Tryb rozkazujący', 'czas teraźniejszy', 2) == 'pracujcie',
      'pl imperative pracować');
  expect_(cell('pl', 'być', 'Tryb oznajmujący', 'czas teraźniejszy', 5) == 'są', 'pl są');
  expect_(cell('pl', 'iść', 'Tryb oznajmujący', 'czas przeszły', 4) == 'szedł' &&
      cell('pl', 'iść', 'Tryb oznajmujący', 'czas przeszły', 5) == 'szła', 'pl past iść');
  expect_(cell('cs', 'dělat', 'Oznamovací způsob', 'přítomný', 1) == 'děláš',
      'cs děláš');
  expect_(cell('cs', 'dělat', 'Oznamovací způsob', 'minulý', 0) == 'dělal jsem',
      'cs past dělat');
  expect_(cell('cs', 'dělat', 'Podmiňovací způsob', 'přítomný', 0) == 'dělal bych',
      'cs conditional dělat');
  expect_(cell('cs', 'být', 'Oznamovací způsob', 'přítomný', 5) == 'jsou', 'cs jsou');
  expect_(
      cell('cs', 'psát', 'Oznamovací způsob', 'minulý', 1) == 'psala jsem' &&
          cell('cs', 'psát', 'Podmiňovací způsob', 'přítomný', 1) ==
              'psala bych',
      'cs feminine past psát (got: ' +
          cell('cs', 'psát', 'Oznamovací způsob', 'minulý', 1).toString() +
          ' / ' +
          cell('cs', 'psát', 'Podmiňovací způsob', 'přítomný', 1).toString() +
          ')');
  // exceptional verbs (verbatim forms from the Wiktionary)
  expect_(cell('pl', 'zobaczyć', 'Tryb oznajmujący', 'czas przyszły', 0) == 'zobaczę' &&
      cell('pl', 'zobaczyć', 'Tryb oznajmujący', 'czas przeszły', 5) == 'zobaczyła',
      'pl zobaczyć');
  expect_(cell('pl', 'zobaczyć', 'Tryb przypuszczający', 'czas przeszły', 0) == 'zobaczyłbym',
      'pl conditional zobaczyć');
  expect_(cell('pl', 'wziąć', 'Tryb oznajmujący', 'czas przeszły', 4) == 'wziął' &&
      cell('pl', 'wziąć', 'Tryb przypuszczający', 'czas przeszły', 7) == 'wzięlibyśmy',
      'pl wziąć');
  expect_(cell('cs', 'muset', 'Oznamovací způsob', 'přítomný', 0) == 'musím' &&
      cell('cs', 'muset', 'Oznamovací způsob', 'minulý', 4) == 'musel',
      'cs muset');
  expect_(games['pl']!.definition('pracować').isNotEmpty, 'pl def pracować');
  expect_(games['cs']!.definition('dělat').isNotEmpty, 'cs def dělat');
  // native definitions of the monolingual Wiktionaries : default label
  expect_(
      games['pl']!.definition('pracować').first.label == 'pl. Wiktionary',
      'pl def pracowany native');
  expect_(
      games['cs']!.definition('dělat').first.label == 'cs. Wiktionary',
      'cs def dělat native');
  expect_(
      games['ro']!.definition('lucra').first.label == 'ro. Wiktionary',
      'ro def lucra native');

  // Romanian : verbatim forms from the Wiktionary, compounds computed
  expect_(cell('ro', 'lucra', 'Indicativ', 'prezent', 0) == 'lucrez',
      'ro lucrez');
  expect_(cell('ro', 'lucra', 'Indicativ', 'perfect compus', 0) == 'am lucrat',
      'ro am lucrat');
  expect_(cell('ro', 'lucra', 'Indicativ', 'viitor simplu', 0) == 'voi lucra',
      'ro voi lucra');
  expect_(
      cell('ro', 'lucra', 'Condițional prezent', '—', 0) == 'aș lucra',
      'ro aș lucra');
  expect_(cell('ro', 'fi', 'Indicativ', 'prezent', 0) == 'sunt', 'ro fi sunt');
  expect_(
      games['ro']!.header('lucra')['auxiliaire'] == 'a avea' &&
          games['ro']!.header('lucra')['groupe'] == 'I' &&
          games['ro']!.header('vedea')['groupe'] == 'a II-a' &&
          games['ro']!.header('merge')['groupe'] == 'a III-a' &&
          games['ro']!.header('hotărî')['groupe'] == 'a IV-a',
      'ro grupurile conjugarii');
  expect_(
      games['ro']!.set.defs.containsKey('lucra') &&
          games['ro']!.definition('lucra').isNotEmpty,
      'ro def lucra');
  for (final e in {
    'fr': 1509,
    'en': 15504,
    'es': 3510,
    'de': 3837,
    'it': 11489,
    'pt': 5325
  }.entries) {
    final w = games[e.key]!
        .set
        .verbs
        .where((v) => games[e.key]!.verbSource(v) == 'w')
        .length;
    expect_(w == e.value, '$e.key: $w wiktionary verbs (expected ${e.value})');
  }
  // 0 missing definition in every language : verbs without a definition
  // were filled from the monolingual Wiktionaries ( fr, en, es, pl, cs )
  // or, failing that, from the English gloss of the English Wiktionary ;
  // the 60 words that no Wiktionary defines as a verb ( hygiene,
  // datagram, turbate, twilly, indigest in English... ) were removed.
  // Polish : 10 stubs of the pl. Wiktionary carry a tag but no text
  // ( stawić, zbić, dobiegać... ) ; lot 106 left them out of the
  // payload, the workshop keeps them for a future fill.
  for (final e in {
    'fr': 0,
    'en': 0,
    'es': 0,
    'de': 0,
    'it': 0,
    'pt': 0,
    'pl': 10,
    'cs': 0,
    'ro': 0
  }.entries) {
    final missing = games[e.key]!
        .set
        .verbs
        .where((v) => !games[e.key]!.set.defs.containsKey(v))
        .length;
    expect_(missing == e.value,
        '${e.key}: $missing missing defs (expected ${e.value})');
  }

  // suggestions
  expect_(
      games['fr']!.set.suggest('aim').contains('aimer'), 'fr suggestions');

  // lot 102 : the English lexicon audit. The corpus check ( the word
  // is frequent in OpenSubtitles but none of its inflected forms
  // is ) removed the nouns and adjectives the old extraction kept ;
  // the obsolete spellings ( joyn, preferr, acknowledg... ) go when
  // the modern entry is in the list. The rare genuine verbs and the
  // archaic ones stay.
  final lie = games['en']!
      .englishGrid('lie')
      .firstWhere((x) => x['verbe'] == 'lie');
  expect_(lie['preterit'] == 'lay/lied' && lie['pp'] == 'lain/lied',
      'en lie lay/lied lain/lied (got: ${lie['preterit']}/${lie['pp']})');
  expect_(
      !games['en']!.set.verbs.contains('lifeboat') &&
          !games['en']!.set.verbs.contains('they') &&
          !games['en']!.set.verbs.contains('about') &&
          !games['en']!.set.verbs.contains('liek') &&
          !games['en']!.set.verbs.contains('preferre') &&
          !games['en']!.set.verbs.contains('preferr') &&
          !games['en']!.set.verbs.contains('acknowledg') &&
          !games['en']!.set.verbs.contains('joyn'),
      'en non-verbs and obsolete spellings dropped');
  expect_(
      games['en']!.set.verbs.contains('acknowledge') &&
          games['en']!.set.verbs.contains('join') &&
          games['en']!.set.verbs.contains('recommend') &&
          games['en']!.set.verbs.contains('thou') &&
          games['en']!.set.verbs.contains('keck') &&
          games['en']!.set.verbs.contains('mardle') &&
          games['en']!.set.verbs.contains('swike') &&
          games['en']!.set.verbs.contains('must'),
      'en modern twins and archaic verbs kept');
  expect_(
      games['en']!.set.verbs.contains('resum') &&
          games['en']!.set.verbs.contains('defin') &&
          games['en']!.set.verbs.contains('adulter') &&
          games['en']!.set.verbs.contains('entwin'),
      'en rare genuine verbs kept');
  expect_(
      !games['de']!.set.verbs.contains('crèmen') &&
          !games['de']!.set.verbs.contains('apérölen') &&
          games['de']!.set.verbs.contains('machen'),
      'de duplicates dropped');

  // lot 103 : the old spellings of every database. The definitions
  // that mark the entry as an obsolete, archaic, dated, nonstandard
  // or misspelled form of another word are blocked at load ; the
  // modern spelling stays. The standard verbs whose definition kept
  // only a variant sense ( en rain, dose, loose, peak, hurdle, keel,
  // rook, clout ; de stutzen ) stay : their definitions need a fix
  // in the workshop, not a removal.
  expect_(
      !games['en']!.set.verbs.contains('beholde') &&
          !games['en']!.set.verbs.contains('chuse') &&
          !games['en']!.set.verbs.contains('shew') &&
          !games['en']!.set.verbs.contains('supercede') &&
          !games['en']!.set.verbs.contains('teeth') &&
          !games['en']!.set.verbs.contains('judg') &&
          !games['en']!.set.verbs.contains('imagin') &&
          !games['en']!.set.verbs.contains('examin'),
      'en old spellings dropped');
  expect_(
      games['en']!.set.verbs.contains('behold') &&
          games['en']!.set.verbs.contains('choose') &&
          games['en']!.set.verbs.contains('show') &&
          games['en']!.set.verbs.contains('judge') &&
          games['en']!.set.verbs.contains('imagine') &&
          games['en']!.set.verbs.contains('examine') &&
          games['en']!.set.verbs.contains('rain') &&
          games['en']!.set.verbs.contains('dose') &&
          games['en']!.set.verbs.contains('loose') &&
          games['en']!.set.verbs.contains('peak'),
      'en modern spellings kept');
  expect_(
      !games['fr']!.set.verbs.contains('doubter') &&
          !games['fr']!.set.verbs.contains('déjeûner') &&
          !games['fr']!.set.verbs.contains('oevrer') &&
          !games['fr']!.set.verbs.contains('sursoir') &&
          games['fr']!.set.verbs.contains('douter') &&
          games['fr']!.set.verbs.contains('déjeuner') &&
          games['fr']!.set.verbs.contains('oeuvrer') &&
          games['fr']!.set.verbs.contains('surseoir'),
      'fr old spellings dropped, modern kept');
  expect_(
      !games['es']!.set.verbs.contains('bolver') &&
          !games['es']!.set.verbs.contains('captivar') &&
          games['es']!.set.verbs.contains('volver') &&
          games['es']!.set.verbs.contains('cautivar'),
      'es old spellings dropped, modern kept');
  expect_(
      !games['it']!.set.verbs.contains('havere') &&
          games['it']!.set.verbs.contains('avere'),
      'it old spellings dropped, modern kept');
  expect_(
      !games['pt']!.set.verbs.contains('durmir') &&
          !games['pt']!.set.verbs.contains('analizar') &&
          games['pt']!.set.verbs.contains('dormir') &&
          games['pt']!.set.verbs.contains('analisar'),
      'pt old spellings dropped, modern kept');
  expect_(
      !games['de']!.set.verbs.contains('beurtheilen') &&
          games['de']!.set.verbs.contains('beurteilen') &&
          games['de']!.set.verbs.contains('stutzen'),
      'de old spellings dropped, modern and stutzen kept');
  expect_(
      !games['pl']!.set.verbs.contains('lubieć') &&
          games['pl']!.set.verbs.contains('lubić') &&
          !games['ro']!.set.verbs.contains('sii') &&
          games['ro']!.set.verbs.contains('fi'),
      'pl and ro old spellings dropped, modern kept');
  // lot 104 : the "alternative form of" variants flagged by the
  // definitions were sorted by corpus frequency ( OpenSubtitles
  // 2018 ) ; the ones with zero frequency lose their place to the
  // modern twin, the living variants stay
  expect_(
      !games['fr']!.set.verbs.contains('subtendre') &&
          games['fr']!.set.verbs.contains('sous-tendre') &&
          !games['en']!.set.verbs.contains('stymy') &&
          games['en']!.set.verbs.contains('stymie') &&
          !games['it']!.set.verbs.contains('iudicare') &&
          games['it']!.set.verbs.contains('giudicare') &&
          !games['pt']!.set.verbs.contains('startar') &&
          games['pt']!.set.verbs.contains('estartar') &&
          games['pt']!.set.verbs.contains('resbalar') &&
          !games['ro']!.set.verbs.contains('micșura') &&
          games['ro']!.set.verbs.contains('micșora'),
      'dead variants dropped, living variants kept');
  // lot 105 : the dead-spelling markers the first audit missed (
  // Portuguese pre-reform spellings, "disused", "formerly standard",
  // "pre-1936", "Old Italian", "Early Modern" ), plus the corpus
  // sort of the leftover "rare/uncommon/regional form of" variants ;
  // the living ones ( "transplantar", "contentarsi", "dialog" )
  // stay, and the modern twins replace the dead spellings
  expect_(
      !games['pt']!.set.verbs.contains('crear') &&
          games['pt']!.set.verbs.contains('criar') &&
          !games['pt']!.set.verbs.contains('precindir') &&
          games['pt']!.set.verbs.contains('prescindir') &&
          games['pt']!.set.verbs.contains('sobrestimar') &&
          !games['es']!.set.verbs.contains('embabucar') &&
          games['es']!.set.verbs.contains('embaucar') &&
          games['es']!.set.verbs.contains('transplantar') &&
          !games['it']!.set.verbs.contains('occidere') &&
          games['it']!.set.verbs.contains('uccidere') &&
          !games['de']!.set.verbs.contains('plazieren') &&
          games['de']!.set.verbs.contains('platzieren') &&
          !games['pl']!.set.verbs.contains('foljować') &&
          games['pl']!.set.verbs.contains('foliować') &&
          !games['en']!.set.verbs.contains('clowd') &&
          games['en']!.set.verbs.contains('cloud') &&
          games['en']!.set.verbs.contains('rain'),
      'dead spellings dropped, modern twins and living variants kept');
  print('TESTS OK: $ok');
}
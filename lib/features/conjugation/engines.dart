/* The six conjugation engines, faithful port of the JavaScript engines
   of the project ( .js files under web/js/conjugaison ): french,
   english, spanish, german, italian, portuguese. Data of the
   home-made generator, SPDX-License-Identifier: MIT. */
import 'dart:math' as math;

import 'package:lestang_outils/features/conjugation/core.dart';

/* ------------------------------------------------------------------set */

class ConjSet {
  final List<Map<String, dynamic>> tpls;
  final List<String> verbs;
  final Map<String, int> tplOf;
  final Map<String, String> stemOf; // pt, it, de: the encoded stem
  final Map<String, List<String>> parts; // de: stem, pp, aux, sep
  final List<String> folds;
  final Map<String, String> defs;
  /* the two pools of the random draw, read from the definitions and
     sources tables of the database of the language; empty when the
     engine builds from the transport strings alone ( the tests ) */
  final List<String> historic;
  final List<String> defined;
  ConjSet(this.tpls, this.verbs, this.tplOf, this.stemOf, this.parts,
      this.folds, this.defs,
      {this.historic = const [], this.defined = const []});

  static List<String> _field(String s) => s.split(',');

  /// Decodes the compact strings. The languages with an encoded stem
  /// ( portuguese, italian, german ) carry "verb:stem[:pp[:aux[:sep]]]".
  factory ConjSet.from(String tplStr, String verbsStr, String defsStr,
      {bool stems = false, Set<String> blocked = const {},
      List<String> historic = const [],
      List<String> defined = const []}) {
    final tpls = <Map<String, dynamic>>[];
    for (final l in tplStr.split('\n')) {
      if (l.isEmpty) continue;
      final c = l.split(';');
      final chunks = c[0].split(':');
      tpls.add({
        'nom': c[0],
        'suffixe': chunks.length > 1 ? chunks[1] : c[0],
        'champs': c.sublist(1).map(_field).toList(),
      });
    }
    final verbs = <String>[], tplOf = <String, int>{}, folds = <String>[];
    final stemOf = <String, String>{};
    final parts = <String, List<String>>{};
    var gi = 0;
    for (final grp in verbsStr.split('\n')) {
      for (final v in grp.split(',')) {
        if (v.isEmpty) continue;
        if (blocked.isNotEmpty &&
            blocked.contains(stems ? v.split(':')[0] : v)) {
          continue;
        }
        if (stems) {
          final c = v.split(':');
          tplOf[c[0]] = gi;
          stemOf[c[0]] = c.length > 1 ? c[1] : '';
          parts[c[0]] = c;
          verbs.add(c[0]);
          folds.add(conjNormalize(c[0]));
        } else {
          tplOf[v] = gi;
          verbs.add(v);
          folds.add(conjNormalize(v));
        }
      }
      gi++;
    }
    final defs = <String, String>{};
    for (final p in defsStr.split('\u0002')) {
      if (p.isEmpty) continue;
      final k = p.split('\u0001');
      if (k.length == 2 && k[0].isNotEmpty) defs[k[0]] = k[1];
    }
    return ConjSet(tpls, verbs, tplOf, stemOf, parts, folds, defs,
        historic: historic, defined: defined);
  }

  List<String> suggest(String q) {
    final n = conjNormalize(q);
    final res = <String>[];
    if (n.isEmpty) return res;
    /* the exact match goes first: Enter or Tab pick the typed word,
       not the next one */
    for (var i = 0; i < verbs.length; i++) {
      if (folds[i] == n) res.add(verbs[i]);
    }
    for (var i = 0; i < verbs.length && res.length < 40; i++) {
      if (folds[i].startsWith(n) && !res.contains(verbs[i])) {
        res.add(verbs[i]);
      }
    }
    if (res.length < 8) {
      for (var j = 0; j < verbs.length && res.length < 40; j++) {
        if (folds[j].contains(n) && !res.contains(verbs[j])) {
          res.add(verbs[j]);
        }
      }
    }
    return res;
  }

  final math.Random _hazard = math.Random();
  List<String>? _pool;

  /* The pool of the draw, read once: first the verbs that carry a
     meaning of a source other than the Wiktionaries ( the historic
     editions, the glossaries of the project ), then every verb that
     has a definition, then the full list. Both pools come from the
     definitions and sources tables of the database of the language,
     filled by tools/build_db.py from the workshop: the name of the
     source alone tells the Wiktionaries ( which contain neither
     « Wiktionary » nor « Wiktionnaire » ) from the rest. */
  List<String> _drawPool() {
    final cached = _pool;
    if (cached != null) return cached;
    for (final base in [historic, defined]) {
      /* a definition never conjugates a verb that the engine does not
         know: the pool keeps the verbs of the payload only */
      final kept = [for (final v in base) if (tplOf.containsKey(v)) v];
      if (kept.isNotEmpty) return _pool = kept;
    }
    return _pool = verbs;
  }

  /// Random verb drawn among the verbs that carry a meaning of a
  /// source other than the Wiktionaries; the languages whose
  /// definitions all come from the Wiktionary ( Czech ) fall back
  /// on the verbs that have a definition, and the draw
  /// never dies: the full list answers if even that pool is empty.
  String randomVerb() {
    final pool = _drawPool();
    return pool[_hazard.nextInt(pool.length)];
  }
}

typedef Tpl = Map<String, dynamic>;

/* ---------------------------------------------------------------FRANCE */

const _ETRE_B = [
  'aller',
  'advenir',
  'apparaître',
  'apparaitre',
  'arriver',
  'décéder',
  'devenir',
  'disconvenir',
  'disparaître',
  'entrer',
  'éclore',
  'mourir',
  'naître',
  'naitre',
  'partir',
  'reparaître',
  'rester',
  'tomber',
  'venir'
];
const _DUAL_B = [
  'demeurer',
  'descendre',
  'monter',
  'passer',
  'rentrer',
  'retourner',
  'sortir'
];
const _PREF = [
  'con',
  'contre',
  'de',
  'dé',
  'dis',
  'inter',
  'par',
  'pré',
  'pro',
  'r',
  're',
  'red',
  'rede',
  'ré',
  'sous',
  'sub',
  'sur'
];
const _PERS_FR = ['je', 'tu', 'il·elle', 'nous', 'vous', 'ils·elles'];
const _PERS_SUB_FR = [
  'que je',
  'que tu',
  "qu’il·qu’elle",
  'que nous',
  'que vous',
  "qu’ils·qu’elles"
];
const _CLIT_FR = ['me', 'te', 'se', 'nous', 'vous', 'se'];
final _VOWEL = RegExp(r'^[aeiouyéèêàâîôûh]');

bool _stripPrefix(String v, List<String> bases) {
  var w = v;
  while (w.isNotEmpty) {
    var cut = false;
    for (final p in _PREF) {
      if (w.length > p.length && w.startsWith(p)) {
        w = w.substring(p.length);
        cut = true;
        break;
      }
    }
    if (!cut) return bases.contains(v);
    if (bases.contains(w)) return true;
  }
  return false;
}

bool etreFamily(String v) =>
    _stripPrefix(v, _ETRE_B) || _stripPrefix(v, _DUAL_B);
bool dualFamily(String v) => _stripPrefix(v, _DUAL_B);

String pronominalize(String v) => (_VOWEL.hasMatch(v) ? 's’' : 'se ') + v;

String _elide(String person, String word) {
  if (word.isEmpty || !_VOWEL.hasMatch(word)) return person;
  if (person == 'je') return 'j’';
  if (person == 'que je') return 'que j’';
  return person;
}

String _elideClitic(String clitic, String word) {
  if ((clitic == 'me' || clitic == 'te' || clitic == 'se') &&
      word.isNotEmpty &&
      _VOWEL.hasMatch(word)) {
    return '${clitic.substring(0, 1)}’';
  }
  return clitic;
}

class Fr {
  final ConjSet set;
  Fr(this.set);

  Tpl _modelOf(String v) => set.tpls[set.tplOf[v]!];

  List<String> _full(String stem, List<String> a, int n) =>
      glueFullForms(stem, a, n);

  Map<String, List<String>> _forms(String v) {
    final tp = _modelOf(v);
    final stem = v.substring(0, v.length - (tp['suffixe'] as String).length);
    final c = (tp['champs'] as List<List<String>>);
    List<String> ext([int i = 0]) =>
        c.length > i ? c[i] : const <String>[];
    return {
      'ind': _full(stem, ext(0), 6),
      'imp': _full(stem, ext(1), 6),
      'fut': _full(stem, ext(2), 6),
      'ps': _full(stem, ext(3), 6),
      'cond': _full(stem, ext(4), 6),
      'sub': _full(stem, ext(5), 6),
      'subi': _full(stem, ext(6), 6),
      'impe': _full(stem, ext(7), 3),
      'ppres': _full(stem, ext(8), 1),
      'pp': _full(stem, ext(9), 4),
      'finInd': ext(0),
      'finImp': ext(1),
      'finFut': ext(2),
      'finPs': ext(3),
      'finCond': ext(4),
      'finSub': ext(5),
      'finSubi': ext(6),
      'finImpe': ext(7),
      'finPpres': ext(8),
      'finPp': ext(9),
    };
  }

  Map<String, List<String>> _auxiliary(String name) {
    final v = name == ':être' ? 'être' : 'avoir';
    Tpl? tp;
    for (final t in set.tpls) {
      if (t['nom'] == name) {
        tp = t;
        break;
      }
    }
    final stem = v.substring(0, v.length - (tp!['suffixe'] as String).length);
    final c = (tp['champs'] as List<List<String>>);
    return {
      'inf': [v],
      'ind': _full(stem, c[0], 6),
      'imp': _full(stem, c[1], 6),
      'fut': _full(stem, c[2], 6),
      'ps': _full(stem, c[3], 6),
      'cond': _full(stem, c[4], 6),
      'sub': _full(stem, c[5], 6),
      'subi': _full(stem, c[6], 6),
      'impe': _full(stem, c[7], 3),
      'finInd': c[0],
      'finImp': c[1],
      'finFut': c[2],
      'finPs': c[3],
      'finCond': c[4],
      'finSub': c[5],
      'finSubi': c[6],
      'finImpe': c[7],
    };
  }

  String _part(int i, List<String> pp, bool auxEtre) {
    if (!auxEtre) return pp[0];
    final sing = i <= 2;
    final base = pp[sing ? 0 : 1];
    final alt = pp[sing ? 2 : 3];
    if (alt.isNotEmpty && alt != base) return '$base ($alt)';
    return base;
  }

  Tense _rowsSix(List<String> pers, bool clitic, List<String> forms6,
      List<String>? pp, bool auxEtre, List<String> ending) {
    final labels = <String>[], vals = <String>[];
    for (var i = 0; i < 6; i++) {
      final fx = i < forms6.length ? forms6[i] : '';
      if (fx.isEmpty) {
        vals.add('');
        labels.add(pers[i]);
        continue;
      }
      String f2;
      if (clitic) {
        final c = _elideClitic(_CLIT_FR[i], fx);
        f2 = c == _CLIT_FR[i] ? '$c $fx' : c + fx;
      } else {
        f2 = fx;
      }
      /* a compound without participle ( the generator leaves the
         participle of some defective verbs empty ) displays nothing,
         never a bare auxiliary with a trailing space */
      if (pp != null) {
        final part = _part(i, pp, auxEtre);
        if (part.isEmpty) {
          vals.add('');
          labels.add(pers[i]);
          continue;
        }
        f2 = '$f2 $part';
      }
      vals.add(f2);
      labels.add(_elide(pers[i], f2.split(' ').first));
    }
    return Tense('', labels, vals, ending);
  }

  Tense _renamed(String name, Tense r) =>
      Tense(name, r.pers, r.val, r.end);

  List<String> _imperativeRows(
      List<String> impe, bool clitic, List<String>? pp, bool auxEtre) {
    final out = <String>[];
    for (var i = 0; i < 3; i++) {
      final fx = i < impe.length ? impe[i] : '';
      if (fx.isEmpty) {
        out.add('');
        continue;
      }
      var cell = fx + (clitic ? '-${['toi', 'nous', 'vous'][i]}' : '');
      if (pp != null) {
        final part = _part(i == 0 ? 0 : (i == 1 ? 3 : 4), pp, auxEtre);
        if (part.isEmpty) {
          out.add('');
          continue;
        }
        cell = '$cell $part';
      }
      out.add(cell);
    }
    return out;
  }

  bool infinitiveOnly(String v) {
    final f = _forms(v);
    return [
      ...f['ind']!,
      ...f['imp']!,
      ...f['fut']!,
      ...f['ps']!,
      ...f['cond']!,
      ...f['sub']!,
      ...f['subi']!,
      ...f['impe']!,
      ...f['ppres']!,
      ...f['pp']!
    ].every((x) => x.isEmpty);
  }

  int groupOf(String v) {
    final vv = v.toLowerCase();
    if (vv.length > 2 && vv.endsWith('er') && vv != 'aller') return 1;
    final f = _forms(vv);
    final ppres = f['ppres']!.isNotEmpty ? f['ppres']![0] : '';
    final pp = f['pp']!.isNotEmpty ? f['pp']![0] : '';
    if (vv.length > 1 &&
        vv.endsWith('ir') &&
        ppres.endsWith('issant') &&
        pp.endsWith('i')) {
      return 2;
    }
    return 3;
  }

  Map<String, String> header(String v, bool clitic) {
    final usesEtre = clitic || etreFamily(v);
    final dual = !clitic && dualFamily(v);
    return {
      'titre': clitic ? pronominalize(v) : v,
      'groupe': groupOf(v).toString(),
      'auxiliaire': dual ? 'avoir ou être' : (usesEtre ? 'être' : 'avoir'),
    };
  }

  List<Mood> render(String v, bool clitic) {
    final f = _forms(v);
    final usesEtre = clitic || etreFamily(v);
    final A = _auxiliary(usesEtre ? ':être' : ':avoir');
    final per1 = _PERS_FR, per2 = _PERS_SUB_FR;
    final impPer = ['(tu)', '(nous)', '(vous)'];
    const P4 = [
      'masculin singulier',
      'masculin pluriel',
      'féminin singulier',
      'féminin pluriel'
    ];
    final moods = <Mood>[];
    /* the participle of the defective verbs can be empty: the past
       infinitive then stays empty, without a trailing space */
    final ppSing = _part(0, f['pp']!, clitic || usesEtre);
    final ppres = f['ppres']![0];
    moods.add(Mood('Infinitif', [
      Tense('présent', ['—'], [clitic ? pronominalize(v) : v]),
      Tense('passé', [
        '—'
      ], [
        ppSing.isEmpty
            ? ''
            : (clitic
                ? '${pronominalize('être')} $ppSing'
                : '${A['inf']![0]} $ppSing')
      ], [
        f['finPp']!.isNotEmpty ? f['finPp']![0] : ''
      ])
    ]));
    moods.add(Mood('Indicatif', [
      _renamed('présent',
          _rowsSix(per1, clitic, f['ind']!, null, false, f['finInd']!)),
      _renamed('imparfait',
          _rowsSix(per1, clitic, f['imp']!, null, false, f['finImp']!)),
      _renamed('passé simple',
          _rowsSix(per1, clitic, f['ps']!, null, false, f['finPs']!)),
      _renamed('futur simple',
          _rowsSix(per1, clitic, f['fut']!, null, false, f['finFut']!)),
      _renamed('passé composé',
          _rowsSix(per1, clitic, A['ind']!, f['pp'], usesEtre, A['finInd']!)),
      _renamed('plus-que-parfait',
          _rowsSix(per1, clitic, A['imp']!, f['pp'], usesEtre, A['finImp']!)),
      _renamed('passé antérieur',
          _rowsSix(per1, clitic, A['ps']!, f['pp'], usesEtre, A['finPs']!)),
      _renamed('futur antérieur',
          _rowsSix(per1, clitic, A['fut']!, f['pp'], usesEtre, A['finFut']!)),
    ]));
    moods.add(Mood('Conditionnel', [
      _renamed('présent',
          _rowsSix(per1, clitic, f['cond']!, null, false, f['finCond']!)),
      _renamed('passé',
          _rowsSix(per1, clitic, A['cond']!, f['pp'], usesEtre, A['finCond']!)),
    ]));
    moods.add(Mood('Subjonctif', [
      _renamed('présent',
          _rowsSix(per2, clitic, f['sub']!, null, false, f['finSub']!)),
      _renamed('imparfait',
          _rowsSix(per2, clitic, f['subi']!, null, false, f['finSubi']!)),
      _renamed('passé',
          _rowsSix(per2, clitic, A['sub']!, f['pp'], usesEtre, A['finSub']!)),
      _renamed('plus-que-parfait',
          _rowsSix(per2, clitic, A['subi']!, f['pp'], usesEtre, A['finSubi']!)),
    ]));
    moods.add(Mood('Impératif', [
      Tense('présent', impPer,
          _imperativeRows(f['impe']!, clitic, null, false), f['finImpe']!),
      Tense(
          'passé',
          impPer,
          clitic
              ? ['', '', '']
              : _imperativeRows(A['impe']!, false, f['pp'], usesEtre),
          A['finImpe']!),
    ]));
    moods.add(Mood('Participe', [
      Tense(
          'présent',
          ['—'],
          [ppres.isEmpty ? '' : (clitic ? pronominalize(ppres) : ppres)],
          f['finPpres']!),
      /* "été" is invariable: the participle row fills its four
         cells instead of the three empties of the data */
      Tense(
          'passé',
          P4,
          f['pp']!.isNotEmpty && f['pp']![0] == 'été'
              ? List.filled(4, 'été')
              : f['pp']!,
          f['finPp']!),
    ]));
    return moods;
  }
}

/* --------------------------------------------------------------ENGLISH */

class En {
  final ConjSet set;
  En(this.set);
  Tpl _modelOf(String v) => set.tpls[set.tplOf[v]!];

  String _one(String stem, String suf) =>
      suf.isEmpty ? '' : suf.split('/').map((x) => stem + x).join('/');

  Map<String, dynamic> forms(String v) {
    if (v == 'lie') {
      /* The databases conjugate "lie" on the sense "to tell an
         untruth" alone ( lied, lied ); the everyday verb
         "to lie down" ( lay, lain ) is missing : the engine shows
         the forms of both senses side by side. */
      return {
        'past': const ['lay', 'lied', 'lay', 'lied', 'lay', 'lied'],
        'pp': 'lain/lied'
      };
    }
    final tp = _modelOf(v);
    final stem = v.substring(0, v.length - (tp['suffixe'] as String).length);
    final c = (tp['champs'] as List<List<String>>);
    final past = englishFullForms(stem, c.length > 1 ? c[1] : const [], 6);
    final ppSuf = c.length > 2 ? c[2].join(',') : '';
    var pp = _one(stem, ppSuf);
    if (pp.isEmpty) pp = past[0];
    return {'past': past, 'pp': pp};
  }

  String preteriteOf(List<String> past) {
    final seen = <String>[];
    for (final p in past) {
      if (!seen.contains(p)) seen.add(p);
    }
    return seen.join('/');
  }

  List<String> neighbours(String v) {
    final sorted = [...set.verbs]..sort();
    final pos = sorted.indexOf(v);
    if (pos < 0) return [];
    final start = pos - 3 < 0 ? 0 : pos - 3;
    final end = pos + 4 > sorted.length ? sorted.length : pos + 4;
    return sorted.sublist(start, end);
  }
}

/* ---------------------------------------------------------------SPAIN */

const _PERS_ES = ['yo', 'tú', 'él·ella', 'nosotros', 'vosotros', 'ellos·ellas'];
const _PERS_SUB_ES = [
  'que yo',
  'que tú',
  'que él·ella',
  'que nosotros',
  'que vosotros',
  'que ellos·ellas'
];
const _IMP_PER_ES = [
  '(tú)',
  '(nosotros)',
  '(vosotros)',
  '(usted)',
  '(ustedes)'
];
const _CLIT_ES = ['me', 'te', 'se', 'nos', 'os', 'se'];
const _ORD_IMP_ES = [0, 1, 3, 4, 2, 5];

/* the conjugation group of a Spanish, Italian or Portuguese verb,
   from the ending of its infinitive: the plain ending counts three
   letters ( are, ere, ire, the Spanish and the Portuguese stop at
   two ), the accent of the theme vowel reads as its plain vowel (
   freír, caír ), and a verb whose ending matches none of the three
   classes carries no group at all — the line of the header shows
   the auxiliary alone */
String _ibGroup(String v) {
  if (v.length < 2) return '';
  const strip = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u'};
  final e = v.toLowerCase();
  final plain = e.split('').map((c) => strip[c] ?? c).join();
  const three = {'are': '1ª', 'ere': '2ª', 'ire': '3ª'};
  const two = {'ar': '1ª', 'er': '2ª', 'ir': '3ª'};
  if (plain.length >= 3 && three.containsKey(plain.substring(plain.length - 3))) {
    return three[plain.substring(plain.length - 3)]!;
  }
  final tail = plain.substring(plain.length - 2);
  return two[tail] ?? '';
}

class Es {
  final ConjSet set;
  Es(this.set);
  Tpl _modelOf(String v) => set.tpls[set.tplOf[v]!];
  /* the enclitic cluster at the end of the infinitive: only the
     combinations of a verb with a pronoun match it ( "freírsela",
     "chingarle" ), no plain Spanish infinitive ends that way */
  static final _clitRe = RegExp(r'r(selas|sela|selo|sene|se|le|la|lo|las|los|nos|te|me)$');

  /* the header of a Spanish verb: the auxiliary haber of the
     compound tenses and the conjugation of the infinitive, 1ª, 2ª
     or 3ª */
  Map<String, String> header(String v) {
    final base = v.replaceFirst(_clitRe, 'r');
    final out = <String, String>{'auxiliaire': 'haber'};
    final group = _ibGroup(base);
    if (group.isNotEmpty) out['groupe'] = group;
    return out;
  }

  String _one(String stem, String suf) =>
      suf.isEmpty ? '' : suf.split('/').map((x) => stem + x).join('/');

  /* Two repairs of the template pieces, applied before any computation
     so the cells and their highlighted endings stay consistent:
     (1) the generator wrote the diphthongised forms of "descollar" and
         of the -guar family with a diaeresis the Spanish orthography
         never allows outside güe/güi ( "descüello", "agüo" ); the valid
         ones keep it ( "agüe", "agüé", "agüéis" );
     (2) the "dar" template carries the archaic subjunctive "dés/dén":
         modern Spanish writes "des/den", only "dé" keeps its accent.
         The pieces of "estar" and "prever" never have the one-letter
         stem of "dar": their "estés", "entreves" stay untouched. */
  static String _pieceFix(String p, String stem) {
    if (p.contains('ü')) {
      p = p.replaceAllMapped(RegExp('ü(?=[ao])'), (m) => 'u');
      /* the diaeresis of the pieces of the databases is legal only
         after a g and before e / é / i / í ( \"degüello\",
         \"agüe\", \"agüéis\" ) : after another letter it is a typo of
         the source ( \"descüello\" -> \"descuello\" ) */
      if (p.startsWith('ü') &&
          !(stem.endsWith('g') && p.length > 1 && 'eéií'.contains(p[1]))) {
        p = 'u${p.substring(1)}';
      }
    }
    if (stem == 'd') {
      p = p.replaceFirst(RegExp('^és'), 'es');
      p = p.replaceFirst(RegExp('^én'), 'en');
    }
    return p;
  }

  bool pronominal(String v) {
    final tp = _modelOf(v);
    final suff = tp['suffixe'] as String;
    return suff.length >= 4 && suff.endsWith('se');
  }

  String? baseOf(String v) {
    if (!v.endsWith('rse') || v.length < 5) return null;
    return v.substring(0, v.length - 2);
  }

  Map<String, List<String>> _forms(String v) {
    final tp = _modelOf(v);
    final stem = v.substring(0, v.length - (tp['suffixe'] as String).length);
    final c = (tp['champs'] as List<List<String>>);
    List<String> field([int i = 0]) => c.length > i
        ? [for (final p in c[i]) _pieceFix(p, stem)]
        : const <String>[];
    final ppc = field(10);
    List<String> pp4;
    List<String> ppEndings4;
    if (_one(stem, ppc.isNotEmpty ? ppc[0] : '').isNotEmpty) {
      pp4 = ppc.map((x) => _one(stem, x)).toList();
      ppEndings4 = ppc;
    } else {
      final b = baseOf(v);
      var ok = false;
      var out4 = List.filled(4, '');
      var cbb = const [''];
      if (b != null && set.tplOf.containsKey(b)) {
        final tb = _modelOf(b);
        final rb = b.substring(0, b.length - (tb['suffixe'] as String).length);
        final cb = (tb['champs'] as List<List<String>>);
        cbb = cb.length > 10 ? cb[10] : const [''];
        out4 = cbb.map((x) => _one(rb, x)).toList();
        ok = true;
      }
      pp4 = ok ? out4 : List.filled(4, '');
      ppEndings4 = ok ? cbb : List.filled(4, '');
    }
    return {
      'pri': glueFullForms(stem, field(0), 6),
      'pii': glueFullForms(stem, field(1), 6),
      'ifi': glueFullForms(stem, field(2), 6),
      'fti': glueFullForms(stem, field(3), 6),
      'cni': glueFullForms(stem, field(4), 6),
      'prs': glueFullForms(stem, field(5), 6),
      'pis': glueFullForms(stem, field(6), 6),
      'fts': glueFullForms(stem, field(7), 6),
      'imp': glueFullForms(stem, field(8), 5),
      /* the gerund piece is an ending glued to the stem, like the
         other fields: "ando" alone was displayed without it */
      'ger': [
        field(9)
            .map((x) => x.split('/').map((y) => stem + y).join('/'))
            .join(',')
      ],
      'gerBrut': field(9),
      'pp4': pp4,
      'finPp4': ppEndings4,
      'finPri': field(0),
      'finPii': field(1),
      'finIfi': field(2),
      'finFti': field(3),
      'finCni': field(4),
      'finPrs': field(5),
      'finPis': field(6),
      'finFts': field(7),
      'finImp': field(8),
    };
  }

  Map<String, List<String>> _haberAux() {
    final tp = _modelOf('haber');
    final stem = 'haber'.substring(
        0, 'haber'.length - (tp['suffixe'] as String).length);
    final c = (tp['champs'] as List<List<String>>);
    return {
      'pri': glueFullForms(stem, c[0], 6),
      'pii': glueFullForms(stem, c[1], 6),
      'ifi': glueFullForms(stem, c[2], 6),
      'fti': glueFullForms(stem, c[3], 6),
      'cni': glueFullForms(stem, c[4], 6),
      'prs': glueFullForms(stem, c[5], 6),
      'pis': glueFullForms(stem, c[6], 6),
      'finPri': c[0],
      'finPii': c[1],
      'finIfi': c[2],
      'finFti': c[3],
      'finCni': c[4],
      'finPrs': c[5],
      'finPis': c[6],
    };
  }

  List<String> _rows(List<String> forms6, bool clitic) {
    final out = <String>[];
    for (var i = 0; i < 6; i++) {
      final fx = i < forms6.length ? forms6[i] : '';
      out.add(fx.isEmpty ? '' : (clitic ? '${_CLIT_ES[i]} ' : '') + fx);
    }
    return out;
  }

  List<String> _compound(
      List<String> aux6, String pp, bool clitic, String? clit) {
    /* the idiomatic combinations bake the object into the participle
       of the data ( "la freído" of "freírsela" ): the compounds move
       it in front of the auxiliary with the person pronoun of the
       "se" ( "me la he freído" ), the combinations without "se" keep
       it invariable ( "le he chingado" ) */
    final m = RegExp(r'^(la|le|lo|las|los) (.+)$').firstMatch(pp);
    final obj = clitic || clit == null ? null : m?.group(1);
    final ppClean = obj != null ? m!.group(2)! : pp;
    final out = <String>[];
    for (var i = 0; i < 6; i++) {
      final h = i < aux6.length ? aux6[i] : '';
      if (h.isEmpty) {
        out.add('');
        continue;
      }
      String rest;
      if (clitic) {
        rest = '${_CLIT_ES[i]} $h $pp';
      } else if (obj != null && ppClean.isNotEmpty) {
        final person = clit!.startsWith('se') ? '${_CLIT_ES[i]} ' : '';
        rest = '$person$obj $h $ppClean';
      } else {
        rest = pp.isEmpty ? '' : '$h $pp';
      }
      out.add(rest);
    }
    return out;
  }

  List<String> _imperative(List<String> imp, bool clitic) {
    final out = <String>[];
    for (var i = 0; i < 5; i++) {
      final fx = i < imp.length ? imp[i] : '';
      final c = _ORD_IMP_ES[i];
      out.add(fx.isEmpty ? '' : (clitic && c > 0 ? '$fx-${_CLIT_ES[c]}' : fx));
    }
    return out;
  }

  /* Attaches an enclitic pronoun and keeps the written stress: when the
     clitic pushes the stressed vowel onto the antepenultimate syllable,
     the acute appears ( "alegra" + "te" -> "alégrate", "haber" + "sela"
     -> "habérsela", "siente" + "se" -> "siéntese" ); an accent the base
     already carries stays, the diphthongs take it on their strong
     vowel ( "duerme" + "te" -> "duérmete" ) */
  static String _attach(String base, String clitic) {
    if (base.isEmpty) return '';
    final w = base + clitic;
    final groups = RegExp(r'[aáeéiíoóuü]+').allMatches(base).toList();
    if (groups.isEmpty) return w;
    final acc = RegExp(r'[áéíóú]').firstMatch(base);
    int g;
    if (acc != null) {
      g = groups.lastIndexWhere(
          (m) => m.start <= acc.start && acc.start < m.end);
    } else if (RegExp(r'[aeiouns]$').hasMatch(base)) {
      g = groups.length >= 2 ? groups.length - 2 : 0;
    } else {
      g = groups.length - 1;
    }
    final tail = RegExp(r'[aáeéiíoóuü]+')
        .allMatches(w)
        .where((m) => m.start >= groups[g].end)
        .length;
    if (acc != null || tail < 2) return w;
    final grp = groups[g].group(0)!;
    final strong = RegExp(r'[aeo]').firstMatch(grp);
    final vi = strong != null
        ? groups[g].start + strong.start
        : groups[g].start + grp.length - 1;
    const acute = {'a': 'á', 'e': 'é', 'i': 'í', 'o': 'ó', 'u': 'ú'};
    return w.substring(0, vi) +
        acute[w[vi]]! +
        w.substring(vi + 1);
  }

  /* The imperative vosotros of the pronominal verbs drops the final d
     of the plain imperative and takes "os": "alegrad" -> "alegraos"
     without any accent ( the stress stays on the last syllable of the
     imperative ), "dormid" -> "dormíos" ( the i of the third
     conjugation opens the hiatus ), "id" -> "íos" */
  static String _vosImperative(String imp) {
    if (imp == 'id') return 'íos';
    if (!imp.endsWith('d')) return imp.isEmpty ? '' : '${imp}os';
    final stem = imp.substring(0, imp.length - 1);
    if (stem.endsWith('í')) return '${stem}os';
    if (stem.endsWith('i')) return '${stem.substring(0, stem.length - 1)}íos';
    return stem.isEmpty ? '' : '${stem}os';
  }

  /* The pronominal verbs whose template leaves the imperative empty
     take it from their plain base: the tú, usted and ustedes attach
     their clitic to the plain forms ( "alégrate", "alégrese",
     "alégrense" ), the nosotros drops the s of the subjunctive before
     "nos" ( "alegrémonos" ), the vosotros follows _vosImperative */
  List<String> _derivedImperative(String v, Map<String, List<String>> f) {
    final b = baseOf(v);
    List<String> base;
    if (b != null && set.tplOf.containsKey(b)) {
      base = _forms(b)['imp']!;
    } else {
      base = [
        f['pri']!.length > 2 ? f['pri']![2] : '',
        f['prs']!.length > 3 ? f['prs']![3] : '',
        '',
        f['prs']!.length > 2 ? f['prs']![2] : '',
        f['prs']!.length > 5 ? f['prs']![5] : '',
      ];
    }
    String at(int i, String cl) => i < base.length && base[i].isNotEmpty
        ? _attach(base[i], cl)
        : '';
    final n1 = base.length > 1 && base[1].isNotEmpty
        ? _attach(base[1].endsWith('s') ? base[1].substring(0, base[1].length - 1) : base[1], 'nos')
        : '';
    return [
      at(0, 'te'),
      n1,
      base.length > 2 ? _vosImperative(base[2]) : '',
      at(3, 'se'),
      at(4, 'se'),
    ];
  }

  /* The reflexive gerund takes the clitic with the written accent:
     "alegrando" -> "alegrándose". */
  static String _gerundClitic(String g) {
    if (g.endsWith('ando')) return '${g.substring(0, g.length - 4)}ándose';
    if (g.endsWith('iendo')) return '${g.substring(0, g.length - 5)}iéndose';
    if (g.endsWith('yendo')) return '${g.substring(0, g.length - 5)}yéndose';
    return g.isEmpty ? g : '${g}se';
  }

  List<Mood> render(String v) {
    final clitic = pronominal(v);
    final f = _forms(v), H = _haberAux();
    final pp = f['pp4']![0];
    /* the clitic of the idiomatic combinations ( "freírsela" ->
       "sela", "chingarle" -> "le" ): the compounds put it in front of
       the auxiliary, the infinitivo compuesto attaches it to "haber" */
    final clit = clitic ? 'se' : _clitRe.firstMatch(v)?.group(1);
    final m = pp.isEmpty ? null : RegExp(r'^(la|le|lo|las|los) (.+)$').firstMatch(pp);
    final comp = pp.isEmpty
        ? ''
        : clitic
            ? 'haberse $pp'
            : clit == null
                ? 'haber $pp'
                : '${_attach('haber', clit)} ${m != null ? m.group(2)! : pp}';
    final moods = <Mood>[];
    moods.add(Mood('Infinitivo', [
      Tense('presente', ['—'], [v]),
      Tense('compuesto', ['—'], [comp],
          [pp.isEmpty ? '' : f['finPp4']![0]]),
    ]));
    moods.add(Mood('Indicativo', [
      Tense('presente', _PERS_ES, _rows(f['pri']!, clitic), f['finPri']),
      Tense('pretérito imperfecto', _PERS_ES, _rows(f['pii']!, clitic), f['finPii']),
      Tense('pretérito perfecto simple', _PERS_ES, _rows(f['ifi']!, clitic), f['finIfi']),
      Tense('futuro simple', _PERS_ES, _rows(f['fti']!, clitic), f['finFti']),
      Tense('pretérito perfecto compuesto', _PERS_ES, _compound(H['pri']!, pp, clitic, clit), H['finPri']),
      Tense('pretérito pluscuamperfecto', _PERS_ES, _compound(H['pii']!, pp, clitic, clit), H['finPii']),
      Tense('pretérito anterior', _PERS_ES, _compound(H['ifi']!, pp, clitic, clit), H['finIfi']),
      Tense('futuro compuesto', _PERS_ES, _compound(H['fti']!, pp, clitic, clit), H['finFti']),
    ]));
    moods.add(Mood('Condicional', [
      Tense('simple', _PERS_ES, _rows(f['cni']!, clitic), f['finCni']),
      Tense('compuesto', _PERS_ES, _compound(H['cni']!, pp, clitic, clit), H['finCni']),
    ]));
    moods.add(Mood('Subjuntivo', [
      Tense('presente', _PERS_SUB_ES, _rows(f['prs']!, clitic), f['finPrs']),
      Tense('pretérito imperfecto', _PERS_SUB_ES, _rows(f['pis']!, clitic), f['finPis']),
      Tense('futuro (arcaico)', _PERS_SUB_ES, _rows(f['fts']!, clitic), f['finFts']),
      Tense('pretérito perfecto', _PERS_SUB_ES, _compound(H['prs']!, pp, clitic, clit), H['finPrs']),
      Tense('pretérito pluscuamperfecto', _PERS_SUB_ES, _compound(H['pis']!, pp, clitic, clit), H['finPis']),
    ]));
    /* the pronominal verbs whose template leaves the imperative empty
       take the derived imperative of the plain base */
    final impVal = f['imp']!;
    final imp = clitic && impVal.every((x) => x.isEmpty)
        ? _derivedImperative(v, f)
        : _imperative(impVal, clitic);
    final impEnd = identical(imp, impVal) ? f['finImp']!.take(5).toList() : imp;
    moods.add(Mood('Imperativo', [
      Tense('presente', _IMP_PER_ES, imp, impEnd),
    ]));
    moods.add(Mood('Participio', [
      Tense('pasado',
          const [
            'masculino singular',
            'masculino plural',
            'femenino singular',
            'femenino plural'
          ],
          (f['pp4']!),
          f['finPp4']),
      Tense(
          'presente',
          ['gerundio'],
          [
            for (final g in f['ger']!)
              clitic ? _gerundClitic(g) : g
          ],
          [
            for (final g in f['gerBrut']!)
              clitic ? _gerundClitic(g) : g
          ]),
    ]));
    return moods;
  }
}

/* Common Iberia: models "name;P;I;R;F;C;S1;S2;IMP;PP[;AUX]", the !
   mark gives the whole form, + glues the participle to the stem. */
class IberianForms {
  final Tpl tp;
  final String stem;
  IberianForms(this.tp, this.stem);

  List<String> full(List<String> pieces) {
    if (pieces.isEmpty) return [];
    return pieces.map((x) {
      if (x.startsWith('!')) return x.substring(1);
      return stem + x;
    }).toList();
  }

  /* The generator marks the whole-form fields with "!" on the first
     piece only: a field that opens with "!" carries full forms on
     every piece, the missing marks are restored here ( the engine
     would otherwise glue the stem in front of the complete forms,
     "avere -> avhai" ). */
  List<List<String>> get c {
    final raw = (tp['champs'] as List<List<String>>);
    return raw
        .map((f) => f.isNotEmpty && f.first.startsWith('!')
            ? f.map((x) => x.startsWith('!') ? x : '!$x').toList()
            : f)
        .toList();
  }

  /* A few templates of the binary databases lost the "!" marks of a
     whole-form field: the imperative of "cogliere"/"togliere" and the
     imperfect of "trazer" hold complete forms without any mark, which
     glues the stem in front of them ( "coglicogli", "traztrazia" ).
     When no piece carries the mark and the first piece opens with the
     stem, the field holds whole forms: the marks are restored here.
     The fields of plain endings ( "asse" of the Portuguese "assar" )
     never begin with their stem, and the participle fields never pass
     here. */
  static List<String> wholeField(List<String> f, String stem) {
    if (f.isEmpty || stem.length < 2 || f.any((x) => x.startsWith('!'))) {
      return f;
    }
    if (!f.first.startsWith(stem)) return f;
    return [for (final x in f) x.isEmpty ? x : '!$x'];
  }
}

/// The endings of an Iberian field: the piece is the ending; the whole
/// form marked "!" is cut after the stem when the stem appears in it,
/// otherwise the "!" forms without stem are cut by their longest
/// common prefix ( otherwise no highlighting ).
List<String> iberianEnds(String stem, List<String> pieces) {
  final perPiece = <String>[];
  final fullIdx = <int>[];
  for (var i = 0; i < pieces.length; i++) {
    final x = pieces[i];
    if (x.isEmpty) {
      perPiece.add('');
    } else if (x.startsWith('!')) {
      final f = x.substring(1);
      final end = stem.isNotEmpty && f.startsWith(stem) && f.length > stem.length
          ? f.substring(stem.length)
          : '';
      if (end.isEmpty) fullIdx.add(i);
      perPiece.add(end);
    } else {
      perPiece.add(x);
    }
  }
  if (fullIdx.isEmpty) return perPiece;
  final full = [for (final i in fullIdx) pieces[i].substring(1)];
  final lcp = conjCommonPrefixEnds(full);
  for (var k = 0; k < fullIdx.length && k < lcp.length; k++) {
    if (lcp[k].isNotEmpty) perPiece[fullIdx[k]] = lcp[k];
  }
  return perPiece;
}

/* ----------------------------------------------------------------ITALY */

class It {
  final ConjSet set;
  It(this.set);

  IberianForms sheet(String v) {
    final tp = set.tpls[set.tplOf[v]!];
    return IberianForms(tp, set.stemOf[v] ?? '');
  }

  /* the enclitic cluster at the end of an Italian infinitive with its
     pronouns, the e of the ending left out ( "lavarsi", "farcela" ) */
  static final _clitRe = RegExp(
      r'r(si|sela|sele|selo|sene|gliela|glielo|gliele|mela|melo|mene|tela|telo|tene|cela|celo|cene|vela|velo|vene|ne|la|lo|le|li|ci|vi)$');

  /* the header of an Italian verb: the auxiliary avere or essere of
     its compound tenses and the conjugation of the infinitive,
     1ª, 2ª or 3ª */
  Map<String, String> header(String v) {
    final tp = set.tpls[set.tplOf[v]!];
    final c = (tp['champs'] as List<List<String>>);
    final auxFields = c.length > 9 ? c[9] : const ['a'];
    final out = <String, String>{
      'auxiliaire':
          auxFields.isNotEmpty && auxFields[0].contains('e') ? 'essere' : 'avere'
    };
    final group = _ibGroup(v.replaceFirst(_clitRe, 'r'));
    if (group.isNotEmpty) out['groupe'] = group;
    return out;
  }

  /* The generator of the project marks the stressed syllable of every
     Italian form with a written accent, the way a pronunciation
     dictionary does ( "vìzio", "viziàmo", "scompàrso" ). Standard
     Italian writes only the accents of the final vowels ( "è",
     "scomparirò", "può" ): the marks followed by a letter are stripped
     here, the final ones and the apostrophed monosyllables like
     "dì'" stay. The generator never marks the Spanish and the
     Portuguese, whose accents are real, so only Italy strips. */
  static const _stressed = {'à': 'a', 'è': 'e', 'é': 'e', 'ì': 'i',
      'ò': 'o', 'ó': 'o', 'ù': 'u'};
  static final _letter = RegExp(r'[A-Za-z]');
  static String _plain(String s) {
    if (!_letter.hasMatch(s)) return s;
    final cs = s.split('');
    var marked = false;
    for (final c in cs) {
      if (_stressed.containsKey(c)) {
        marked = true;
        break;
      }
    }
    if (!marked) return s;
    final out = StringBuffer();
    for (var i = 0; i < cs.length; i++) {
      final c = cs[i];
      if (_stressed.containsKey(c) &&
          i + 1 < cs.length &&
          _letter.hasMatch(cs[i + 1])) {
        out.write(_stressed[c]);
      } else {
        out.write(c);
      }
    }
    return out.toString();
  }

  static List<String> _plainAll(List<String> xs) =>
      [for (final x in xs) _plain(x)];

  /* The participles the generator left empty ( "-" ): the -olvere
     family takes the ancient "-olto" of "volto", the handful of
     archaic verbs below keeps the participle attested by the
     dictionaries ( Treccani, Crusca, Olivetti, Wikizionario ),
     "suggere" keeps none: its participle is practically unused */
  static const _ppOverride = {
    'trasparere': 'trasparso',
    'stridere': 'striso',
    'permanere': 'permasto',
    'controvertere': 'controvertuto',
    'esimersi': 'esimo',
    'vellere': 'volto',
    'divertere': 'diverso',
    'ridiscernere': 'ridiscernuto',
    'sospignere': 'sospinto',
    'estollersi': 'estolto',
  };

  String participle(List<List<String>> c, IberianForms r, String v) {
    final pp = c.length > 8 ? c[8].join(',') : '';
    if (pp == '-') {
      if (v.endsWith('olvere')) {
        return '${v.substring(0, v.length - 6)}olto';
      }
      return _ppOverride[v] ?? '';
    }
    if (pp.startsWith('+')) return '${r.stem}${pp.substring(1)}';
    if (pp.isNotEmpty) return pp;
    if (v.endsWith('are')) return '${r.stem}ato';
    if (v.endsWith('ire')) return '${r.stem}ito';
    return '${r.stem}uto';
  }

  static const _ix = {'P': 0, 'I': 1, 'R': 2, 'F': 3, 'C': 4, 'S1': 5, 'S2': 6};

  List<String> _aux(String name, String field) {
    final tp = set.tpls[set.tplOf[name]!];
    final r = IberianForms(tp, set.stemOf[name] ?? '');
    return r.full(r.c[_ix[field]!]);
  }

  List<Mood> render(String v) {
    final r = sheet(v);
    /* the fields of the verb carry the stress marks of the generator:
     they leave the sheet stripped */
    final c = [for (final f in r.c) _plainAll(f)];
    final pp = _plain(participle(c, r, v));
    final auxFields = c.length > 9 ? c[9] : const ['a'];
    final auxName =
        auxFields.isNotEmpty && auxFields[0].contains('e') ? 'essere' : 'avere';
    List<String> aux(String field) => _aux(auxName, field);
    List<String> auxEnd(String field) {
      final ra = IberianForms(
          set.tpls[set.tplOf[auxName]!], set.stemOf[auxName] ?? '');
      return iberianEnds(ra.stem, ra.c[_ix[field]!]);
    }

    /* The compound tenses of the clitic verbs keep only the citation
       form of the generator ( "sono lavatosi" ): the clitic is read
       at the end of the infinitive and restored in front of the
       auxiliary with the person pronoun and the agreement of the
       participle ( "mi sono lavato", "ci siamo lavati", "me la sono
       cavata" ); the -gliela combination elides before the vowel of
       the auxiliaries ( "gliel'ho fatta" ) */
    final clitTail = v.endsWith('sene')
        ? 'sene'
        : v.endsWith('sela')
            ? 'sela'
            : v.endsWith('gliela')
                ? 'gliela'
                : v.endsWith('cene')
                    ? 'cene'
                    : v.endsWith('si') && v.length > 5
                        ? 'si'
                        : '';
    final clitPersons = clitTail == 'si'
        ? const ['mi', 'ti', 'si', 'ci', 'vi', 'si']
        : clitTail == 'sene' || clitTail == 'cene'
            ? const ['me ne', 'te ne', 'se ne', 'ce ne', 've ne', 'se ne']
            : clitTail == 'sela'
                ? const ['me la', 'te la', 'se la', 'ce la', 've la', 'se la']
                : const [];
    final ppBase = clitTail.isNotEmpty && pp.endsWith(clitTail)
        ? pp.substring(0, pp.length - clitTail.length)
        : pp;
    final ppPlural = auxName == 'essere' && clitTail.isEmpty &&
            v.endsWith('re') && (pp.endsWith('o') || pp.endsWith('e'))
        ? '${pp.substring(0, pp.length - 1)}i'
        : pp;
    String agree(int i) {
      var p = ppBase;
      if (p.isEmpty) return p;
      final last = p[p.length - 1];
      if (last != 'o' && last != 'e') return p;
      final stem = p.substring(0, p.length - 1);
      if (clitTail == 'sela' || clitTail == 'gliela') {
        /* the la of the combination is feminine and agrees even with
           avere: "gliel'ho fatta"; the plural persons of essere with
           the sela take the plural: "ce la siamo cavate" */
        if (clitTail == 'gliela') return '${stem}a';
        if (auxName == 'essere' && i >= 3) return '${stem}e';
        return '${stem}a';
      }
      if (auxName == 'essere' && i >= 3) return '${stem}i';
      return p;
    }

    List<String> compound(List<String> a) {
      final out = <String>[];
      for (var i = 0; i < a.length; i++) {
        final h = a[i];
        if (h.isEmpty || pp.isEmpty) {
          out.add('');
          continue;
        }
        if (clitTail.isEmpty) {
          out.add('$h ${i >= 3 ? ppPlural : pp}');
        } else if (clitTail == 'gliela') {
          out.add('gliel\u2019$h ${agree(i)}');
        } else {
          out.add('${clitPersons[i]} $h ${agree(i)}');
        }
      }
      return out;
    }
    const per1 = ['io', 'tu', 'lui·lei', 'noi', 'voi', 'loro'];
    const per2 = [
      'che io',
      'che tu',
      'che lui·lei',
      'che noi',
      'che voi',
      'che loro'
    ];
    const impPer = ['(tu)', '(noi)', '(voi)', '(Lei)', '(Loro)'];
    Tense simple(String name, List<String> pieces) =>
        Tense(name, per1, r.full(pieces), iberianEnds(r.stem, pieces));
    Tense simpleSub(String name, List<String> pieces) =>
        Tense(name, per2, r.full(pieces), iberianEnds(r.stem, pieces));

    final moods = <Mood>[];
    final ppEnding = clitTail.isEmpty &&
            r.stem.isNotEmpty &&
            pp.startsWith(r.stem) &&
            pp.length > r.stem.length
        ? pp.substring(r.stem.length)
        : clitTail.isEmpty
            ? conjDerivedEnd(pp, v)
            : (r.stem.isNotEmpty && ppBase.startsWith(r.stem)
                ? ppBase.substring(r.stem.length)
                : conjDerivedEnd(ppBase, v));
    /* the passato infinitive carries the auxiliary under its own
       infinitive form, the clitic attaches to it: "avere parlato",
       "essere venuto", "essersi lavato", "essersela cavata",
       "avergliela fatta" */
    final infPassato = pp.isEmpty
        ? ''
        : clitTail.isEmpty
            ? '$auxName $pp'
            : '${auxName.substring(0, auxName.length - 1)}$clitTail ${agree(0)}';
    moods.add(Mood('Infinito', [
      Tense('presente', ['—'], [v]),
      Tense('passato', ['—'], [infPassato], [ppEnding]),
    ]));
    moods.add(Mood('Indicativo', [
      simple('presente', c[0]),
      simple('imperfetto', c[1]),
      simple('passato remoto', c[2]),
      simple('futuro semplice', c[3]),
      Tense('passato prossimo', per1, compound(aux('P')), auxEnd('P')),
      Tense('trapassato', per1, compound(aux('I')), auxEnd('I')),
      Tense('futuro anteriore', per1, compound(aux('F')), auxEnd('F')),
    ]));
    moods.add(Mood('Condizionale', [
      simple('presente', c[4]),
      Tense('passato', per1, compound(aux('C')), auxEnd('C')),
    ]));
    moods.add(Mood('Congiuntivo', [
      simpleSub('presente', c[5]),
      simpleSub('imperfetto', c[6]),
      Tense('passato', per2, compound(aux('S1')), auxEnd('S1')),
      Tense('trapassato', per2, compound(aux('S2')), auxEnd('S2')),
    ]));
    final impF =
        IberianForms.wholeField(c.length > 7 ? c[7] : const [], r.stem);
    moods.add(Mood('Imperativo', [
      Tense('presente', impPer, r.full(impF), iberianEnds(r.stem, impF)),
    ]));
    moods.add(Mood('Participio', [
      Tense('passato', ['participio passato'], [pp], [ppEnding]),
    ]));
    return moods;
  }
}

/* -------------------------------------------------------------PORTUGAL */

class Pt {
  final ConjSet set;
  Pt(this.set);

  IberianForms sheet(String v) {
    final tp = set.tpls[set.tplOf[v]!];
    return IberianForms(tp, set.stemOf[v] ?? '');
  }

  static const _ix = {'P': 0, 'I': 1, 'R': 2, 'F': 3, 'C': 4, 'S1': 5, 'S2': 6};

  List<String> _auxTer(String field) {
    final tp = set.tpls[set.tplOf['ter']!];
    final r = IberianForms(tp, set.stemOf['ter'] ?? '');
    return r.full(r.c[_ix[field]!]);
  }

  String participle(IberianForms r) {
    final pp = r.c.length > 8 ? r.c[8].join(',') : '';
    if (pp == '-') return '';
    if (pp.startsWith('!')) return pp.substring(1);
    return '${r.stem}$pp';
  }

  /* the header of a Portuguese verb: the auxiliary ter of the
     compound tenses and the conjugation of the infinitive, 1ª, 2ª
     or 3ª ( the verbs in -por keep the second of their Latin
     ancestor ) */
  Map<String, String> header(String v) {
    final out = <String, String>{'auxiliaire': 'ter'};
    var group = _ibGroup(v);
    if (v.toLowerCase().endsWith('por')) group = '2ª';
    if (group.isNotEmpty) out['groupe'] = group;
    return out;
  }

  List<Mood> render(String v) {
    final r = sheet(v);
    final pp = participle(r);
    List<String> aux(String field) => _auxTer(field);
    List<String> auxEnd(String field) {
      final r = IberianForms(
          set.tpls[set.tplOf['ter']!], set.stemOf['ter'] ?? '');
      return iberianEnds(r.stem, r.c[_ix[field]!]);
    }

    List<String> compound(List<String> a) => a
        .map((h) => h.isEmpty || pp.isEmpty ? '' : '$h $pp')
        .toList();
    const per1 = ['eu', 'tu', 'ele·ela', 'nós', 'vós', 'eles·elas'];
    const per2 = [
      'que eu',
      'que tu',
      'que ele·ela',
      'que nós',
      'que vós',
      'que eles·elas'
    ];
    const impPer = ['(tu)', '(você)', '(nós)', '(vós)', '(vocês)'];
    Tense simple(String name, List<String> pieces) =>
        Tense(name, per1, r.full(pieces), iberianEnds(r.stem, pieces));
    Tense simpleSub(String name, List<String> pieces) =>
        Tense(name, per2, r.full(pieces), iberianEnds(r.stem, pieces));

    /* você, nós and vocês of the affirmative imperative are always the
       forms of the present subjunctive; some templates of the
       generator had kept the plain endings of the indicative
       ( "tocem" instead of "toquem" ): the subjunctive forms override
       them, the tu and vós of the data stay untouched */
    final impPieces = r.c.length > 7 ? r.c[7] : const <String>[];
    final s1Pieces = r.c.length > 5 ? r.c[5] : const <String>[];
    final impVal = r.full(impPieces);
    final impEnd = iberianEnds(r.stem, impPieces);
    final s1Val = r.full(s1Pieces);
    final s1End = iberianEnds(r.stem, s1Pieces);
    const kFrom = [2, 3, 5];
    const kTo = [1, 2, 4];
    for (var k = 0; k < 3; k++) {
      final cv = kFrom[k] < s1Val.length ? s1Val[kFrom[k]] : '';
      final iv = kTo[k] < impVal.length ? impVal[kTo[k]] : '';
      if (cv.isEmpty || cv == '-' || iv.isEmpty || iv == '-') continue;
      impVal[kTo[k]] = cv;
      if (kTo[k] < impEnd.length && kFrom[k] < s1End.length) {
        impEnd[kTo[k]] = s1End[kFrom[k]];
      }
    }

    final moods = <Mood>[];
    final ppEnding = r.stem.isNotEmpty && pp.startsWith(r.stem) && pp.length > r.stem.length
        ? pp.substring(r.stem.length)
        : conjDerivedEnd(pp, v);
    moods.add(Mood('Infinitivo', [
      Tense('impessoal', ['—'], [v]),
      Tense('composto', ['—'],
          /* the infinitivo composto carries "ter" itself, never the
             first person of its conjugation */
          [pp.isEmpty ? '' : 'ter $pp'], [ppEnding]),
    ]));
    moods.add(Mood('Indicativo', [
      simple('presente', r.c[0]),
      /* "trazer" keeps its imperfect as whole forms without the "!"
         mark: the missing marks are restored ( "trazia", never
         "traztrazia" ) */
      simple('pretérito imperfeito',
          IberianForms.wholeField(r.c[1], r.stem)),
      simple('pretérito perfeito simples', r.c[2]),
      simple('futuro simples', r.c[3]),
      Tense('pretérito mais-que-perfeito', per1, compound(aux('I')), auxEnd('I')),
      Tense('pretérito perfeito composto', per1, compound(aux('P')), auxEnd('P')),
      Tense('futuro anterior', per1, compound(aux('F')), auxEnd('F')),
    ]));
    moods.add(Mood('Condicional', [
      simple('presente', r.c[4]),
      Tense('passado', per1, compound(aux('C')), auxEnd('C')),
    ]));
    moods.add(Mood('Conjuntivo', [
      simpleSub('presente', r.c[5]),
      simpleSub('pretérito imperfeito', r.c[6]),
      Tense('pretérito perfeito composto', per2, compound(aux('S1')), auxEnd('S1')),
      Tense('pretérito mais-que-perfeito composto', per2, compound(aux('S2')), auxEnd('S2')),
    ]));
    moods.add(Mood('Imperativo', [
      Tense('presente', impPer, impVal, impEnd),
    ]));
    moods.add(Mood('Particípio', [
      Tense('passado', ['particípio passado'], [pp], [ppEnding]),
    ]));
    return moods;
  }
}

/* --------------------------------------------------------------GERMANY */

const _PERS_DE = ['ich', 'du', 'er·sie·es', 'wir', 'ihr', 'sie·Sie'];
const _IMP_PER_DE = ['(du)', '(ihr)', 'Sie'];

class De {
  final ConjSet set;
  De(this.set);

  /// Full forms: the separable particle glues at the end.
  List<String> full(String stem, List<String> pieces, String sep) {
    if (pieces.isEmpty) return [];
    return pieces
        .map((x) => stem + x + (x.isNotEmpty && sep.isNotEmpty ? ' $sep' : ''))
        .toList();
  }

  List<String> _aux(String name, int ix) {
    final tp = set.tpls[set.tplOf[name]!];
    final c = (tp['champs'] as List<List<String>>);
    return full(set.stemOf[name] ?? '', c[ix], '');
  }

  /// The endings of an auxiliary field: the German model carries pure
  /// ending pieces, glued to the encoded stem.
  List<String> _auxEnd(String name, int ix) {
    final tp = set.tpls[set.tplOf[name]!];
    final c = (tp['champs'] as List<List<String>>);
    return c.length > ix ? c[ix] : const <String>[];
  }

  /* the header of a German verb: the auxiliary of its compound
     tenses, haben or sein; the German grammar knows no conjugation
     groups ( strong and weak verbs are not a column of a table ) */
  Map<String, String> header(String v) {
    final p = set.parts[v] ?? const <String>[];
    return {'auxiliaire': p.length > 3 && p[3] == 's' ? 'sein' : 'haben'};
  }

  List<Mood> render(String v) {
    final tp = set.tpls[set.tplOf[v]!];
    final c = (tp['champs'] as List<List<String>>);
    final stem = set.stemOf[v] ?? '';
    // sheet encoded "verb:stem:pp:aux[:sep]"
    final p = set.parts[v] ?? <String>[v];
    final sheet = _DeSheet._(
        p.length > 2 ? p[2] : '', p.length > 3 ? p[3] : 'h',
        p.length > 4 ? p[4] : '');
    final P = full(stem, c[0], sheet.sep);
    final Rraw = full(stem, c[1], sheet.sep);
    /* the old second persons "lasest" and "aßest" give way to the
       modern "last" and "aßt" */
    final R = Rraw.length > 1 && (Rraw[1] == 'lasest' || Rraw[1] == 'aßest')
        ? [
            ...Rraw.take(1),
            Rraw[1] == 'lasest' ? 'last' : 'aßt',
            ...Rraw.skip(2)
          ]
        : Rraw;
    final ptEndings = c.length > 1 &&
            (c[1].length > 1 ? c[1][1] == 'est' : false) &&
            (R.length > 1 && (R[1] == 'last' || R[1] == 'aßt'))
        ? [...c[1].take(1), 'st', ...c[1].skip(2)]
        : (c.length > 1 ? c[1] : const <String>[]);
    final IMP = full(stem, c.length > 2 ? c[2] : const [], sheet.sep);
    final k2 = c.length > 3 ? c[3].join(',') : 'w';
    /* the Konjunktiv II of the verbs without a model of their own is
       the common "wuerde" periphrasis, never a copy of the Futur I */
    final W = k2 == 'w'
        ? const ['würde', 'würdest', 'würde', 'würden', 'würdet', 'würden']
            .map((x) => '$x $v')
            .toList()
        : full(stem, k2.split(','), '');
    final auxName = sheet.aux == 's' ? 'sein' : 'haben';
    final auxK2 = sheet.aux == 's'
        ? const ['wäre', 'wärest', 'wäre', 'wären', 'wärt', 'wären']
        : const ['hätte', 'hättest', 'hätte', 'hätten', 'hättet', 'hätten'];
    List<String> compound(List<String> a, String chunk) =>
        a.map((h) => h.isEmpty ? '' : '$h $chunk').toList();

    final moods = <Mood>[];
    moods.add(Mood('Infinitiv', [
      Tense('Präsens', ['—'], [v]),
      Tense(
          'Perfekt', ['—'], ['${sheet.pp} ${sheet.aux == 's' ? 'sein' : 'haben'}'],
          /* the ending of the participle: the final t, the auxiliary
             haben/sein never ends with t and never steals it */
          [sheet.pp.endsWith('t') ? 't' : '']),
    ]));
    moods.add(Mood('Indikativ', [
      Tense('Präsens', _PERS_DE, P, c[0]),
      Tense('Präteritum', _PERS_DE, R, ptEndings),
      Tense('Perfekt', _PERS_DE, compound(_aux(auxName, 0), sheet.pp), _auxEnd(auxName, 0)),
      Tense('Plusquamperfekt', _PERS_DE, compound(_aux(auxName, 1), sheet.pp), _auxEnd(auxName, 1)),
      Tense('Futur I', _PERS_DE, compound(_aux('werden', 0), v), _auxEnd('werden', 0)),
      Tense(
          'Futur II',
          _PERS_DE,
          compound(_aux('werden', 0),
              '${sheet.pp} ${sheet.aux == 's' ? 'sein' : 'haben'}'),
          _auxEnd('werden', 0)),
    ]));
    moods.add(Mood('Konjunktiv II', [
      Tense('Präsens', _PERS_DE, W,
          k2 == 'w' ? _auxEnd('werden', 0) : k2.split(',')),
      Tense('Vergangenheit', _PERS_DE, compound(auxK2, sheet.pp),
          sheet.aux == 's'
              ? const ['e', 'est', 'e', 'en', 't', 'en']
              : const ['e', 'est', 'e', 'en', 'et', 'en']),
    ]));
    moods.add(Mood('Imperativ', [
      Tense('Präsens', _IMP_PER_DE, IMP, c.length > 2 ? c[2] : const []),
    ]));
    moods.add(Mood('Partizip', [
      Tense('Partizip II', ['Partizip II'], [sheet.pp],
          [sheet.pp.endsWith('en')
              ? 'en'
              : sheet.pp.endsWith('t')
                  ? 't'
                  : '']),
    ]));
    return moods;
  }
}

class _DeSheet {
  final String pp;
  final String aux;
  final String sep;
  _DeSheet._(this.pp, this.aux, this.sep);
}

/* ------------------------------------------------ facade per language - */
class ConjugTables {
  final String language;
  final ConjSet set;
  final Set<String> fromWiktionary; // verbs whose source is the Wiktionary
  /* the headwords attested by the Czech Kott dictionary ( 1878-1893 )
     of kott.db, read by lib/database.dart: an empty map for every
     other language */
  final Map<String, String> kott;
  final Fr fr;
  final En en;
  final Es es;
  final It it;
  final Pt pt;
  final De de;
  final Pl? pl;
  final Cs? cs;
  final Ro? ro;

  ConjugTables(this.language, this.set, this.fromWiktionary,
      [Map<String, SlTok>? toks, this.kott = const {}])
      : fr = Fr(set),
        en = En(set),
        es = Es(set),
        it = It(set),
        pt = Pt(set),
        de = De(set),
        pl = language == 'pl' ? Pl(set, toks ?? {}) : null,
        cs = language == 'cs' ? Cs(set, toks ?? {}) : null,
        ro = language == 'ro' ? Ro(set, toks ?? {}) : null;

  static const _stemmed = {'de': true, 'it': true, 'pt': true};

  /* Spelling variants blocked at load : old orthographies whose
   modern form is in the list ( latin ligatures and pre-1990
   diaeresis in French and Portuguese, archaic cedilla in Spanish,
   pre-1902 spellings in German, pre-1993 spellings in Romanian,
   misspelled or dialectal forms flagged by the definitions, and
   "alternative form of" variants whose corpus frequency is zero
   ( OpenSubtitles 2018 : the modern twin is in the list ), and the
   leftover dead-spelling markers the first audit missed (
   Portuguese pre-reform spellings, "disused", "formerly standard",
   "pre-1936", "Old Italian", "Early Modern"... ) ). The
   user gets one verb, not the same verb twice. */
  static const _duplicates = <String, Set<String>>{
    'fr': {
      'abandouner', 'abayer', 'abaïer', 'abeurver',
      'aboler', 'abougrir', 'absconser', 'adhærer',
      'admonéter', 'advertir', 'alcoholiser', 'alléser',
      'araméiser', 'arcbouter', 'attérir', 'céler',
      'demonstrer', 'doubter', 'débarasser', 'débequeter',
      'déjeusner', 'déjeûner', 'démèner', 'déodoriser',
      'emmaillotter', 'enchaucener', 'enkikiner', 'escofier',
      'européenniser', 'eventrer', 'exstirper', 'failler',
      'faséier', 'guèder', 'havoir', 'huyer',
      'hæsiter', 'manuelliser', 'manuéliser', 'oevrer',
      'parangoner', 'phantasier', 'phantastiquer', 'picquer',
      'pleumer', 'prædire', 'præmunir', 'præsenter',
      'præsider', 'præsumer', 'prætendre', 'prévilégier',
      'regîtrer', 'remasser', 'repatrier', 'repondre',
      'repræsenter', 'râtisser', 'réajouter', 'réenchérir',
      'sacagner', 'subtendre', 'sursoir', 'tabarnaquer',
      'ædifier', 'æstimer', 'écarbouiller', 'épatter',
    },
    'pt': {
      'acarditar', 'acceitar', 'accender', 'accentuar',
      'accionar', 'acclarar', 'accolher', 'accommodar',
      'accompanhar', 'accordar', 'accreditar', 'accumular',
      'accusar', 'activar', 'actualizar', 'actuar',
      'adherir', 'adjectivar', 'adoptar', 'advocar',
      'afectar', 'affectar', 'affirmar', 'affligir',
      'agùentar', 'agüentar', 'algraviar', 'alvorotar',
      'amaynar', 'amedorentar', 'analizar', 'anatemizar',
      'anniquilar', 'apoupar', 'apparecer', 'appellar',
      'appellidar', 'applicar', 'approvar', 'arrecear',
      'arrenegar', 'arvorecer', 'assignalar', 'assignar',
      'atenazar', 'attacar', 'attentar', 'attribuir',
      'atturar', 'atupir', 'augmentar', 'auto-sabotar',
      'baptizar', 'basculhar', 'bastecer', 'bizoiar',
      'blockear', 'cagüetar', 'callejar', 'calumniar',
      'catalizar', 'catechizar', 'ceiar', 'chimarronear',
      'chouver', 'chuveniscar', 'coarctar', 'cohibir',
      'coleccionar', 'colectar', 'colectivizar', 'collaborar',
      'collar', 'collectar', 'collocar', 'comendar',
      'cometter', 'commandar', 'commeter', 'commetter',
      'commeçar', 'communicar', 'comprehender', 'comprender',
      'concruir', 'condemnar', 'conhocer', 'connectar',
      'crear', 'crecer', 'cuydar', 'damnar',
      'decender', 'decompôr', 'dedodurar', 'demittir',
      'desactivar', 'desapparecer', 'desemmaranhar', 'desenmerdar',
      'desenvincilhar', 'desfarçar', 'deshabitar', 'desinfectar',
      'destillar', 'deyxar', 'differençar', 'differir',
      'direccionar', 'durmir', 'efectivar', 'efectuar',
      'efeituar', 'effectivar', 'effectuar', 'ejectar',
      'electrificar', 'electrizar', 'electrocutar', 'emmagrecer',
      'emmoldurar', 'emprehender', 'encarapitar', 'encayxar',
      'encorrer', 'endoudecer', 'enformar', 'enmendar',
      'ensangùentar', 'ensangüentar', 'entitular', 'entumescer',
      'esbombardear', 'escamotar', 'escoucear', 'escuitar',
      'esgravelhar', 'espacear', 'estenographar', 'estreiar',
      'exceller', 'excommungar', 'exhalar', 'exhaurir',
      'exhibir', 'exhortar', 'exsecutar', 'extender',
      'extractar', 'extranhar', 'factorizar', 'facturar',
      'fallar', 'fallecer', 'far', 'faular',
      'fluctuar', 'fracturar', 'freiar', 'freqùentar',
      'freqüentar', 'fuder', 'fulorar', 'funccionar',
      'galfinhar', 'gatanhar', 'golfejar', 'gracitar',
      'guspir', 'humidecer', 'imanizar', 'inactivar',
      'incarnar', 'inhibir', 'injectar', 'insinar',
      'inspeccionar', 'introjectar', 'laconisar', 'leccionar',
      'localisar', 'luctar', 'mammar', 'marafar',
      'mattar', 'mecher', 'metter', 'miscrar',
      'mixturar', 'morraçar', 'mossegar', 'objectar',
      'occorrer', 'occupar', 'offender', 'offerecer',
      'offertar', 'offrecer', 'ofrecer', 'oiar',
      'opprimir', 'oppôr', 'optimizar', 'ornear',
      'panfletear', 'paralizar', 'parasitear', 'peccar',
      'peleijar', 'permittir', 'pernoutar', 'photographar',
      'pindurar', 'pixar', 'practicar', 'precindir',
      'preoccupar', 'prohibir', 'projectar', 'prometter',
      'reaccender', 'receptar', 'rectificar', 'redireccionar',
      'refirir', 'reflectir', 'reguingar', 'rejeytar',
      'repairar', 'repoisar', 'reprehender', 'resingar',
      'resplandescer', 'resplendecer', 'retractar', 'salmoirar',
      'saluçar', 'scanearizar', 'scintilar', 'scintillar',
      'seccar', 'seleccionar', 'selectar', 'seqüestrar',
      'sobreestimar', 'sobresahir', 'sobresair', 'sobresaltar',
      'socceder', 'soccorrer', 'soceder', 'soffrer',
      'sospeitar', 'sospeytar', 'startar', 'studar',
      'succeder', 'succumbir', 'supplantar', 'supprimir',
      'suspeytar', 'systematizar', 'taixar', 'tchover',
      'tractar', 'tranquillizar', 'tranqùilizar', 'tranqüilizar',
      'triumphar', 'unctar', 'ussar', 'vellejar',
      'vermelhear', 'vermelhejar', 'zoiar',
    },
    'es': {
      'aborrir', 'absconder', 'acairelar', 'acalmar',
      'acañonear', 'accelerar', 'acceptar', 'acepillar',
      'acetar', 'adestrar', 'adrezar', 'ahajar',
      'alcordar', 'alevantar', 'aleviar', 'almorçar',
      'amancillar', 'amatar', 'amendrentar', 'anihilar',
      'apanicar', 'apedrar', 'apropriar', 'ascondir',
      'aser', 'aserenar', 'asondar', 'astreñir',
      'astriñir', 'atibiar', 'atonar', 'atorgar',
      'atumultuar', 'augmentar', 'averar', 'añublar',
      'baldonear', 'baldoniar', 'bambalear', 'bambanear',
      'bambonear', 'barajustar', 'baylar', 'becerrear',
      'bisbisar', 'bollir', 'bolver', 'cabrestear',
      'captivar', 'cativar', 'centellar', 'chapurrar',
      'cognocer', 'cojer', 'commover', 'compañar',
      'comprehender', 'consejar', 'constringir', 'contecer',
      'contrargumentar', 'conzederar', 'corlear', 'creyer',
      'crotorear', 'cubijar', 'cuitar', 'cuitear',
      'decacarar', 'defaultear', 'dehender', 'delgazar',
      'demaquillar', 'deprotonar', 'derraigar', 'derrelinquir',
      'desañudar', 'desbarahustar', 'descordar', 'descrecer',
      'desperar', 'dever', 'dexar', 'dezmar',
      'dimidiar', 'diminuir', 'discerner', 'disfamar',
      'disfrezar', 'dispertar', 'distilar', 'doxxear',
      'dubdar', 'efeminar', 'eligir', 'embabucar',
      'embiar', 'embotir', 'emendar', 'empanicar',
      'emperar', 'emprimir', 'enbiar', 'encatusar',
      'encomenzar', 'encorazar', 'enfastiar', 'enhastiar',
      'entibiecer', 'entropezar', 'escrebir', 'escrudiñar',
      'escurcar', 'esleer', 'eslembar', 'esleír',
      'esnorkelear', 'espedir', 'espeletear', 'espeliar',
      'esplicar', 'espresar', 'establir', 'estender',
      'estocar', 'esvarar', 'euscaldunizar', 'exceptar',
      'executar', 'exercitar', 'expermentar', 'expremir',
      'exsudar', 'fablar', 'facer', 'falagar',
      'fedatear', 'ferir', 'flonquiar', 'florescer',
      'foder', 'folgar', 'forcegear', 'fugir',
      'fuir', 'furtar', 'guachear', 'guasapear',
      'gubernar', 'harrear', 'hazer', 'hechar',
      'hoder', 'husmar', 'ijadear', 'imbiar',
      'impremir', 'inviar', 'jacer', 'janguiar',
      'judgar', 'lacrimar', 'lambear', 'lastrear',
      'linquear', 'macollar', 'magular', 'manutener',
      'marketinear', 'melezinar', 'menazar', 'menuzar',
      'mesclar', 'mortiguar', 'mostrear', 'nascer',
      'nudrir', 'ordinar', 'orgullecer', 'otar',
      'paniquiar', 'parescer', 'perar', 'performear',
      'pishpar', 'plorar', 'polir', 'prear',
      'predar', 'preveer', 'rajuñar', 'rancar',
      'rascuñar', 'recebir', 'redetir', 'reflexar',
      'render', 'rescribir', 'resolgar', 'resquilar',
      'sacodir', 'saetear', 'salvequear', 'securizar',
      'segurar', 'sequestrar', 'stanear', 'stannear',
      'subjectar', 'subministrar', 'subtilizar', 'sujuzgar',
      'sulcar', 'surcir', 'testiguar', 'tollir',
      'tractar', 'tranquear', 'transmontar', 'transtornar',
      'trasliterar', 'trasmigrar', 'trasmontar', 'trastrabillar',
      'trastrabillear', 'tribular', 'trompezar', 'urguetear',
      'valorear', 'veer', 'versionear', 'vichear',
      'whatsappear', 'yuntar', 'zarabutear', 'çabullir',
    },
    'de': {
      'activiren', 'applicieren', 'appliciren', 'appliziren',
      'apérölen', 'bequemben', 'betüddeln', 'beurtheilen',
      'brafieren', 'brafiren', 'braviren', 'cirkuliren',
      'combiniren', 'compliciren', 'concessionieren', 'construiren',
      'copiren', 'corrigiren', 'coventrisieren', 'crèmen',
      'demoliren', 'denunciren', 'dictieren', 'dictiren',
      'discutiren', 'disputiren', 'doublieren', 'dräuen',
      'elektrisiren', 'endigen', 'ergetzen', 'ertheilen',
      'evangelisiren', 'existiren', 'experimentiren', 'formiren',
      'fotographieren', 'fuddeln', 'functioniren', 'fungiren',
      'futieren', 'fönen', 'glawben', 'hercheln',
      'heylen', 'hircheln', 'hupfen', 'hörcheln',
      'hüppen', 'idealisiren', 'interessiren', 'isoliren',
      'kajolen', 'karjolen', 'kebbeln', 'knixen',
      'konsumiren', 'kritisiren', 'krosen', 'käuen',
      'locieren', 'multipliciren', 'musicieren', 'numerieren',
      'participiren', 'pexieren', 'pfriemeln', 'philosophiren',
      'placieren', 'placiren', 'plazieren', 'plumpen',
      'plumpfen', 'producieren', 'produciren', 'projicieren',
      'protestiren', 'prägeln', 'rawben', 'reactiviren',
      'realisiren', 'reguliren', 'releviren', 'replicieren',
      'repliciren', 'reproduciren', 'räuchen', 'rören',
      'rütschen', 'saisiren', 'scharmieren', 'schneuzen',
      'spingsen', 'sympathisiren', 'telephonieren', 'trensen',
      'uniformiren', 'urtheilen', 'vertheidigen', 'vertheilen',
      'verurtheilen', 'wixxen', 'yahen',
    },
    'it': {
      'abarrare', 'abarrarsi', 'abbarbare', 'abbarbarsi',
      'abboffarsi', 'abbrividire', 'abbrostire', 'abbrostolare',
      'abbrostolire', 'abbrugiare', 'abbrusciare', 'abondare',
      'accapitolare', 'accareggiare', 'accarpionare', 'accasellare',
      'accastellinare', 'acchiudere', 'accignere', 'accommiatarsi',
      'accovarsi', 'accumunare', 'acquagliare', 'addimesticare',
      'addimorare', 'addimostrare', 'addipanare', 'addolciare',
      'adequare', 'adizzare', 'adugnare', 'affazzonare',
      'affigliare', 'affralare', 'affreddarsi', 'affumigare',
      'affuocare', 'aggiucchire', 'aggranchire', 'aggricchiare',
      'aggruzzolare', 'aguagliare', 'allessare', 'ammannare',
      'ammarezzare', 'ammonticellare', 'ammotinare', 'ammulinare',
      'ancidere', 'annestare', 'annitrire', 'aocchiare',
      'aonestare', 'aontare', 'aontarsi', 'appalesare',
      'appiatare', 'approbare', 'approvisionare', 'arindare',
      'arrandellare', 'arreggimentare', 'arrisicare', 'arrolare',
      'assecurare', 'asseggiare', 'assemprare', 'assimigliare',
      'assorgere', 'assuolare', 'astraggere', 'astrignere',
      'atrovarsi', 'attalentare', 'attediare', 'attortigliare',
      'attovagliare', 'attrappire', 'auggiare', 'aumiliare',
      'aunghiare', 'auzzare', 'avvanzare', 'avvinchiare',
      'avvogliare', 'avvolvere', 'baipassare', 'barbicare',
      'beneavere', 'biasmare', 'blasmare', 'boglire',
      'breviare', 'capivolgere', 'capivoltare', 'chierere',
      'ciattare', 'circonscrivere', 'circonvolvere', 'circumcingere',
      'colcare', 'collagrimare', 'comprobare', 'condescendere',
      'conducere', 'conspargere', 'conspergere', 'coruscare',
      'coverchiare', 'crocesignare', 'crucifiggere', 'decaffeinizzare',
      'deciferare', 'defoliare', 'depingere', 'deratizzare',
      'desegretare', 'desossidare', 'destruggere', 'detorcere',
      'diboscare', 'dibucciare', 'diffinire', 'digiungere',
      'dilucidare', 'direggere', 'disconfiggere', 'discongiungere',
      'discrescere', 'discrivere', 'discuoiare', 'diseccare',
      'disgravare', 'disirare', 'dispargere', 'distrigare',
      'distrigarsi', 'disvellere', 'disverre', 'disvolgere',
      'divezzare', 'ereggere', 'escuotere', 'eshalare',
      'espargere', 'esterminare', 'fidecommettere', 'framettere',
      'giucare', 'guadambiare', 'havere', 'hospitare',
      'impresciuttire', 'impromettere', 'inalzare', 'inaspare',
      'incalappiare', 'incischiare', 'incuoiare', 'indracare',
      'informicolirsi', 'inframettere', 'infranciosare', 'inghebbiare',
      'inmillare', 'innacquare', 'innaspare', 'innastare',
      'insevare', 'insterilirsi', 'interfoliare', 'intralasciare',
      'intravienire', 'intravvenire', 'introvertere', 'introvertersi',
      'istradare', 'iudicare', 'laconeggiare', 'laldare',
      'lavorucchiare', 'lazzeggiare', 'marimettere', 'marmoreggiare',
      'menstruare', 'meschiare', 'mormoreggiare', 'morsecchiare',
      'muggiolare', 'mugiolare', 'mugliare', 'multiplicare',
      'navicare', 'negreggiare', 'nevigare', 'notomizzare',
      'obiettivizzare', 'occidere', 'ocheggiare', 'ofiziare',
      'oltrapassare', 'onnubilare', 'onrare', 'oppignorare',
      'otriare', 'paceficare', 'palatizzare', 'palettizzare',
      'pasteurizzare', 'pattovire', 'percotere', 'pergiurare',
      'precognoscere', 'prenunciare', 'prenunziare', 'presedere',
      'presummere', 'prevalicare', 'preziare', 'proeggiare',
      'proffilare', 'prosumere', 'pudellare', 'puggiare',
      'purpureggiare', 'puzzacchiare', 'rabbassare', 'rabbellire',
      'rabbottonare', 'rabbrunare', 'rabescare', 'rabuffare',
      'raccapigliarsi', 'raccennare', 'raccompagnare', 'raccomunare',
      'raccoppiare', 'raccorcire', 'racquattarsi', 'racquistare',
      'raddirizzare', 'raddormentare', 'raddossare', 'raffacciare',
      'raffibbiare', 'ragghiare', 'raggranchiare', 'rallacciare',
      'rallevare', 'ramacciare', 'rammarcare', 'rammassare',
      'rammorbidare', 'rannobilire', 'rannugolare', 'rappallottolare',
      'rappallottolarsi', 'rappianare', 'rappiccinire', 'rappressare',
      'rappropriare', 'rapprossimare', 'rappuntare', 'raspettare',
      'rassaltare', 'rassecurare', 'rassestare', 'rassignare',
      'rassumere', 'ratizzare', 'rattaccare', 'rattepidire',
      'razzuffarsi', 'reassumere', 'recapitolare', 'recettare',
      'redurre', 'refrangere', 'reluttare', 'remorchiare',
      'rempairare', 'repentirsi', 'reprovare', 'repugnare',
      'resolvere', 'resurgere', 'riaccoccare', 'riaccozzare',
      'riadoprare', 'riaffratellare', 'riaffrettare', 'riappaciare',
      'riassottigliare', 'richerere', 'ricidere', 'ricompire',
      'ricovrire', 'ricriare', 'ridimandare', 'ridirizzare',
      'rifiancare', 'rifrigerare', 'rigittare', 'rigiuocare',
      'riguernire', 'rilagrimare', 'rimattonare', 'rimbarcare',
      'rimbarcarsi', 'rimegliorare', 'rimendare', 'rimpiegare',
      'rincarnarsi', 'rincoraggire', 'rincorarsi', 'rinfichisecchire',
      'rinfocare', 'rinnaffiare', 'rinovellare', 'rintepidire',
      'rintorbidire', 'rinvestire', 'rinviliare', 'ripercotere',
      'ripignere', 'ripingere', 'ripolire', 'riprovedere',
      'risanguare', 'riscotere', 'risgomberare', 'rispergere',
      'risurgere', 'ritondare', 'rivocare', 'rugomare',
      'sagrificare', 'satisfare', 'sbadagliare', 'sbaudire',
      'sbavigliare', 'sbernare', 'sbevicchiare', 'sbevucchiare',
      'sbiasciare', 'sboglientare', 'sboscare', 'scalappiare',
      'scalterire', 'scandalezzare', 'scapotare', 'scaracciare',
      'scarcare', 'scariolare', 'scarpicciare', 'scaruffare',
      'scekerare', 'scelerare', 'schioccolare', 'scignere',
      'sciolvere', 'scioprare', 'scognoscere', 'scommunicare',
      'scoverchiare', 'scovrire', 'scrivicchiare', 'scruttinare',
      'sdimenticare', 'sdimezzare', 'sdipanare', 'segnoreggiare',
      'sembiare', 'sfendere', 'sfrisare', 'sfrucugliare',
      'sfruguliare', 'sgargarizzare', 'sgavazzare', 'sghignare',
      'sgrigiolare', 'sgrovigliolare', 'sguernire', 'sgurare',
      'slentare', 'smelare', 'smenticare', 'smerlettare',
      'smozzare', 'snerbare', 'sobbillare', 'sofferere',
      'sofferire', 'soffolgere', 'soppellire', 'soprabbondare',
      'sopraccaricare', 'sopraeccitare', 'soprainnestare', 'sopralimentare',
      'soprallineare', 'soprantendere', 'soprapagare', 'sopraporre',
      'soprapporre', 'soprasegnare', 'soprastampare', 'sopreccitare',
      'soprinnestare', 'sospicciare', 'sospignere', 'sottigliare',
      'sottodividere', 'sottogiacere', 'sovraimporre', 'sovranzare',
      'sovrariscaldare', 'sovresporre', 'spiegacciare', 'spoltrire',
      'spuleggiare', 'squaccherare', 'squatrare', 'statizzare',
      'stinguere', 'strabattersene', 'strasformare', 'stregnere',
      'struciare', 'stubare', 'subbollire', 'subsistere',
      'suffiggere', 'suffolcere', 'suffondere', 'suffulcere',
      'sustanziare', 'svolvere', 'tencionare', 'tesorizzare',
      'tipicizzare', 'torcigliare', 'transandare', 'transandarsi',
      'transcrivere', 'transfondere', 'translitterare', 'transubstanziare',
      'transvedere', 'trasvedere', 'trasvolgere', 'travarcare',
      'travolvere', 'tribuire', 'trucchiare', 'ulolare',
      'usolare', 'vangelizzare', 'venducchiare', 'vicitare',
      'zizzagare',
    },
    'pl': {
      'adjustować', 'adjutantować', 'brząkać', 'flexować',
      'foljować', 'lubieć', 'nienawidzieć', 'odkaszliwać',
      'odprzedawać', 'usynowiać', 'wynarodawiać', 'wyłanczać',
      'włanczać', 'zabluffować', 'zadawalać',
    },
    'ro': {
      'acufunda', 'acățăra', 'adevăra', 'adimeni',
      'adurmeca', 'adânca', 'afrunta', 'aghezmui',
      'amelița', 'amirosi', 'amurți', 'apipăi',
      'ardica', 'arendui', 'aridica', 'arvoni',
      'asvârli', 'asămălui', 'ațița', 'bagiocuri',
      'balanța', 'batgiocura', 'bejănări', 'bihindisi',
      'blăstema', 'blăstăma', 'bodrogăni', 'bolmoji',
      'bori', 'busumfla', 'bădădui', 'bălmoji',
      'catigorisi', 'cerșitori', 'cesti', 'cetereza',
      'ceti', 'cetăra', 'chefului', 'chichi',
      'chihoti', 'chili', 'chilăvi', 'chiții',
      'cionta', 'cionti', 'ciopăți', 'ciorăi',
      'cioșmăli', 'clențeni', 'clențăni', 'cletena',
      'cletina', 'clopoti', 'colcoti', 'congedia',
      'conrupe', 'coprinde', 'corcoli', 'coți',
      'croncăi', 'cumpeni', 'cuperi', 'cutropi',
      'cutrupi', 'cârcni', 'datori', 'deparaia',
      'deplini', 'derdica', 'derege', 'dereteca',
      'derădica', 'derăteca', 'descomplecta', 'descălica',
      'desdoi', 'desjuca', 'desmânta', 'desmăța',
      'desobișnui', 'despersonaliza', 'despopula', 'desprețui',
      'deszice', 'dezmeteci', 'deșăla', 'dirdica',
      'discoperi', 'disolva', 'dispărți', 'distăinui',
      'dizerta', 'dizlipi', 'dizmierda', 'dizvăli',
      'dojăni', 'domiri', 'dondăi', 'duhuri',
      'dăini', 'dămoli', 'dăndăni', 'dăscoperi',
      'esplica', 'expulsa', 'feliuri', 'ferestui',
      'ființi', 'filosofi', 'firitisi', 'frângi',
      'fârși', 'fălfâi', 'gogoli', 'gonguri',
      'gugiuli', 'gunoia', 'gâfui', 'găinița',
      'heretisi', 'hihoti', 'horcăni', 'horipila',
      'horopsi', 'hrăpi', 'hultui', 'hârșcâi',
      'hârșii', 'hămisi', 'hărăci', 'iefteni',
      'ierosi', 'igni', 'inamora', 'interceda',
      'irumpe', 'ispovedi', 'ispovedui', 'iții',
      'jecui', 'jăcui', 'lehămeți', 'lihăi',
      'lunga', 'maimuța', 'matufi', 'micșura',
      'miera', 'mlădi', 'moci', 'mucuri',
      'mulcomi', 'mursica', 'mustrului', 'nedumiri',
      'nemulțămi', 'neteza', 'nizui', 'nădejdui',
      'obicinui', 'obiciui', 'obrânti', 'ogoia',
      'olăcăi', 'omogeneiza', 'orbăcăi', 'ospeta',
      'ospita', 'otcârmui', 'paingini', 'parastui',
      'pefuga', 'pitroci', 'pituli', 'plesnevi',
      'plihtisi', 'ploști', 'plăzmui', 'pohti',
      'pomi', 'popistri', 'porocli', 'poronci',
      'preferi', 'premeni', 'prenoi', 'primbla',
      'primini', 'privighea', 'probi', 'profesui',
      'propovedui', 'propăvădui', 'provi', 'prubului',
      'prânzui', 'pufui', 'purceda', 'pustia',
      'putredi', 'pârpâli', 'păinjini', 'părpăli',
      'părăgeni', 'păscări', 'refugi', 'repeți',
      'resti', 'rumpe', 'răgni', 'rătunji',
      'răzi', 'răzima', 'scamota', 'schimosi',
      'schinteia', 'schiopa', 'schiopăta', 'scormoli',
      'scripi', 'secfestra', 'sfichiui', 'sfulgera',
      'sfărăma', 'sii', 'silabiza', 'smicuri',
      'smânci', 'sorți', 'spovedui', 'stecli',
      'sterpezi', 'stinchi', 'stinghiri', 'strejui',
      'strevedea', 'strimtori', 'străgăni', 'substitua',
      'sufulca', 'sulimini', 'supția', 'surguni',
      'surupa', 'sălbătăci', 'tecsui', 'tigni',
      'torăi', 'trimete', 'trăgăna', 'tâmpla',
      'tărăgăi', 'tărăgăia', 'ui', 'umila',
      'undoia', 'urdi', 'urduca', 'vestezi',
      'veștezi', 'vești', 'vicoli', 'vince',
      'viția', 'voame', 'vrăvui', 'vâji',
      'vânsli', 'vâsla', 'văcui', 'zdrumeca',
      'zdrângăni', 'zdrăncăni', 'zgrebuli', 'zgribura',
      'zgriburi', 'zimbi', 'zingheni', 'zingăni',
      'zmeri', 'zminti', 'zmuci', 'zmâci',
      'zugruma', 'zupui', 'îmbla', 'îmbrânca',
      'îmbrățoșa', 'îmbumbia', 'îmfla', 'împrietini',
      'împuta', 'împăiejena', 'împăienjini', 'împăinjeni',
      'împăinjini', 'împărechea', 'înaugura', 'înaura',
      'încetina', 'înciripa', 'încotoșma', 'încotoșmăni',
      'încumăta', 'încunjura', 'încăpăstri', 'înfla',
      'înfulica', 'înfășca', 'înfățoșa', 'îngenunchia',
      'îngălbini', 'înlăcrăma', 'înnomoli', 'înnoroia',
      'înstreina', 'întrerumpe', 'întunerici', 'învecinici',
      'învestmânta', 'învolba', 'învrâsta', 'șindili',
      'șirui', 'șopoi', 'șpiona', 'știrba',
      'țișni', 'țârcâi',
    },
    'cs': {
      'coufat', 'dočekat', 'polemisovat', 'pulerovat',
      'uvodit', 'zervat', 'zsinat', 'zábnout',
      'zšeřet',
    },
  };

  /* The English blocklist, two audit waves.
   Wave 1 ( lexicon audit ) : words that are not verbs ( the
   historical filter of tools/clean_en.py only checked that the word
   itself appeared in the OpenSubtitles frequency list, so "lifeboat"
   or "they" passed ) and obsolete spellings of entries that are
   already in the list ( "acknowledg", "joyn", "preferr"... the
   modern forms are present ). The criterion : the word appears at
   least 100 times in the corpus ( en_full.txt of
   hermitdave/FrequencyWords, used for the audit only, nothing
   embedded ) while none of its inflected forms does, or the word
   never appears and its definition marks it as a form of another
   entry. Rare but genuine verbs found among the prefix candidates
   ( "resum", "defin", "adulter", "entwin"... ) stay, and so do the
   archaic and dialect verbs ( "thou", "keck", "mardle", "swike",
   "slub"... ).
   Wave 2 ( old spellings ) : the entries whose definition marks them
   as an obsolete, archaic, dated, nonstandard, eye-dialect or
   misspelled form of another word ( "beholde", "chuse", "shew",
   "supercede", "teeth"... ). The standard verbs whose definition
   kept only a variant sense ( "rain", "dose", "loose", "peak",
   "hurdle", "keel", "rook", "clout" ) stay : their definitions need
   a fix in the workshop, not a removal. The audit also drops the
   "alternative form of" variants with zero corpus frequency
   ( OpenSubtitles 2018 : "stymy", "rarify", "zombiefy"... ), plus
   the Early Modern spelling "clowd". */
  static const _enDrops = <String>{
      'abend', 'abhore', 'abject', 'about',
      'abrade', 'absolue', 'abutt', 'acceed',
      'accession', 'achoo', 'acknowledg', 'acquite',
      'acrobat', 'acute', 'adde', 'adequate',
      'adjective', 'adjudg', 'admin', 'administre',
      'aduantage', 'advent', 'adward', 'aeriate',
      'aeroplane', 'affection', 'affidavit', 'affixe',
      'afterthought', 'agenda', 'aggro', 'ahem',
      'ahoy', 'airplane', 'airship', 'ajar',
      'akin', 'aknow', 'alay', 'alcove',
      'allarme', 'alledg', 'alledge', 'allegge',
      'allegory', 'alleluia', 'allowance', 'alphabet',
      'alt', 'altre', 'alum', 'amalgam',
      'amen', 'amit', 'ammo', 'amok',
      'amuze', 'ancestor', 'anecdote', 'annalise',
      'anniversary', 'annoint', 'answere', 'anthem',
      'antic', 'antidote', 'anything', 'anæsthetise',
      'apartheid', 'appeall', 'appeare', 'appel',
      'appointe', 'apprize', 'arbiter', 'archetype',
      'archipelago', 'argy', 'aright', 'arize',
      'arme', 'artifice', 'asbestos', 'ashen',
      'ashtray', 'askant', 'aske', 'assaile',
      'asterisk', 'asunder', 'asylum', 'atheist',
      'attone', 'attorney', 'attrition', 'aught',
      'augure', 'auntie', 'authourize', 'automobile',
      'autumn', 'availe', 'aventure', 'avise',
      'avize', 'ayme', 'babbit', 'babish',
      'bace', 'backdrop', 'backgammon', 'backhoe',
      'backup', 'bairn', 'balderdash', 'ballad',
      'ballance', 'ballet', 'ballroom', 'bamboo',
      'banco', 'banister', 'banzai', 'bap',
      'barbacue', 'barbershop', 'barkeep', 'barney',
      'barr', 'barrette', 'barrier', 'baseline',
      'basin', 'bastille', 'bastion', 'bathroom',
      'batman', 'batmobile', 'baton', 'batoon',
      'battalion', 'bayt', 'beau', 'beely',
      'beeswax', 'beetroot', 'begum', 'behest',
      'beholde', 'bein', 'bellows', 'belye',
      'benedict', 'benny', 'bering', 'bestirre',
      'beta', 'betty', 'bile', 'billboard',
      'billit', 'binky', 'biography', 'biscuit',
      'bistro', 'bivouack', 'blackboard', 'blackout',
      'blanco', 'blart', 'blate', 'blech',
      'blesse', 'blinder', 'bloud', 'blowe',
      'blowhole', 'bluestone', 'blurr', 'boad',
      'bogan', 'bogle', 'boilerplate', 'bolero',
      'bonafy', 'bonjour', 'bonsai', 'booh',
      'booster', 'booty', 'borrowe', 'borry',
      'bose', 'bounch', 'bourgeois', 'bourgeon',
      'bout', 'bovver', 'bowe', 'boxcar',
      'boyl', 'boyle', 'braille', 'brainchild',
      'braize', 'brat', 'bravado', 'brawn',
      'breake', 'brian', 'brilliant', 'bringe',
      'brisk', 'brit', 'broadsword', 'broche',
      'brod', 'broderick', 'broid', 'brooch',
      'brownstone', 'brunt', 'brusque', 'brust',
      'brute', 'budg', 'bulldozer', 'buller',
      'bumper', 'bund', 'bunghole', 'burie',
      'burlap', 'burlesque', 'burthen', 'burye',
      'busybody', 'buz', 'byline', 'cablegram',
      'cabob', 'cachet', 'cad', 'cade',
      'calamine', 'calypso', 'camcorder', 'camisole',
      'canary', 'cancan', 'cancell', 'canister',
      'canton', 'canvas', 'capisce', 'carbon',
      'carbone', 'cark', 'carney', 'carny',
      'carrie', 'carroll', 'carton', 'cary',
      'cataract', 'caterpillar', 'cavalcade', 'cavalier',
      'celibate', 'cellphone', 'cese', 'chace',
      'chagrine', 'chalkboard', 'challange', 'cham',
      'chamois', 'champagne', 'champo', 'champoo',
      'charleston', 'chaunce', 'chaunge', 'chaunt',
      'chear', 'checklist', 'checkpoint', 'cheddar',
      'cheere', 'cheeseburger', 'chemo', 'chevron',
      'chevy', 'chimney', 'chimp', 'chirre',
      'choake', 'chopstick', 'choque', 'chowder',
      'chrysalis', 'chump', 'chuse', 'cigarette',
      'circular', 'circumcize', 'claime', 'clambake',
      'clammer', 'claret', 'clarion', 'cleer',
      'climate', 'climber', 'clipboard', 'clit',
      'cloath', 'cloke', 'clowd', 'cloye',
      'cloyster', 'cocaine', 'cocke', 'cocky',
      'codle', 'collor', 'colony', 'colt',
      'combo', 'comely', 'commonplace', 'compassionate',
      'complane', 'compleat', 'comptrol', 'comptroll',
      'concession', 'concise', 'conclave', 'concord',
      'cond', 'conde', 'condem', 'condiment',
      'confesse', 'confirme', 'confluence', 'confronte',
      'conga', 'congee', 'conne', 'conquire',
      'cons', 'consarn', 'consensus', 'considre',
      'conspiracy', 'constable', 'conster', 'constitue',
      'context', 'contrary', 'controll', 'convo',
      'cookie', 'coole', 'coom', 'coosin',
      'coppy', 'corona', 'cotillion', 'cotter',
      'countdown', 'counteroffer', 'counterpart', 'countre',
      'countrol', 'countryfy', 'coure', 'cousin',
      'cowgirl', 'coxswain', 'coyote', 'coöperate',
      'coördinate', 'crafte', 'cranberry', 'crandall',
      'cravat', 'craven', 'crayfish', 'credence',
      'creed', 'creese', 'crescent', 'crie',
      'critic', 'crocodile', 'crossbar', 'crosswalk',
      'croud', 'crème', 'culvert', 'cumbre',
      'cund', 'cupcake', 'cursor', 'curt',
      'cutlass', 'cyclone', 'cylinder', 'dacoit',
      'dado', 'daemonize', 'daily', 'dander',
      'dandruff', 'dandyfy', 'danton', 'darling',
      'dashboard', 'dass', 'dateline', 'daunce',
      'dearth', 'deckhand', 'decon', 'deeme',
      'defie', 'defraude', 'delate', 'delighte',
      'deline', 'delta', 'demerit', 'deminish',
      'depech', 'depeche', 'deposite', 'depretiate',
      'deprieve', 'deputy', 'derrick', 'desecate',
      'despose', 'destroi', 'determin', 'detriment',
      'devan', 'develope', 'devide', 'devoid',
      'devorce', 'devore', 'diamond', 'dich',
      'dictionary', 'didgeridoo', 'dinghy', 'dingy',
      'dink', 'disc', 'disclaimer', 'disdaine',
      'disgest', 'disguize', 'disheart', 'disinformation',
      'dispassionate', 'dispell', 'dispence', 'dispise',
      'disproportionate', 'dispurse', 'disrepair', 'disservice',
      'disspell', 'distaste', 'disturbe', 'ditto',
      'ditty', 'dividend', 'divise', 'doat',
      'doctorate', 'dod', 'dodd', 'doge',
      'dolt', 'dominatrix', 'donner', 'doorknob',
      'doppler', 'dotcom', 'dough', 'dougie',
      'dowdy', 'dowry', 'dragge', 'dram',
      'drawe', 'drein', 'dubble', 'duchess',
      'dulce', 'eager', 'earnest', 'earthen',
      'eate', 'echelon', 'ecstasy', 'egge',
      'ehh', 'elder', 'electro', 'elevator',
      'emblem', 'embrew', 'emerald', 'emerse',
      'empart', 'empassion', 'emplore', 'empress',
      'emprint', 'emprison', 'emulsion', 'enamell',
      'encite', 'enclave', 'encur', 'endict',
      'enema', 'enemy', 'enflame', 'engendre',
      'engle', 'engraff', 'engrosse', 'enherit',
      'enherite', 'enioy', 'ensemble', 'entend',
      'entre', 'envelope', 'envolve', 'epicentre',
      'epilogue', 'epoch', 'epstein', 'equivalent',
      'errand', 'ert', 'escalade', 'escalator',
      'escallop', 'escalop', 'esquire', 'esteeme',
      'evergreen', 'evesdrop', 'eww', 'examin',
      'excede', 'exception', 'exchequer', 'exclame',
      'exec', 'exemplifie', 'exhibition', 'exhilirate',
      'expell', 'explane', 'expresse', 'extasy',
      'fabric', 'fack', 'faggot', 'fagot',
      'faile', 'failsafe', 'faine', 'falsetto',
      'fanfare', 'fanta', 'farl', 'fastball',
      'faulter', 'favourite', 'fawk', 'fayne',
      'fcuk', 'feare', 'feat', 'feedback',
      'fellowship', 'femme', 'fey', 'fiat',
      'fiesta', 'fifth', 'figger', 'filtre',
      'financier', 'fingertip', 'first', 'fisk',
      'fixture', 'fiz', 'flask', 'flawless',
      'flimsy', 'flitt', 'floorboard', 'flophouse',
      'flowe', 'flurt', 'flypaper', 'fock',
      'foghorn', 'folio', 'foller', 'followe',
      'fook', 'foolproof', 'forebear', 'forefront',
      'foreskin', 'forestal', 'foreward', 'forstall',
      'fourth', 'foxtrot', 'foyle', 'freighten',
      'frick', 'friz', 'frize', 'frolick',
      'frollick', 'frontier', 'frump', 'fuffle',
      'fug', 'fugitive', 'fuk', 'fukk',
      'fulfull', 'fuller', 'fullfill', 'fully',
      'fuq', 'fuxk', 'galaxy', 'gallant',
      'gambit', 'gangreen', 'gangway', 'gaol',
      'gard', 'garde', 'garnett', 'gaston',
      'gateway', 'gauze', 'gazelle', 'gearshift',
      'gecko', 'gelatin', 'geno', 'genre',
      'ghetto', 'giddy', 'gillie', 'gingerbread',
      'gipsy', 'giro', 'gist', 'git',
      'giue', 'glad', 'gladen', 'glase',
      'glib', 'globe', 'glum', 'glyde',
      'goalie', 'godmother', 'golly', 'gondola',
      'goober', 'goodfellow', 'goodmorning', 'goodnight',
      'gook', 'gout', 'gove', 'grammar',
      'grane', 'granny', 'grape', 'graphite',
      'graunt', 'gravell', 'gravy', 'greenhouse',
      'greete', 'gren', 'grob', 'grocer',
      'grocery', 'grone', 'groop', 'grotesque',
      'grove', 'growe', 'gruff', 'guarde',
      'guideline', 'guist', 'gulf', 'gullet',
      'guyle', 'gypsey', 'gypsie', 'haet',
      'hairbrush', 'halal', 'halfback', 'haloo',
      'hamburg', 'handbag', 'handbrake', 'handsome',
      'handyman', 'hank', 'harbinger', 'hardship',
      'harrass', 'harten', 'hask', 'hatter',
      'hault', 'hav', 'havoc', 'header',
      'headlong', 'headshot', 'heark', 'heaven',
      'helicopt', 'helix', 'helpe', 'hence',
      'herry', 'hev', 'hiccough', 'higher',
      'highway', 'hilight', 'hillbilly', 'hindre',
      'hippodrome', 'hipster', 'hist', 'history',
      'hlep', 'hmph', 'hoarse', 'hoedown',
      'hoke', 'holocaust', 'honer', 'honest',
      'honnor', 'honnour', 'hooray', 'horlicks',
      'hormone', 'hosanna', 'hotch', 'hotline',
      'hotter', 'hough', 'hould', 'housemaid',
      'howitzer', 'hoyst', 'huckleberry', 'hugger',
      'hullabaloo', 'hullo', 'human', 'hurray',
      'husher', 'huss', 'hussle', 'huswife',
      'hutch', 'huxter', 'huzzah', 'hyde',
      'hydraulick', 'hye', 'hyperspace', 'hyphen',
      'hypo', 'ibuprofen', 'ident', 'iggy',
      'ignoramus', 'illegitimate', 'imagin', 'imbathe',
      'imbower', 'impeed', 'imperfect', 'imploy',
      'impoison', 'impression', 'impromptu', 'improper',
      'impune', 'inamor', 'incircle', 'incloister',
      'inclose', 'incourage', 'incumber', 'indirect',
      'indorse', 'indue', 'inert', 'infant',
      'infantalize', 'inforce', 'infranchise', 'injest',
      'injoin', 'injoy', 'innate', 'innuendo',
      'inroll', 'insolence', 'instal', 'instant',
      'insue', 'interceed', 'interduce', 'interference',
      'interne', 'inthrall', 'intice', 'intitle',
      'intricate', 'intro', 'intrust', 'inwood',
      'iodine', 'item', 'iudge', 'jamboree',
      'jargon', 'jark', 'jawn', 'jelk',
      'jenny', 'jerry', 'jess', 'jetpack',
      'jetty', 'jewelry', 'jiff', 'joan',
      'jobe', 'jogger', 'jole', 'jong',
      'jook', 'joyn', 'joyne', 'joystick',
      'juarez', 'judg', 'jukebox', 'justifie',
      'kaiak', 'kak', 'kang', 'kangaroo',
      'kelp', 'kemp', 'kerb', 'kerchief',
      'kest', 'keyhole', 'keyword', 'kiddy',
      'kin', 'kisse', 'kitchen', 'kiwi',
      'klaxon', 'kline', 'klondike', 'klunk',
      'knap', 'knapsack', 'knaw', 'knockdown',
      'kreese', 'kudo', 'kudos', 'labyrinth',
      'lacker', 'lackey', 'lady', 'laird',
      'lampshade', 'lancet', 'lantern', 'laptop',
      'larf', 'larum', 'lassu', 'lau',
      'laudanum', 'laughe', 'launce', 'laundress',
      'laureate', 'lavender', 'lawn', 'layaway',
      'laye', 'layout', 'lazo', 'lear',
      'ledger', 'legate', 'legend', 'leper',
      'lern', 'lesion', 'levee', 'leven',
      'levin', 'lew', 'lewd', 'lewk',
      'lex', 'lexicon', 'licence', 'lichen',
      'liek', 'lifeboat', 'lighter', 'lightweight',
      'likeness', 'limpet', 'linchpin', 'lindy',
      'liner', 'liniment', 'lint', 'liqueur',
      'liquour', 'lisen', 'lissen', 'lite',
      'loam', 'loath', 'locust', 'logic',
      'loike', 'looke', 'looove', 'lothe',
      'loue', 'louse', 'lout', 'lowen',
      'lowercase', 'lozenge', 'luigi', 'lumbago',
      'lux', 'lyme', 'lyre', 'maa',
      'mab', 'madam', 'madder', 'mademoiselle',
      'magpie', 'maime', 'main', 'maistre',
      'maligne', 'mama', 'mamma', 'manace',
      'maneuvre', 'mango', 'manifesto', 'manifold',
      'manoeuver', 'marconi', 'marge', 'marke',
      'marmalade', 'marquee', 'marre', 'marzipan',
      'mason', 'masque', 'matinee', 'mattress',
      'mayhem', 'mayonnaise', 'maypole', 'meager',
      'meagre', 'meaow', 'meaw', 'medallion',
      'medle', 'medley', 'medly', 'meeker',
      'meemaw', 'meeow', 'melee', 'member',
      'membership', 'meng', 'menu', 'merchant',
      'mercury', 'merengue', 'meridian', 'meringue',
      'meteor', 'method', 'metre', 'metric',
      'mezzanine', 'mice', 'microfiche', 'microphone',
      'milestone', 'milke', 'milord', 'milt',
      'mimick', 'minde', 'ministre', 'minivan',
      'minnow', 'minse', 'minx', 'mirage',
      'mirk', 'mishap', 'misle', 'misnomer',
      'misshapen', 'mister', 'mistress', 'mitten',
      'modell', 'molehill', 'mollifie', 'mone',
      'monolith', 'monument', 'morne', 'morris',
      'morrow', 'moser', 'mosquito', 'motive',
      'motley', 'moto', 'motto', 'mouch',
      'mouthwash', 'msg', 'muffin', 'mullah',
      'mumm', 'mung', 'murther', 'museum',
      'music', 'musk', 'mustang', 'musty',
      'muzak', 'nadir', 'namaste', 'namesake',
      'nance', 'nappy', 'nasty', 'neal',
      'negative', 'negociate', 'nether', 'nevermind',
      'newt', 'nig', 'nightcap', 'nimble',
      'ninth', 'nipper', 'noddy', 'noint',
      'noon', 'norther', 'nought', 'noun',
      'nub', 'nuss', 'nutmeg', 'nymph',
      'oak', 'obelisk', 'oblique', 'oblivion',
      'oblong', 'obscene', 'obtein', 'obtuse',
      'occurre', 'ochre', 'octave', 'offre',
      'offstage', 'okeh', 'olden', 'omelette',
      'onshore', 'onward', 'oooh', 'oops',
      'oopsie', 'oopsy', 'oose', 'opaque',
      'oracle', 'ordre', 'organ', 'ostend',
      'ouse', 'outdoor', 'outfield', 'outhouse',
      'outlook', 'outmaneuvre', 'outright', 'outward',
      'overbite', 'overhall', 'overland', 'oversight',
      'overtime', 'overture', 'oxydize', 'ozone',
      'pachinko', 'pacquet', 'pact', 'palace',
      'palate', 'palisado', 'palmer', 'palp',
      'panick', 'paperback', 'parable', 'paradise',
      'paraffin', 'paraffine', 'paragon', 'paralell',
      'paramour', 'parish', 'passe', 'passport',
      'pastime', 'patchwork', 'patrole', 'patron',
      'patronage', 'patroness', 'patten', 'paunch',
      'pawaw', 'peanut', 'pearce', 'peece',
      'peekaboo', 'penance', 'penknife', 'penthouse',
      'perce', 'percieve', 'perculate', 'permission',
      'persever', 'persue', 'pert', 'pertect',
      'pestle', 'pewter', 'phantasie', 'phantasize',
      'phantasy', 'phaze', 'phonebook', 'phoney',
      'phonograph', 'phosphate', 'phuck', 'phwoar',
      'physick', 'piano', 'pickaback', 'picknick',
      'picquet', 'pikey', 'pilfre', 'pinata',
      'pincushion', 'pinhole', 'piquet', 'piston',
      'pix', 'piñata', 'placard', 'plasma',
      'platinum', 'playe', 'playlist', 'pledg',
      'plonge', 'plover', 'pluto', 'plywood',
      'podium', 'polaroid', 'polite', 'pollack',
      'pollen', 'polo', 'pomp', 'porcelain',
      'pornography', 'possession', 'postcard', 'postcode',
      'postscript', 'pourtray', 'poynt', 'poyson',
      'poze', 'praize', 'prayse', 'preace',
      'preamble', 'prease', 'precaution', 'preceed',
      'preference', 'preferr', 'preferre', 'prefixe',
      'prelate', 'prelude', 'prentice', 'presence',
      'pretension', 'pretex', 'prevaile', 'preve',
      'priestess', 'primrose', 'pringle', 'problem',
      'procede', 'proclaime', 'proclame', 'profound',
      'proin', 'prologue', 'pronunce', 'prophane',
      'proportionate', 'proverb', 'provost', 'psalm',
      'pulley', 'pulver', 'punishe', 'puppy',
      'pur', 'pyke', 'pyne', 'quahog',
      'quap', 'quarrell', 'quartermaster', 'quay',
      'questionnaire', 'quich', 'quick', 'quicksilver',
      'quid', 'quile', 'quinine', 'quintessence',
      'quire', 'quirk', 'quitter', 'quod',
      'quotient', 'rabat', 'racquet', 'radium',
      'raff', 'ragoo', 'ragout', 'ragtime',
      'railly', 'raisin', 'rampart', 'rancor',
      'random', 'rarify', 'rassle', 'ratatouille',
      'rathole', 'rattan', 'ravine', 'raw',
      'rawk', 'reasearch', 'rebate', 'recal',
      'recc', 'recken', 'reckin', 'reclame',
      'recompence', 'recoupe', 'redcoat', 'reddit',
      'redresse', 'reech', 'reflex', 'refuge',
      'regarde', 'registre', 'reigne', 'reindeer',
      'rejoyce', 'religion', 'relize', 'remaine',
      'remembrance', 'remembre', 'remission', 'renate',
      'rencontre', 'rendevous', 'rendre', 'rense',
      'renter', 'renue', 'repartee', 'repast',
      'repeate', 'repetition', 'reprize', 'requit',
      'reservoir', 'resin', 'respeck', 'reticence',
      'retrate', 'returne', 'reveale', 'revenue',
      'reverie', 'revision', 'revv', 'rhapsody',
      'rhime', 'rhubarb', 'rieve', 'riggle',
      'righteous', 'rightwise', 'rike', 'rind',
      'ringtone', 'risque', 'ritz', 'rize',
      'roadshow', 'roap', 'romage', 'ronne',
      'roop', 'rosa', 'rost', 'roule',
      'roulette', 'roundabout', 'rowl', 'rowle',
      'rowse', 'royster', 'rubble', 'rubicon',
      'ruby', 'ruddy', 'rugby', 'ruler',
      'sabe', 'sacrify', 'saddlebag', 'saffron',
      'sailboat', 'salam', 'salamander', 'saliva',
      'saltpeter', 'salvation', 'sammy', 'sanguine',
      'sarcophagus', 'sark', 'sarse', 'sarve',
      'satin', 'saucepan', 'saucer', 'sauna',
      'sauter', 'sawmill', 'sax', 'saye',
      'scabbard', 'scarlet', 'scath', 'scavenger',
      'scetch', 'schmooz', 'schoolgirl', 'scimitar',
      'scissors', 'scituate', 'scourse', 'scow',
      'scower', 'screenplay', 'scrutiny', 'scuttlebutt',
      'sean', 'sease', 'seeme', 'seine',
      'selfie', 'seme', 'semtex', 'seperate',
      'sepulchre', 'sequest', 'serenate', 'serene',
      'sermon', 'serpent', 'servo', 'sesh',
      'setter', 'sewer', 'shabby', 'shale',
      'shalom', 'shanty', 'sharon', 'shawl',
      'sheath', 'sheen', 'shende', 'shepard',
      'sheperd', 'shephard', 'sherpa', 'shet',
      'shew', 'shie', 'shish', 'shmoke',
      'shoestring', 'shreek', 'shrieve', 'shrub',
      'sht', 'sicker', 'sideboard', 'sidewinder',
      'siesta', 'signall', 'sinkhole', 'sinn',
      'sinne', 'sirup', 'sixth', 'skee',
      'skeer', 'skelter', 'skillet', 'skimmer',
      'skum', 'skuttle', 'skyline', 'sleepe',
      'sleeper', 'slurry', 'smartass', 'smight',
      'smoak', 'smutty', 'snapper', 'snapshot',
      'snee', 'snifter', 'snowflake', 'soccer',
      'soder', 'sofa', 'soliloquy', 'sollicit',
      'solution', 'somber', 'sombre', 'something',
      'sooth', 'sooty', 'sophonsify', 'soprano',
      'souce', 'souther', 'spanish', 'sparse',
      'spate', 'spatula', 'spaye', 'spean',
      'spect', 'speedy', 'sphere', 'spie',
      'spight', 'spirt', 'spleen', 'spoiler',
      'spooner', 'spose', 'spouse', 'sprat',
      'spreadsheet', 'spred', 'sprinkler', 'spue',
      'spunge', 'spye', 'squab', 'squadron',
      'squid', 'ssh', 'stagecoach', 'staht',
      'staircase', 'stance', 'standarize', 'standby',
      'stap', 'starboard', 'statistic', 'stayne',
      'steale', 'steamer', 'stear', 'steare',
      'steddy', 'stereo', 'stern', 'sterve',
      'stich', 'stig', 'stile', 'stiletto',
      'stipend', 'stoak', 'stomack', 'stopgap',
      'storehouse', 'stoup', 'strait', 'stranglehold',
      'strawberry', 'strow', 'strowl', 'studder',
      'studie', 'stuf', 'stuffe', 'stupor',
      'stymy', 'subculture', 'subdivision', 'sublime',
      'subpena', 'substance', 'substantive', 'subtext',
      'subtle', 'succede', 'sui', 'suitor',
      'sulfur', 'sullen', 'sumach', 'summersault',
      'summerset', 'sump', 'sunlight', 'sunscreen',
      'supercede', 'supervize', 'supreme', 'swage',
      'swaller', 'swallowe', 'sweare', 'sweater',
      'swiss', 'switchblade', 'switchboard', 'switcheroo',
      'swound', 'sycophant', 'syncronise', 'syncronize',
      'synonym', 'synth', 'syre', 'sythe',
      'séance', 'tabby', 'taber', 'tabernacle',
      'tabloid', 'tabor', 'taco', 'tact',
      'taft', 'tagline', 'tailpipe', 'talcum',
      'talke', 'tallyho', 'tambourine', 'tammy',
      'tandem', 'tanker', 'tantamount', 'tapestry',
      'tapeworm', 'tardy', 'tariff', 'tarpaulin',
      'tartan', 'tatu', 'tawk', 'tawny',
      'taxicab', 'teakettle', 'teasle', 'teaspoon',
      'teaze', 'teazle', 'tedder', 'teeth',
      'telegramme', 'television', 'televize', 'template',
      'temple', 'tendre', 'tenfold', 'tenth',
      'termite', 'testament', 'tetch', 'tetris',
      'thanke', 'theorem', 'they', 'thickness',
      'thimble', 'thinck', 'thinke', 'threefold',
      'thrist', 'thunderbolt', 'tiara', 'tiffin',
      'tiller', 'timeline', 'tincture', 'tinfoil',
      'tirade', 'titch', 'tod', 'toenail',
      'togo', 'tolerance', 'tommyhawk', 'tonic',
      'toothpaste', 'topsoil', 'tourette', 'tourney',
      'toyle', 'traction', 'tradition', 'tram',
      'trans', 'trapdoor', 'travell', 'trayne',
      'treacle', 'treadmill', 'treaty', 'treck',
      'tremour', 'tribe', 'trickster', 'tricycle',
      'trinket', 'troble', 'trog', 'trojan',
      'trollop', 'trooper', 'trustee', 'tumult',
      'turbo', 'turney', 'tush', 'tutu',
      'tween', 'twos', 'tye', 'tyne',
      'tyrant', 'tythe', 'unburthen', 'underbrush',
      'undercurrent', 'underfoot', 'undergoe', 'underly',
      'underlye', 'undertow', 'underweight', 'uneven',
      'unfair', 'unfolde', 'unicorn', 'union',
      'unquote', 'unsafe', 'unsheath', 'unstable',
      'unsteady', 'unty', 'untye', 'unvail',
      'upfront', 'uphill', 'upwind', 'vaccine',
      'vag', 'vail', 'vain', 'valley',
      'vally', 'valse', 'vant', 'vapor',
      'vase', 'veal', 'velcome', 'velvet',
      'vendor', 'ventre', 'vermilion', 'vernish',
      'veronica', 'versus', 'vestibule', 'victim',
      'victory', 'victuall', 'villanize', 'vintage',
      'violence', 'violent', 'vista', 'vitamin',
      'viva', 'voicemail', 'voiceover', 'vole',
      'voyd', 'vse', 'vye', 'wach',
      'wafer', 'wagge', 'waggon', 'wagon',
      'waif', 'waile', 'wain', 'waite',
      'walke', 'waller', 'wallflower', 'walt',
      'wante', 'warden', 'wardrobe', 'warfare',
      'warme', 'warranty', 'wary', 'washboard',
      'washer', 'wastebasket', 'watergate', 'watusi',
      'waugh', 'weare', 'wein', 'weive',
      'welfare', 'wellcome', 'wex', 'weye',
      'whant', 'wheal', 'wheelchair', 'whew',
      'whim', 'whimsy', 'whippe', 'whiss',
      'whitefish', 'whoops', 'whur', 'wifi',
      'wigwam', 'wikipedia', 'wilco', 'windbag',
      'windscreen', 'windshield', 'wishbone', 'wishe',
      'withold', 'witnesse', 'wollop', 'womb',
      'wondre', 'wordsmith', 'worke', 'workhouse',
      'worse', 'worthy', 'wrake', 'wrassle',
      'wreake', 'wright', 'wrinch', 'writh',
      'wuk', 'xylophone', 'yardarm', 'yeehaw',
      'yel', 'yen', 'yern', 'yodle',
      'yogi', 'yoohoo', 'yoyo', 'yutz',
      'zany', 'zed', 'zee', 'zephyr',
      'zippo', 'zoe', 'zombiefy',
  };

  factory ConjugTables.from(String language, String tplStr,
      String verbsStr, String defsStr, String vsrcStr,
      {List<String> historic = const [],
      List<String> defined = const [],
      Map<String, String> kott = const {}}) {
    if (language == 'cs') {
      // the Czech database of the workshop wrote the caron of the
      // pair \"těžknout / ztěžknout\" with the breve of the Latin
      // dictionaries in the conjugation data ( the names are clean ) :
      // ĕ is not a letter of Czech, the engine fixes it at load
      verbsStr = verbsStr.replaceAll('\u0115', '\u011B');
      defsStr = defsStr.replaceAll('\u0115', '\u011B');
    }
    if (language == 'pl' || language == 'cs' || language == 'ro') {
      final names = <String>[], toks = <String, SlTok>{};
      for (final grp in verbsStr.split('\n')) {
        for (final tok in grp.split(',')) {
          if (tok.isEmpty) continue;
          final c = tok.split(':');
          // the spelling variants of _duplicates are blocked here
          // too : these languages bypass the blocked filter of
          // ConjSet.from ( their verb entries carry ":" fields )
          if ((_duplicates[language] ?? const {}).contains(c[0])) {
            continue;
          }
          names.add(c[0]);
          toks[c[0]] = SlTok(c);
        }
      }
      final defs = <String, String>{};
      for (final part in defsStr.split('\u0002')) {
        if (part.isEmpty) continue;
        final k = part.split('\u0001');
        if (k.length == 2 && k[0].isNotEmpty) defs[k[0]] = k[1];
      }
      final tplOf = <String, int>{}, folds = <String>[];
      for (var i = 0; i < names.length; i++) {
        tplOf[names[i]] = i;
        folds.add(conjNormalize(names[i]));
      }
      final set = ConjSet(const [], names, tplOf, const {}, const {},
          folds, defs, historic: historic, defined: defined);
      final fromWikit = <String>{};
      for (final l in vsrcStr.split('\n')) {
        if (l.isNotEmpty) fromWikit.add(l);
      }
      return ConjugTables(language, set, fromWikit, toks, kott);
    }
    final set = ConjSet.from(tplStr, verbsStr, defsStr,
        stems: _stemmed[language] ?? false,
        blocked: language == 'en'
            ? _enDrops
            : (_duplicates[language] ?? const {}),
        historic: historic, defined: defined);
    final fromWikit = <String>{};
    for (final l in vsrcStr.split('\n')) {
      if (l.isNotEmpty) fromWikit.add(l);
    }
    return ConjugTables(language, set, fromWikit, null, kott);
  }

  /// The headword of the verb as attested in the Kott dictionary
  /// ( 1878-1893 ), the empty string when the verb has no attestation
  /// or the language is not Czech.
  String kottOf(String v) => kott[v] ?? '';

  /// The source of the conjugation of a verb: 'w' Wiktionary (CC BY-SA
  /// 4.0), 'g' home-made generator of the project (MIT, public domain
  /// data).
  String verbSource(String v) => fromWiktionary.contains(v) ? 'w' : 'g';

  bool knows(String v) => set.tplOf.containsKey(v);

  /// The displayed title of the verb.
  String title(String v, {bool clitic = false}) =>
      language == 'fr' && clitic ? pronominalize(v) : v;

  Map<String, String> header(String v, {bool clitic = false}) {
    final out = <String, String>{'titre': title(v, clitic: clitic)};
    /* the auxiliary and the group ride on the French line whenever
       the language itself speaks of them: German conjugates its
       compound tenses with haben or sein but knows no group, the
       Iberian and Italian tables name their conjugations, Romanian
       counts four of them; Polish and Czech classify by aspect
       instead, English conjugates on the grid */
    if (language == 'fr') out.addAll(fr.header(v, clitic));
    if (language == 'de') out.addAll(de.header(v));
    if (language == 'es') out.addAll(es.header(v));
    if (language == 'it') out.addAll(it.header(v));
    if (language == 'pt') out.addAll(pt.header(v));
    if (language == 'ro') out.addAll(ro!.header(v));
    return out;
  }

  List<Meaning> definition(String v) {
    final d = set.defs[v];
    return d == null ? const [] : conjMeanings(d);
  }

  List<Mood> render(String v, {bool clitic = false}) {
    switch (language) {
      case 'fr':
        return fr.render(v, clitic);
      case 'en':
        return const [];
      case 'es':
        return es.render(v);
      case 'de':
        return de.render(v);
      case 'it':
        return it.render(v);
      case 'pt':
        return pt.render(v);
      case 'pl':
        return pl?.render(v) ?? const [];
      case 'cs':
        return cs?.render(v) ?? const [];
      case 'ro':
        return ro?.render(v) ?? const [];
    }
    return const [];
  }

  /// Double -ed form (US) / -t (GB): "burned (US) · burnt (GB)".
  static String englishMark(String f) {
    if (!f.contains('/')) return f;
    final p = f.split('/');
    if (p.length != 2) return f;
    final a = p[0], b = p[1];
    final us = a.endsWith('ed') && b.endsWith('t') ? a : (b.endsWith('ed') && a.endsWith('t') ? b : null);
    if (us == null) return f;
    final gb = us == a ? b : a;
    return '$us (US) · $gb (GB)';
  }

  /// The English grid: infinitive, preterite, participle, seven
  /// neighbours.
  List<Map<String, String>> englishGrid(String v) {
    final out = <Map<String, String>>[];
    for (final w in en.neighbours(v)) {
      final f = en.forms(w);
      out.add({
        'verbe': w,
        'preterit': englishMark(en.preteriteOf(f['past'] as List<String>)),
        'pp': englishMark(f['pp'] as String)
      });
    }
    return out;
  }

  bool infinitiveOnly(String v) => language == 'fr' && fr.infinitiveOnly(v);
}


/* The Romanian engine: verbs copied verbatim from the Romanian
   Wiktionary via all the wiktionaries (kaikki.org, CC BY-SA 4.0);
   compound tenses and future computed on the device from regular
   auxiliaries.
   RO token: name:present(6):imperfect(6):perfect(6):pluperfect(6):
   subjunctive(6):imperative(2):participle:gerund, ';' fields.
   SPDX-License-Identifier: MIT. */

const _PERS_RO = ['eu', 'tu', 'el·ea', 'noi', 'voi', 'ei·ele'];
const _PERS_IMP_RO = ['(tu)', '(voi)'];
const _VIITOR_RO = ['voi', 'vei', 'va', 'vom', 'veți', 'vor'];
const _COND_RO = ['aș', 'ai', 'ar', 'am', 'ați', 'ar'];
const _PC_RO = ['am', 'ai', 'a', 'am', 'ați', 'au'];

class Ro {
  final ConjSet set;
  final Map<String, SlTok> toks;
  Ro(this.set, this.toks);

  List<String> _g(SlTok t, int i) => t.c[i].split(';');

  /* the header of a Romanian verb: the auxiliary of its compound
     perfect ( a avea, the one the table conjugates with the
     conditional ) and the conjugation of the infinitive, I, a II-a,
     a III-a or a IV-a ( a bea conjugates like the first, its -ea is
     a diphthong and not the ending of the second ) */
  Map<String, String> header(String v) {
    final e = v.toLowerCase();
    String group;
    if (e == 'bea') {
      group = 'I';
    } else if (e.endsWith('ea')) {
      group = 'a II-a';
    } else if (e.endsWith('a')) {
      group = 'I';
    } else if (e.endsWith('e')) {
      group = 'a III-a';
    } else {
      group = 'a IV-a'; // the -i and the -î
    }
    return {'auxiliaire': 'a avea', 'groupe': group};
  }

  /// The endings of the regular auxiliaries: the final vowel of the
  /// auxiliary stays out of the highlighting, the person consonant
  /// alone.
  static const _finPC = ['m', 'i', '', 'm', 'ți', 'u'];
  static const _finViitor = ['i', 'i', '', 'm', 'ți', 'r'];
  static const _finCond = ['ș', 'i', 'r', 'm', 'ți', 'r'];

  List<Mood> render(String v) {
    final t = toks[v];
    if (t == null) return const [];
    final P = _g(t, 1), I = _g(t, 2), R = _g(t, 3), PQ = _g(t, 4);
    final S = _g(t, 5), IMP = _g(t, 6);
    final pp = t.c[7], ger = t.c[8];
    List<String> compound(List<String> aux) =>
        aux.map((a) => '$a $pp').toList();
    List<String> infinite(List<String> aux) =>
        aux.map((a) => '$a $v').toList();
    final moods = <Mood>[];
    moods.add(Mood('Infinitiv', [
      Tense('prezent', ['—'], ['a $v']),
      Tense('perfect', ['—'], ['a fi $pp'], [conjDerivedEnd(pp, v)]),
    ]));
    moods.add(Mood('Indicativ', [
      Tense('prezent', _PERS_RO, P, conjCommonPrefixEnds(P)),
      Tense('imperfect', _PERS_RO, I, conjCommonPrefixEnds(I)),
      Tense('perfect simplu', _PERS_RO, R, conjCommonPrefixEnds(R)),
      Tense('mai mult ca perfect', _PERS_RO, PQ, conjCommonPrefixEnds(PQ)),
      Tense('perfect compus', _PERS_RO, compound(_PC_RO), _finPC),
      Tense('viitor simplu', _PERS_RO, infinite(_VIITOR_RO), _finViitor),
    ]));
    moods.add(Mood('Condițional prezent', [
      Tense('—', _PERS_RO, infinite(_COND_RO), _finCond),
    ]));
    moods.add(Mood('Conjunctiv', [
      Tense('prezent', _PERS_RO, S, conjCommonPrefixEnds(S)),
    ]));
    moods.add(Mood('Imperativ', [
      Tense('prezent', _PERS_IMP_RO, IMP, conjCommonPrefixEnds(IMP, max: 3)),
    ]));
    moods.add(Mood('Participiu', [
      Tense('trecut', ['—'], [pp], [conjDerivedEnd(pp, v)]),
    ]));
    moods.add(Mood('Gerunziu', [
      Tense('prezent', ['—'], [ger], [conjDerivedEnd(ger, v)]),
    ]));
    return moods;
  }
}

/* ------------------------------------------------------------------pl, cs */

/* Polish, Romanian and Czech: dedicated engines, data verified from
   the Wiktionary (kaikki.org, CC BY-SA 4.0); phrases computed on the
   device.
   Romanian: all the forms of the Romanian Wiktionary, copied
   verbatim; future, conditional and compound perfect assembled with
   the regular auxiliaries (a vrea, a avea).
   Token: name:s1[:s3]:p3:W:V:imp2:aspect; additional forms computed.
   SPDX-License-Identifier: MIT. */
class SlTok {
  final List<String> c;
  SlTok(this.c);
  String get name => c[0];
}
class Pl {
  final ConjSet set;
  final Map<String, SlTok> toks;
  Pl(this.set, this.toks);

  static const _per = ['ja', 'ty', 'on·ona', 'my', 'wy', 'oni'];
  static const _perP = [
    'ja m.', 'ja f.', 'ty m.', 'ty f.', 'on', 'ona', 'ono',
    'my m.', 'my n.', 'wy m.', 'wy n.', 'oni', 'one'
  ];
  static const _perImp = ['ty', 'my', 'wy'];

  static String _spell(String w) {
    return w
        .replaceAll('ge', 'że')
        .replaceAll('ke', 'cze')
        .replaceAll('de', 'dzie')
        .replaceAll('te', 'cie');
  }


  /// The present forms and their endings: the suffixes laid on the
  /// stem are known, the first person and the third of the plural
  /// ( verbatim data ) are cut after the stem when it appears in them.
  static List<List<String>> _present2(SlTok t) {
    final s1 = t.c[1], p3 = t.c[2];
    final stem = s1.endsWith('ę') || s1.endsWith('m') ? s1.substring(0, s1.length - 1) : s1;
    final vowel = stem.isNotEmpty && 'aeiyouą'.contains(stem[stem.length - 1]);
    String s2, s3, p1, p2;
    List<String> ends;
    final end1 = stem.isNotEmpty && s1.startsWith(stem) && s1.length > stem.length
        ? s1.substring(stem.length)
        : '';
    final endP3 = stem.isNotEmpty && p3.startsWith(stem) && p3.length > stem.length
        ? p3.substring(stem.length)
        : '';
    if (vowel) {
      s2 = stem + 'sz';
      s3 = stem;
      p1 = stem + 'my';
      p2 = stem + 'cie';
      ends = [end1, 'sz', '', 'my', 'cie', endP3];
    } else {
      final der = stem[stem.length - 1];
      final eseries = der == 'd' || der == 't' || der == 'k' || der == 'g' ||
          der == 'j' || der == 'ł' ||
          (stem.length > 1 &&
              const ['sz', 'ż', 'cz', 'rz']
                  .contains(stem.substring(stem.length - 2)));
      if (eseries) {
        s2 = _spell(stem + 'esz');
        s3 = _spell(stem + 'e');
        p1 = _spell(stem + 'emy');
        p2 = _spell(stem + 'ecie');
        ends = [end1, 'esz', 'e', 'emy', 'ecie', endP3];
      } else {
        s2 = stem + 'isz';
        s3 = stem + 'i';
        p1 = stem + 'imy';
        p2 = stem + 'icie';
        ends = [end1, 'isz', 'i', 'imy', 'icie', endP3];
      }
    }
    return [
      [s1, s2, s3, p1, p2, p3],
      ends
    ];
  }

  /// Endings of the Polish "bede" auxiliary of the future, the past
  /// and the conditional.
  static const _finBede = ['ę', 'sz', 'e', 'my', 'cie', 'ą'];
  static const _finPasse = [
    'łem', 'łam', 'łeś', 'łaś', 'ł', 'a', 'o',
    'śmy', 'śmy', 'ście', 'ście', 'i', 'y'
  ];
  static const _finCond = [
    'bym', 'bym', 'byś', 'byś', 'by', 'by', 'by',
    'byśmy', 'byśmy', 'byście', 'byście', 'by', 'by'
  ];

  static List<String> _past(SlTok t) {
    final w = t.c[3], v = t.c[4];
    final base = w.substring(0, w.length - 1); // without the final ł
    final nv = base + 'ły';
    return [
      base + 'łem', base + 'łam', base + 'łeś', base + 'łaś',
      w, w + 'a', w + 'o',
      v + 'śmy', nv + 'śmy', v + 'ście', nv + 'ście', v, nv
    ];
  }

  static List<String> _cond(SlTok t) {
    final w = t.c[3], v = t.c[4];
    final nv = w.substring(0, w.length - 1) + 'ły';
    return [
      w + 'bym', w + 'abym', w + 'byś', w + 'abyś', w + 'by', w + 'aby', w + 'oby',
      v + 'byśmy', nv + 'byśmy', v + 'byście', nv + 'byście', v + 'by', nv + 'by'
    ];
  }

  // Suffixes and indices of the conditional (past participle + bym, byś...).
  static const _condSuf = [
    'bym', 'bym', 'byś', 'byś', 'by', 'by', 'by', 'byśmy', 'byśmy',
    'byście', 'byście', 'by', 'by'
  ];
  static const _condIdx = [4, 5, 4, 5, 4, 5, 6, 11, 12, 11, 12, 11, 12];

  /// Exceptional verb (t.c[1]=='E'): verbatim forms of the Wiktionary.
  static List<Mood> _renderEx(SlTok t) {
    final pres = t.c[2].split(';');
    final past = t.c[3].split(';');
    final imp = t.c[4].split(';');
    final asp = t.c[5];
    final mood = <Mood>[];
    final ind = <Tense>[];
    if (asp == 'i') {
      ind.add(Tense('czas teraźniejszy', _per, pres, conjCommonPrefixEnds(pres)));
      ind.add(Tense('czas przyszły', _per,
          ['będę', 'będziesz', 'będzie', 'będziemy', 'będziecie', 'będą']
              .map((b) => '$b ${t.name}').toList(), _finBede));
    } else {
      ind.add(Tense('czas przyszły', _per, pres, conjCommonPrefixEnds(pres)));
    }
    ind.add(Tense('czas przeszły', _perP, past));
    mood.add(Mood('Tryb oznajmujący', ind));
    final cond = [
      for (var i = 0; i < 13; i++) '${past[_condIdx[i]]}${_condSuf[i]}'
    ];
    mood.add(Mood('Tryb przypuszczający',
        [Tense('czas przeszły', _perP, cond, _finCond)]));
    if (imp.any((x) => x.isNotEmpty)) {
      mood.add(Mood('Tryb rozkazujący', [Tense('czas teraźniejszy', _perImp, imp)]));
    }
    return mood;
  }

  List<Mood> render(String v) {
    if (v == 'być') return _byc;
    final t = toks[v];
    if (t == null || v == 'iść') return v == 'iść' ? _isc : const [];
    if (t.c.length > 1 && t.c[1] == 'E') return _renderEx(t);
    final asp = t.c[6];
    final mood = <Mood>[];
    final pres2 = _present2(t);
    final pres = pres2[0];
    final ends = pres2[1];
    final ind = <Tense>[];
    if (asp == 'i') {
      ind.add(Tense('czas teraźniejszy', _per, pres, ends));
      ind.add(Tense('czas przyszły', _per,
          ['będę', 'będziesz', 'będzie', 'będziemy', 'będziecie', 'będą']
              .map((b) => '$b $v').toList(), _finBede));
    } else {
      ind.add(Tense('czas przyszły', _per, pres, ends));
    }
    ind.add(Tense('czas przeszły', _perP, _past(t), _finPasse));
    mood.add(Mood('Tryb oznajmujący', ind));
    mood.add(Mood('Tryb przypuszczający',
        [Tense('czas przeszły', _perP, _cond(t), _finCond)]));
    final imp2 = t.c[5];
    mood.add(Mood('Tryb rozkazujący', [
      Tense('czas teraźniejszy', _perImp,
          [imp2, imp2 + 'my', imp2 + 'cie'], const ['', 'my', 'cie'])
    ]));
    return mood;
  }

  static List<Mood> get _byc {
    return [
      Mood('Tryb oznajmujący', [
        Tense('czas teraźniejszy', _per,
            const ['jestem', 'jesteś', 'jest', 'jesteśmy', 'jesteście', 'są'],
            const ['', 'ś', '', 'śmy', 'ście', '']),
        Tense('czas przyszły', _per,
            const ['będę', 'będziesz', 'będzie', 'będziemy', 'będziecie', 'będą'],
            _finBede),
        Tense('czas przeszły', _perP, const [
          'byłem', 'byłam', 'byłeś', 'byłaś', 'był', 'była', 'było',
          'byliśmy', 'byłyśmy', 'byliście', 'byłyście', 'byli', 'były'
        ], _finPasse),
      ]),
      Mood('Tryb przypuszczający', [Tense('czas przeszły', _perP, const [
        'byłbym', 'byłabym', 'byłbyś', 'byłabyś', 'byłby', 'byłaby', 'byłoby',
        'bylibyśmy', 'byłybyśmy', 'bylibyście', 'byłybyście', 'byliby', 'byłyby'
      ], _finCond)]),
      Mood('Tryb rozkazujący', [Tense(
          'présent', _perImp, const ['bądź', 'bądźmy', 'bądźcie'])]),
    ];
  }

  static List<Mood> get _isc {
    return [
      Mood('Tryb oznajmujący', [
        Tense('czas teraźniejszy', _per,
            const ['idę', 'idziesz', 'idzie', 'idziemy', 'idziecie', 'idą'],
            const ['ę', 'esz', 'ie', 'my', 'cie', 'ą']),
        Tense('czas przyszły', _per, const [
          'będę iść', 'będziesz iść', 'będzie iść',
          'będziemy iść', 'będziecie iść', 'będą iść'
        ], _finBede),
        Tense('czas przeszły', _perP, const [
          'szedłem', 'szłam', 'szedłeś', 'szłaś', 'szedł', 'szła', 'szło',
          'szliśmy', 'szłyśmy', 'szliście', 'szłyście', 'szli', 'szły'
        ], _finPasse),
      ]),
      Mood('Tryb przypuszczający', [Tense('czas przeszły', _perP, const [
        'szedłbym', 'szłabym', 'szedłbyś', 'szłabyś', 'szedłby', 'szłaby', 'szłoby',
        'szlibyśmy', 'szłybyśmy', 'szlibyście', 'szłybyście', 'szliby', 'szłyby'
      ], _finCond)]),
      Mood('Tryb rozkazujący', [Tense(
          'présent', _perImp, const ['idź', 'idźmy', 'idźcie'])]),
    ];
  }
}

class Cs {
  final ConjSet set;
  final Map<String, SlTok> toks;
  Cs(this.set, this.toks);

  static const _per = ['já', 'ty', 'on·ona', 'my', 'vy', 'oni'];
  static const _perP = [
    'já m.', 'já f.', 'ty m.', 'ty f.', 'on', 'ona', 'ono',
    'my m.', 'my n.', 'vy m.', 'vy n.', 'oni', 'ony'
  ];
  static const _perImp = ['ty', 'my', 'vy'];

  static List<String> _present(SlTok t) {
    final s1 = t.c[1], s3 = t.c[2], p3 = t.c[3];
    return [s1, s3 + 'š', s3, s3 + 'me', s3 + 'te', p3];
  }

  /// Czech present endings: by longest common prefix of the six forms,
  /// the first person then also carries its ending when it shares the
  /// stem ( the too irregular forms stay plain ).
  /// Endings of the "budu" auxiliary of the future.
  static const _finBudu = ['u', 'š', 'e', 'me', 'te', 'ou'];
  /// Endings of the past and the conditional: the long form never ends
  /// with these suffixes, the l participle carries them.
  static const _finPasse = [
    'l', 'la', 'l', 'la', 'l', 'la', 'lo',
    'i', 'y', 'i', 'y', 'i', 'y'
  ];

  static List<String> _past(SlTok t) {
    final w = t.c[4], v = t.c[5];
    final base = w.substring(0, w.length - 1); // without the final l
    final nv = v.substring(0, v.length - 1) + 'y';
    return [
      '$w jsem', '$base${'la'} jsem', '$w jsi', '$base${'la'} jsi',
      w, '$base${'la'}', '$base${'lo'}',
      '$v jsme', '$nv jsme', '$v jste', '$nv jste', v, nv
    ];
  }

  /// Exceptional verb (t.c[1]=='E'): indicative verbatim from the
  /// Wiktionary, past and conditional built from W and V, imperative
  /// verbatim ( sometimes missing: muset has no imperative ).
  static List<Mood> _renderEx(SlTok t) {
    final pres = t.c[2].split(';');
    final w = t.c[3], v = t.c[4];
    final imp = t.c[5].split(';');
    final asp = t.c[6];
    final synth = SlTok(['', '', '', '', w, v, '', '']);
    final mood = <Mood>[];
    final ind = <Tense>[];
    if (asp == 'i') {
      ind.add(Tense('přítomný', _per, pres, conjCommonPrefixEnds(pres)));
      ind.add(Tense('budoucí', _per,
          ['budu', 'budeš', 'bude', 'budeme', 'budete', 'budou']
              .map((b) => '$b ${t.name}').toList(), _finBudu));
    } else {
      ind.add(Tense('budoucí', _per, pres, conjCommonPrefixEnds(pres)));
    }
    ind.add(Tense('minulý', _perP, _past(synth), _finPasse));
    mood.add(Mood('Oznamovací způsob', ind));
    mood.add(Mood('Podmiňovací způsob',
        [Tense('přítomný', _perP, _cond(synth), _finPasse)]));
    if (imp.any((x) => x.isNotEmpty)) {
      mood.add(Mood('Rozkazovací způsob', [Tense('přítomný', _perImp, imp)]));
    }
    return mood;
  }

  static List<String> _cond(SlTok t) {
    final w = t.c[4], v = t.c[5];
    final base = w.substring(0, w.length - 1);
    final nv = v.substring(0, v.length - 1) + 'y';
    return [
      '$w bych', '$base${'la'} bych', '$w bys', '$base${'la'} bys',
      '$w by', '$base${'la'} by', '$base${'lo'} by',
      '$v bychom', '$nv bychom', '$v byste', '$nv byste', '$v by', '$nv by'
    ];
  }

  List<Mood> render(String v) {
    if (v == 'být') return _byt;
    final t = toks[v];
    if (t == null) return const [];
    if (t.c.length > 1 && t.c[1] == 'E') return _renderEx(t);
    final asp = t.c[7];
    final mood = <Mood>[];
    final pres = _present(t);
    final ind = <Tense>[];
    if (asp == 'i') {
      ind.add(Tense('přítomný', _per, pres, conjCommonPrefixEnds(pres)));
      ind.add(Tense('budoucí', _per,
          ['budu', 'budeš', 'bude', 'budeme', 'budete', 'budou']
              .map((b) => '$b $v').toList(), _finBudu));
    } else {
      ind.add(Tense('budoucí', _per, pres, conjCommonPrefixEnds(pres)));
    }
    ind.add(Tense('minulý', _perP, _past(t), _finPasse));
    mood.add(Mood('Oznamovací způsob', ind));
    mood.add(Mood('Podmiňovací způsob',
        [Tense('přítomný', _perP, _cond(t), _finPasse)]));
    final imp2 = t.c[6];
    String i1, i2;
    if (imp2.endsWith('i')) {
      i1 = imp2.substring(0, imp2.length - 1) + 'ěme';
      i2 = imp2.substring(0, imp2.length - 1) + 'ěte';
    } else {
      i1 = imp2 + 'me';
      i2 = imp2 + 'te';
    }
    mood.add(Mood('Rozkazovací způsob',
        [Tense('přítomný', _perImp, [imp2, i1, i2],
            const ['', 'me', 'te'])]));
    return mood;
  }

  static List<Mood> get _byt {
    return [
      Mood('Oznamovací způsob', [
        Tense('přítomný', _per,
            const ['jsem', 'jsi', 'je', 'jsme', 'jste', 'jsou']),
        Tense('budoucí', _per,
            const ['budu', 'budeš', 'bude', 'budeme', 'budete', 'budou'],
            _finBudu),
        Tense('minulý', _perP, const [
          'byl jsem', 'byla jsem', 'byl jsi', 'byla jsi',
          'byl', 'byla', 'bylo',
          'byli jsme', 'byly jsme', 'byli jste', 'byly jste', 'byli', 'byly'
        ], _finPasse),
      ]),
      Mood('Podmiňovací způsob', [Tense('přítomný', _perP, const [
        'byl bych', 'byla bych', 'byl bys', 'byla bys',
        'byl by', 'byla by', 'bylo by',
        'byli bychom', 'byly bychom', 'byli byste', 'byly byste', 'byli by', 'byly by'
      ], _finPasse)]),
      Mood('Rozkazovací způsob', [Tense(
          'présent', _perImp, const ['buď', 'buďme', 'buďte'])]),
    ];
  }
}
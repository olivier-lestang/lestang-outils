/* The six conjugation engines, faithful port of the JavaScript engines
   of the project ( .js files under web/js/conjugaison ): french,
   english, spanish, german, italian, portuguese. Data of the
   home-made generator, SPDX-License-Identifier: MIT. */
import 'dart:math' as math;

import 'core.dart';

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

  String _part(int i, List<String> pp, bool etre) {
    if (!etre) return pp[0];
    final sing = i <= 2;
    final base = pp[sing ? 0 : 1];
    final alt = pp[sing ? 2 : 3];
    if (alt.isNotEmpty && alt != base) return '$base ($alt)';
    return base;
  }

  Tense _rowsSix(List<String> pers, bool clitic, List<String> forms6,
      List<String>? pp, bool etre, List<String> fin) {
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
        final part = _part(i, pp, etre);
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
    return Tense('', labels, vals, fin);
  }

  Tense _renamed(String name, Tense r) =>
      Tense(name, r.pers, r.val, r.end);

  List<String> _imperativeRows(
      List<String> impe, bool clitic, List<String>? pp, bool etre) {
    final out = <String>[];
    for (var i = 0; i < 3; i++) {
      final fx = i < impe.length ? impe[i] : '';
      if (fx.isEmpty) {
        out.add('');
        continue;
      }
      var cell = fx + (clitic ? '-${['toi', 'nous', 'vous'][i]}' : '');
      if (pp != null) {
        final part = _part(i == 0 ? 0 : (i == 1 ? 3 : 4), pp, etre);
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
    List<String> finPp4;
    if (_one(stem, ppc.isNotEmpty ? ppc[0] : '').isNotEmpty) {
      pp4 = ppc.map((x) => _one(stem, x)).toList();
      finPp4 = ppc;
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
      finPp4 = ok ? cbb : List.filled(4, '');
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
      'finPp4': finPp4,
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
    final finPp = clitTail.isEmpty &&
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
      Tense('passato', ['—'], [infPassato], [finPp]),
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
      Tense('passato', ['participio passato'], [pp], [finPp]),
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
    final finPp = r.stem.isNotEmpty && pp.startsWith(r.stem) && pp.length > r.stem.length
        ? pp.substring(r.stem.length)
        : conjDerivedEnd(pp, v);
    moods.add(Mood('Infinitivo', [
      Tense('impessoal', ['—'], [v]),
      Tense('composto', ['—'],
          /* the infinitivo composto carries "ter" itself, never the
             first person of its conjugation */
          [pp.isEmpty ? '' : 'ter $pp'], [finPp]),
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
      Tense('passado', ['particípio passado'], [pp], [finPp]),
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
    final rend = c.length > 1 &&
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
      Tense('Präteritum', _PERS_DE, R, rend),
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
      [Map<String, SlTok>? toks])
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

/* The badges of the conjugation screen: one badge per dictionary
   that holds the verb, in the chronological order of publication,
   the Wiktionary closing the line. Shared module: every language
   reads the same catalogue, the labels of the definitions of the
   payload name their dictionaries and kott.db brings the Czech
   attestation.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

import '../../core/l10n.dart';
import '../../core/style.dart';
import 'engines.dart';

/* One dictionary: the label of its badge, the name that enters the
   sentence of the tooltip and its year of publication, which orders
   the badges. */
class DictionaryRef {
  final String label;
  final String inSentence;
  final int year;
  const DictionaryRef(this.label, this.inSentence, this.year);
}

/* The Wiktionary family: the editions and the glosses hold one badge
   together. The first edition opened in 2002, the badge always
   closes the chronological line. */
const _wiktRef = DictionaryRef('Wiktionary', 'Wiktionary', 2002);

/* The dictionaries of the definitions: the label of the payload maps
   to its badge. The labels that are not dictionaries ( the registers
   and domains, the glossaries of the project ) carry no badge. */
const _catalogue = <String, DictionaryRef>{
  'Littré (1872-1877)':
      DictionaryRef('Littré (1872-1877)', 'Littré (1872-1877)', 1872),
  'Sanders 1876': DictionaryRef('Sanders 1876', 'Sanders 1876', 1876),
  'Petrocchi 1887': DictionaryRef('Petrocchi 1887', 'Petrocchi 1887', 1887),
  'Słownik warszawski 1900':
      DictionaryRef('Słownik warszawski 1900', 'Słownik warszawski 1900', 1900),
  'Webster 1913': DictionaryRef('Webster 1913', 'Webster 1913', 1913),
  'Figueiredo 1913': DictionaryRef('Figueiredo 1913', 'Figueiredo 1913', 1913),
  'Real Academia 1913-1914':
      DictionaryRef('Real Academia 1913-1914', 'Real Academia 1913-1914', 1913),
  'Académie 8e (1932-1935)': DictionaryRef(
      'Académie 8e (1932-1935)', "l'Académie française, 8e édition (1932-1935)", 1932),
  'Dictionarul Academiei (1913-1949)': DictionaryRef(
      'Dictionarul Academiei (1913-1949)', 'Dictionarul Academiei (1913-1949)', 1913),
};

/* The Czech dictionary of the attestations: Kott is the author, the
   title of the dictionary enters the badge and the sentence of the
   tooltip. */
const _kottRef = DictionaryRef('Dictionnaire tchéco-allemand · Kott · 1878-1893',
    'tchéco-allemand de Kott (1878-1893)', 1878);

bool _isWikt(String label) =>
    label.contains('Wiktionary') || label.contains('Wiktionnaire');

/* The dictionaries that hold the verb: one badge per dictionary of
   the definitions, the Kott attestation of kott.db, and the
   Wiktionary when a definition or the conjugation itself comes from
   it. The badges read in the chronological order of publication,
   the Wiktionary closes the line. */
List<DictionaryRef> verbDictionaries(ConjugTables j, String v) {
  final out = <DictionaryRef>[];
  var wikt = j.verbSource(v) == 'w';
  for (final d in j.definition(v)) {
    final ref = _catalogue[d.label];
    if (ref != null && !out.contains(ref)) out.add(ref);
    if (_isWikt(d.label)) wikt = true;
  }
  if (j.kottOf(v).isNotEmpty) out.add(_kottRef);
  if (wikt && !out.contains(_wiktRef)) out.add(_wiktRef);
  out.sort((a, b) =>
      a.year == b.year ? a.label.compareTo(b.label) : a.year.compareTo(b.year));
  return out;
}

/* The height shared by the sentence of the source and the badges of
   the line: every child of the line carries it, their vertical
   centers coincide exactly, whatever the font sizes inside. */
const kBadgeLineHeight = 18.0;

/* One badge: the name of the dictionary and its years in a pill, the
   tooltip says that the verb appears in the dictionary. */
class DictionaryBadge extends StatelessWidget {
  final DictionaryRef ref;
  final Translator t;
  const DictionaryBadge(this.ref, this.t, {super.key});

  @override
  Widget build(BuildContext context) {
    final discreet = Theme.of(context).colorScheme.onSurface.withOpacity(.55);
    return Tooltip(
      message: t('badge-present').replaceAll('{dico}', ref.inSentence),
      child: Container(
        height: kBadgeLineHeight,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(.30))),
        /* lot 436: the pill of a dictionary answers the same rule as
           every other badge of the app: the words read bold and hold
           their glyph box, so the centre of the pill is the centre of
           the letters, not the middle of the em box of the font */
        child: Text(ref.label,
            style: TextStyle(
                fontSize: kFsMicro,
                fontWeight: FontWeight.w700,
                height: kInkCenteredHeight,
                color: discreet)),
      ),
    );
  }
}

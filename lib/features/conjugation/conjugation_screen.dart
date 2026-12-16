/* The conjugation screen: search, definition, pronominal form, the
   tinted tense table, definition with the source above each group,
   English grid.
   Port of the interface of the web conjugation modules.
   SPDX-License-Identifier: MIT. */
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lestang_outils/shared/mock_spinner.dart';
import 'package:lestang_outils/core/backup.dart';
import 'package:lestang_outils/core/database.dart' as db;
import 'package:lestang_outils/shared/glass_card.dart' show glassFill, glassBorder;
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/shared/search_bar.dart';
import 'package:lestang_outils/features/conjugation/core.dart';
import 'package:lestang_outils/features/conjugation/dictionary_badges.dart';
import 'package:lestang_outils/features/conjugation/engines.dart';
import 'package:lestang_outils/features/conjugation/tense_notes.dart';
import 'package:lestang_outils/features/conjugation/verb_pdf.dart';
import 'package:lestang_outils/core/style.dart';

/* The ten translucent backgrounds of the table, shared with the
   PDF document ( core.dart, web/css/styles.css .conj-tK ) */
const _tints = conjTintColors;

/* the widest the screen ever gets: the window stretches, the content
   ( the search bar included ) keeps this width and floats centred */
const _maxWidth = 1220.0;

/* the number of tense cards per row of the table, by language, from
   the widest to the narrowest that still reads: French and Romanian
   sit four wide, the others three, and a window too narrow halves
   the row instead of losing one card ( the never-three of French )
   — the balance of text-wrap applied to the cards */
const _perRow = <String, List<int>>{
  'fr': [4, 2],
  'ro': [4, 2],
  'de': [3, 2],
  'es': [3, 2],
  'it': [3, 2],
  'pt': [3, 2],
  'pl': [3, 2],
  'cs': [3, 2],
};


class ConjugationScreen extends StatefulWidget {
  final String language; // fr, en, es, de, it, pt
  final Translator translator;
  const ConjugationScreen(this.language, this.translator, {super.key});

  @override
  State<ConjugationScreen> createState() => _ConjugationScreenState();
}

class _ConjugationScreenState extends State<ConjugationScreen> {
  ConjugTables? tables;
  final _q = TextEditingController();
  List<String> _suggestions = const [];
  String _verb = '';
  bool _clitic = false;
  /* the verbs the user starred, this language alone: the list lives
     in the settings of the app ( a StringList per language ), never
     in the databases, which stay the source of truth */
  List<String> _favs = const [];

  @override
  void initState() {
    super.initState();
    _q.addListener(_search);
    db.conjugationTables(widget.language).then((j) {
      if (!mounted) return;
      setState(() {
        tables = j;
        _verb = j.set.randomVerb();
      });
    });
    SharedPreferences.getInstance().then((p) {
      if (mounted) {
        setState(() =>
            _favs = p.getStringList('favoris-${widget.language}') ?? const []);
      }
    });
  }

  /* the star of a verb toggles it in the list of the language, the
     change lands in the settings at once */
  void _toggleFav(String v) {
    setState(() {
      _favs = _favs.contains(v)
          ? [for (final f in _favs) if (f != v) f]
          : [..._favs, v];
    });
    SharedPreferences.getInstance().then(
        (p) => p.setStringList('favoris-${widget.language}', _favs));
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  void _search() {
    final j = tables;
    if (j == null) return;
    final q = _q.text.trim();
    setState(() =>
        _suggestions = q.isEmpty ? const [] : j.set.suggest(q));
  }

  void _take(String v) {
    setState(() {
      _verb = v;
      _q.text = v;
      _q.selection = TextSelection.collapsed(offset: v.length);
      _suggestions = const [];
      _clitic = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    if (tables == null) {
      return const Center(child: MockSpinner(size: 28));
    }
    final j = tables!;
    /* the header ( language name, search bar, suggestions ) stays
       fixed at the top of the screen for every language; only the table
       of the verb scrolls. */
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        /* the infinite width takes the box constraint and turns it
           into the tight width of the column: the children stretch
           like they did when the window alone bounded them */
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /* bar: field, definition, pronominal (fr); the name of the
             conjugated language sits in the bar of the tool zone */
          Row(
            children: [
              Expanded(
                child: Focus(
                  onKeyEvent: (node, e) {
                    if (e is KeyDownEvent &&
                        e.logicalKey == LogicalKeyboardKey.tab &&
                        _suggestions.isNotEmpty) {
                      final i = _suggestions.indexOf(_q.text.trim());
                      var k = i < 0 ? 0 : (HardwareKeyboard.instance.isShiftPressed ? i - 1 : i + 1);
                      k = k < 0 ? _suggestions.length - 1 : k % _suggestions.length;
                      final word = _suggestions[k];
                      _q.text = word;
                      _q.selection =
                          TextSelection.collapsed(offset: word.length);
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: SearchBarTemplate(
                    controller: _q,
                    glow: false,
                    hint: t('search-verb'),
                    onSubmitted: (v) {
                      final s = j.set.suggest(v.trim());
                      if (s.isNotEmpty) _take(s.first);
                    },
                    actions: [
                      /* the dice of a random verb, an action of the
                         bar: the glass pill of the app answers with a
                         tooltip, the template adds its spacing */
                      Tooltip(
                        message: t('random'),
                        child: InkWell(
                          onTap: () => _take(j.set.randomVerb()),
                          borderRadius: BorderRadius.circular(9),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: glassFill(
                                  Theme.of(context).brightness ==
                                      Brightness.dark),
                              border: Border.all(
                                  color: glassBorder(
                                      Theme.of(context).brightness ==
                                          Brightness.dark)),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: const Icon(Icons.casino, size: 20),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.language == 'fr')
                Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: Row(
                    children: [
                      Switch(
                        value: _clitic && j.knows(_withoutSe(_verb)),
                        onChanged: (b) => setState(() => _clitic = b),
                      ),
                      Text(t('pronominal-form'),
                          style: const TextStyle(fontSize: kFsBody)),
                    ],
                  ),
                ),
            ],
          ),
          /* the starred verbs of the language stay one tap away: a
             chip recalls the verb, its star clears it */
          if (_favs.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final v in _favs)
                    ActionChip(label: Text(v), onPressed: () => _take(v)),
                ],
              ),
            ),
          if (_suggestions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final v in _suggestions.take(24))
                    ActionChip(label: Text(v), onPressed: () => _take(v)),
                ],
              ),
            ),
          const SizedBox(height: 8),
          if (_verb.isNotEmpty && !j.knows(_withoutSe(_verb)))
            Text(t('no-verb'),
                style:
                    const TextStyle(fontStyle: FontStyle.italic, fontSize: kFsBody)),
          if (_verb.isNotEmpty && j.knows(_withoutSe(_verb)))
            Expanded(
              child: SingleChildScrollView(
                /* the right padding keeps the scrollbar of the
                   desktop clear of the cards: the thumb rides over
                   the margin, never over a form; the left padding
                   gives the shadow of the leftmost cards of a row
                   its room, nothing clips at the edge */
                padding: const EdgeInsets.fromLTRB(8, 0, 12, 0),
                child: _VerbCard(j, _withoutSe(_verb), _clitic, t,
                    widget.language,
                    isFavorite: _favs.contains(_withoutSe(_verb)),
                    onToggleFavorite: () =>
                        _toggleFav(_withoutSe(_verb)),
                    onPick: _take),
              ),
            ),
        ],
            ),
          ),
        ),
      ),
    );
  }
}

String _withoutSe(String v) => v.startsWith('se ') ? v.substring(3) : v;

/* The first letter in uppercase, the rest unchanged */
String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/* ---------------- the card of a verb ---------------- */

class _VerbCard extends StatefulWidget {
  final ConjugTables j;
  final String v;
  final bool clitic;
  final Translator t;
  final String language;
  final bool isFavorite;
  final void Function()? onToggleFavorite;
  final void Function(String)? onPick;
  const _VerbCard(this.j, this.v, this.clitic, this.t, this.language,
      {this.isFavorite = false, this.onToggleFavorite, this.onPick});

  @override
  State<_VerbCard> createState() => _VerbCardState();
}

class _VerbCardState extends State<_VerbCard> {
  ConjugTables get j => widget.j;
  String get v => widget.v;
  bool get clitic => widget.clitic;
  Translator get t => widget.t;
  String get language => widget.language;
  bool get isFavorite => widget.isFavorite;
  void Function()? get onToggleFavorite => widget.onToggleFavorite;
  void Function(String)? get onPick => widget.onPick;

  /* setting: show only the definitions of the Wiktionary */
  bool _wiktOnly = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) {
        setState(() => _wiktOnly = p.getBool('defs-wikt-seules') ?? false);
      }
    });
  }

  /* the document of the verb goes to the save dialog of the
     platform ( the native dialog on the desktop, the share sheet on
     Android ), the file carries the name of the verb; on failure the
     reason shows in a snackbar */
  Future<void> _savePdf() async {
    try {
      final bytes = await verbPdf(j, t, v, clitic: clitic);
      final saved = await saveBytes('${_withoutSe(v)}.pdf', bytes);
      if (saved && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(t('verb-pdf-ok'))));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('${t('pdf-error')} ($e)')));
      }
    }
  }

  /* The age of a source: the oldest wins the duplicates. The public
     domain dictionaries first by year, then the glossaries of the
     project, finally the Wiktionaries. */
  static const _ages = <String, int>{
    'Littré (1872-1877)': 1,
    'Sanders 1876': 2,
    'Petrocchi 1887': 3,
    'Słownik warszawski 1900': 4,
    'Webster 1913': 5,
    'Figueiredo 1913': 5,
    'Real Academia 1913-1914': 5,
    'Académie 8e (1932-1935)': 6,
    'projet': 7,
    'Glossaire du générateur du projet': 7,
  };

  static bool _isWikt(String label) =>
      label.contains('Wiktionary') || label.contains('Wiktionnaire');

  static int _sourceAge(String label) =>
      _ages[label] ?? 8; // Wiktionaries and unknown: the most recent

  /* The duplicate key: same text up to the final point and the apostrophes. */
  static String _meaningKey(String text) {
    var c = text.toLowerCase().trim();
    c = c.replaceAll('\u2019', "").replaceAll('\u2018', "");
    c = c.replaceAll(RegExp(r'\s+'), ' ');
    while (c.endsWith('.')) {
      c = c.substring(0, c.length - 1);
    }
    return c.trim();
  }

  /* The shown meanings: everything, or the Wiktionary alone per the
     setting; on a duplicate the oldest source is kept, each meaning
     stays at the place of its group. */
  List<Meaning> _shownMeanings(List<Meaning> defs) {
    if (defs.isEmpty) return defs;
    final base = _wiktOnly
        ? defs.where((d) => _isWikt(d.label)).toList()
        : defs;
    if (base.isEmpty) return base;
    final keys = [for (final d in base) _meaningKey(d.text)];
    final kept = <bool>[];
    for (var i = 0; i < base.length; i++) {
      var keep = true;
      for (var k = 0; k < base.length; k++) {
        if (k != i && keys[k] == keys[i]) {
          final ai = _sourceAge(base[i].label);
          final ak = _sourceAge(base[k].label);
          if (ak < ai || (ak == ai && k < i)) {
            keep = false;
            break;
          }
        }
      }
      kept.add(keep);
    }
    return [
      for (var i = 0; i < base.length; i++)
        if (kept[i]) base[i]
    ];
  }

  @override
  Widget build(BuildContext context) {
    final cap = j.header(v, clitic: clitic);
    final defs = _shownMeanings(j.definition(v));
    final body = <Widget>[
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(
          child: Text(cap['titre'] ?? v,
              style:
                  const TextStyle(fontSize: kFsScreenTitle, fontWeight: FontWeight.w600)),
        ),
        /* the star keeps the verb one tap away: the chips of the
           screen header recall the starred verbs of the language */
        IconButton(
          tooltip: isFavorite ? t('favorite-remove') : t('favorite-add'),
          icon: Icon(isFavorite ? Icons.star : Icons.star_border),
          iconSize: 20,
          visualDensity: VisualDensity.compact,
          onPressed: onToggleFavorite,
        ),
        /* the conjugation of the verb leaves for a file: the save
           dialog of the platform names it, the PDF opens everywhere */
        IconButton(
          tooltip: t('verb-pdf'),
          icon: const Icon(Icons.picture_as_pdf),
          iconSize: 20,
          visualDensity: VisualDensity.compact,
          onPressed: _savePdf,
        ),
      ]),
      const SizedBox(height: 2),
      if (cap.containsKey('auxiliaire'))
        Text(
            '${t('verb-auxiliary')} : ${cap['auxiliaire']}'
            '${cap.containsKey('groupe') ? ' • ${t('verb-group')} ${cap['groupe']}' : ''}',
            style: TextStyle(fontSize: kFsBody, color: Theme.of(context).hintColor)),
      /* the line of the conjugation source and the badges of the
         dictionaries that hold the verb: one badge per dictionary,
         the chronological order of publication, the Wiktionary last
         ( dictionary_badges.dart holds the catalogue ). The source
         sentence and every badge carry the height of the line: their
         vertical centers coincide exactly */
      Wrap(spacing: 7, runSpacing: 3, crossAxisAlignment: WrapCrossAlignment.center,
          children: [
        SizedBox(
            height: kBadgeLineHeight,
            child: Center(
                child: Text(j.verbSource(v) == 'w' ? t('src-wikt') : t('src-generator'),
                    style: TextStyle(
                        fontSize: kFsLabel,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(.55))))),
        for (final d in verbDictionaries(j, v)) DictionaryBadge(d, t),
      ]),
      const SizedBox(height: 8),
    ];
    if (language == 'en') {
      body.add(_englishGridWidget());
      body.add(const SizedBox(height: 8));
    } else {
      body.add(_table());
      body.add(const SizedBox(height: 12));
    }
    /* the definition frame: the source appears above each group; the
       definitions form their own selection area */
    if (defs.isNotEmpty) {
      body.add(SelectionArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(11, 7, 11, 9),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ..._meaningGroups(defs),
            ],
          ),
        ),
      ));
    } else {
      body.add(Text(t('unavailable'),
          style: const TextStyle(
              fontStyle: FontStyle.italic, fontSize: kFsBody, color: Colors.grey)));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: body,
    );
  }

  Widget _numbered(int n, Widget child) => Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 20,
            child: Text('$n.',
                style: const TextStyle(fontSize: kFsLabel, color: Colors.grey)),
          ),
          Expanded(child: child),
        ]),
      );

  /* The meanings grouped by consecutive label: the label ( often the
     source, e.g. Engl. Wiktionary ) appears only once per group,
     instead of repeating on every line. The numbering continues. */
  List<Widget> _meaningGroups(List<Meaning> defs) {
    if (defs.length < 2) return [_meaning(defs.first, small: false)];
    final out = <Widget>[];
    var number = 0;
    var start = 0;
    void group(int end) {
      final label = defs[start].label;
      if (label.isNotEmpty) {
        out.add(Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 1),
          child: Text(label,
              style: const TextStyle(fontSize: kFsLabel, color: Colors.grey)),
        ));
      }
      for (var k = start; k < end; k++) {
        number++;
        out.add(_numbered(number, _meaningText(defs[k])));
      }
    }

    for (var i = 1; i <= defs.length; i++) {
      if (i == defs.length || defs[i].label != defs[start].label) {
        group(i);
        start = i;
      }
    }
    return out;
  }

  /* a meaning without its label, for the already titled groups */
  Widget _meaningText(Meaning d) {
    return Text(_capitalize(d.text),
        style: const TextStyle(fontSize: kFsBodyStrong, fontStyle: FontStyle.italic));
  }

  Widget _meaning(Meaning d, {bool small = true}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (d.label.isNotEmpty)
        Text(d.label,
            style: TextStyle(
                fontSize: kFsLabel,
                color: Colors.grey,
                fontWeight: small ? FontWeight.w400 : FontWeight.w400)),
      Text(_capitalize(d.text),
          style: TextStyle(
              fontSize: small ? 12 : 14, fontStyle: FontStyle.italic)),
    ]);
  }

  /* the table of tenses: one common template for every language.
     Each mood is a block with its title; its tenses are coloured
     cards laid side by side in balanced rows ( the per-row counts of
     the language, never a ragged wrap: four wide for the French and
     the Romanian, three for the others, half as many when the
     window is too narrow ), one person per line in each card. */
  Widget _table() {
    final moods = j.render(v, clitic: clitic);
    return LayoutBuilder(builder: (context, box) {
      final widths = _measure(moods);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final m in moods) ...[
            _moodHeader(m.name),
            const SizedBox(height: 4),
            _tenseRows(m, widths[m.name] ?? 0.0, box.maxWidth),
            const SizedBox(height: 12),
          ],
        ],
      );
    });
  }

  /* the natural width of the widest card of each mood, measured once
     per verb: the balance asks for it at every rebuild, the
     TextPainter pass is not worth repeating on each keystroke of
     the search */
  (String, Map<String, double>)? _measured;

  Map<String, double> _measure(List<Mood> moods) {
    final key = '$v|$clitic';
    if (_measured?.$1 == key) return _measured!.$2;
    final widths = <String, double>{};
    for (final m in moods) {
      var w = 0.0;
      for (final tp in m.tenses) {
        w = math.max(w, _cardWidth(tp));
      }
      /* the slack of the rounding and of the thin glass border: a
         form must never fall to the line below, the measure never
         counts the width short */
      widths[m.name] = w + 4;
    }
    _measured = (key, widths);
    return widths;
  }

  /* the width a card of one tense asks for: its title, its persons
     ( a fixed column ) and its widest form; the painted styles merge
     with the style of the page, the measure and the card lay the
     very same glyphs */
  double _cardWidth(Tense tp) {
    final base = DefaultTextStyle.of(context).style;
    var w = _textWidth(
        _capitalize(tp.name),
        base.merge(
            const TextStyle(fontWeight: FontWeight.w600, fontSize: kFsBody)));
    for (var i = 0; i < tp.val.length; i++) {
      final form = tp.val[i].isEmpty
          ? _textWidth('—', base.merge(const TextStyle(fontSize: kFsLabel)))
          : _formWidth(tp.val[i],
              tp.end == null ? '' : (i < tp.end!.length ? tp.end![i] : ''));
      w = math.max(w, 88 + form);
    }
    return w + 16; // the horizontal padding of the card
  }

  double _textWidth(String s, TextStyle style) {
    final painter = TextPainter(
        text: TextSpan(text: s, style: style),
        textScaler: MediaQuery.textScalerOf(context),
        textDirection: TextDirection.ltr)
      ..layout();
    return painter.width;
  }

  /* the width of a form, painted with the very spans the card shows
     ( the grey of the parentheses, the bold of the ending ) */
  double _formWidth(String val, String ending) {
    final pieces = conjFormPieces(val, ending);
    final endStyle = conjEndingStyle(context);
    final greyStyle = conjParenStyle(context);
    final spans = <InlineSpan>[
      for (final p in pieces) ...[
        ...conjGreySpans(p.plain, greyStyle),
        if (p.end != null) TextSpan(text: p.end, style: endStyle),
      ],
    ];
    final painter = TextPainter(
        text: TextSpan(
            children: spans,
            style: DefaultTextStyle.of(context)
                .style
                .merge(const TextStyle(fontSize: kFsBodyStrong))),
        textScaler: MediaQuery.textScalerOf(context),
        textDirection: TextDirection.ltr)
      ..layout();
    return painter.width;
  }

  /* the rows of the cards of one mood: as many cards per row as the
     width of the window and the language allow, the rows balanced (
     the remainder spreads over the first rows, no orphan row of one
     card under a full row ), and never a forbidden count on a row —
     French reads four wide, never three */
  Widget _tenseRows(Mood m, double cardW, double available) {
    if (m.tenses.isEmpty) return const SizedBox.shrink();
    final allowed = _perRow[language] ?? const [4, 2];
    const gap = 8.0;
    var cap = 1;
    for (final k in allowed) {
      if (k * cardW + (k - 1) * gap <= available) {
        cap = k;
        break;
      }
    }
    final counts = _rowCounts(m.tenses.length, cap, allowed);
    final rows = <Widget>[];
    var i = 0;
    for (final n in counts) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: gap));
      /* the cards of one row sit on the same baseline: the tallest
         lifts the row, the others start at its top, never centred */
      rows.add(Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var k = 0; k < n; k++) ...[
          if (k > 0) const SizedBox(width: gap),
          /* each tense is its own selection area: the forms of one
             tense are copied, never across several tenses */
          SizedBox(
            width: cardW,
            child: SelectionArea(child: _tenseCard(m.name, m.tenses[i + k])),
          ),
        ],
      ]));
      i += n;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rows,
    );
  }

  /* the count of cards of each row, n cards over rows of at most cap:
     the balance keeps the rows even, a count the language forbids
     steps the capacity down ( eight French tenses sit four and four,
     never three and three and two, five sit two, two and one ) */
  List<int> _rowCounts(int n, int cap, List<int> allowed) {
    List<int> balance(int c) {
      final k = math.max(1, (n / c).ceil());
      final base = n ~/ k, extra = n % k;
      return [for (var i = 0; i < k; i++) base + (i < extra ? 1 : 0)];
    }

    for (final c in [cap, ...allowed.where((x) => x < cap)]) {
      if (c < 1) continue;
      final counts = balance(c);
      if (counts.every((x) => x <= c && (allowed.contains(x) || x == 1))) {
        return counts;
      }
    }
    return [for (var i = 0; i < n; i++) 1]; // the very narrow window
  }

  /* the title of a mood, underlined with the accent colour */
  Widget _moodHeader(String name) {
    final accent = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 2, 8, 3),
      decoration: BoxDecoration(
          color: accent.withOpacity(.12),
          borderRadius: BorderRadius.circular(6)),
      child: Text(_capitalize(name),
          style: TextStyle(
              fontWeight: FontWeight.w700, fontSize: kFsBody, color: accent)),
    );
  }

  /* a tense card: the width of its widest sibling of the mood, a
     pane of translucent glass lifted over the page; a form or a
     person never falls to the line below, the measure of the row
     already counts its single line ( softWrap off, the rare
     stranger paints past the edge rather than wrapping ) */
  Widget _tenseCard(String mood, Tense tp) {
    final tint = _tints[conjTenseTint(tp.name)];
    final bright = Theme.of(context).brightness == Brightness.light;
    final pane = Color.alphaBlend(Colors.white24, tint);
    final discreet = Theme.of(context).hintColor;
    final absent = Theme.of(context).disabledColor;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 5, 8, 7),
      decoration: BoxDecoration(
          /* the glass: a white veil fades from the top of the pane,
             a thin light border catches its edge, and the shadow
             hovers lower and wider than the border, detached from
             it instead of melting into it */
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [pane, tint],
          ),
          borderRadius: BorderRadius.circular(10),
          border:
              Border.all(color: Colors.white.withOpacity(bright ? .55 : .16)),
          boxShadow: [
            BoxShadow(
                color: bright
                    ? const Color(0x2e334155)
                    : const Color(0x66000000),
                blurRadius: 9,
                offset: const Offset(0, 2)),
          ]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          /* the title of the tense carries the tooltip of its
             context of use, with the example of the literature of
             the public domain when one exists
             ( tense_notes.dart ) */
          _tenseTitle(mood, tp),
          const SizedBox(height: 2),
          for (var i = 0; i < tp.val.length; i++)
            if (tp.val[i].isNotEmpty || tp.pers[i].isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 0.5),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 88,
                      child: Text(tp.pers[i],
                          softWrap: false,
                          overflow: TextOverflow.visible,
                          style: TextStyle(fontSize: kFsLabel, color: discreet)),
                    ),
                    Flexible(
                        child: tp.val[i].isEmpty
                            ? Text('—',
                                softWrap: false,
                                overflow: TextOverflow.visible,
                                style: TextStyle(fontSize: kFsLabel, color: absent))
                            : _form(
                                tp.val[i],
                                tp.end == null
                                    ? ''
                                    : (i < tp.end!.length ? tp.end![i] : ''))),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  /* the title of a tense, its tooltip when the language holds a
     note: the context of use in the language of the conjugation,
     with an example of the literature of the public domain */
  Widget _tenseTitle(String mood, Tense tp) {
    final title = Text(_capitalize(tp.name),
        softWrap: false,
        overflow: TextOverflow.visible,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: kFsBody));
    final note = tenseNote(language, mood, tp.name);
    return note.isEmpty
        ? title
        : Tooltip(
            message: note,
            waitDuration: const Duration(milliseconds: 300), child: title);
  }

  /* a full form; the ending goes bold in the colour of
     the template ( burgundy in light, pink in dark ), the segments
     between parentheses switch to grey. One line, never two. */
  Widget _form(String val, String ending) {
    final pieces = conjFormPieces(val, ending);
    final endStyle = conjEndingStyle(context);
    final greyStyle = conjParenStyle(context);
    return Text.rich(
      TextSpan(
        children: [
          for (final p in pieces) ...[
            ...conjGreySpans(p.plain, greyStyle),
            if (p.end != null)
              TextSpan(text: p.end, style: endStyle),
          ],
        ],
      ),
      style: const TextStyle(fontSize: kFsBodyStrong),
      softWrap: false,
      overflow: TextOverflow.visible,
    );
  }

  /* the English grid: seven clickable neighbours */
  Widget _englishGridWidget() {
    final g = j.englishGrid(v);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final l in g)
          InkWell(
            onTap: l['verbe'] == v ? null : () => onPick?.call(l['verbe']!),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: l['verbe'] == v
                    ? Theme.of(context).colorScheme.primary.withOpacity(.25)
                    : Theme.of(context).colorScheme.onSurface.withOpacity(.05),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l['verbe']!,
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: kFsBodyStrong,
                            color: l['verbe'] == v
                                ? Theme.of(context).colorScheme.primary
                                : null)),
                    /* the (US) and (GB) markers switch to grey */
                    Text.rich(
                        TextSpan(children: [
                          ...conjGreySpans('${l['preterit']!} / ${l['pp']!}',
                              conjParenStyle(context)),
                        ]),
                        style: TextStyle(
                            fontSize: kFsLabel,
                            color: Theme.of(context).hintColor)),
                  ]),
            ),
          ),
      ],
    );
  }
}

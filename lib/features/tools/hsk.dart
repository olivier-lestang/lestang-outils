/* The HSK screen: the official vocabulary of the 2021 Chinese standard
   ( HSK 3.0 ), read from the tables of the embedded database at the
   first opening; every line shows the simplified hanzi, its pinyin
   reading, its meaning in the language of the user and the speaker
   button; seven tabs ( levels 1 to 6 then the advanced band 7-9 ), a
   search that reads the hanzi as written and the pinyin folded to
   its plain letters ( lowercase, without the tone marks ) across
   every level of the standard at once, the radical
   picker, the letter bar on the right that scrolls to a section and
   grows its bubble while the pointer holds, and the tap on a word
   opens the stroke dialog.
   SPDX-License-Identifier: MIT. */
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:lestang_outils/shared/mock_spinner.dart';
import 'package:lestang_outils/shared/floating_box.dart';
import 'package:lestang_outils/features/chinese/hsk_data.dart';
import 'package:lestang_outils/features/chinese/speech.dart';
import 'package:lestang_outils/features/chinese/stroke_dialog.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/numerals.dart' show formatInt;
import 'package:lestang_outils/shared/search_bar.dart';
import 'package:lestang_outils/core/style.dart';

class HskScreen extends StatefulWidget {
  final Translator translator;
  const HskScreen(this.translator, {super.key});

  @override
  State<HskScreen> createState() => _HskScreenState();
}

class _HskScreenState extends State<HskScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 7, vsync: this);
  final _q = TextEditingController();
  String? _radical;
  /* the Chinese tables of the database load once at the first
     opening of the screen */
  bool _loading = true;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _tabs.addListener(_listen);
    _load();
  }

  Future<void> _load() async {
    final ok = await hskLoadAll();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _ready = ok;
    });
  }

  void _listen() {
    if (!_tabs.indexIsChanging) setState(() {});
  }

  @override
  void dispose() {
    _tabs.removeListener(_listen);
    _tabs.dispose();
    _q.dispose();
    super.dispose();
  }

  List<HskWord> _words(int level) => hskWords(level);

  /* one word passes when the radical filter and the search box both
     accept it: the radical matches the whole key, the search looks
     into the hanzi as written and into the pinyin folded to its
     plain letters, so the query works in lowercase and without the
     tone marks ( "xi huan" finds xǐhuān ) */
  bool _matches(HskWord w, String needle, String folded) {
    if (_radical != null && w.radical != _radical) return false;
    if (needle.isEmpty) return true;
    return w.hanzi.contains(needle) || w.plain.contains(folded);
  }

  /* the radical picker: every radical of the seven tabs with its
     count, the common ones first */
  Future<void> _pickRadical() async {
    final t = widget.translator;
    final counts = <String, int>{};
    for (var level = 1; level <= 7; level++) {
      for (final w in _words(level)) {
        if (w.radical.isNotEmpty) {
          counts[w.radical] = (counts[w.radical] ?? 0) + 1;
        }
      }
    }
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    await showFloatingBox<void>(
        context: context,
        builder: (context) => SafeArea(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                      child: Text(t('hsk-radicals'),
                          style: Theme.of(context).textTheme.titleMedium)),
                  Flexible(
                      child: ListView(
                          shrinkWrap: true,
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                          children: [
                        Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final e in entries)
                                ActionChip(
                                    label: Text('${e.key} ${e.value}'),
                                    onPressed: () {
                                      Navigator.pop(context);
                                      setState(() => _radical = e.key);
                                    }),
                            ]),
                      ])),
                ])));
  }

  Future<void> _speak(BuildContext context, String hanzi) async {
    final ok = await hskSpeech.speak(hanzi);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.translator('hsk-without-voice'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    /* the screen waits for the tables of the database, then says how
       to fill them when the base is too old to carry the Chinese */
    if (_loading) {
      return const Center(child: MockSpinner(size: 28));
    }
    if (!_ready) {
      return Center(child: Text(t('hsk-without-base')));
    }
    /* a query in the box searches the whole standard at once: the
       seven levels merge into one flat list, each word wearing its
       level; an empty box keeps the seven tabs, one level each */
    final needle = _q.text.trim();
    final searching = needle.isNotEmpty;
    final folded = pinyinPlain(needle);
    final all = searching ? hskAllWords() : _words(_tabs.index + 1);
    final shown = all.where((w) => _matches(w, needle, folded)).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
            child: Text(t('hsk'),
                style: const TextStyle(
                    fontSize: kFsHeading, fontWeight: FontWeight.w600))),
        if (_radical != null)
          InputChip(
              label: Text(_radical!),
              onDeleted: () => setState(() => _radical = null)),
        const SizedBox(width: 6),
        IconButton(
            tooltip: t('hsk-radicals'),
            icon: const Icon(Icons.manage_search),
            onPressed: _pickRadical),
      ]),
      const SizedBox(height: 10),
      /* the search of the words, the shared template of the glass
         bar: the quiet border ( the header of the HSK stays dense ),
         the matches answer on the change */
      SearchBarTemplate(
        controller: _q,
        glow: false,
        hint: t('hsk-search'),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 10),
      /* the count line follows the filter: the words of the tab, the
         matches of the whole standard when a query is typed, or the
         filtered slice over the total of the level */
      Text(
          /* the counts read through the shared module: the separator
             of the thousands follows the display language */
          t('hsk-words').replaceFirst(
              '{n}',
              shown.length == all.length
                  ? formatInt(all.length, t.language)
                  : '${formatInt(shown.length, t.language)} / ${formatInt(all.length, t.language)}'),
          style: const TextStyle(fontSize: kFsLabel)),
      /* a query in the box replaces the tabs by one flat list of the
         matches of the whole standard, each word wearing its level;
         the empty box brings the seven tabs back */
      if (searching)
        Expanded(
            child: _WordList(shown, widget.translator,
                (context, hanzi) => _speak(context, hanzi),
                showLevels: true))
      else ...[
        TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: const [
            Tab(text: 'HSK 1'),
            Tab(text: 'HSK 2'),
            Tab(text: 'HSK 3'),
            Tab(text: 'HSK 4'),
            Tab(text: 'HSK 5'),
            Tab(text: 'HSK 6'),
            Tab(text: 'HSK 7-9'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              for (var level = 1; level <= 7; level++)
                _WordList(
                    hskWords(level)
                        .where((w) => _matches(w, needle, folded))
                        .toList(),
                    widget.translator,
                    (context, hanzi) => _speak(context, hanzi)),
            ],
          ),
        ),
      ],
    ]);
  }
}

/* one scroll of words already filtered by the screen: the lines
   show the hanzi, the pinyin, the meaning in the language of the
   user and the speaker button, and the letter bar on the right
   jumps to the first word of a letter; the flat search results wear
   the chip of their HSK level */
class _WordList extends StatefulWidget {
  final List<HskWord> words;
  final Translator translator;
  final void Function(BuildContext, String) onSpeak;
  final bool showLevels;
  const _WordList(this.words, this.translator, this.onSpeak,
      {this.showLevels = false});

  @override
  State<_WordList> createState() => _WordListState();
}

class _WordListState extends State<_WordList> {
  /* a fixed row height keeps the scroll maths of the letter bar exact */
  static const _rowExtent = 52.0;
  final _scroll = ScrollController();
  /* the section starts of the filtered list and the state of the bar */
  List<int> _starts = const [];
  int _barIndex = -1;
  bool _pressed = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /* the plain first letter of a word: the tone marks fold back to
     their vowel, anything but a to z gathers under the hash sign */
  String _letter(String plain) {
    if (plain.isEmpty) return '#';
    final c = plain.substring(0, 1);
    return RegExp(r'[a-z]').hasMatch(c) ? c : '#';
  }

  /* a press or a drag on the bar scrolls to the first word of the
     letter under the pointer */
  void _press(double dy, double cell) {
    if (_starts.isEmpty) return;
    final i = (dy / cell).floor().clamp(0, _starts.length - 1);
    setState(() {
      _barIndex = i;
      _pressed = true;
    });
    if (_scroll.hasClients) {
      final target = (_starts[i] * _rowExtent)
          .clamp(0.0, _scroll.position.maxScrollExtent)
          .toDouble();
      _scroll.jumpTo(target);
    }
  }

  void _release() {
    if (_pressed) setState(() => _pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final shown = widget.words;
    if (shown.isEmpty) {
      return Center(child: Text(widget.translator('no-word')));
    }
    /* the sections follow the filtered list: the words come sorted
       by plain pinyin, so one pass collects the letter changes */
    final letters = <String>[];
    final starts = <int>[];
    var last = '';
    for (var i = 0; i < shown.length; i++) {
      final l = _letter(shown[i].plain);
      if (l != last || i == 0) {
        letters.add(l);
        starts.add(i);
        last = l;
      }
    }
    _starts = starts;
    final scheme = Theme.of(context).colorScheme;
    final hint = Theme.of(context).hintColor;
    final wide = MediaQuery.of(context).size.width > 640;
    final hanziW = wide ? 150.0 : 108.0;
    final pinyinW = wide ? 130.0 : 92.0;
    return LayoutBuilder(builder: (context, box) {
      final cell = box.maxHeight / letters.length;
      final barFont = math.max(7.0, math.min(13.0, cell - 3));
      return Stack(children: [
        Row(children: [
          Expanded(
              child: ListView.builder(
            controller: _scroll,
            itemExtent: _rowExtent,
            /* the right padding keeps the scrollbar of the desktop
               clear of the entries: the thumb rides over the margin */
            padding: const EdgeInsets.only(right: 12),
            itemCount: shown.length,
            itemBuilder: (context, i) {
              final w = shown[i];
              return InkWell(
                onTap: () =>
                    showStrokeDialog(context, w, widget.translator),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Row(children: [
                    /* the flat search results wear the chip of their
                       level first: the match may live in any tab */
                    if (widget.showLevels)
                      Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                  color:
                                      scheme.primary.withOpacity(.12),
                                  borderRadius:
                                      BorderRadius.circular(6)),
                              child: Text(
                                  w.level == 7
                                      ? 'HSK 7-9'
                                      : 'HSK ${w.level}',
                                  style: TextStyle(
                                      fontSize: kFsMicro,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.primary)))),
                    /* the hanzi, then the pinyin, then the meaning in
                       the language of the user, then the speaker */
                    SizedBox(
                        width: hanziW,
                        child: Text(w.hanzi,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: kFsTitle,
                                fontWeight: FontWeight.w600))),
                    SizedBox(
                        width: pinyinW,
                        child: Text(w.pinyin,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: kFsBody, color: hint))),
                    Expanded(
                        child: Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Text(hskMeaning(w, widget.translator.language),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: kFsBody)))),
                    SizedBox(
                        width: 36,
                        height: _rowExtent,
                        child: IconButton(
                            padding: EdgeInsets.zero,
                            tooltip: widget.translator('hsk-listen'),
                            icon: const Icon(Icons.volume_up, size: 20),
                            onPressed: () =>
                                widget.onSpeak(context, w.hanzi))),
                  ]),
                ),
              );
            },
          )),
          /* the letter bar: a rounded pill from end to end, one cell
             per section, the pressed letter turns bold and primary; it
             answers the pointer alone, the list beside it stays the
             road of the screen readers ( lot 151 ) */
          ExcludeSemantics(
            child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _press(d.localPosition.dy, cell),
            onTapUp: (_) => _release(),
            onTapCancel: () => _release(),
            onVerticalDragStart: (d) => _press(d.localPosition.dy, cell),
            onVerticalDragUpdate: (d) => _press(d.localPosition.dy, cell),
            onVerticalDragEnd: (_) => _release(),
            child: Container(
              width: 26,
              decoration: BoxDecoration(
                  color: scheme.onSurface.withOpacity(.08),
                  borderRadius: BorderRadius.circular(13)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < letters.length; i++)
                      SizedBox(
                          height: cell,
                          child: Center(
                              child: Text(letters[i],
                                  textScaler: TextScaler.noScaling,
                                  style: TextStyle(
                                      fontSize: barFont,
                                      fontWeight:
                                          i == _barIndex && _pressed
                                              ? FontWeight.bold
                                              : FontWeight.w500,
                                      color: i == _barIndex && _pressed
                                          ? scheme.primary
                                          : hint)))),
                  ]),
            ),
          ),
          ),
        ]),
        /* the bubble of the current letter: it grows and shows while
           the pointer holds, then shrinks away on release */
        if (_barIndex >= 0)
          Positioned(
            right: 32,
            top: ((_barIndex + 0.5) * cell - 24)
                .clamp(0.0, math.max(0.0, box.maxHeight - 48.0))
                .toDouble(),
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: _pressed ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 100),
                child: AnimatedScale(
                  scale: _pressed ? 1.5 : 1.0,
                  duration: const Duration(milliseconds: 150),
                  child: Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: scheme.primary, shape: BoxShape.circle),
                    child: Text(letters[_barIndex],
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(
                            fontSize: kFsDisplay,
                            fontWeight: FontWeight.w600,
                            color: Colors.white)),
                  ),
                ),
              ),
            ),
          ),
      ]);
    });
  }
}

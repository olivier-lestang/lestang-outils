/* The HSK screen: the official vocabulary of the 2021 Chinese standard
   ( HSK 3.0 ), the simplified hanzi with its pinyin reading, seven
   tabs ( levels 1 to 6 then the advanced band 7-9 ), a search that
   filters both the hanzi and the pinyin, the radical picker, the
   speaker button, and the tap on a word opens the stroke dialog.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

import '../floating_box.dart';
import '../hsk/hsk_data.dart';
import '../hsk/speech.dart';
import '../hsk/stroke_dialog.dart';
import '../l10n.dart';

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
  /* every level parses its words once, then stays in the cache */
  final _cache = <int, List<HskWord>>{};
  String? _radical;

  @override
  void initState() {
    super.initState();
    _tabs.addListener(_listen);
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

  List<HskWord> _words(int level) => _cache[level] ??= hskWords(level);

  /* one word passes when the radical filter and the search box both
     accept it: the radical matches the whole key, the search looks
     into the hanzi and into the pinyin */
  bool _matches(HskWord w, String needle, String low) {
    if (_radical != null && w.radical != _radical) return false;
    if (needle.isEmpty) return true;
    return w.hanzi.contains(needle) || w.pinyin.toLowerCase().contains(low);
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
                      child: Text(t('hsk-radicaux'),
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
          SnackBar(content: Text(widget.translator('hsk-sans-voix'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    final all = _words(_tabs.index + 1);
    final needle = _q.text.trim();
    final low = needle.toLowerCase();
    final shown = all.where((w) => _matches(w, needle, low)).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
            child: Text(t('hsk'),
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w600))),
        if (_radical != null)
          InputChip(
              label: Text(_radical!),
              onDeleted: () => setState(() => _radical = null)),
        const SizedBox(width: 6),
        IconButton(
            tooltip: t('hsk-radicaux'),
            icon: const Icon(Icons.manage_search),
            onPressed: _pickRadical),
      ]),
      const SizedBox(height: 10),
      TextField(
        controller: _q,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: t('hsk-chercher'),
          isDense: true,
          border: const OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 10),
      /* the count line follows the filter: the words of the tab, or
         the filtered slice over the total of the level */
      Text(
          t('hsk-mots').replaceFirst(
              '{n}',
              shown.length == all.length
                  ? '${all.length}'
                  : '${shown.length} / ${all.length}'),
          style: const TextStyle(fontSize: 12)),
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
              _WordList(_words(level), _q, _radical, widget.translator,
                  (context, hanzi) => _speak(context, hanzi)),
          ],
        ),
      ),
    ]);
  }
}

/* one scroll of the words of a level; the search box and the radical
   filter live above the tabs and narrow every level the same way */
class _WordList extends StatelessWidget {
  final List<HskWord> words;
  final TextEditingController q;
  final String? radical;
  final Translator translator;
  final void Function(BuildContext, String) onSpeak;
  const _WordList(this.words, this.q, this.radical, this.translator,
      this.onSpeak);

  @override
  Widget build(BuildContext context) {
    final needle = q.text.trim();
    final low = needle.toLowerCase();
    final shown = words
        .where((w) =>
            (radical == null || w.radical == radical) &&
            (needle.isEmpty ||
                w.hanzi.contains(needle) ||
                w.pinyin.toLowerCase().contains(low)))
        .toList();
    if (shown.isEmpty) {
      return Center(child: Text(translate('aucun-mot')));
    }
    return ListView.builder(
      itemCount: shown.length,
      itemBuilder: (context, i) {
        final w = shown[i];
        return InkWell(
          onTap: () => showStrokeDialog(context, w, translator),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
            child: Row(children: [
              Expanded(
                  child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(w.hanzi,
                                style: const TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w600)),
                            const SizedBox(width: 14),
                            Expanded(
                                child: Text(w.pinyin,
                                    style: TextStyle(
                                        fontSize: 14,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .hintColor))),
                          ]))),
              IconButton(
                  tooltip: translator('hsk-ecouter'),
                  icon: const Icon(Icons.volume_up, size: 20),
                  onPressed: () => onSpeak(context, w.hanzi)),
            ]),
          ),
        );
      },
    );
  }
}

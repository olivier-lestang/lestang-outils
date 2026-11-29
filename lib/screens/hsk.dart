/* The HSK screen: the official vocabulary of the Chinese levels 1 to 4,
   the simplified hanzi with its pinyin reading, one tab per level, a
   search that filters both the hanzi and the pinyin.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

import '../hsk/hsk_data.dart';
import '../l10n.dart';

class HskScreen extends StatefulWidget {
  final Translator translator;
  const HskScreen(this.translator, {super.key});

  @override
  State<HskScreen> createState() => _HskScreenState();
}

class _HskScreenState extends State<HskScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 4, vsync: this);
  final _q = TextEditingController();
  /* every level parses its words once, then stays in the cache */
  final _cache = <int, List<HskWord>>{};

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

  List<HskWord> _words(int level) =>
      _cache[level] ??= hskWords(level);

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    final all = _words(_tabs.index + 1);
    final q = _q.text.trim().toLowerCase();
    final shown = q.isEmpty
        ? all
        : all
            .where((w) =>
                w.hanzi.contains(_q.text.trim()) ||
                w.pinyin.toLowerCase().contains(q))
            .toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t('hsk'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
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
        ],
      ),
      Expanded(
        child: TabBarView(
          controller: _tabs,
          children: [
            for (var level = 1; level <= 4; level++)
              _WordList(_words(level), _q),
          ],
        ),
      ),
    ]);
  }
}

/* one scroll of the words of a level; the search box lives above the
   tabs and filters every level the same way */
class _WordList extends StatelessWidget {
  final List<HskWord> words;
  final TextEditingController q;
  const _WordList(this.words, this.q);

  @override
  Widget build(BuildContext context) {
    final needle = q.text.trim();
    final low = needle.toLowerCase();
    final shown = needle.isEmpty
        ? words
        : words
            .where((w) =>
                w.hanzi.contains(needle) || w.pinyin.toLowerCase().contains(low))
            .toList();
    if (shown.isEmpty) {
      return Center(child: Text(translate('aucun-mot')));
    }
    return ListView.builder(
      itemCount: shown.length,
      itemBuilder: (context, i) {
        final w = shown[i];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(w.hanzi,
                style: const TextStyle(
                    fontSize: 21, fontWeight: FontWeight.w600)),
            const SizedBox(width: 14),
            Expanded(
                child: Text(w.pinyin,
                    style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context).hintColor))),
          ]),
        );
      },
    );
  }
}


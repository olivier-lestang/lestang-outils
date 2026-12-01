/* Search: the appearance and the settings of the web ported to the
   app. The glass bar of 56 px with its magnifier, the blue gradient
   button waking at the focus, the centered row of the " Rechercher
   sur {engine} " buttons, one per slot, and the gear opening the
   settings: the rows of engines with their grouped lists, the custom
   engines carrying their {q}. A typed address opens as it is, the
   way of the site.
   Port of js/outils/recherche.js.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../glass_card.dart';
import '../l10n.dart';
import 'shortcuts.dart' show normalizeUrl;

class SearchEngine {
  final String id;
  final String group;
  final String name;
  final String pattern;
  const SearchEngine(this.id, this.group, this.name, this.pattern);
}

/* the Wikipedia edition follows the language of the interface */
const engines = <SearchEngine>[
  SearchEngine(
      'bing', 'moteur', 'Bing', 'https://www.bing.com/search?q={q}'),
  SearchEngine('baidu', 'moteur', 'Baidu', 'https://www.baidu.com/s?wd={q}'),
  SearchEngine('brave', 'moteur', 'Brave Search',
      'https://search.brave.com/search?q={q}'),
  SearchEngine(
      'duckduckgo', 'moteur', 'DuckDuckGo', 'https://duckduckgo.com/?q={q}'),
  SearchEngine(
      'ecosia', 'moteur', 'Ecosia', 'https://www.ecosia.org/search?q={q}'),
  SearchEngine(
      'google', 'moteur', 'Google', 'https://www.google.com/search?q={q}'),
  SearchEngine('lilo', 'moteur', 'Lilo', 'https://search.lilo.org/?q={q}'),
  SearchEngine('qwant', 'moteur', 'Qwant', 'https://www.qwant.com/?q={q}'),
  SearchEngine(
      'yahoo', 'moteur', 'Yahoo', 'https://search.yahoo.com/search?p={q}'),
  SearchEngine('naver', 'moteur', 'Naver',
      'https://search.naver.com/search.naver?query={q}'),
  SearchEngine(
      'yandex', 'moteur', 'Yandex', 'https://yandex.ru/search/?text={q}'),
  SearchEngine('chatgpt', 'ia', 'ChatGPT', 'https://chatgpt.com/?q={q}'),
  SearchEngine('claude', 'ia', 'Claude', 'https://claude.ai/new?q={q}'),
  SearchEngine(
      'copilot', 'ia', 'Copilot', 'https://copilot.microsoft.com/?q={q}'),
  SearchEngine(
      'mistral', 'ia', 'Mistral AI', 'https://chat.mistral.ai/chat?q={q}'),
  SearchEngine('perplexity', 'ia', 'Perplexity',
      'https://www.perplexity.ai/search?q={q}'),
  SearchEngine('qwen', 'ia', 'Qwen', 'https://chat.qwen.ai/?q={q}'),
  SearchEngine(
      'deepseek', 'ia', 'DeepSeek', 'https://chat.deepseek.com/?q={q}'),
  SearchEngine('gmaps', 'carto', 'Google Maps',
      'https://www.google.com/maps/search/{q}'),
  SearchEngine(
      'amaps', 'carto', 'Apple Maps', 'https://maps.apple.com/?q={q}'),
  SearchEngine(
      'bmaps', 'carto', 'Baidu Maps', 'https://map.baidu.com/search/{q}'),
  SearchEngine('osm', 'carto', 'OpenStreetMap',
      'https://www.openstreetmap.org/search?query={q}'),
  SearchEngine(
      'bingmaps', 'carto', 'Bing Maps', 'https://www.bing.com/maps?q={q}'),
  SearchEngine(
      'navermaps', 'carto', 'Naver Maps', 'https://map.naver.com/p/search/{q}'),
  SearchEngine(
      'yandexmaps', 'carto', 'Yandex Maps', 'https://yandex.ru/maps/?text={q}'),
  SearchEngine(
      'mapy', 'carto', 'Mapy.com', 'https://mapy.com/zakladni?q={q}'),
  SearchEngine('cartesgouv', 'carto', 'Cartes.gouv.fr',
      'https://cartes.gouv.fr/rechercher-une-donnee/search?q={q}'),
  SearchEngine('mappy', 'carto', 'Mappy', 'https://fr.mappy.com/?q={q}'),
  SearchEngine(
      'here', 'carto', 'Here Maps', 'https://wego.here.com/search/{q}'),
  SearchEngine(
      'tomtom', 'carto', 'TomTom', 'https://plan.tomtom.com/?q={q}'),
  SearchEngine('facebook', 'social', 'Facebook',
      'https://www.facebook.com/search/top?q={q}'),
  SearchEngine(
      'tiktok', 'social', 'TikTok', 'https://www.tiktok.com/search?q={q}'),
  SearchEngine('youtube', 'social', 'YouTube',
      'https://www.youtube.com/results?search_query={q}'),
  SearchEngine('x', 'social', 'X', 'https://x.com/search?q={q}'),
  SearchEngine('instagram', 'social', 'Instagram',
      'https://www.instagram.com/explore/tags/{q}/'),
  SearchEngine(
      'vk', 'social', 'VKontakte', 'https://vk.com/search?c[q]={q}'),
  SearchEngine(
      'weibo', 'social', 'Weibo', 'https://s.weibo.com/weibo?q={q}'),
  SearchEngine(
      'douyin', 'social', 'Douyin', 'https://www.douyin.com/search/{q}'),
  SearchEngine('universalis', 'encyclopedie', 'Universalis',
      'https://www.universalis.fr/recherche/l/1/q/{q}'),
  SearchEngine('wikipedia', 'encyclopedie', 'Wikipédia',
      'https://{wl}.wikipedia.org/w/index.php?search={q}'),
  SearchEngine('cnrtl', 'dictionnaire', 'CNRTL \u2014 Trésor de la langue française',
      'https://www.cnrtl.fr/definition/{q}'),
  SearchEngine('larousse', 'dictionnaire', 'Larousse',
      'https://www.larousse.fr/dictionnaires/francais/{q}'),
  SearchEngine('mw', 'dictionnaire', 'Merriam-Webster',
      'https://www.merriam-webster.com/dictionary/{q}'),
  SearchEngine(
      'zdic', 'dictionnaire', '汉典 Zdic', 'https://www.zdic.net/hans/{q}'),
  SearchEngine('wiktionary', 'dictionnaire', 'Wiktionnaire',
      'https://{wt}.wiktionary.org/w/index.php?search={q}'),
  SearchEngine('linguee', 'multilingue', 'Linguee',
      'https://www.linguee.fr/francais-anglais/search?query={q}'),
  SearchEngine('wordreference', 'multilingue', 'WordReference',
      'https://www.wordreference.com/fren/{q}'),
];

const _groups = <String, String>{
  'moteur': 'Moteur de recherche',
  'carto': 'Cartographie',
  'ia': 'Moteur IA',
  'social': 'Réseau social',
  'dictionnaire': 'Dictionnaire monolingue',
  'multilingue': 'Dictionnaire multilingue',
  'encyclopedie': 'Encyclopédie',
};

/* the fallback engine of the site: google, otherwise the first */
SearchEngine _defaultEngine() =>
    engines.firstWhere((m) => m.id == 'google', orElse: () => engines.first);

/* the open Wiktionary editions, by language code ( the site keeps
   the same list ): the interface language joins the address, English
   walks in when the edition stays closed */
const _wiktCodes = <String>{
  'fr', 'en', 'es', 'it', 'pt', 'de', 'zh', 'ja', 'ko', 'ru', 'uk', 'pl',
  'ro', 'nl', 'cs', 'el', 'sv', 'tr', 'id', 'vi', 'th', 'fa', 'ar', 'hi',
  'bn', 'tl', 'bg', 'hr', 'da', 'et', 'fi', 'hu', 'is', 'lt', 'lv', 'mt',
  'sk', 'sl', 'ga', 'lb', 'no', 'sr', 'bs', 'sq', 'be', 'mk', 'ur', 'ps',
  'my', 'mi', 'tpi',
};

class CustomEngine {
  String id;
  String name;
  String url;
  CustomEngine(this.id, this.name, this.url);
}

class SearchScreen extends StatefulWidget {
  final Translator translator;
  const SearchScreen(this.translator, {super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _field = TextEditingController();
  final _focus = FocusNode();
  bool _focused = false;
  List<String>? _slots;
  List<CustomEngine>? _custom;

  @override
  void initState() {
    super.initState();
    /* the gradient button of the site wakes with the focus of the
       bar, the listener carries every change to the build */
    _focus.addListener(() {
      if (mounted) setState(() => _focused = _focus.hasFocus);
    });
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      final raw = p.getStringList('recherche-moteurs');
      final pers = p.getStringList('recherche-perso');
      setState(() {
        _slots = raw == null || raw.isEmpty
            ? ['google', 'gmaps', 'mistral']
            : raw;
        _custom = (pers ?? const [])
            .asMap()
            .entries
            .map((e) {
              final k = e.value.indexOf('|');
              return k < 0
                  ? null
                  : CustomEngine('c${e.key}', e.value.substring(0, k),
                      e.value.substring(k + 1));
            })
            .whereType<CustomEngine>()
            .toList();
      });
    });
  }

  /* the field controller leaves with its screen, without this it
     lingered with its listener after every navigation */
  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  SearchEngine? _find(String? id) {
    if (id == null) return null;
    for (final m in engines) {
      if (m.id == id) return m;
    }
    for (final c in _custom ?? const <CustomEngine>[]) {
      if (c.id == id) {
        return SearchEngine(c.id, 'perso', c.name, c.url);
      }
    }
    return null;
  }

  Future<void> _savePrefs() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('recherche-moteurs', _slots!);
    await p.setStringList(
        'recherche-perso', _custom!.map((c) => '${c.name}|${c.url}').toList());
  }

  /* the search of the site: a typed address opens as it is, the
     engine builds its address otherwise */
  Future<void> _doSearch(String? id) async {
    final v = _field.text.trim();
    if (RegExp(r'^(https?:\/\/)|^[\w.-]+\.[a-z]{2,}(/|$)',
            caseSensitive: false)
        .hasMatch(v)) {
      final u = Uri.tryParse(normalizeUrl(v));
      if (u != null && await canLaunchUrl(u)) {
        await launchUrl(u, mode: LaunchMode.externalApplication);
      }
      return;
    }
    if (v.isEmpty) {
      _focus.requestFocus();
      return;
    }
    final m = _find(id) ?? _defaultEngine();
    var pattern = m.pattern
        .replaceAll('{wl}', widget.translator.language)
        .replaceAll(
            '{wt}',
            _wiktCodes.contains(widget.translator.language)
                ? widget.translator.language
                : 'en')
        .replaceAll('{q}', Uri.encodeComponent(v));
    final u = Uri.tryParse(pattern);
    if (u != null && await canLaunchUrl(u)) {
      await launchUrl(u, mode: LaunchMode.externalApplication);
    }
  }

  /* the settings of the site: the rows of engines, the grouped
     lists, the custom engines, Annuler discarding the changes */
  Future<void> _openSettings() async {
    final saved = await showDialog<(List<String>, List<CustomEngine>)?>(
      context: context,
      builder: (context) => _SearchSettingsDialog(
        translator: widget.translator,
        slots: List.of(_slots ?? []),
        custom: _custom!
            .map((c) => CustomEngine(c.id, c.name, c.url))
            .toList(),
      ),
    );
    if (saved == null) return;
    setState(() {
      _slots = saved.$1;
      _custom = saved.$2;
    });
    await _savePrefs();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (_slots == null || _custom == null) {
      return const Center(child: CircularProgressIndicator());
    }
    /* the rows never stay empty: the first engine answers alone */
    if (_slots!.isEmpty) _slots = [_defaultEngine().id];
    final first = _find(_slots![0]) ?? _defaultEngine();
    return GlassCard(
      /* the search block of the web spans 680 px at most */
      maxWidth: 680,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        /* the glass bar of the site: 56 px, the radius of 22, the
           magnifier at the left, the stronger glass and the blue
           shadow at the focus; the gradient button wakes with the
           focus and carries the submit */
        Row(children: [
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: _focused ? glassFillStrong(dark) : glassFill(dark),
                border: Border.all(color: glassBorder(dark)),
                borderRadius: BorderRadius.circular(22),
                boxShadow: _focused
                    ? const [
                        BoxShadow(
                            color: Color(0x4038bdf8),
                            offset: Offset(0, 8),
                            blurRadius: 40)
                      ]
                    : const <BoxShadow>[],
              ),
              child: Row(children: [
                const Icon(Icons.search, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _field,
                    focusNode: _focus,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintStyle: const TextStyle(color: Color(0xff9ca3af)),
                      hintText:
                          '${t('rechercher-sur')} ${first.name} ${t('ou-saisir-url')}',
                    ),
                    style: const TextStyle(fontSize: 15.5),
                    onSubmitted: (_) => _doSearch(_slots![0]),
                  ),
                ),
              ]),
            ),
          ),
          if (_focused) ...[
            const SizedBox(width: 10),
            _gradientButton(
              label: Text(t('rechercher')),
              onPressed: () => _doSearch(_slots![0]),
            ),
          ],
        ]),
        const SizedBox(height: 14),
        /* the centered row of the site: one gradient button per
           engine, the label plain and the engine in bold, the gear
           of the settings at the end */
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final id in _slots!)
              if (_find(id) != null)
                _engineButton(_find(id)!),
            /* the gear of the settings, the glass skin of the web */
            Tooltip(
              message: t('reglages'),
              child: InkWell(
                onTap: _openSettings,
                borderRadius: BorderRadius.circular(9),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: glassFill(dark),
                    border: Border.all(color: glassBorder(dark)),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(Icons.settings, size: 18),
                ),
              ),
            ),
          ],
        ),
      ]),
    );
  }

  /* one engine button: " Rechercher sur {engine} ", the label of
     normal weight and the engine in bold, the blue gradient of the
     site and its thin border, the radius of 13 */
  Widget _engineButton(SearchEngine m) {
    final t = widget.translator;
    return _gradientButton(
      onPressed: () => _doSearch(m.id),
      border: Border.all(color: const Color(0x47ffffff)),
      label: Text.rich(TextSpan(children: [
        TextSpan(
            text: '${t('rechercher-sur')} ',
            style: const TextStyle(fontWeight: FontWeight.w400)),
        TextSpan(
            text: m.name,
            style: const TextStyle(fontWeight: FontWeight.w700)),
      ])),
    );
  }

  /* the gradient button of the site: --grad from #2563eb to #60a5fa,
     the white text, the radius of 13, the padding of 11 x 22 and its
     shadow */
  Widget _gradientButton(
      {required Widget label, VoidCallback? onPressed, Border? border}) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xff2563eb), Color(0xff3b82f6), Color(0xff60a5fa)]),
          borderRadius: BorderRadius.circular(13),
          border: border,
          boxShadow: const [
            BoxShadow(
                color: Color(0x733b82f6),
                offset: Offset(0, 4),
                blurRadius: 18)
          ],
        ),
        child: DefaultTextStyle.merge(
          style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14),
          child: label,
        ),
      ),
    );
  }
}

/* The settings dialog of the site: the rows " Moteur {N} " with their
   grouped lists ( the groups in bold, the engines sorted by their
   displayed name ), the cross removing a row, the button adding one,
   the section of the custom engines with its {q} rule, and the
   Annuler / Enregistrer pair: the cancel discards everything. */
class _SearchSettingsDialog extends StatefulWidget {
  final Translator translator;
  final List<String> slots;
  final List<CustomEngine> custom;
  const _SearchSettingsDialog(
      {required this.translator,
      required this.slots,
      required this.custom});

  @override
  State<_SearchSettingsDialog> createState() => _SearchSettingsDialogState();
}

class _SearchSettingsDialogState extends State<_SearchSettingsDialog> {
  late List<String?> _slots;
  late List<CustomEngine> _custom;
  final _name = TextEditingController();
  final _url = TextEditingController();
  String? _err;

  @override
  void initState() {
    super.initState();
    _slots = List.of(widget.slots);
    _custom = List.of(widget.custom);
  }

  SearchEngine? _find(String? id) {
    if (id == null) return null;
    for (final m in engines) {
      if (m.id == id) return m;
    }
    for (final c in _custom) {
      if (c.id == id) return SearchEngine(c.id, 'perso', c.name, c.url);
    }
    return null;
  }

  /* the items of one list: the groups as headers of bold text, the
     engines sorted alphabetically by their displayed name, the
     custom engines behind their own group */
  List<DropdownMenuItem<String>> _items() {
    final t = widget.translator;
    final items = <DropdownMenuItem<String>>[];
    for (final g in _groups.entries) {
      final list = engines.where((m) => m.group == g.key).toList()
        ..sort((a, b) => a.name.compareTo(b.name));
      if (list.isEmpty) continue;
      items.add(DropdownMenuItem(
        enabled: false,
        value: '__group__${g.key}',
        child: Text(
          g.value,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
        ),
      ));
      for (final m in list) {
        items.add(DropdownMenuItem(value: m.id, child: Text(m.name)));
      }
    }
    if (_custom.isNotEmpty) {
      items.add(DropdownMenuItem(
        enabled: false,
        value: '__group__perso',
        child: Text(
          t('moteur-personnalise'),
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
        ),
      ));
      final sorted = List.of(_custom)
        ..sort((a, b) => a.name.compareTo(b.name));
      for (final c in sorted) {
        items.add(DropdownMenuItem(value: c.id, child: Text(c.name)));
      }
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    return AlertDialog(
      title: Text(t('reglages-recherche')),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /* the rows of the engines: " Moteur {N} ", the grouped
                 list, the cross on every row but the first */
              for (var i = 0; i < _slots.length; i++)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(children: [
                    Text('${t('moteur')} ${i + 1}',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: _find(_slots[i]) != null
                            ? _slots[i]
                            : _defaultEngine().id,
                        items: _items(),
                        onChanged: (v) =>
                            setState(() => _slots[i] = v ?? _slots[i]),
                      ),
                    ),
                    if (i > 0) ...[
                      const SizedBox(width: 4),
                      Tooltip(
                        message: t('supprimer-ligne'),
                        child: IconButton(
                          icon: const Icon(Icons.close, size: 16),
                          onPressed: () =>
                              setState(() => _slots.removeAt(i)),
                        ),
                      ),
                    ],
                  ]),
                ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _slots.add(null)),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(t('ajouter-moteur')),
                ),
              ),
              const Divider(height: 32),
              /* the section of the custom engines: the name and the
                 URL carrying {q}, the errors of the site */
              Text(t('moteur-personnalise'),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(
                controller: _name,
                decoration: InputDecoration(
                    labelText: t('nom-souhaite'), isDense: true),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _url,
                decoration: const InputDecoration(
                    labelText: 'https://…/{q}', isDense: true),
                onSubmitted: (_) => _addCustom(),
              ),
              if (_err != null) ...[
                const SizedBox(height: 8),
                Text(_err!,
                    style: const TextStyle(color: Color(0xffff9d97))),
              ],
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _addCustom,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(t('ajouter-ce-moteur')),
                ),
              ),
              for (final c in _custom)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(children: [
                    Text(c.name,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(c.url,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, size: 16),
                      tooltip: t('supprimer'),
                      onPressed: () => setState(() {
                        _custom.remove(c);
                        _slots = [
                          for (var i = 0; i < _slots.length; i++)
                            _slots[i] == c.id ? null : _slots[i]
                        ];
                      }),
                    ),
                  ]),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t('annuler'))),
        FilledButton(
            onPressed: () {
              /* the rows never stay empty: the first engine answers
                 alone, the way of the site */
              var slots = _slots.whereType<String>().toList();
              if (slots.isEmpty) slots = [_defaultEngine().id];
              Navigator.pop(context, (slots, List.of(_custom)));
            },
            child: Text(t('enregistrer'))),
      ],
    );
  }

  /* the rule of the site: the name and the URL stay required, the
     URL carries {q} at the place of the search */
  void _addCustom() {
    final t = widget.translator;
    final name = _name.text.trim();
    final url = _url.text.trim();
    if (name.isEmpty || url.isEmpty) {
      setState(() => _err = t('err-nom-url'));
      return;
    }
    if (!url.contains('{q}')) {
      setState(() => _err = t('err-url-q'));
      return;
    }
    setState(() {
      _custom.add(CustomEngine(
          'c${DateTime.now().millisecondsSinceEpoch}', name, url));
      _name.clear();
      _url.clear();
      _err = null;
    });
  }
}

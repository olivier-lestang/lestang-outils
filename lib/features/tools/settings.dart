/* Settings: language, theme, card order, preference backup, the
   global browser, the blur of the glass blocks and its live frame
   time ( lot 159 ). The choices live in shared_preferences.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lestang_outils/core/browser.dart';
import 'package:lestang_outils/core/backup.dart';
import 'package:lestang_outils/core/card_registry.dart'
    show categoryKeys, conjLanguages;
import 'package:lestang_outils/core/frame_time.dart' show BlurMode, frameTimes;
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/pill.dart';
import 'package:lestang_outils/core/style.dart';

enum AppThemeMode { system, light, dark }

Future<String> readLanguage() async {
  final p = await SharedPreferences.getInstance();
  return p.getString('langue') ?? systemLanguage();
}

Future<AppThemeMode> readTheme() async {
  final p = await SharedPreferences.getInstance();
  final v = p.getString('theme') ?? 'systeme';
  return v == 'clair'
      ? AppThemeMode.light
      : v == 'sombre'
          ? AppThemeMode.dark
          : AppThemeMode.system;
}

class SettingsScreen extends StatefulWidget {
  final String language;
  final AppThemeMode theme;
  final List<String> categoryOrder;
  final Set<String> hiddenCategories;
  /* the languages of the conjugation switched off: their buttons
     leave the side panel ( lot 166 ) */
  final Set<String> hiddenLanguages;
  final void Function(String language) onLanguage;
  final void Function(AppThemeMode theme) onTheme;
  final void Function(List<String> order) onCategoryOrder;
  final void Function(Set<String> hidden) onHiddenCategories;
  final void Function(Set<String> hidden) onHiddenLanguages;
  const SettingsScreen(this.language, this.theme, this.categoryOrder,
      this.hiddenCategories, this.hiddenLanguages, this.onLanguage,
      this.onTheme, this.onCategoryOrder, this.onHiddenCategories,
      this.onHiddenLanguages,
      {super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _message;
  bool _wiktOnly = false;
  /* the global browser of the shortcuts ( lot 142 ) */
  String _browser = 'default';
  bool _priv = false;
  bool _perTile = true;
  List<BrowserChoice> _browsers = const [browserDefault];

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) {
        setState(() {
          _wiktOnly = p.getBool('defs-wikt-seules') ?? false;
          _browser = p.getString('navigateur') ?? 'default';
          _priv = p.getBool('navigateur-prive') ?? false;
          _perTile = p.getBool('navigateur-par-tuile') ?? true;
        });
      }
    });
    availableBrowsers().then((b) {
      if (mounted) setState(() => _browsers = b);
    });
  }

  void _toggleWikt(bool v) {
    setState(() => _wiktOnly = v);
    SharedPreferences.getInstance().then((p) => p.setBool('defs-wikt-seules', v));
  }

  void _setBrowser(String id) {
    setState(() => _browser = id);
    SharedPreferences.getInstance().then((p) => p.setString('navigateur', id));
  }

  void _setPriv(bool v) {
    setState(() => _priv = v);
    SharedPreferences.getInstance().then((p) => p.setBool('navigateur-prive', v));
  }

  /* off for a while: the per-tile browsers of the shortcuts sleep,
     every tile opens with the global browser */
  void _setPerTile(bool v) {
    setState(() => _perTile = v);
    SharedPreferences.getInstance().then((p) => p.setBool('navigateur-par-tuile', v));
  }

  /* export: every preference into a JSON file */
  Future<void> _export() async {
    final p = await SharedPreferences.getInstance();
    final out = <String, Object>{};
    for (final key in p.getKeys()) {
      final v = p.get(key);
      if (v != null) out[key] = v;
    }
    try {
      final ok = await saveText('lestang-outils-preferences.json',
          const JsonEncoder.withIndent('  ').convert(out));
      if (ok) setState(() => _message = 'OK');
    } catch (e) {
      setState(() => _message = '$e');
    }
  }

  /* import: merges a JSON file of preferences */
  Future<void> _import() async {
    final file = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'JSON', extensions: ['json'])
    ]);
    if (file == null) return;
    try {
      final text = await File(file.path).readAsString();
      final d = jsonDecode(text);
      if (d is! Map) throw const FormatException('json');
      final p = await SharedPreferences.getInstance();
      for (final e in d.entries) {
        final key = e.key as String;
        final v = e.value;
        if (v is String) {
          await p.setString(key, v);
        } else if (v is List) {
          await p.setStringList(key, v.map((x) => '$x').toList());
        } else if (v is int) {
          await p.setInt(key, v);
        } else if (v is double) {
          await p.setDouble(key, v);
        } else if (v is bool) {
          await p.setBool(key, v);
        }
      }
      setState(() => _message = 'OK');
    } catch (e) {
      setState(() => _message = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translator(widget.language);
    return ListView(
      /* the right padding keeps the scrollbar of the desktop clear
         of the settings: the thumb rides over the margin */
      padding: const EdgeInsets.only(right: 12),
      children: [
      Text(t('langue'), style: const TextStyle(fontWeight: FontWeight.w600)),
      Wrap(spacing: 8, children: [
        for (final l in uiLanguages)
          ChoiceChip(
            label: Text({
              'fr': 'Français',
              'en': 'English',
              'es': 'Español',
              'pt': 'Português',
              'it': 'Italiano',
              'de': 'Deutsch',
              'zh-Hans': '简体中文',
              'zh-Hant': '繁體中文',
            }[l]!),
            selected: l == widget.language,
            onSelected: (_) => widget.onLanguage(l),
          ),
      ]),
      const SizedBox(height: 16),
      Text(t('theme'), style: const TextStyle(fontWeight: FontWeight.w600)),
      Wrap(spacing: 8, children: [
        ChoiceChip(
            label: Text(t('theme-systeme')),
            selected: widget.theme == AppThemeMode.system,
            onSelected: (_) => widget.onTheme(AppThemeMode.system)),
        ChoiceChip(
            label: Text(t('theme-clair')),
            selected: widget.theme == AppThemeMode.light,
            onSelected: (_) => widget.onTheme(AppThemeMode.light)),
        ChoiceChip(
            label: Text(t('theme-sombre')),
            selected: widget.theme == AppThemeMode.dark,
            onSelected: (_) => widget.onTheme(AppThemeMode.dark)),
      ]),
      const SizedBox(height: 16),
      /* the global browser of the shortcuts: the named browsers are
         the ones installed on the machine, the private mode and the
         per-tile switch live here too ( lot 142 ) */
      Text(t('navigateur'), style: const TextStyle(fontWeight: FontWeight.w600)),
      Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 6),
        child: Text(t('navigateur-aide'),
            style: const TextStyle(fontSize: kFsLabel, color: Colors.grey)),
      ),
      Wrap(spacing: 8, children: [
        for (final b in _browsers)
          ChoiceChip(
            label: Text(b.id == 'default' ? t('navigateur-defaut') : b.label),
            selected: b.id == _browser,
            onSelected: (_) => _setBrowser(b.id),
          ),
      ]),
      /* the pill of the web ( lot 166 ): every toggle of the
         settings reads the template of the site */
      ListTile(
        dense: true,
        title: Text(t('navigateur-prive')),
        subtitle: Text(t('navigateur-prive-aide'),
            style: const TextStyle(fontSize: kFsLabel)),
        trailing: PillSwitch(value: _priv, onChanged: _setPriv),
      ),
      ListTile(
        dense: true,
        title: Text(t('navigateur-par-tuile')),
        subtitle: Text(t('navigateur-par-tuile-aide'),
            style: const TextStyle(fontSize: kFsLabel)),
        trailing: PillSwitch(value: _perTile, onChanged: _setPerTile),
      ),
      const SizedBox(height: 16),
      /* the blur of the glass blocks ( lot 159 ): automatic ( the
         verdict of the frame times, the blur steps away on the
         machine that rams it ), always on, always off; the live
         frame time of the app reads under it */
      Text(t('flou'), style: const TextStyle(fontWeight: FontWeight.w600)),
      Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 6),
        child: Text(t('flou-aide'),
            style: const TextStyle(fontSize: kFsLabel, color: Colors.grey)),
      ),
      ListenableBuilder(
          listenable: frameTimes,
          builder: (_, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(spacing: 8, children: [
                      for (final m in BlurMode.values)
                        ChoiceChip(
                          label: Text(t(m == BlurMode.auto
                              ? 'flou-auto'
                              : m == BlurMode.on
                                  ? 'flou-actif'
                                  : 'flou-desactive')),
                          selected: frameTimes.mode == m,
                          onSelected: (_) => frameTimes.setMode(m),
                        ),
                    ]),
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                          '${t('frame-time')} : '
                          '${frameTimes.averageMs.toStringAsFixed(1)} ms '
                          '(${frameTimes.fps.round()} fps)',
                          style: const TextStyle(
                              fontSize: kFsLabel, color: Colors.grey)),
                    ),
                  ])),
      const SizedBox(height: 16),
      Text(t('defs-wikt'),
          style: const TextStyle(fontWeight: FontWeight.w600)),
      ListTile(
        dense: true,
        title: Text(t('defs-wikt-titre')),
        subtitle: Text(t('defs-wikt-aide'),
            style: const TextStyle(fontSize: kFsLabel)),
        trailing: PillSwitch(value: _wiktOnly, onChanged: _toggleWikt),
      ),
      const SizedBox(height: 16),
      /* the categories line up under the order of the settings: the
         home group stays first, the settings one stays last, their
         drag handles went away ( lot 166 ); the pill of the web
         replaces the eye of the lots before, the languages of the
         conjugation walk under their category, one tab to their
         right, every one of them switches on its own */
      Text(t('ordre-categories'),
          style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 320),
        child: ReorderableListView.builder(
          itemCount: widget.categoryOrder.length,
          onReorder: (oldIndex, newIndex) {
            final list = [...widget.categoryOrder];
            if (newIndex > oldIndex) newIndex--;
            final e = list.removeAt(oldIndex);
            list.insert(newIndex, e);
            /* the home group never leaves the first place, the
               settings never leave the last ( lot 166 ) */
            list
              ..remove('accueil')
              ..remove('réglages');
            list.insert(0, 'accueil');
            list.add('réglages');
            widget.onCategoryOrder(list);
          },
          itemBuilder: (context, i) {
            final cat = widget.categoryOrder[i];
            final locked = cat == 'accueil' || cat == 'réglages';
            final hidden = widget.hiddenCategories.contains(cat);
            final row = ListTile(
              key: ValueKey(cat),
              dense: true,
              leading: locked ? null : const Icon(Icons.drag_handle),
              title: Text(t(cat),
                  style: TextStyle(color: hidden ? Colors.grey : null)),
              /* the pill of the web carries the visible categories:
                 the locked ones carry none, they never leave */
              trailing: locked
                  ? null
                  : PillSwitch(
                      value: !hidden,
                      onChanged: (v) {
                        final set = {...widget.hiddenCategories};
                        v ? set.remove(cat) : set.add(cat);
                        widget.onHiddenCategories(set);
                      },
                    ),
            );
            /* the nine languages of the conjugation under their
               category: a tab to their right, the pill switches
               every one of them, a disabled language leaves the
               side panel ( lot 166 ) */
            if (cat != 'conjugaison') return row;
            return Column(
              key: ValueKey(cat),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                row,
                for (final lang in conjLanguages)
                  Padding(
                    padding: const EdgeInsets.only(left: 32),
                    child: ListTile(
                      dense: true,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16),
                      title: Text(t('court-$lang')),
                      trailing: PillSwitch(
                        value: !widget.hiddenLanguages.contains(lang),
                        onChanged: (v) {
                          final set = {...widget.hiddenLanguages};
                          v ? set.remove(lang) : set.add(lang);
                          widget.onHiddenLanguages(set);
                        },
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
            '${categoryKeys.length - widget.hiddenCategories.length} / '
            '${categoryKeys.length}',
            style: const TextStyle(fontSize: kFsLabel, color: Colors.grey)),
      ),
      const SizedBox(height: 16),
      Text(t('sauvegarde'),
          style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      Wrap(spacing: 10, children: [
        OutlinedButton.icon(
            onPressed: _export,
            icon: const Icon(Icons.file_upload),
            label: Text(t('sauvegarde-exporter'))),
        OutlinedButton.icon(
            onPressed: _import,
            icon: const Icon(Icons.file_download),
            label: Text(t('sauvegarde-importer'))),
      ]),
      if (_message != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: SelectableText(_message!,
              style: const TextStyle(fontSize: kFsBody)),
        ),
    ]);
  }
}

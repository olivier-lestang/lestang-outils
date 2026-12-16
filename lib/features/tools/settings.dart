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
    show categoryKeys, categorySpecs;
import 'package:lestang_outils/core/frame_time.dart' show BlurMode, frameTimes;
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/pdf_default.dart' show registerPdfReader;
import 'package:lestang_outils/core/power.dart' show kEnergySaverPref;
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/shared/dialogs/dialogs.dart' show showSharedMessage;
import 'package:lestang_outils/features/pdf_default/pdf_default.dart';

import 'machine_panel.dart';

enum AppThemeMode { system, light, dark }

Future<String> readLanguage() async {
  final p = await SharedPreferences.getInstance();
  return p.getString('langue') ?? systemLanguage();
}

Future<AppThemeMode> readTheme() async {
  final p = await SharedPreferences.getInstance();
  final v = p.getString('theme') ?? 'systeme';
  /* lot 425: the two vocabularies of the theme read here too ( the
     editor wrote light / dark / system before the wiring of this
     lot ), the file keeps the words of the preferences */
  return v == 'clair' || v == 'light'
      ? AppThemeMode.light
      : v == 'sombre' || v == 'dark'
          ? AppThemeMode.dark
          : AppThemeMode.system;
}

class SettingsScreen extends StatefulWidget {
  final String language;
  final AppThemeMode theme;
  final List<String> categoryOrder;
  final Set<String> hiddenCategories;
  /* the installed categories ( lot 194 ) */
  final Set<String> installedCategories;
  final void Function(String language) onLanguage;
  final void Function(AppThemeMode theme) onTheme;
  final void Function(List<String> order) onCategoryOrder;
  final void Function(Set<String> hidden) onHiddenCategories;
  final void Function(Set<String> installed) onInstalledCategories;
  const SettingsScreen(this.language, this.theme, this.categoryOrder,
      this.hiddenCategories, this.onLanguage, this.onTheme,
      this.onCategoryOrder, this.onHiddenCategories, this.installedCategories,
      this.onInstalledCategories,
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
  /* the boot check of the default PDF viewer ( lot 185 ) */
  bool _bootCheck = false;
  /* the energy saver mode of the render pool ( lot 242 ) */
  bool _eco = false;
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
          _bootCheck = p.getBool('pdf-check-boot') ?? false;
          _eco = p.getBool(kEnergySaverPref) ?? false;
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

  /* lot 185: the registration of the app as a possible PDF viewer
     writes the ProgId in the registry of the user and opens the
     Windows settings for the final choice of the user */
  Future<void> _makeDefault() async {
    final ok = await registerPdfReader();
    if (!mounted) return;
    final t = Translator(widget.language);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            ok ? t('pdf-pages-default-ok') : t('pdf-pages-default-failed'))));
  }

  /* lot 185: reads the two registry keys and tells the verdict */
  Future<void> _checkNow() async {
    final ports = pdfDefaultPorts();
    final state = await CheckPdfDefaultUseCase(ports.registry)
        .call(Platform.resolvedExecutable);
    if (!mounted) return;
    final t = Translator(widget.language);
    final msg = state == PdfDefaultState.isDefault
        ? t('pdf-default-ok')
        : state == PdfDefaultState.notDefault
            ? t('pdf-default-ko')
            : t('pdf-default-unknown');
    await showSharedMessage(
      context,
      t,
      title: t('pdf-default-section'),
      message: msg,
    );
  }

  /* lot 185: the Run key of the current user carries the command of
     the boot check, the preference remembers the choice */
  void _setBootCheck(bool v) {
    setState(() => _bootCheck = v);
    SharedPreferences.getInstance()
        .then((p) => p.setBool('pdf-check-boot', v));
    final sched = BootCheckSchedule(pdfDefaultPorts().scheduler);
    if (v) {
      sched.enable(Platform.resolvedExecutable);
    } else {
      sched.disable();
    }
  }

  /* lot 242: the energy saver mode caps the render pool, the
     tile cache and the prefetch for the small machines and the
     laptops on battery */
  void _setEco(bool v) {
    setState(() => _eco = v);
    SharedPreferences.getInstance()
        .then((p) => p.setBool(kEnergySaverPref, v));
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
      Text(t('language'), style: const TextStyle(fontWeight: FontWeight.w600)),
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
              'nl': 'Nederlands',
              'da': 'Dansk',
              'nb': 'Norsk',
              'sv': 'Svenska',
              'fi': 'Suomi',
              'pl': 'Polski',
              'cs': 'Čeština',
              'el': 'Ελληνικά',
              'zh-Hans': '简体中文',
              'zh-Hant': '繁體中文',
              'ja': '日本語',
            }[l]!),
            selected: l == widget.language,
            onSelected: (_) => widget.onLanguage(l),
          ),
      ]),
      const SizedBox(height: 16),
      Text(t('theme'), style: const TextStyle(fontWeight: FontWeight.w600)),
      Wrap(spacing: 8, children: [
        ChoiceChip(
            label: Text(t('theme-system')),
            selected: widget.theme == AppThemeMode.system,
            onSelected: (_) => widget.onTheme(AppThemeMode.system)),
        ChoiceChip(
            label: Text(t('theme-light')),
            selected: widget.theme == AppThemeMode.light,
            onSelected: (_) => widget.onTheme(AppThemeMode.light)),
        ChoiceChip(
            label: Text(t('theme-dark')),
            selected: widget.theme == AppThemeMode.dark,
            onSelected: (_) => widget.onTheme(AppThemeMode.dark)),
      ]),
      const SizedBox(height: 16),
      /* the global browser of the shortcuts: the named browsers are
         the ones installed on the machine, the private mode and the
         per-tile switch live here too ( lot 142 ) */
      Text(t('browser'), style: const TextStyle(fontWeight: FontWeight.w600)),
      Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 6),
        child: Text(t('browser-help'),
            style: const TextStyle(fontSize: kFsLabel, color: Colors.grey)),
      ),
      Wrap(spacing: 8, children: [
        for (final b in _browsers)
          ChoiceChip(
            label: Text(b.id == 'default' ? t('browser-default') : b.label),
            selected: b.id == _browser,
            onSelected: (_) => _setBrowser(b.id),
          ),
      ]),
      SwitchListTile(
        dense: true,
        value: _priv,
        onChanged: _setPriv,
        title: Text(t('browser-private')),
        subtitle: Text(t('browser-private-help'), style: const TextStyle(fontSize: kFsLabel)),
      ),
      SwitchListTile(
        dense: true,
        value: _perTile,
        onChanged: _setPerTile,
        title: Text(t('browser-by-tile')),
        subtitle: Text(t('browser-by-tile-help'),
            style: const TextStyle(fontSize: kFsLabel)),
      ),
      const SizedBox(height: 16),
      /* the blur of the glass blocks ( lot 159 ): automatic ( the
         verdict of the frame times, the blur steps away on the
         machine that rams it ), always on, always off; the live
         frame time of the app reads under it */
      Text(t('blur'), style: const TextStyle(fontWeight: FontWeight.w600)),
      Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 6),
        child: Text(t('blur-help'),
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
                              ? 'blur-auto'
                              : m == BlurMode.on
                                  ? 'blur-active'
                                  : 'blur-disabled')),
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
      /* lot 242: the energy saver mode ( the profile of the
         machine caps the pool, the cache and the prefetch ) */
      Text(t('perf'), style: const TextStyle(fontWeight: FontWeight.w600)),
      SwitchListTile(
        dense: true,
        value: _eco,
        onChanged: _setEco,
        title: Text(t('perf-eco')),
        subtitle: Text(t('perf-eco-help'),
            style: const TextStyle(fontSize: kFsLabel)),
      ),
      const SizedBox(height: 16),
      /* lot 248: the machine panel ( profile, power, render
         counters, security log ) */
      MachinePanel(language: widget.language),
      const SizedBox(height: 16),
      Text(t('defs-wikt'),
          style: const TextStyle(fontWeight: FontWeight.w600)),
      SwitchListTile(
        dense: true,
        value: _wiktOnly,
        onChanged: _toggleWikt,
        title: Text(t('defs-wikt-title')),
        subtitle: Text(t('defs-wikt-help'), style: const TextStyle(fontSize: kFsLabel)),
      ),
      const SizedBox(height: 16),
      /* the six categories replace the twenty cards of the old
         order: they line up, the eye hides or shows every one of
         them, the settings always stay visible */
      Text(t('order-categories'),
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
            widget.onCategoryOrder(list);
          },
          itemBuilder: (context, i) {
            final cat = widget.categoryOrder[i];
            final hidden = widget.hiddenCategories.contains(cat);
            return ListTile(
              key: ValueKey(cat),
              dense: true,
              leading: const Icon(Icons.drag_handle),
              title: Text(t(cat),
                  style: TextStyle(color: hidden ? Colors.grey : null)),
              /* the push button of the visible categories: the
                 settings one carries none, it never leaves */
              trailing: cat == 'settings'
                  ? null
                  : IconButton(
                      tooltip: hidden ? t('show') : t('hide'),
                      icon: Icon(hidden
                          ? Icons.visibility_off
                          : Icons.visibility),
                      onPressed: () {
                        final set = {...widget.hiddenCategories};
                        hidden ? set.remove(cat) : set.add(cat);
                        widget.onHiddenCategories(set);
                      },
                    ),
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
      /* lot 194: the installable categories ( conjugation, HSK,
         internet ): the user chooses to install them or not; a
         category that is not installed hides from the panel and its
         data is not loaded, a future installer can drop it from the
         package */
      Text(t('categories-installable'),
          style: const TextStyle(fontWeight: FontWeight.w600)),
      Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 6),
        child: Text(t('category-installable-help'),
            style: const TextStyle(fontSize: kFsLabel, color: Colors.grey)),
      ),
      for (final spec in categorySpecs.values)
        if (spec.installable)
          SwitchListTile(
            dense: true,
            value: widget.installedCategories.contains(spec.key),
            onChanged: (v) {
              final set = {...widget.installedCategories};
              if (v) {
                set.add(spec.key);
              } else {
                set.remove(spec.key);
              }
              widget.onInstalledCategories(set);
            },
            title: Text(t(spec.key)),
          ),
      const SizedBox(height: 16),
      /* the default PDF viewer of Windows ( lot 185 ): define the
         app, check the association now, or let the mini module of
         the boot watch it and toast when it is lost */
      if (Platform.isWindows) ...[
        Text(t('pdf-default-section'),
            style: const TextStyle(fontWeight: FontWeight.w600)),
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 6),
          child: Text(t('pdf-default-section-help'),
              style: const TextStyle(fontSize: kFsLabel, color: Colors.grey)),
        ),
        Wrap(spacing: 10, children: [
          OutlinedButton.icon(
              onPressed: _makeDefault,
              icon: const Icon(Icons.app_registration),
              label: Text(t('pdf-pages-default'))),
          OutlinedButton.icon(
              onPressed: _checkNow,
              icon: const Icon(Icons.fact_check),
              label: Text(t('pdf-default-check'))),
        ]),
        SwitchListTile(
          dense: true,
          value: _bootCheck,
          onChanged: _setBootCheck,
          title: Text(t('pdf-default-boot')),
          subtitle: Text(t('pdf-default-boot-help'),
              style: const TextStyle(fontSize: kFsLabel)),
        ),
        const SizedBox(height: 16),
      ],
      Text(t('backup'),
          style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      Wrap(spacing: 10, children: [
        OutlinedButton.icon(
            onPressed: _export,
            icon: const Icon(Icons.file_upload),
            label: Text(t('backup-export'))),
        OutlinedButton.icon(
            onPressed: _import,
            icon: const Icon(Icons.file_download),
            label: Text(t('backup-import'))),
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

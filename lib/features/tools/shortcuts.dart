/* Shortcuts: the tiles of the web ported to the app, inside the
   glass block of the template ( GlassCard ): every tile carries the
   badge of its site, the deterministic gradient of the domain with
   its initial, the cached favicon painted on top when one arrives.
   The tile menu of the site travels too: open, edit, move,
   duplicate, delete, behind the three dots of the corner. The
   addresses repair themselves at the door: https:// walks in front,
   www. joins the hosts of two labels.
   The header sorts the list ( the order of the additions or the
   alphabet, the choice persists ) and picks its view: the grid of
   the web or the list with the addresses spelled out. The area of
   the tiles scrolls behind a scrollbar that only wakes when the
   content passes the height of the card, and hugs the right border
   ( Lot 157 ): the tiles center themselves in the card, a shortcut
   without a name borrows the title of the site it lands on, and a
   tile can drop its favicon for its initial ( the walled sites
   serve placeholders ).
   Simplified port of js/outils/raccourcis.js.
   SPDX-License-Identifier: MIT. */
import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lestang_outils/core/browser.dart';
import 'package:lestang_outils/core/browser_import.dart';
import 'package:lestang_outils/core/favicon.dart';
import 'package:lestang_outils/core/fit_text.dart';
import 'package:lestang_outils/core/glass_card.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/floating_box.dart';
import 'package:lestang_outils/core/scroll_area.dart';
import 'package:lestang_outils/core/style.dart';

/* the numbers of the tiles of the web: 104 px wide, 8 px of inner
   padding on the sides, the label draws inside 88 px */
const double _tileWidth = 104, _tilePadH = 8;

class Shortcut {
  String name;
  String url;
  /* the per-tile browser ( lot 142 ): 'global' inherits the global
     setting, any other id is a browser of browser.dart; priv null
     inherits the global private mode */
  String browser;
  bool? priv;
  /* the tile without its favicon ( lot 157 ): the sites behind their
     anti-bot walls sometimes serve a placeholder ( the yellow and
     red bar darty greets with ), the visitor that prefers the
     initial on its gradient tells it here */
  bool noIcon;
  Shortcut(this.name, this.url,
      {this.browser = 'global', this.priv, this.noIcon = false});

  String get domain {
    final u = Uri.tryParse(normalizeUrl(url));
    return u?.host ?? url;
  }
}

/* the repair of the addresses the visitor types: the scheme walks in
   first, then www. joins the hosts of exactly two labels ( the bare
   domain names of the everyday sites ), the longer hosts keep their
   subdomains as they come */
String normalizeUrl(String raw) {
  var u = raw.trim();
  if (u.isEmpty) return '';
  final lower = u.toLowerCase();
  final scheme = lower.startsWith('https://') || lower.startsWith('http://');
  if (!scheme) u = 'https://$u';
  final u2 = Uri.tryParse(u);
  if (u2 != null && u2.host.isNotEmpty && !u2.host.startsWith('www.')) {
    final labels = u2.host.split('.');
    if (labels.length == 2) {
      u = u.replaceFirst(u2.host, 'www.${u2.host}');
    }
  }
  return u;
}

/* the records live tab separated ( name, url, browser, private,
   noicon ) so the names keep their spaces; the old records 'name url'
   of the first versions still read */
Future<List<Shortcut>> readShortcuts() async {
  final p = await SharedPreferences.getInstance();
  final raw = p.getStringList('raccourcis') ?? const [];
  return raw.map((c) {
    if (c.contains('\t')) {
      final parts = c.split('\t');
      return Shortcut(
          parts[0],
          parts.length > 1 ? parts[1] : '',
          browser: parts.length > 2 && parts[2].isNotEmpty ? parts[2] : 'global',
          priv: parts.length > 3 && parts[3].isNotEmpty
              ? parts[3] == '1'
              : null,
          noIcon: parts.length > 4 && parts[4] == '1');
    }
    final k = c.indexOf(' ');
    return k < 0
        ? Shortcut('', c)
        : Shortcut(c.substring(0, k), c.substring(k + 1));
  }).toList();
}

Future<void> writeShortcuts(List<Shortcut> list) async {
  final p = await SharedPreferences.getInstance();
  await p.setStringList(
      'raccourcis',
      list
          .map((r) =>
              '${r.name}\t${r.url}\t${r.browser}\t${r.priv == null ? '' : (r.priv! ? '1' : '0')}\t${r.noIcon ? '1' : ''}')
          .toList());
}

class ShortcutsScreen extends StatefulWidget {
  final Translator translator;
  /* the favicon store of the tiles, the shared one of the app by
     default: the tests inject their own */
  final Favicons? icons;
  const ShortcutsScreen(this.translator, {super.key, this.icons});

  @override
  State<ShortcutsScreen> createState() => _ShortcutsScreenState();
}

class _ShortcutsScreenState extends State<ShortcutsScreen> {
  List<Shortcut>? _list;

  /* the delete mode of lot 152: the tiles wear the transparent
     circle with the cross, one tap per tile removes it and saves at
     once, the button closes the mode and reads Suppression terminée
     while it burns */
  bool _deleting = false;

  /* the move mode of the site: the picked tile wears the dashed
     outline, the next tap of another tile carries it there */
  int _moveSource = -1;

  /* the sort and the view of the header ( lot 154 ): the order of
     the additions or the alphabet, the grid of the web or the list
     with the addresses spelled out, both kept between the runs */
  String _sort = 'date';
  String _view = 'grille';

  /* the area of the tiles scrolls when the content passes the
     height of the card, the thumb wakes only then */
  final _scroll = ScrollController();
  bool _needScroll = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_checkScroll);
    () async {
      final p = await SharedPreferences.getInstance();
      final l = await readShortcuts();
      if (!mounted) return;
      setState(() {
        _list = l;
        _sort = p.getString('raccourcis-tri') == 'alpha' ? 'alpha' : 'date';
        _view = p.getString('raccourcis-vue') == 'liste' ? 'liste' : 'grille';
      });
    }();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /* the scrollbar wakes when the content passes the height of the
     card, the thumb stays home while everything fits */
  void _checkScroll() {
    if (!_scroll.hasClients) return;
    final need = _scroll.position.maxScrollExtent > 0;
    if (need != _needScroll) setState(() => _needScroll = need);
  }

  Future<void> _save() async {
    if (_list != null) await writeShortcuts(_list!);
  }

  /* the sort and the view travel to the disk, the move mode leaves
     with a sort that reorders the view ( its tile moved under the
     alphabet would land somewhere else than the eye saw it ) */
  Future<void> _setSort(String v) async {
    setState(() {
      _sort = v;
      _moveSource = -1;
    });
    final p = await SharedPreferences.getInstance();
    await p.setString('raccourcis-tri', v);
  }

  Future<void> _setView(String v) async {
    setState(() => _view = v);
    final p = await SharedPreferences.getInstance();
    await p.setString('raccourcis-vue', v);
  }

  /* the display order: the storage keeps the order of the additions,
     the alphabet only reorders the view ( date d'ajout by default );
     the equal labels stay in the order of their arrival */
  List<int> _displayOrder() {
    final n = _list?.length ?? 0;
    final order = List<int>.generate(n, (i) => i);
    if (_sort == 'alpha' && _list != null) {
      String label(int i) {
        final s = _list![i];
        return (s.name.isEmpty ? s.domain : s.name).toLowerCase();
      }
      order.sort((a, b) {
        final c = label(a).compareTo(label(b));
        return c != 0 ? c : a - b;
      });
    }
    return order;
  }

  /* the effective settings of one tile ( lot 142 ): the per-tile
     browser and private mode answer only while the global switch
     'navigateur-par-tuile' stays on, otherwise the global settings
     rule every tile for a while */
  Future<void> _open(int i) async {
    final s = _list![i];
    final g = await readBrowserSettings();
    final browser =
        g.perTile && s.browser != 'global' ? s.browser : g.browser;
    final priv = g.perTile && s.priv != null ? s.priv! : g.private;
    await openInBrowser(s.url, browser: browser, private: priv);
  }

  Future<void> _edit([int? index]) async {
    final t = widget.translator;
    final name = TextEditingController();
    final url = TextEditingController();
    final urlFocus = FocusNode();
    var noIcon = false;
    if (index != null && _list != null && index < _list!.length) {
      name.text = _list![index].name;
      url.text = _list![index].url;
      noIcon = _list![index].noIcon;
    }
    /* the Enter key walks the fields of the site: the first one hands
       the focus to the second, the second one closes the box and
       saves, the same way as the save button */
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
        title:
            Text(index == null ? t('ajouter') : t('editer')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: name,
            autofocus: true,
            decoration: InputDecoration(labelText: t('nom')),
            onSubmitted: (_) => urlFocus.requestFocus(),
          ),
          TextField(
            controller: url,
            focusNode: urlFocus,
            decoration: InputDecoration(labelText: t('adresse')),
            onSubmitted: (_) => Navigator.pop(context, true),
          ),
          /* the wall of darty answers a placeholder icon: the visitor
             that prefers the initial of its gradient unticks the
             favicon here */
          OptionCheckbox(
            label: t('sans-favicon'),
            value: noIcon,
            onChanged: (v) => setDialog(() => noIcon = v),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(t('annuler'))),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(t('enregistrer'))),
        ],
      ),
      ),
    );
    if (ok != true) return;
    {
      /* the address repairs itself here: the scheme and the www. join
         before the record meets the disk */
      final u = normalizeUrl(url.text);
      if (u.isEmpty) return;
      /* a shortcut without a name borrows the one of its site ( lot
         157 ): the page walks its redirects first ( leboncoin answers
         on leboncoin.fr ), the walls and the error pages stay silent
         and the host without its www. answers instead */
      var title = name.text.trim().replaceAll(RegExp(r'[\t\n\r]'), ' ');
      if (title.isEmpty) {
        final fetched = await widget.icons?.pageTitleOf(u);
        if (fetched != null && fetched.trim().isNotEmpty) {
          title = fetched;
        } else {
          title = (Uri.tryParse(u)?.host ?? u)
              .replaceFirst(RegExp(r'^www\.', caseSensitive: false), '');
        }
      }
      /* the edit keeps the per-tile browser settings of the record
         ( the old code lost them at every save ) */
      final old = (index != null && _list != null && index < _list!.length)
          ? _list![index]
          : null;
      final fresh =
          Shortcut(title, u, browser: old?.browser ?? 'global', priv: old?.priv, noIcon: noIcon);
      setState(() {
        if (index != null && _list != null && index < _list!.length) {
          _list![index] = fresh;
        } else {
          _list = [..._list ?? const [], fresh];
        }
      });
      await _save();
    }
  }

  /* the tile menu of the site: open, edit, move, duplicate, delete;
     the move leaves the alphabet alone ( a move the view reorders
     the next second would land its tile somewhere else than the eye
     saw it ) */
  Future<void> _menu(int i) async {
    final t = widget.translator;
    final entries = <(String, IconData)>[
      ('ouvrir', Icons.open_in_new),
      ('editer', Icons.edit),
      ('navigateur', Icons.public),
      ('prive', Icons.shield_outlined),
      if (_sort != 'alpha') ('deplacer', Icons.swap_vert),
      ('dupliquer', Icons.copy),
      ('supprimer', Icons.delete),
    ];
    final choice = await showFloatingBox<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final e in entries)
            ListTile(
              leading: Icon(e.$2),
              title: Text(e.$1 == 'navigateur'
                  ? t('tuile-navigateur')
                  : e.$1 == 'prive'
                      ? t('tuile-prive')
                      : t(e.$1)),
              onTap: () => Navigator.pop(context, e.$1),
            ),
        ]),
      ),
    );
    if (choice == 'ouvrir') {
      await _open(i);
    } else if (choice == 'navigateur') {
      await _pickBrowser(i);
    } else if (choice == 'prive') {
      await _pickPrivate(i);
    } else if (choice == 'editer') {
      await _edit(i);
    } else if (choice == 'deplacer') {
      /* the dashed outline wakes on the picked tile, the next tap of
         the grid carries it to its place, the site moves the same way */
      setState(() => _moveSource = i);
    } else if (choice == 'dupliquer') {
      final s = _list![i];
      setState(() => _list!.insert(
          i + 1,
          Shortcut(s.name, s.url,
              browser: s.browser, priv: s.priv, noIcon: s.noIcon)));
      await _save();
    } else if (choice == 'supprimer') {
      setState(() => _list!.removeAt(i));
      await _save();
    }
  }

  /* the per-tile browser: 'global' inherits the global setting, the
     named browsers are the ones installed on the machine */
  Future<void> _pickBrowser(int i) async {
    final t = widget.translator;
    final avail = await availableBrowsers();
    final cur = _list![i].browser;
    final ids = ['global', for (final b in avail) b.id];
    final labels = {
      'global': t('heriter'),
      for (final b in avail) b.id: b.id == 'default' ? t('navigateur-defaut') : b.label,
    };
    final choice = await showFloatingBox<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(t('tuile-navigateur'),
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          for (final id in ids)
            ListTile(
              leading: Icon(id == cur
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked),
              title: Text(labels[id] ?? id),
              onTap: () => Navigator.pop(context, id),
            ),
        ]),
      ),
    );
    if (choice == null || choice == cur) return;
    setState(() => _list![i].browser = choice);
    await _save();
  }

  /* the per-tile private mode: inherit, yes or no */
  Future<void> _pickPrivate(int i) async {
    final t = widget.translator;
    final cur = _list![i].priv;
    final choice = await showFloatingBox<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(t('tuile-prive'),
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          for (final e in [
            (null, t('heriter')),
            (true, t('oui')),
            (false, t('non')),
          ])
            ListTile(
              leading: Icon(e.$1 == cur
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked),
              title: Text(e.$2),
              onTap: () => Navigator.pop(context, e.$1 == null ? '' : (e.$1! ? '1' : '0')),
            ),
        ]),
      ),
    );
    if (choice == null) return;
    final v = choice == '' ? null : choice == '1';
    if (v == cur) return;
    setState(() => _list![i].priv = v);
    await _save();
  }

  /* the delete mode opens and closes: the move mode leaves with it,
     the tiles answer one tap each */
  void _toggleDeleting() {
    setState(() {
      _deleting = !_deleting;
      if (_deleting) _moveSource = -1;
    });
  }

  /* one tap of the delete mode: the tile goes away and the list saves
     at once, a window closed or a screen changed without touching
     the closing button keeps every removal */
  void _deleteAt(int i) {
    if (_list == null || i >= _list!.length) return;
    setState(() => _list!.removeAt(i));
    _save();
  }

  /* the move mode lands its tile: the source slides to the target,
         the target keeps its own rank */
  void _handleMove(int target) {
    if (target == _moveSource) {
      setState(() => _moveSource = -1);
      return;
    }
    final item = _list!.removeAt(_moveSource);
    _list!.insert(target < _list!.length ? target : _list!.length, item);
    setState(() => _moveSource = -1);
    _save();
  }

  @override
  Widget build(BuildContext context) {
    if (_list == null) return const Center(child: CircularProgressIndicator());
    final dark = Theme.of(context).brightness == Brightness.dark;
    /* the scrollbar wakes after the frame that grows the list past
       the card ( the thumb stays home while everything fits ) */
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkScroll());
    final order = _displayOrder();
    return GlassCard(
      /* the card of the shortcuts of the web spans 760 px at most */
      maxWidth: 760,
      /* the padding goes to zero ( lot 157 ): the scrollbar hugs the
         right border of the card, the margins below belong to the
         content itself */
      padding: 0,
      child: LayoutBuilder(builder: (context, constraints) {
        /* the area of the tiles reads the template of the card ( lot
           166 ): the scrollbar rides 16 px off the right border of
           the card, the content stretches to the full width of the
           card, the runs of the grid and the rows of the list centre
           against the card and no longer against the shrunken block
           of the scroll child; the height stays capped at the one
           the constraints bound ( the first frames of the native
           window of Windows and the ListView of the tests arrive
           without a bound, the grid renders loose there the way it
           always did, Lot 124 ) */
        final area = ScrollArea(
          controller: _scroll,
          thumbVisible: _needScroll,
          /* the content keeps its 48 px of air on its left and at its
             bottom, its 32 px plus the 16 px band of the thumb make
             the 48 px of the right margin */
          padding: const EdgeInsets.fromLTRB(48, 0, 32, 48),
          child: _view == 'liste'
              ? _listBody(order, dark)
              : _gridBody(order, dark),
        );
        final header = Padding(
          padding: const EdgeInsets.fromLTRB(48, 48, 48, 8),
          child: _header(dark),
        );
        if (constraints.maxHeight.isFinite) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                header,
                Flexible(child: area),
              ]);
        }
        return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              header,
              area,
            ]);
      }),
    );
  }

  /* the header of the lot 154: the sort and the view of the list at
     the left, the bookmarks and the delete mode at the right */
  Widget _header(bool dark) {
    final t = widget.translator;
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 4,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _dropdown(
                  'trier',
                  _sort,
                  {'date': t('trier-date'), 'alpha': t('trier-alpha')},
                  _setSort),
              _dropdown(
                  'affichage',
                  _view,
                  {'grille': t('affichage-grille'), 'liste': t('affichage-liste')},
                  _setView),
            ],
          ),
          Wrap(spacing: 4, children: [
            TextButton.icon(
              onPressed: _deleting ? null : _importBookmarks,
              icon: const Icon(Icons.bookmark_border, size: 16),
              label: Text(widget.translator('importer')),
            ),
            /* the delete mode: the label slides to Suppression terminée
               while the mode burns, the button leaves its red colour
               and the tiles lose their cross */
            TextButton.icon(
              style: TextButton.styleFrom(
                  foregroundColor:
                      _deleting ? const Color(0xffc92a2a) : null),
              onPressed: _toggleDeleting,
              icon: Icon(_deleting ? Icons.check : Icons.delete_outline,
                  size: 16),
              label: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                    widget.translator(_deleting
                        ? 'suppression-terminee'
                        : 'supprimer'),
                    key: ValueKey(_deleting)),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  /* one dropdown of the header: the label sits at the left of the
     current value, the choices open below */
  Widget _dropdown(String labelKey, String value,
      Map<String, String> choices, ValueChanged<String> onChanged) {
    final t = widget.translator;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Text(t(labelKey),
          style: TextStyle(
              fontSize: kFsLabel,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(.7))),
      const SizedBox(width: 6),
      DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isDense: true,
          style: TextStyle(
              fontSize: kFsLabel,
              color: Theme.of(context).colorScheme.onSurface),
          items: [
            for (final e in choices.entries)
              DropdownMenuItem(value: e.key, child: Text(e.value))
          ],
          onChanged: (v) {
            if (v != null && v != value) onChanged(v);
          },
        ),
      ),
    ]);
  }

  /* the grid of the web: the tiles wrap inside the scroll area, the
     Add tile closes the last run, every run centers itself in the
     card ( the tiles hugged the left edge when the last one did not
     fill its row, lot 157 ) */
  Widget _gridBody(List<int> order, bool dark) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final i in order)
          _tile(i, dark),
        _addTile(dark),
      ],
    );
  }

  /* the list of the lot 154: one row per shortcut, the badge at the
     left, the name and its domain beside, the Add row closes; the
     rows center themselves the way the grid does */
  Widget _listBody(List<int> order, bool dark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (final i in order)
          _listRow(i, dark),
        const SizedBox(height: 10),
        _addRow(dark),
      ],
    );
  }

  /* the import of the bookmarks of a desktop browser ( lot 152, the
     history of lot 145 went away ): the favourite sites of the
     browser become tiles, the ones already present stay put, the
     favicons arrive by themselves through the tile icon */
  Future<void> _importBookmarks() async {
    final t = widget.translator;
    final avail = await importableBookmarks();
    void snack(String msg) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(msg)));
    }
    if (avail.isEmpty) {
      snack(t('aucun-favori'));
      return;
    }
    final labels = {
      'chrome': 'Chrome',
      'edge': 'Edge',
      'firefox': 'Firefox',
    };
    final id = await showFloatingBox<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(t('importer'),
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          for (final b in avail)
            ListTile(
              leading: const Icon(Icons.public),
              title: Text(labels[b] ?? b),
              onTap: () => Navigator.pop(context, b),
            ),
        ]),
      ),
    );
    if (id == null) return;
    final sites = await readBrowserBookmarks(id, limit: 200);
    final seen = <String>{for (final s in _list ?? const <Shortcut>[]) s.url};
    final fresh = <Shortcut>[];
    for (final s in sites) {
      if (fresh.length >= 24) break;
      final u = normalizeUrl(s.url);
      if (!u.startsWith('https://') && !u.startsWith('http://')) continue;
      if (seen.contains(u)) continue;
      seen.add(u);
      /* the title of the bookmark becomes the name of the tile, flat
         and short: the records live tab separated, a tab in a title
         would break the record */
      var name = s.title.replaceAll(RegExp(r'[\t\n\r]'), ' ').trim();
      if (name.length > 24) name = name.substring(0, 24);
      if (name.isEmpty) name = Uri.tryParse(u)?.host ?? u;
      fresh.add(Shortcut(name, u));
    }
    if (fresh.isEmpty) {
      snack(t('deja-present'));
      return;
    }
    setState(() => _list = [..._list ?? const [], ...fresh]);
    await _save();
    snack('${fresh.length} ${t('importes')}');
  }

  /* one tile of the grid: the badge over the label, the three dots
     in the corner ( awake only under the mouse, the way of the site,
     the touch keeps them through the long press ), the dashed outline
     in the move mode */
  Widget _tile(int i, bool dark) {
    final s = _list![i];
    return _HoverTile(
      moving: i == _moveSource,
      deleting: _deleting,
      shortcut: s,
      icons: widget.icons,
      tooltip: widget.translator(_deleting ? 'supprimer' : 'options'),
      onTap: () {
        if (_deleting) {
          _deleteAt(i);
        } else if (_moveSource >= 0) {
          _handleMove(i);
        } else {
          _open(i);
        }
      },
      onLongPress: _deleting ? null : () => _menu(i),
      onMenu: _deleting ? () {} : () => _menu(i),
    );
  }

  /* one row of the list view: the same badge, the same menu, the
     domain spelled out under the name */
  Widget _listRow(int i, bool dark) {
    final s = _list![i];
    return _ListRow(
      moving: i == _moveSource,
      deleting: _deleting,
      shortcut: s,
      icons: widget.icons,
      tooltip: widget.translator(_deleting ? 'supprimer' : 'options'),
      onTap: () {
        if (_deleting) {
          _deleteAt(i);
        } else if (_moveSource >= 0) {
          _handleMove(i);
        } else {
          _open(i);
        }
      },
      onLongPress: _deleting ? null : () => _menu(i),
      onMenu: _deleting ? () {} : () => _menu(i),
    );
  }

  /* the Add tile of the site: the dashed outline, the wide plus */
  Widget _addTile(bool dark) {
    final t = widget.translator;
    return InkWell(
      onTap: () {
        if (_moveSource >= 0) return;
        _edit();
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: _tileWidth,
        padding: const EdgeInsets.fromLTRB(_tilePadH, 18, _tilePadH, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: dark
                  ? const Color(0x59ffffff)
                  : const Color(0x5926488c),
              width: 1.5),
        ),
        child: Column(children: [
          const SizedBox(
              width: 46,
              height: 46,
              child: Center(
                  child: Text('＋',
                      style: TextStyle(
                          fontSize: kFsScreenTitle, fontWeight: FontWeight.w400)))),
          const SizedBox(height: 10),
          Text(t('ajouter'), style: const TextStyle(fontSize: kFsLabel)),
        ]),
      ),
    );
  }

  /* the Add row of the list view: the same door at the width of the
     rows */
  Widget _addRow(bool dark) {
    final t = widget.translator;
    return InkWell(
      onTap: () {
        if (_moveSource >= 0) return;
        _edit();
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: dark
                  ? const Color(0x59ffffff)
                  : const Color(0x5926488c),
              width: 1.5),
        ),
        child: Row(children: [
          const SizedBox(
              width: 46,
              height: 46,
              child: Center(child: Icon(Icons.add, size: 28))),
          const SizedBox(width: 12),
          Text(t('ajouter'), style: const TextStyle(fontSize: kFsLabel)),
        ]),
      ),
    );
  }
}

/* The tile itself: the mouse wakes the three dots of the corner
   ( the site keeps them hidden until the hover ), the touch opens
   the same menu through the long press; the badge and the name
   stay centred ( the Stack centers its column, the column centers
   its children ), the Stack stays loose so the column sizes the
   tile. */
class _HoverTile extends StatefulWidget {
  final bool moving;
  final bool deleting;
  final Shortcut shortcut;
  final Favicons? icons;
  final String tooltip;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback onMenu;
  const _HoverTile({
    required this.moving,
    required this.deleting,
    required this.shortcut,
    this.icons,
    required this.tooltip,
    required this.onTap,
    required this.onLongPress,
    required this.onMenu,
  });

  @override
  State<_HoverTile> createState() => _HoverTileState();
}

class _HoverTileState extends State<_HoverTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.shortcut;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: InkWell(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: _tileWidth,
          padding: const EdgeInsets.fromLTRB(_tilePadH, 18, _tilePadH, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: widget.moving
                    ? const Color(0xccffd25e)
                    : widget.deleting
                        ? const Color(0x80fa5252)
                        : Colors.transparent,
                width: 1.5),
            color: widget.moving
                ? const Color(0x24ffd25e)
                : widget.deleting
                    ? const Color(0x14fa5252)
                    : Theme.of(context).colorScheme.onSurface
                        .withOpacity(.04),
          ),
          /* the Stack stays loose: the expand mode forces the column
             into an infinite height when a frame arrives without a
             bounded one ( the first frames of the window on Windows,
             seen after the move to the native core of Lot 124 ) */
          child: Stack(
            fit: StackFit.loose,
            clipBehavior: Clip.none,
            /* the alignment centers the column of the badge and the
               label: without it the column hugs the left edge when
               the label runs narrower than the tile */
            alignment: Alignment.topCenter,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  /* the delete mode draws the transparent circle with
                     the cross over the badge of the tile, the icon
                     stays under it */
                  widget.deleting
                      ? Stack(children: [
                          _TileIcon(s, icons: widget.icons),
                          const Positioned.fill(
                              child: _DeleteMark()),
                        ])
                      : _TileIcon(s, icons: widget.icons),
                  const SizedBox(height: 10),
                  /* the label fits its box ( lot 154 ): a name that
                     overflows by a few percents shrinks a little
                     ( Mairie de Paris whole at 95 % ) instead of
                     growing an ellipsis wider than the letters it
                     eats */
                  FitText(
                    text: s.name.isEmpty ? s.domain : s.name,
                    style: const TextStyle(fontSize: kFsLabel),
                    maxWidth: _tileWidth - 2 * _tilePadH,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
              Positioned(
                top: -10,
                right: -8,
                child: AnimatedOpacity(
                  opacity: _hover ? 1 : 0,
                  duration: const Duration(milliseconds: 120),
                  child: IconButton(
                    icon: const Icon(Icons.more_vert, size: 16),
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 32, minHeight: 32),
                    tooltip: widget.tooltip,
                    onPressed: widget.onMenu,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/* The row of the list view ( lot 154 ): the badge of the tile at the
   left, the name and its domain beside, the same three dots under
   the mouse, the same borders of the move and the delete modes. */
class _ListRow extends StatefulWidget {
  final bool moving;
  final bool deleting;
  final Shortcut shortcut;
  final Favicons? icons;
  final String tooltip;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback onMenu;
  const _ListRow({
    required this.moving,
    required this.deleting,
    required this.shortcut,
    this.icons,
    required this.tooltip,
    required this.onTap,
    required this.onLongPress,
    required this.onMenu,
  });

  @override
  State<_ListRow> createState() => _ListRowState();
}

class _ListRowState extends State<_ListRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.shortcut;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: InkWell(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: widget.moving
                    ? const Color(0xccffd25e)
                    : widget.deleting
                        ? const Color(0x80fa5252)
                        : Colors.transparent,
                width: 1.5),
            color: widget.moving
                ? const Color(0x24ffd25e)
                : widget.deleting
                    ? const Color(0x14fa5252)
                    : Theme.of(context).colorScheme.onSurface
                        .withOpacity(.04),
          ),
          child: Row(children: [
            widget.deleting
                ? Stack(children: [
                    _TileIcon(s, icons: widget.icons),
                    const Positioned.fill(child: _DeleteMark()),
                  ])
                : _TileIcon(s, icons: widget.icons),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  LayoutBuilder(
                      builder: (context, constraints) => FitText(
                            text: s.name.isEmpty ? s.domain : s.name,
                            style: const TextStyle(
                                fontSize: kFsBody,
                                fontWeight: FontWeight.w500),
                            maxWidth: constraints.maxWidth,
                          )),
                  Text(
                    s.domain,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: kFsMicro,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(.55)),
                  ),
                ],
              ),
            ),
            AnimatedOpacity(
              opacity: _hover ? 1 : 0,
              duration: const Duration(milliseconds: 120),
              child: IconButton(
                icon: const Icon(Icons.more_vert, size: 16),
                padding: EdgeInsets.zero,
                constraints:
                    const BoxConstraints(minWidth: 32, minHeight: 32),
                tooltip: widget.tooltip,
                onPressed: widget.onMenu,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/* The badge of a tile: the deterministic gradient of the domain
   carries the initial of the site, the cached favicon paints on top
   when one arrives ( offline, a domain without an icon: the badge
   stays ). The numbers walk from the style sheet of the web: the icon
   of 46 px, the radius of 14 px, the letter of 19 px bold. */
class _TileIcon extends StatefulWidget {
  final Shortcut shortcut;
  final Favicons? icons;
  const _TileIcon(this.shortcut, {this.icons});

  @override
  State<_TileIcon> createState() => _TileIconState();
}

class _TileIconState extends State<_TileIcon> {
  String? _path;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /* a tile that changes its shortcut ( a deletion shifts the grid,
     the elements recycle without their keys ) reloads the icon of
     its new address: the state keeps the path of the old one
     otherwise and the favicons stay a step behind their names */
  @override
  void didUpdateWidget(covariant _TileIcon old) {
    super.didUpdateWidget(old);
    if (old.shortcut.url != widget.shortcut.url ||
        old.shortcut.noIcon != widget.shortcut.noIcon) {
      _path = null;
      _load();
    }
  }

  void _load() {
    /* the tile without its favicon ( lot 157 ) keeps the badge of its
       initial: the placeholder of a walled site never downloads */
    if (widget.shortcut.noIcon) return;
    (widget.icons ?? favicons)
        .pathOf(widget.shortcut.url)
        .then((p) {
      if (mounted) setState(() => _path = p);
    });
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.shortcut.name.isEmpty
        ? widget.shortcut.domain
        : widget.shortcut.name;
    /* the tile without its favicon wears the badge alone, whatever a
       former download left on the disk */
    if (widget.shortcut.noIcon) return _badge(label);
    if (_path != null) {
      return Container(
        width: 46,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: glassBorder(
              Theme.of(context).brightness == Brightness.dark)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: ExcludeSemantics(
            /* the favicon is decoration, the name of the tile right
               below speaks for it ( lot 151 ) */
            child: Image.file(
            File(_path!),
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => _badge(label),
          ),
          ),
        ),
      );
    }
    return _badge(label);
  }

  /* the fallback badge: the hue of the domain hashes itself, the
     gradient of the site runs from hue to hue + 46 */
  Widget _badge(String label) {
    final host = widget.shortcut.domain;
    var hue = 0;
    for (var ci = 0; ci < host.length; ci++) {
      hue = (hue * 31 + host.codeUnitAt(ci)) % 360;
    }
    return Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            HSLColor.fromAHSL(1, hue.toDouble(), .62, .47).toColor(),
            HSLColor.fromAHSL(1, ((hue + 46) % 360).toDouble(), .62, .37)
                .toColor(),
          ],
        ),
        border: Border.all(color: glassBorder(
            Theme.of(context).brightness == Brightness.dark)),
      ),
      child: Text(
        label.isEmpty ? '?' : label[0].toUpperCase(),
        style: const TextStyle(
            fontSize: kFsHeading, fontWeight: FontWeight.w700, color: Colors.white),
      ),
    );
  }
}

/* The mark of the delete mode ( lot 152 ): the transparent circle
   with the cross over the badge of a tile, a pointer eats nothing,
   the tap of the whole tile removes the shortcut. */
class _DeleteMark extends StatelessWidget {
  const _DeleteMark();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: Container(
          width: 46,
          height: 46,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0x59212529),
          ),
          child: const Icon(Icons.close, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}

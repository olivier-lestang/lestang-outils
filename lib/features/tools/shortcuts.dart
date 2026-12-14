/* Shortcuts: the tiles of the web ported to the app, inside the
   glass block of the template ( GlassCard ): every tile carries the
   badge of its site, the deterministic gradient of the domain with
   its initial, the cached favicon painted on top when one arrives.
   The tile menu of the site travels too: open, edit, move,
   duplicate, delete, behind the three dots of the corner. The
   addresses repair themselves at the door: https:// walks in front,
   www. joins the hosts of two labels, and ( lot 261 ) a scheme the
   web refuses ( ftp://, file:// ) meets the message of the entry
   door instead of the silent repair.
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

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lestang_outils/core/browser.dart';
import 'package:lestang_outils/core/browser_import.dart';
import 'package:lestang_outils/core/favicon.dart';
import 'package:lestang_outils/core/favicon_trace.dart';
import 'package:lestang_outils/core/url_policy.dart';
import 'package:lestang_outils/shared/glass_card.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/shared/floating_box.dart';
import 'package:lestang_outils/shared/dialogs/dialog_theme.dart';
import 'package:lestang_outils/shared/palette.dart' show kDialogBarrier;
import 'package:lestang_outils/shared/scroll_area.dart';
import 'package:lestang_outils/shared/shortcut_tile.dart';
import 'package:lestang_outils/core/style.dart';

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

  /* TEMPORAIRE ( lot 270, le temps des tests ) : la trace des
     favicons, son drapeau de marche et le compte de la fin */
  bool _tracing = false;
  int? _traceOk;
  int? _traceFails;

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
    final initial =
        (index != null && _list != null && index < _list!.length)
            ? _list![index]
            : null;
    /* lot 387: the fields live in the state of the dialog itself, the
       controllers and the focus node die with it once the exit
       animation has finished ( the raw box never disposed them ) */
    final res = await showDialog<({bool ok, String name, String url, bool noIcon})>(
      context: context,
      barrierColor: kDialogBarrier,
      builder: (context) => _ShortcutEditDialog(
        t: t,
        title: index == null ? t('add') : t('edit'),
        name: initial?.name ?? '',
        url: initial?.url ?? '',
        noIcon: initial?.noIcon ?? false,
      ),
    );
    if (res == null || !res.ok) return;
    final name = res.name;
    final url = res.url;
    final noIcon = res.noIcon;
    {
      /* the belt under the message: a scheme the web refuses never
         reaches the record, even when the box closed around it */
      if (nonWebSchemeOf(url) != null) return;
      /* the address repairs itself here: the scheme and the www. join
         before the record meets the disk */
      final u = normalizeUrl(url);
      if (u.isEmpty) return;
      /* a shortcut without a name borrows the one of its site ( lot
         157 ): the page walks its redirects first ( leboncoin answers
         on leboncoin.fr ), the walls and the error pages stay silent
         and the host without its www. answers instead */
      var title = name.trim().replaceAll(RegExp(r'[\t\n\r]'), ' ');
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
      ('open', Icons.open_in_new),
      ('edit', Icons.edit),
      ('browser', Icons.public),
      ('prive', Icons.shield_outlined),
      if (_sort != 'alpha') ('move', Icons.swap_vert),
      ('duplicate', Icons.copy),
      ('delete', Icons.delete),
    ];
    final choice = await showFloatingBox<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final e in entries)
            ListTile(
              leading: Icon(e.$2),
              title: Text(e.$1 == 'browser'
                  ? t('tile-browser')
                  : e.$1 == 'prive'
                      ? t('tile-private')
                      : t(e.$1)),
              onTap: () => Navigator.pop(context, e.$1),
            ),
        ]),
      ),
    );
    if (choice == 'open') {
      await _open(i);
    } else if (choice == 'browser') {
      await _pickBrowser(i);
    } else if (choice == 'prive') {
      await _pickPrivate(i);
    } else if (choice == 'edit') {
      await _edit(i);
    } else if (choice == 'move') {
      /* the dashed outline wakes on the picked tile, the next tap of
         the grid carries it to its place, the site moves the same way */
      setState(() => _moveSource = i);
    } else if (choice == 'duplicate') {
      final s = _list![i];
      setState(() => _list!.insert(
          i + 1,
          Shortcut(s.name, s.url,
              browser: s.browser, priv: s.priv, noIcon: s.noIcon)));
      await _save();
    } else if (choice == 'delete') {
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
      'global': t('inherit'),
      for (final b in avail) b.id: b.id == 'default' ? t('browser-default') : b.label,
    };
    final choice = await showFloatingBox<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(t('tile-browser'),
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
            child: Text(t('tile-private'),
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          for (final e in [
            (null, t('inherit')),
            (true, t('yes')),
            (false, t('no')),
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

  /* TEMPORAIRE ( lot 270, le temps des tests ) : la marche de la
     trace des favicons, le bouton dit son compte a la fin, les
     lignes pas a pas vivent dans design-debug.log */
  Future<void> _runTrace() async {
    setState(() {
      _tracing = true;
      _traceOk = null;
      _traceFails = null;
    });
    final fails = await runFaviconTrace();
    if (!mounted) return;
    setState(() {
      _tracing = false;
      _traceFails = fails;
      _traceOk = kFaviconTraceSites.length - fails;
    });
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
                  'sort',
                  _sort,
                  {'date': t('sort-date'), 'alpha': t('sort-alpha')},
                  _setSort),
              _dropdown(
                  'display',
                  _view,
                  {'grille': t('display-grid'), 'liste': t('display-list')},
                  _setView),
            ],
          ),
          Wrap(spacing: 4, children: [
            TextButton.icon(
              onPressed: _deleting ? null : _importBookmarks,
              icon: const Icon(Icons.bookmark_border, size: 16),
              label: Text(widget.translator('import')),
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
                        ? 'deletion-done'
                        : 'delete'),
                    key: ValueKey(_deleting)),
              ),
            ),
            /* TEMPORAIRE ( lot 270, le temps des tests ) : le bouton
               debug de la trace des favicons, visible sous flutter
               run seul, la marche ecrit design-debug.log */
            if (kDebugMode)
              TextButton.icon(
                onPressed: _tracing ? null : _runTrace,
                icon: _tracing
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                            strokeWidth: 2))
                    : const Icon(Icons.bug_report, size: 16),
                label: Text(_tracing
                    ? 'trace en cours...'
                    : _traceFails == null
                        ? 'trace favicons'
                        : 'trace: $_traceOk ok, $_traceFails fail'),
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
      snack(t('no-favorite'));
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
            child: Text(t('import'),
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
      snack(t('already-present'));
      return;
    }
    setState(() => _list = [..._list ?? const [], ...fresh]);
    await _save();
    snack('${fresh.length} ${t('imported')}');
  }

  /* one tile of the grid: the badge over the label, the three dots
     in the corner ( awake only under the mouse, the way of the site,
     the touch keeps them through the long press ), the dashed outline
     in the move mode */
  Widget _tile(int i, bool dark) {
    final s = _list![i];
    return ShortcutTile(
      moving: i == _moveSource,
      deleting: _deleting,
      label: s.name.isEmpty ? s.domain : s.name,
      host: s.domain,
      url: s.url,
      noIcon: s.noIcon,
      icons: widget.icons,
      tooltip: widget.translator(_deleting ? 'delete' : 'options'),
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
    return ShortcutListRow(
      moving: i == _moveSource,
      deleting: _deleting,
      label: s.name.isEmpty ? s.domain : s.name,
      host: s.domain,
      url: s.url,
      noIcon: s.noIcon,
      icons: widget.icons,
      tooltip: widget.translator(_deleting ? 'delete' : 'options'),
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
    return AddTile(
      label: t('add'),
      onTap: () {
        if (_moveSource >= 0) return;
        _edit();
      },
    );
  }

  /* the Add row of the list view: the same door at the width of the
     rows */
  Widget _addRow(bool dark) {
    final t = widget.translator;
    return AddListRow(
      label: t('add'),
      onTap: () {
        if (_moveSource >= 0) return;
        _edit();
      },
    );
  }
}

/* lot 387: the edit box of a shortcut as its own stateful dialog: the
   controllers and the focus node live in the State and die with it
   once the exit animation has finished ( the raw box leaked them ). */
class _ShortcutEditDialog extends StatefulWidget {
  const _ShortcutEditDialog({
    required this.t,
    required this.title,
    required this.name,
    required this.url,
    required this.noIcon,
  });
  final Translator t;
  final String title;
  final String name;
  final String url;
  final bool noIcon;
  @override
  State<_ShortcutEditDialog> createState() => _ShortcutEditDialogState();
}

class _ShortcutEditDialogState extends State<_ShortcutEditDialog> {
  late final _name = TextEditingController(text: widget.name);
  late final _url = TextEditingController(text: widget.url);
  late final _urlFocus = FocusNode();
  var _noIcon = false;
  var _bad = false;

  @override
  void initState() {
    super.initState();
    _noIcon = widget.noIcon;
    /* a scheme the web refuses shows its message from the first
       paint: the old records bent by the silent repair tell their
       story at the opening of the box */
    _bad = nonWebSchemeOf(_url.text) != null;
  }

  @override
  void dispose() {
    _name.dispose();
    _url.dispose();
    _urlFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    /* the Enter key walks the fields of the site: the first one hands
       the focus to the second, the second one closes the box and
       saves, the same way as the save button */
    return AlertDialog(
      titlePadding: kDialogTitlePadding,
      contentPadding: kDialogContentPadding,
      title: Text(widget.title),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          controller: _name,
          autofocus: true,
          decoration: InputDecoration(labelText: t('name')),
          onSubmitted: (_) => _urlFocus.requestFocus(),
        ),
        TextField(
          controller: _url,
          focusNode: _urlFocus,
          decoration: InputDecoration(
              labelText: t('address'),
              errorText: _bad ? t('web-links') : null),
          onChanged: (v) => setState(() => _bad = nonWebSchemeOf(v) != null),
          onSubmitted: (v) {
            if (nonWebSchemeOf(v) != null) return;
            Navigator.pop(context,
                (ok: true, name: _name.text, url: _url.text, noIcon: _noIcon));
          },
        ),
        /* the wall of darty answers a placeholder icon: the visitor
           that prefers the initial of its gradient unticks the
           favicon here */
        OptionCheckbox(
          label: t('without-favicon'),
          value: _noIcon,
          onChanged: (v) => setState(() => _noIcon = v),
        ),
      ]),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, null),
            child: Text(t('cancel'))),
        FilledButton(
            onPressed: _bad
                ? null
                : () => Navigator.pop(context,
                    (ok: true, name: _name.text, url: _url.text, noIcon: _noIcon)),
            child: Text(t('save'))),
      ],
    );
  }
}

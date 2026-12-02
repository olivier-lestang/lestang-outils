/* Shortcuts: the tiles of the web ported to the app, inside the glass
   block of the template ( GlassCard ): every tile carries the badge
   of its site, the deterministic gradient of the domain with its
   initial, the cached favicon painted on top when one arrives. The
   tile menu of the site travels too: open, edit, move, duplicate,
   delete, behind the three dots of the corner. The addresses repair
   themselves at the door: https:// walks in front, www. joins the
   hosts of two labels.
   Simplified port of js/outils/raccourcis.js.
   SPDX-License-Identifier: MIT. */
import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lestang_outils/core/browser.dart';
import 'package:lestang_outils/core/browser_import.dart';
import 'package:lestang_outils/core/favicon.dart';
import 'package:lestang_outils/core/glass_card.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/floating_box.dart';
import 'package:lestang_outils/core/style.dart';

class Shortcut {
  String name;
  String url;
  /* the per-tile browser ( lot 142 ): 'global' inherits the global
     setting, any other id is a browser of browser.dart; priv null
     inherits the global private mode */
  String browser;
  bool? priv;
  Shortcut(this.name, this.url, {this.browser = 'global', this.priv});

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

/* the records live tab separated ( name, url, browser, private ) so
   the names keep their spaces; the old records 'name url' of the
   first versions still read */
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
              : null);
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
              '${r.name}\t${r.url}\t${r.browser}\t${r.priv == null ? '' : (r.priv! ? '1' : '0')}')
          .toList());
}

class ShortcutsScreen extends StatefulWidget {
  final Translator translator;
  const ShortcutsScreen(this.translator, {super.key});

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

  @override
  void initState() {
    super.initState();
    readShortcuts().then((l) {
      if (mounted) setState(() => _list = l);
    });
  }

  Future<void> _save() async {
    if (_list != null) await writeShortcuts(_list!);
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
    if (index != null && _list != null && index < _list!.length) {
      name.text = _list![index].name;
      url.text = _list![index].url;
    }
    /* the Enter key walks the fields of the site: the first one hands
       the focus to the second, the second one closes the box and
       saves, the same way as the save button */
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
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
    );
    if (ok != true) return;
    {
      /* the address repairs itself here: the scheme and the www. join
         before the record meets the disk */
      final u = normalizeUrl(url.text);
      if (u.isEmpty) return;
      final fresh = Shortcut(name.text.trim(), u);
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

  /* the tile menu of the site: open, edit, move, duplicate, delete */
  Future<void> _menu(int i) async {
    final t = widget.translator;
    final choice = await showFloatingBox<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.open_in_new),
            title: Text(t('ouvrir')),
            onTap: () => Navigator.pop(context, 'ouvrir'),
          ),
          ListTile(
            leading: const Icon(Icons.edit),
            title: Text(t('editer')),
            onTap: () => Navigator.pop(context, 'editer'),
          ),
          ListTile(
            leading: const Icon(Icons.public),
            title: Text(t('tuile-navigateur')),
            onTap: () => Navigator.pop(context, 'navigateur'),
          ),
          ListTile(
            leading: const Icon(Icons.shield_outlined),
            title: Text(t('tuile-prive')),
            onTap: () => Navigator.pop(context, 'prive'),
          ),
          ListTile(
            leading: const Icon(Icons.swap_vert),
            title: Text(t('deplacer')),
            onTap: () => Navigator.pop(context, 'deplacer'),
          ),
          ListTile(
            leading: const Icon(Icons.copy),
            title: Text(t('dupliquer')),
            onTap: () => Navigator.pop(context, 'dupliquer'),
          ),
          ListTile(
            leading: const Icon(Icons.delete),
            title: Text(t('supprimer')),
            onTap: () => Navigator.pop(context, 'supprimer'),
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
      setState(() => _list!.insert(i + 1, Shortcut(_list![i].name, _list![i].url)));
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
    return GlassCard(
      /* the card of the shortcuts of the web spans 760 px at most */
      maxWidth: 760,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Align(
        alignment: Alignment.centerRight,
        child: Wrap(spacing: 4, children: [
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
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (var i = 0; i < _list!.length; i++)
            _tile(i, dark),
          _addTile(dark),
        ],
      ),
      ]),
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
        width: 104,
        padding: const EdgeInsets.fromLTRB(8, 18, 8, 14),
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
}

/* The tile itself: the mouse wakes the three dots of the corner
   ( the site keeps them hidden until the hover ), the touch opens
   the same menu through the long press; the badge and the name
   stay centred, the Stack stays loose so the column sizes the tile. */
class _HoverTile extends StatefulWidget {
  final bool moving;
  final bool deleting;
  final Shortcut shortcut;
  final String tooltip;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback onMenu;
  const _HoverTile({
    required this.moving,
    required this.deleting,
    required this.shortcut,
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
          width: 104,
          padding: const EdgeInsets.fromLTRB(8, 18, 8, 14),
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
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  /* the delete mode draws the transparent circle with
                     the cross over the badge of the tile, the icon
                     stays under it */
                  widget.deleting
                      ? Stack(children: [
                          _TileIcon(s),
                          const Positioned.fill(
                              child: _DeleteMark()),
                        ])
                      : _TileIcon(s),
                  const SizedBox(height: 10),
                  Text(
                    s.name.isEmpty ? s.domain : s.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: kFsLabel),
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

/* The badge of a tile: the deterministic gradient of the domain
   carries the initial of the site, the cached favicon paints on top
   when one arrives ( offline, a domain without an icon: the badge
   stays ). The numbers walk from the style sheet of the web: the icon
   of 46 px, the radius of 14 px, the letter of 19 px bold. */
class _TileIcon extends StatefulWidget {
  final Shortcut shortcut;
  const _TileIcon(this.shortcut);

  @override
  State<_TileIcon> createState() => _TileIconState();
}

class _TileIconState extends State<_TileIcon> {
  String? _path;

  @override
  void initState() {
    super.initState();
    favicons.pathOf(widget.shortcut.url).then((p) {
      if (mounted) setState(() => _path = p);
    });
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.shortcut.name.isEmpty
        ? widget.shortcut.domain
        : widget.shortcut.name;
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

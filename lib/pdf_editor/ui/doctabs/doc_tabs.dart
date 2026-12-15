/* Lot 285: the document tab strip of the editor window, the
   mockup's dtabs row: one tab per open document ( pdf icon, name,
   modified badge, close cross ) and a plus button that opens a
   new document. The strip sits between the ribbon and the
   workspace, like in the mockup.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// One open document of the strip.
@immutable
class DocTabData {
  const DocTabData(this.path, this.name, {this.modified = false});

  final String path;
  final String name;
  final bool modified;
}

/// The strip of document tabs above the workspace.
class DocTabs extends StatelessWidget {
  const DocTabs({
    super.key,
    required this.translator,
    required this.dark,
    required this.docs,
    required this.active,
    required this.onSelect,
    required this.onClose,
    required this.onAdd,
  });

  final Translator translator;
  final bool dark;
  final List<DocTabData> docs;
  final int active;
  final ValueChanged<int> onSelect;
  final ValueChanged<int> onClose;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(dark);
    final t = translator;
    return Container(
      height: 30,
      color: p.strip,
      padding: const EdgeInsets.only(left: 6, right: 6),
      child: Row(
        children: [
          /* lot 415: the strip SCROLLS instead of overflowing. A Row of
             tabs wider than the window painted the yellow and black tape
             of a RenderFlex overflow ("RIGHT OVERFLOWED BY 640 PIXELS")
             over the workspace as soon as the sixth document opened, and
             the tabs past the right edge could not be reached at all.
             The row has no bound to respect here, the add button keeps
             its seat on the right. */
          /* lot 416: a LOOSE Flexible, not an Expanded: while the tabs
             fit, the strip keeps its own width and the + sits right
             after the LAST tab, where Olivier wants it; when they do
             not, the strip shrinks to the room left and the + stays
             against the right edge of the window instead of leaving the
             frame behind the tabs. */
          Flexible(
            child: _ScrollableTabs(
              child: Row(
                children: [
                  for (var i = 0; i < docs.length; i++)
                    _dtab(p, t, docs[i], i == active, i),
                ],
              ),
            ),
          ),
          _add(p, t),
        ],
      ),
    );
  }

  Widget _dtab(Palette p, Translator t, DocTabData d, bool on, int i) {
    return _DocTab(
      data: d,
      active: on,
      translator: t,
      palette: p,
      onSelect: () => onSelect(i),
      onClose: () => onClose(i),
    );
  }

  Widget _add(Palette p, Translator t) {
    return Tooltip(
      message: t('pdf-v2-dtab-new'),
      child: InkWell(
        onTap: onAdd,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Icon(Icons.add, size: 15, color: p.text2),
        ),
      ),
    );
  }
}

/// One document tab ( lot 294 ): the hover tints the tab like the
/// mockup, the active tab wears the accent bar at its BOTTOM.
class _DocTab extends StatefulWidget {
  const _DocTab({
    required this.data,
    required this.active,
    required this.translator,
    required this.palette,
    required this.onSelect,
    required this.onClose,
  });

  final DocTabData data;
  final bool active;
  final Translator translator;
  final Palette palette;
  final VoidCallback onSelect;
  final VoidCallback onClose;

  @override
  State<_DocTab> createState() => _DocTabState();
}

class _DocTabState extends State<_DocTab> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final t = widget.translator;
    final d = widget.data;
    final on = widget.active;
    return Tooltip(
      /* lot 412: the tab shortens the name of the document, the hover
         answers its WHOLE path ( asked by Olivier on the three files of
         the 15/12 ) */
      message: d.path,
      waitDuration: const Duration(milliseconds: 350),
      child: MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: InkWell(
        onTap: widget.onSelect,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 220),
          margin: const EdgeInsets.only(right: 2, top: 3),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: on ? p.chrome : _hover ? p.accentSoft : null,
            border: Border.all(color: p.border),
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(6)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.picture_as_pdf, size: 13, color: p.accent),
            const SizedBox(width: 6),
            Flexible(
              child: Text(d.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 11,
                      color: on ? p.text : p.text2,
                      fontWeight: on ? FontWeight.w600 : FontWeight.normal)),
            ),
            if (d.modified) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(t('pdf-v2-badge-modified'),
                    style: TextStyle(fontSize: 9, color: p.accent)),
              ),
            ],
            const SizedBox(width: 4),
            InkWell(
              onTap: widget.onClose,
              borderRadius: BorderRadius.circular(3),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Tooltip(
                  message: t('pdf-v2-dtab-close'),
                  child: Icon(Icons.close, size: 12, color: p.muted),
                ),
              ),
            ),
          ]),
          /* lot 294: the accent bar of the active tab sits at the
             BOTTOM of the tab, like the mockup */
          Container(
            height: 2,
            color: on ? p.accent : Colors.transparent,
          ),
        ]),
          ),
        ),
      ),
    );
  }
}
/// lot 415: the scrolling seat of the tab strip. The wheel of a mouse
/// has no horizontal axis, so its vertical delta walks the strip ( the
/// tab rows of the browsers read it the same way ), and a drag of the
/// mouse scrolls it too: a desktop window is not a touch screen.
class _ScrollableTabs extends StatefulWidget {
  const _ScrollableTabs({required this.child});

  final Widget child;

  @override
  State<_ScrollableTabs> createState() => _ScrollableTabsState();
}

class _ScrollableTabsState extends State<_ScrollableTabs> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerSignal: (e) {
        if (e is! PointerScrollEvent || !_scroll.hasClients) return;
        final d = e.scrollDelta.dx != 0 ? e.scrollDelta.dx : e.scrollDelta.dy;
        final max = _scroll.position.maxScrollExtent;
        _scroll.jumpTo((_scroll.offset + d).clamp(0.0, max).toDouble());
      },
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: const {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
            PointerDeviceKind.stylus,
          },
        ),
        child: SingleChildScrollView(
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          child: widget.child,
        ),
      ),
    );
  }
}

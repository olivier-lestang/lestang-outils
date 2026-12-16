/* Lot 285: the document tab strip of the editor window, the
   mockup's dtabs row: one tab per open document ( name, modified
   badge, close cross ) and a plus button that opens a new
   document. The strip sits between the ribbon and the workspace,
   like in the mockup. Lot 423: the pdf icon left the tabs, the
   strip wears a kGray500 line along its bottom, every tab wears
   the same line on its three other sides and none on its bottom.
   Lot 424: the frame of a tab follows the WHOLE tab ( the top,
   the two sides down to the floor of the strip ).
   Lot 425: the strip grows to 34 px ( every tab wears the kGray500
   frame alone, the active one too, Olivier asked the same ink for
   the two ), no tab wears a line along its bottom, and the tabs
   stand on the bottom border of the strip. The names walk the
   shared module of the long labels ( FitText ), the same one the
   title bar reads. Lot 426 brings the strip back to 28 px, the
   row of the browsers.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/editor_shortcuts.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/ink_badge.dart';
import 'package:lestang_outils/shared/fit_text.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// Lot 425: the height of the strip of document tabs ( 34 px, the
/// lot 426 brought it to 28, the lot 427 to 29: the row of the
/// browsers, the pixel Olivier asked back ) and the height of one
/// tab. The Border of the strip owns the last pixel of the strip,
/// the tabs stand on that line, so a tab measures one pixel less
/// than the strip and its own bottom edge IS the bottom border of
/// the strip.
const double kDocTabsHeight = 29;
const double kDocTabHeight = kDocTabsHeight - 1;

/// Lot 428: the step the keys of the tabs answer, the walk of the
/// browsers and of Excel: Ctrl+Tab and Ctrl+Shift+Tab for the next
/// and the previous tab, Ctrl+PageDown and Ctrl+PageUp the same
/// way ( the two shortcuts Olivier asked, Shift+PageUp and
/// Shift+PageDown left the strip, and PageUp/PageDown answer Ctrl
/// ALONE: a Ctrl+Shift+PageUp walks nothing, the shift never steals
/// a tab ). Null answers a key that walks
/// nothing: a plain PageUp still walks the PAGES of the stage, and
/// a single open document has nowhere to go.
/// Lot 430: the chords themselves live in editor_shortcuts.dart, the
/// one table of the keyboard of the editor. This function keeps its
/// name and its signature for the strip and for the tests, it only
/// reads the table now: a remap of Ctrl+Tab reaches the strip without
/// a second edit.
int? tabStepForKey(
  LogicalKeyboardKey key, {
  required bool ctrl,
  required bool shift,
  bool meta = false,
  required int docCount,
}) {
  if (docCount < 2) return null;
  final command = commandOf(key,
      ctrl: ctrl, shift: shift, alt: false, meta: meta, isMac: editorIsMac);
  if (command == EditorCommand.nextTab) return 1;
  if (command == EditorCommand.prevTab) return -1;
  return null;
}

/// One open document of the strip.
@immutable
class DocTabData {
  const DocTabData(this.path, this.name, {this.modified = false});

  final String path;
  final String name;
  final bool modified;
}

/// The strip of document tabs above the workspace.
class DocTabs extends StatefulWidget {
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
  State<DocTabs> createState() => _DocTabsState();
}

class _DocTabsState extends State<DocTabs> {
  /* lot 417: one key per open document. The strip uses it to bring the
     ACTIVE tab into the field of the window: with ten documents open, the
     tab the user had just opened landed past the right edge, and he had
     to drag the strip to find the document he was reading. */
  final Map<String, GlobalKey> _keys = <String, GlobalKey>{};

  /// The document the strip last brought into the field.
  String? _revealed;

  @override
  void didUpdateWidget(DocTabs old) {
    super.didUpdateWidget(old);
    /* a closed document leaves its key behind, a reopened one takes a
       fresh seat */
    _keys.removeWhere((path, _) => !widget.docs.any((d) => d.path == path));
  }

  GlobalKey _keyOf(String path) =>
      _keys.putIfAbsent(path, () => GlobalKey(debugLabel: path));

  /// Scrolls the strip so that the active tab sits in the middle of the
  /// field. Called at the END of the build, once the keys answer, and the
  /// scroll itself waits for the frame that laid the tabs out.
  void _revealActive() {
    final docs = widget.docs;
    if (widget.active < 0 || widget.active >= docs.length) return;
    final path = docs[widget.active].path;
    if (path == _revealed) return;
    _revealed = path;
    final key = _keys[path];
    if (key == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = key.currentContext;
      if (!mounted || ctx == null) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.5,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(widget.dark);
    final t = widget.translator;
    final tabs = <Widget>[
      for (var i = 0; i < widget.docs.length; i++)
        _dtab(p, t, widget.docs[i], i == widget.active, i),
    ];
    _revealActive();
    return Container(
      height: kDocTabsHeight,
      /* lot 423: the floor of the strip, the kGray500 line the tabs
         stand on */
      decoration: BoxDecoration(
        color: p.strip,
        border: const Border(bottom: BorderSide(color: kGray500)),
      ),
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
              child: Row(children: tabs),
            ),
          ),
          _add(p, t),
        ],
      ),
    );
  }

  Widget _dtab(Palette p, Translator t, DocTabData d, bool on, int i) {
    return _DocTab(
      key: _keyOf(d.path),
      data: d,
      active: on,
      translator: t,
      palette: p,
      onSelect: () => widget.onSelect(i),
      onClose: () => widget.onClose(i),
    );
  }

  Widget _add(Palette p, Translator t) {
    return Tooltip(
      message: t('pdf-v2-dtab-new'),
      child: InkWell(
        onTap: widget.onAdd,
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
/// mockup. Lot 425: the active tab wears the seat of the window and a
/// bolder name, it no longer wears a bar along its bottom.
class _DocTab extends StatefulWidget {
  const _DocTab({
    super.key,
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
            height: kDocTabHeight,
            constraints: const BoxConstraints(maxWidth: 220),
            margin: const EdgeInsets.only(right: 2),
            decoration: BoxDecoration(
              color: on ? p.chrome : _hover ? p.accentSoft : null,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(6)),
            ),
            /* lot 424: the frame walks the WHOLE tab now: the top, the
               two sides down to the floor of the strip, the bottom left
               to the strip's own line. It used to live inside the
               padding of the tab, 8 px in from the sides and 3 px down
               from the top, so the tab poked out of its own frame: what
               Olivier saw. */
            child: CustomPaint(
              /* lot 425: one frame for every tab, the kGray500 of the
                 charte; lot 428: the active tab is told by its SEAT
                 alone, never by a weight or a second colour */
              painter: const _TabFramePainter(color: kGray500),
              child: Column(children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    /* lot 428: the name starts on the LEFT edge of the
                       tab and the cross ends on the RIGHT one, the two
                       seats of the browsers and of Excel. The old road
                       centred a shrinking row, so a short name read in
                       the middle of the tab and the cross walked with
                       it. The row keeps its MIN size ( a Row that fills
                       would hand every tab the 220 px of its cap, the
                       name of a short document floating in the middle )
                       and the name is a LOOSE flex: it takes its own
                       width, up to the room the cross and the badge
                       leave. */
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          fit: FlexFit.loose,
                          /* lot 425: the shared module of the long
                             names, the same one the title bar uses */
                          child: LayoutBuilder(
                            builder: (ctx, c) => FitText(
                              text: d.name,
                              maxWidth: c.maxWidth,
                              textAlign: TextAlign.left,
                              /* lot 428: ONE style for every tab of the
                                 strip. The active tab changed the weight
                                 of its words, the fit of the long names
                                 answered a hair smaller and the name
                                 JUMPED when the user walked to another
                                 tab ( Olivier saw the words change size ).
                                 The ink is the black of the charte, the
                                 black of the running words of the ribbon
                                 ( kBlack900 in the light theme, the near
                                 white of the dark one ). */
                              style: TextStyle(
                                  fontSize: 11, color: p.ink),
                            ),
                          ),
                        ),
                        if (d.modified) ...[
                          const SizedBox(width: 5),
                          /* lot 437: the tab shows the COMPACT badge, one
                             letter when the script carries a case ( the
                             M of Modifie ), a bullet otherwise, the full
                             word stays in the tooltip; the pill walks the
                             shared badge module */
                          InkBadge(
                            label: t('pdf-v2-badge-modified'),
                            short: badgeShortLabel(t('pdf-v2-badge-modified')),
                            tone: kRedPrimary,
                            fill: p.accentSoft,
                            ink: p.accent,
                            height: 15,
                            fontSize: 9,
                            padH: 4,
                            radius: 3,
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
                              child: Icon(Icons.close,
                                  size: 12, color: p.muted),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lot 423, lot 424: the frame of a document tab, the top and the
/// two sides of the mockup down to the floor of the strip, the
/// bottom left bare ( the strip's own line closes the shape ). A
/// Border of BoxDecoration cannot walk with a borderRadius, Flutter
/// asserts on that mix, so the path draws the three sides alone.
/// The stroke follows the WHOLE tab: no inset, it starts on the
/// bottom edge of the tab and ends on the other one, so the frame
/// and the tab share their four edges.
class _TabFramePainter extends CustomPainter {
  const _TabFramePainter({required this.color});

  final Color color;

  /// The stroke of the frame: 1 px, the same grey for every tab
  /// since lot 425 ( the active one is told by its seat and its
  /// weight, never by a second colour ).
  static const double width = 1;

  /// The radius of the two top corners of a tab ( the mockup: 6 ).
  static const double radius = 6;

  @override
  void paint(Canvas canvas, Size size) {
    const half = width / 2;
    const r = radius;
    final w = size.width - half;
    final h = size.height;
    final path = Path()
      ..moveTo(half, h)
      ..lineTo(half, r)
      ..quadraticBezierTo(half, half, r, half)
      ..lineTo(w - r, half)
      ..quadraticBezierTo(w, half, w, r)
      ..lineTo(w, h);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_TabFramePainter old) => old.color != color;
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

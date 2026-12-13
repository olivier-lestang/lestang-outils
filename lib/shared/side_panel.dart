/* The side panel template ( lot 171 ): the appearance of one
   category of the panel and of the buttons it carries reads this
   file alone, main.dart feeds it the cards. The group walks one of
   three layouts: one centred button per row ( its tap zone hugs
   the button, it never spans the panel ), two buttons per row ( a
   lone button keeps the left column, Roumanian under Polish ), or
   three buttons per row ( the remainder keeps the left column ).
   The header comes optional, every icon sits in the same 30 px
   box so the labels of a row read at one level, the label of a
   button balances its lines the way text-wrap: balance does, a
   word never reads across two lines, every label top-aligns
   inside a fixed box of labelLines lines, and a label too long
   ends on a period, never on an ellipsis.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

import 'package:lestang_outils/core/style.dart' show kFsCaption, kFsMicro, ts;

/* the row layout of one category of the side panel */
/// The row layout of one category of the side panel.
enum SideLayout {
  /// one centred button per row, its tap zone hugs the button
  one,
  /// two buttons per row, a lone button lines up on the left
  two,
  /// three buttons per row, the remainder lines up on the left
  three,
}

/// One category of the side panel: an optional header, then the rows of its buttons.
class SideGroupTemplate extends StatelessWidget {
  /* the translated header of the group: showTitle keeps it away */
  final String? title;

  /* the header shows itself by default, the home group of the
     panel goes without it */
  final bool showTitle;
  final SideLayout layout;
  final List<Widget> children;
  const SideGroupTemplate(
      {super.key,
      this.title,
      this.showTitle = true,
      this.layout = SideLayout.three,
      this.children = const <Widget>[]});

  int get _per =>
      switch (layout) { SideLayout.one => 1, _ => layout == SideLayout.two ? 2 : 3 };

  /* the header of the group: the panel keeps 16 px between its
     buttons and the edge of the window, on a tablet the fingers
     drift near the border, a tap that misses lands on the margin */
  Widget _header(bool light) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 14, 2),
        child: Text(title!.toUpperCase(),
            style: ts(kFsCaption,
                weight: FontWeight.w600,
                color: light ? const Color(0xff64748b) : Colors.white54,
                letterSpacing: .6)),
      );

  /* one row of the group: the centred layout leaves the button its
     own width, the table layouts give every cell the same span and
     fill the row with empty cells so a lone button keeps the left
     column, the way a table keeps its first column */
  Widget _rowOf(List<Widget> items) {
    if (layout == SideLayout.one) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [for (final item in items) item]),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
          children: [
            for (var i = 0; i < _per; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                  child: i < items.length
                      ? items[i]
                      : const SizedBox.shrink()),
            ]
          ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showTitle && title != null) _header(light),
        for (var i = 0; i < children.length; i += _per)
          _rowOf(children.sublist(
              i, i + _per > children.length ? children.length : i + _per)),
      ],
    );
  }
}

/// One button of the side panel: the icon over its short name, a 52 px touch target, the full name of the tool as a tooltip.
class SideButtonTemplate extends StatelessWidget {
  final bool selected;
  final Widget icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;

  /* the label box counts labelLines lines whatever the text does:
     the box keeps its height, the lines top-align inside it, the
     icons of a row read at one level ( lot 171 ) */
  final int labelLines;

  /* the two lines of a label balance the way text-wrap: balance
     does on the web: the shorter line reads as ragged as the
     longer one */
  final bool balance;
  const SideButtonTemplate(
      {super.key,
      required this.selected,
      required this.icon,
      required this.label,
      required this.tooltip,
      required this.onTap,
      this.labelLines = 2,
      this.balance = true});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    /* the icons of the panel wear the blue of the web ( light ) or
       its clear shade ( dark ), except the selected button which
       keeps the tint of its container; the flags keep their own
       colours */
    final iconColor = selected
        ? scheme.onPrimaryContainer
        : (light ? const Color(0xff2563eb) : const Color(0xff60a5fa));
    return Tooltip(
      message: tooltip,
      child: Material(
        color: selected ? scheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                /* every icon sits in the same 30 px box, whatever its
                   own size ( the painted icons of the panel run 30
                   px, the material ones 24 ): the column of a button
                   keeps one height, the labels of a row read at one
                   level even when the icons mix their kinds */
                IconTheme(
                    data: IconThemeData(color: iconColor),
                    child: SizedBox(
                        width: 30,
                        height: 30,
                        child: Center(child: icon))),
                /* the logo button carries no title: the label stays
                   empty and the logo sits alone */
                if (label.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  SizedBox(
                    /* the fixed box of labelLines lines: one line or
                       two, the label top-aligns, its baseline sits
                       at the same level as the label of its
                       neighbours */
                    height: labelLines * kFsMicro * 1.3,
                    child: LayoutBuilder(
                        builder: (context, constraints) => BalancedLabel(
                              text: label,
                              maxWidth: constraints.maxWidth,
                              maxLines: labelLines,
                              balance: balance,
                              style: ts(kFsMicro,
                                  weight: selected ? FontWeight.w600 : null,
                                  color: selected
                                      ? scheme.onPrimaryContainer
                                      : scheme.onSurface),
                            )),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/* The balanced label ( lot 171 ): the wrapping of the short names
   of the panel. A text that fits reads on as few lines as it can,
   two lines balance their widths the way text-wrap: balance does,
   a text too long drops its last words and ends on a period: the
   ellipsis of the platform never shows. The wrapping computes
   offline of the Text: the lines arrive cut, the widget only
   paints them. */
class BalancedLabel extends StatelessWidget {
  final String text;
  final double maxWidth;
  final int maxLines;
  final bool balance;
  final TextStyle style;
  const BalancedLabel(
      {super.key,
      required this.text,
      required this.maxWidth,
      required this.maxLines,
      this.balance = true,
      required this.style});

  /// The lines the text reads on: one line when it fits, balanced lines under maxLines, a period at the end of a cut text.
  static List<String> lines(String text, double maxWidth, int maxLines,
      TextStyle style, TextScaler scaler,
      /* a static method reads no instance field: the balance of the
         caller arrives as a parameter, on by default ( lot 171 ) */
      {bool balance = true}) {
    if (maxWidth.isInfinite || maxWidth <= 0 || maxLines < 1) {
      return [text];
    }
    final words =
        text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return const [];
    final painter = TextPainter(
        text: TextSpan(text: '', style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler);
    double widthOf(String s) {
      painter.text = TextSpan(text: s, style: style);
      painter.layout();
      return painter.width;
    }

    /* the greedy wrap: the fewest lines the words fit on */
    List<String> greedy(List<String> ws) {
      final out = <String>[];
      var cur = <String>[];
      for (final w in ws) {
        final joined = [...cur, w].join(' ');
        if (cur.isEmpty || widthOf(joined) <= maxWidth) {
          cur = [...cur, w];
        } else {
          out.add(cur.join(' '));
          cur = [w];
        }
      }
      if (cur.isNotEmpty) out.add(cur.join(' '));
      return out;
    }

    final wrapped = greedy(words);
    /* the happy path keeps only the wraps that fit: a line wider
       than the box never returns as is, a lone word too wide falls
       through to its cut */
    if (wrapped.length <= maxLines &&
        wrapped.every((line) => widthOf(line) <= maxWidth)) {
      /* the balance of two lines: a label of several words reads
         on two balanced lines even when it would fit on one, the
         way text-wrap: balance does once the wrap settles on two
         lines; a single word keeps its line, a word never reads
         across two lines; every split at a word boundary fits, the
         one that shrinks the wider line wins */
      if (balance && maxLines == 2 && words.length > 1) {
        var best = <String>[];
        var bestScore = double.infinity;
        for (var i = 1; i < words.length; i++) {
          final l1 = words.sublist(0, i).join(' ');
          final l2 = words.sublist(i).join(' ');
          final w1 = widthOf(l1), w2 = widthOf(l2);
          if (w1 > maxWidth || w2 > maxWidth) continue;
          final score = w1 > w2 ? w1 : w2;
          if (score < bestScore) {
            bestScore = score;
            best = [l1, l2];
          }
        }
        if (best.isNotEmpty) return best;
      }
      return wrapped;
    }

    /* the text drops its last words until the rest fits, the last
       line ends on a period */
    for (var k = words.length - 1; k >= 1; k--) {
      final kept = words.sublist(0, k);
      final candidate = greedy(kept);
      if (candidate.length <= maxLines &&
          candidate.every((line) => widthOf(line) <= maxWidth) &&
          widthOf('${candidate.last}.') <= maxWidth) {
        candidate[candidate.length - 1] = '${candidate.last}.';
        return candidate;
      }
    }

    /* a word wider than the box cuts on its characters: its head
       stays on the line and ends on a period, the wrap keeps
       walking the words that follow, the lines beyond maxLines
       drop ( the period of the cut already reads as the end ) */
    final w = words.first;
    var cut = w.length;
    while (cut > 1 && widthOf('${w.substring(0, cut)}.') > maxWidth) {
      cut--;
    }
    final out = ['${w.substring(0, cut)}.'];
    out.addAll(greedy(words.sublist(1)).take(maxLines - out.length));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final cut =
        lines(text, maxWidth, maxLines, style, scaler, balance: balance);
    return Text(cut.join('\n'),
        style: style, textAlign: TextAlign.center, maxLines: maxLines);
  }
}

/* Lot 285: the side rail of the editor window, the mockup's
   sidepanel: a hide button on top, the four panel tabs ( Miniatures,
   Signets, Commentaires, Caviardage ) and the panel body below.
   The rail can be hidden, a slim show button then stays on the
   left edge of the workspace.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import '../editor_style.dart';

/// The four panels of the rail, in the mockup's order.
enum RailPanel { thumbnails, bookmarks, comments, redact }

/// The key and the icon of a panel tab.
extension RailPanelSpec on RailPanel {
  String labelKey(Translator t) {
    switch (this) {
      case RailPanel.thumbnails:
        return 'pdf-v2-panel-thumbnails';
      case RailPanel.bookmarks:
        return 'pdf-v2-panel-bookmarks';
      case RailPanel.comments:
        return 'pdf-v2-panel-comments';
      case RailPanel.redact:
        return 'pdf-v2-panel-redaction';
    }
  }

  IconData get icon {
    switch (this) {
      case RailPanel.thumbnails:
        return Icons.view_sidebar_outlined;
      case RailPanel.bookmarks:
        return Icons.bookmark_outline;
      case RailPanel.comments:
        return Icons.chat_bubble_outline;
      case RailPanel.redact:
        return Icons.visibility_off_outlined;
    }
  }
}

/// The side rail with its panel tabs and the panel body [child].
class SideRail extends StatelessWidget {
  const SideRail({
    super.key,
    required this.translator,
    required this.dark,
    required this.panel,
    required this.onPanel,
    required this.onHide,
    required this.width,
    this.inactive = false,
    required this.child,
  });

  final Translator translator;
  final bool dark;
  final RailPanel panel;
  final ValueChanged<RailPanel> onPanel;
  final VoidCallback onHide;
  final double width;

  /* lot 323: a rail without a document sleeps, its frame reads a
     step darker ( borderStrong ), the wake keeps the light line */
  final bool inactive;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(dark);
    final t = translator;
    return Container(
      width: width,
      color: p.chrome,
      child: Column(children: [
        SizedBox(
          height: 30,
          child: Row(children: [
            const Spacer(),
            Tooltip(
              message: t('pdf-v2-rail-hide'),
              child: InkWell(
                onTap: onHide,
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: Icon(Icons.chevron_left, size: 15, color: p.muted),
                ),
              ),
            ),
          ]),
        ),
        Container(
            height: 1, color: inactive ? p.borderStrong : p.border),
        for (final rp in RailPanel.values)
          _ptab(p, t, rp, rp == panel),
        Container(
            height: 1, color: inactive ? p.borderStrong : p.border),
        Expanded(child: child),
      ]),
    );
  }

  Widget _ptab(EditorPalette p, Translator t, RailPanel rp, bool on) {
    return InkWell(
      onTap: () => onPanel(rp),
      child: Container(
        color: on ? p.hover : null,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(children: [
          Icon(rp.icon, size: 15, color: on ? p.accent : p.text2),
          const SizedBox(width: 8),
          Flexible(
            child: Text(t(rp.labelKey(t)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 11,
                    color: on ? p.accent : p.text2,
                    fontWeight: on ? FontWeight.w600 : FontWeight.normal)),
          ),
        ]),
      ),
    );
  }
}

/// The slim button that shows the rail back when it is hidden.
class RailShowButton extends StatelessWidget {
  const RailShowButton({
    super.key,
    required this.translator,
    required this.dark,
    required this.onShow,
  });

  final Translator translator;
  final bool dark;
  final VoidCallback onShow;

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(dark);
    return Tooltip(
      message: translator('pdf-v2-rail-show'),
      child: InkWell(
        onTap: onShow,
        child: Container(
          width: 26,
          color: p.chrome,
          alignment: Alignment.topCenter,
          padding: const EdgeInsets.only(top: 8),
          child: Icon(Icons.chevron_right, size: 15, color: p.muted),
        ),
      ),
    );
  }
}

/// The body of a panel that holds nothing yet: the panel icon and
/// its label, centered.
class EmptyPanel extends StatelessWidget {
  const EmptyPanel({
    super.key,
    required this.translator,
    required this.dark,
    required this.panel,
  });

  final Translator translator;
  final bool dark;
  final RailPanel panel;

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(dark);
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(panel.icon, size: 28, color: p.muted),
        const SizedBox(height: 8),
        Text(translator(panel.labelKey(translator)),
            style: TextStyle(fontSize: 11, color: p.muted)),
      ]),
    );
  }
}

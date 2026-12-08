/* Lot 285: the document tab strip of the editor window, the
   mockup's dtabs row: one tab per open document ( pdf icon, name,
   modified badge, close cross ) and a plus button that opens a
   new document. The strip sits between the ribbon and the
   workspace, like in the mockup.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import '../ribbon/ribbon_style.dart';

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
    final p = ribbonPalette(dark);
    final t = translator;
    return Container(
      height: 30,
      color: p.strip,
      padding: const EdgeInsets.only(left: 6, right: 6),
      child: Row(
        children: [
          for (var i = 0; i < docs.length; i++)
            _dtab(p, t, docs[i], i == active, i),
          _add(p, t),
        ],
      ),
    );
  }

  Widget _dtab(RibbonPalette p, Translator t, DocTabData d, bool on, int i) {
    return InkWell(
      onTap: () => onSelect(i),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 220),
        margin: const EdgeInsets.only(right: 2, top: 3),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: on ? p.chrome : null,
          border: Border.all(color: p.border),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            height: 2,
            color: on ? p.accent : Colors.transparent,
          ),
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
                child: Text(t('pdf-v2-badge-modifie'),
                    style: TextStyle(fontSize: 9, color: p.accent)),
              ),
            ],
            const SizedBox(width: 4),
            InkWell(
              onTap: () => onClose(i),
              borderRadius: BorderRadius.circular(3),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Tooltip(
                  message: t('pdf-v2-dtab-fermer'),
                  child: Icon(Icons.close, size: 12, color: p.muted),
                ),
              ),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _add(RibbonPalette p, Translator t) {
    return Tooltip(
      message: t('pdf-v2-dtab-nouveau'),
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

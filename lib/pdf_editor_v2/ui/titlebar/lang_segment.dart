/* Lot 284: the language segment of the title bar, the mockup's
   langseg cluster: three quick languages ( FR, EN, 中文 ), the full
   picker of the seventeen languages stays in the settings. The picked
   language travels setInterfaceLang and the whole app rebuilds in
   it.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_v2/io/pdf_view_log.dart';
import '../editor_style.dart';

/// One quick language of the segment.
class LangChoice {
  const LangChoice(this.label, this.code);

  /// The label drawn in the segment ( FR, EN, 中文 ).
  final String label;

  /// The glossary code of the language ( fr, en, zh-Hans ).
  final String code;
}

/// The quick languages of the segment, the mockup's three.
const kQuickLangs = [
  LangChoice('FR', 'fr'),
  LangChoice('EN', 'en'),
  LangChoice('中文', 'zh-Hans'),
];

/// The language segment of the title bar.
class LangSegment extends StatelessWidget {
  const LangSegment({
    super.key,
    required this.translator,
    required this.palette,
    required this.actions,
    required this.currentLang,
  });

  final Translator translator;
  final EditorPalette palette;
  final PdfEditorActions actions;
  final String currentLang;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: translator('pdf-tb-language'),
      child: Container(
        height: 28,
        decoration: BoxDecoration(
          border: Border.all(color: palette.border),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < kQuickLangs.length; i++) ...[
            _seg(kQuickLangs[i], i > 0, palette),
          ],
        ]),
      ),
    );
  }

  Widget _seg(LangChoice c, bool withSep, EditorPalette p) {
    final on = currentLang == c.code;
    return InkWell(
      onTap: () {
        pdfViewLog('lang segment: ${c.code}');
        actions.setInterfaceLang(c.code);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        /* lot 292: Container forbids color beside decoration, the
           selected wash lives inside the BoxDecoration */
        decoration: BoxDecoration(
          color: on ? p.accentSoft : null,
          border: withSep
              ? Border(left: BorderSide(color: p.border))
              : null,
        ),
        alignment: Alignment.center,
        child: Text(c.label,
            style: ts(kFsCaption,
                weight: on ? FontWeight.w600 : FontWeight.normal,
                color: on ? p.accent : p.text2)),
      ),
    );
  }
}

/* Lot 284: the General section of the backstage, the mockup's gen
   pane: the interface language, the units, the automatic updates,
   and the note that some changes ask for a restart. Lot 365: the
   language row becomes the dropdown of the site map ( the European
   languages first, the Asian ones after ), the change walks the
   setInterfaceLang action of the screen.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_state.dart';

import 'author_field.dart';
import 'language_menu.dart';

/// The General section of the backstage.
class GeneralSection extends StatelessWidget {
  const GeneralSection({
    super.key,
    required this.translator,
    required this.state,
    required this.author,
    required this.onAuthor,
    required this.onLanguage,
    required this.dark,
  });

  final Translator translator;
  final PdfEditorViewState state;

  /// Lot 366: the mode of the app, the dropdown of the language
  /// reads the palette of the right theme.
  final bool dark;

  /// Lot 295: the author the annotations carry, the field of this
  /// section edits it.
  final String author;
  final ValueChanged<String> onAuthor;

  /// Lot 365: the interface language, the dropdown of this section
  /// changes it.
  final ValueChanged<String> onLanguage;

  @override
  Widget build(BuildContext context) {
    final t = translator;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(t('pdf-bs-general-title'),
            style: const TextStyle(
                fontSize: kFsHeading, fontWeight: FontWeight.w600)),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            SizedBox(
                width: 220,
                child: Text(t('pdf-tb-language'),
                    style: const TextStyle(fontWeight: FontWeight.w600))),
            LanguageDropdown(
              translator: t,
              current: state.interfaceLang,
              onChanged: onLanguage,
              dark: dark,
            ),
          ]),
        ),
        AuthorField(
          translator: t,
          author: author,
          onAuthor: onAuthor,
        ),
        _row(t('pdf-bs-units'), t('pdf-bs-units-value')),
        _row(t('pdf-bs-update'), t('pdf-bs-update-value')),
        const SizedBox(height: 10),
        Text(t('pdf-bs-restart'),
            style: ts(kFsCaption, color: Colors.grey)),
      ],
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        SizedBox(
            width: 220,
            child: Text(label,
                style: const TextStyle(fontWeight: FontWeight.w600))),
        Text(value, style: ts(kFsBody, color: Colors.grey)),
      ]),
    );
  }
}

/* Lot 365: the language dropdown of the editor backstage. The
   grouping follows the site map of noyau.js: the European languages
   first, the Asian languages after, the groups the app does not
   speak stay out of the list. The rows read the native names ( the
   names the settings of the tools already wear ), the group
   headers read the translator. Lot 366: the rows sit at the size of
   the label of the row ( 14, the weight walks out ), the headers
   wear the same size in bold on the strip grey of the palette, the
   same band the tab strip of the ribbon already reads.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';

import 'package:lestang_outils/shared/palette_editor.dart';

/// The native names of the seventeen interface languages.
const Map<String, String> languageNativeNames = {
  'fr': 'Français',
  'en': 'English',
  'es': 'Español',
  'pt': 'Português',
  'it': 'Italiano',
  'de': 'Deutsch',
  'nl': 'Nederlands',
  'da': 'Dansk',
  'nb': 'Norsk',
  'sv': 'Svenska',
  'fi': 'Suomi',
  'pl': 'Polski',
  'cs': 'Čeština',
  'el': 'Ελληνικά',
  'zh-Hans': '简体中文',
  'zh-Hant': '繁體中文',
  'ja': '日本語',
};

/// One group of the dropdown: the label key and its language codes.
class LestangLanguageGroup {
  const LestangLanguageGroup({required this.labelKey, required this.codes});

  /// The l10n key of the group header.
  final String labelKey;

  /// The codes of the group, in the order of the site map.
  final List<String> codes;
}

/// The groups of the site map: fourteen European languages then three
/// Asian ones, every interface language sits in exactly one group.
List<LestangLanguageGroup> languageGroups() => const [
      LestangLanguageGroup(
        labelKey: 'lang-group-europe',
        codes: [
          'fr', 'en', 'es', 'pt', 'it', 'de', 'nl',
          'da', 'nb', 'sv', 'fi', 'pl', 'cs', 'el',
        ],
      ),
      LestangLanguageGroup(
        labelKey: 'lang-group-asia',
        codes: ['zh-Hans', 'zh-Hant', 'ja'],
      ),
    ];

/// The items of the dropdown: one disabled header per group, the
/// native names after, in the order of the site map. The function
/// walks alone so the tests read the grouped list without opening
/// the menu of the SDK ( the overlay scrolls to the selected item
/// and its viewport drops the items outside its cache, the headers
/// can leave the widget finder; the SDK covers its own overlay ).
/// Lot 366: the rows sit at the size of the label of the row (
/// kFsBodyStrong, no weight ), the headers walk the LanguageHeader
/// band below.
List<DropdownMenuItem<String>> buildLanguageItems(
        Translator t, Palette p) =>
    [
      for (final group in languageGroups()) ...[
        DropdownMenuItem<String>(
          enabled: false,
          child: LanguageHeader(palette: p, text: t(group.labelKey)),
        ),
        for (final code in group.codes)
          DropdownMenuItem<String>(
            value: code,
            child: Text(
              languageNativeNames[code] ?? code,
              style: ts(kFsBodyStrong, color: p.text),
            ),
          ),
      ],
    ];

/// The header band of one group ( lot 366 ): the opened menu hands
/// a bounded width and the strip band spans its whole row edge to
/// edge; the hidden stack of the closed button hands an unbounded
/// width ( the SDK measures every item to show the selected row
/// alone, an infinite width never sits there ) and the plain words
/// alone answer, so the band and its padding never show there and
/// the button keeps the height of its rows.
class LanguageHeader extends StatelessWidget {
  const LanguageHeader({super.key, required this.palette, required this.text});

  /// The palette of the backstage, the band reads its strip grey.
  final Palette palette;

  /// The words of the header, through the translator of the caller.
  final String text;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final label = Text(
        text,
        style: ts(kFsBodyStrong, weight: FontWeight.w700, color: palette.text),
      );
      /* the unbounded road of the hidden stack of the closed
         button */
      if (!constraints.maxWidth.isFinite) return label;
      /* the bounded road of the opened menu: the band fills the
         whole row */
      return Container(
        key: const ValueKey('lang-header-band'),
        width: double.infinity,
        color: palette.strip,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: label,
      );
    });
  }
}

/// The dropdown of the general section: the group headers in bold
/// on the strip grey band, the rows in the native names at the
/// size of the label, the change walks the callback of the caller.
/// Lot 366: the mode walks in so the band reads the palette of the
/// right theme.
class LanguageDropdown extends StatelessWidget {
  const LanguageDropdown({
    super.key,
    required this.translator,
    required this.current,
    required this.onChanged,
    this.dark = false,
  });

  final Translator translator;

  /// The current interface language of the editor.
  final String current;

  /// The callback of the language change.
  final ValueChanged<String> onChanged;

  /// The theme of the backstage, the band of the headers reads it.
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: current,
        items: buildLanguageItems(translator, editorPalette(dark)),
        onChanged: (code) {
          if (code != null && code != current) onChanged(code);
        },
      ),
    );
  }
}

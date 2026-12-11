/* Lot 349: the languages of the text recognition, the block of
   the croquis of the 10/12. The dialog answers the question the
   user really asks: which words can the OCR read? The base pack
   of the PP-OCRv6 small socle owns fifty languages ( the lot
   345 walked their names into the seventeen glossaries ), the eight
   script packs of the lot 337 sit pinned in the assets. The
   button of the base pack lives on one side, the scrollable
   list of the middle reads the languages of the SELECTED pack
   sorted in the DISPLAY language ( the names localize, the
   order follows the words the user reads ), one button per
   installed pack lives on the other side, the scrollbars
   always show and the row mirrors under RTL ( the base pack
   sits right in Arabic ). The switch walks its truth since
   the lot 350: the pick rides to the caller, the pool of the
   workers dies, the next recognize builds the models of the
   new pack, the socle answers a null pick.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';

import 'package:lestang_outils/pdf_editor_v2/ocr/ocr_assets.dart';

/// The fifty language keys of the base socle of PP-OCRv6 small (
/// the lot 345 ): the dialog reads their names through the
/// glossary of the display language.
const List<String> ocrBaseLangKeys = <String>[
  'afrikaans', 'albanian', 'azerbaijani', 'basque', 'bosnian',
  'catalan', 'chinese-simplified', 'chinese-traditional',
  'croatian', 'czech', 'danish', 'dutch', 'english', 'estonian',
  'finnish', 'french', 'galician', 'german', 'hungarian',
  'icelandic', 'indonesian', 'irish', 'italian', 'japanese',
  'kurdish', 'latin', 'latvian', 'lithuanian', 'luxembourgish',
  'malay', 'maltese', 'maori', 'norwegian', 'occitan', 'polish',
  'portuguese', 'quechua', 'romanian', 'romansh', 'serbian',
  'slovak', 'slovenian', 'spanish', 'swahili', 'swedish',
  'tagalog', 'turkish', 'uzbek', 'vietnamese', 'welsh',
];

/// The language key every headline code of a pinned pack answers
/// ( the lot 349 walks the names the lot 345 never carried ).
const Map<String, String> ocrPackLangKeyOf = <String, String>{
  'ko': 'korean',
  'ru': 'russian',
  'uk': 'ukrainian',
  'be': 'belarusian',
  'bg': 'bulgarian',
  'sr': 'serbian',
  'mk': 'macedonian',
  'ar': 'arabic',
  'fa': 'persian',
  'ur': 'urdu',
  'ps': 'pashto',
  'ku': 'kurdish',
  'sd': 'sindhi',
  'hi': 'hindi',
  'mr': 'marathi',
  'ne': 'nepali',
  'sa': 'sanskrit',
  'el': 'greek',
  'th': 'thai',
  'ta': 'tamil',
  'te': 'telugu',
};

/// The label key of the button of every pinned pack: the two
/// script packs wear their script, the language packs their
/// headline language.
const Map<String, String> ocrPackLabelKeyOf = <String, String>{
  'korean': 'lang-korean',
  'cyrillic': 'pdf-ocr-script-cyrillic',
  'arabic': 'lang-arabic',
  'devanagari': 'pdf-ocr-script-devanagari',
  'greek': 'lang-greek',
  'thai': 'lang-thai',
  'tamil': 'lang-tamil',
  'telugu': 'lang-telugu',
};

/// The language keys a pinned pack reads.
List<String> ocrPackLangKeys(OcrPack p) =>
    [for (final c in p.langs) ocrPackLangKeyOf[c] ?? c];

/// The names of [keys] through [t], sorted the way the display
/// language reads them ( the croquis of the 10/12 ): the sort
/// walks the words the user reads, never the keys.
List<String> ocrDialogNames(
    List<String> keys, String Function(String key) t) {
  final names = [for (final k in keys) t('lang-$k')];
  names.sort();
  return names;
}

/// The dialog of the languages the recognition reads ( the
/// croquis of the 10/12 ): the base pack button on one side, the
/// sorted scrollable list of the selected pack in the middle,
/// one button per installed pack on the other side, the row
/// mirrors under RTL.
class OcrLanguagesDialog extends StatefulWidget {
  const OcrLanguagesDialog(
      {super.key,
      required this.translator,
      this.packs,
      this.initialPackId,
      this.onPackChanged});

  /// The translator of the display language.
  final String Function(String key) translator;

  /// The installed packs, the pinned list answers the app
  /// when the caller stays silent ( a null default stays the
  /// only const the analyzer accepts here ).
  final List<OcrPack>? packs;

  /// The id of the pack the engine walks today ( null answers
  /// the base socle ): the dialog seats its pick on the truth
  /// of the session ( the lot 350 ).
  final String? initialPackId;

  /// The pick of the user lands here: the caller kills its
  /// worker pool, the next recognize walks the new models (
  /// the lot 350 made the switch real ).
  final void Function(String? id)? onPackChanged;

  @override
  State<OcrLanguagesDialog> createState() => _OcrLanguagesDialogState();
}

class _OcrLanguagesDialogState extends State<OcrLanguagesDialog> {
  /* -1 answers the base pack of the fifty languages, the seat
     of a pack answers its own list */
  int _sel = -1;

  /* lot 350: the dialog seats on the pack the session walks
     today, an unknown id falls back to the socle */
  @override
  void initState() {
    super.initState();
    final id = widget.initialPackId;
    if (id != null) {
      _sel = (widget.packs ?? ocrPacks)
          .indexWhere((p) => p.id == id);
    }
  }

  /* lot 349: one controller per column, the two scrollables of
     the croquis never share the primary one and every thumb
     finds its single position */
  final ScrollController _listCtrl = ScrollController();
  final ScrollController _packCtrl = ScrollController();

  @override
  void dispose() {
    _listCtrl.dispose();
    _packCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    final packs = widget.packs ?? ocrPacks;
    final keys = _sel < 0
        ? ocrBaseLangKeys
        : ocrPackLangKeys(packs[_sel]);
    final names = ocrDialogNames(keys, t);
    /* one shape for every pack button: the selected seat wears
       the filled dress, the others the tonal one */
    /* lot 350: the pick seats the dialog AND rides to the
       caller, the pool of the workers rebuilds on it */
    void pick(int seat) {
      setState(() => _sel = seat);
      widget.onPackChanged?.call(
          seat < 0 ? null : packs[seat].id);
    }
    Widget packButton(int seat, String label) => seat == _sel
        ? FilledButton(
            onPressed: () => pick(seat), child: Text(label))
        : FilledButton.tonal(
            onPressed: () => pick(seat), child: Text(label));
    return AlertDialog(
      title: Text(t('pdf-ocr-languages-title')),
      content: SizedBox(
        width: 640,
        height: 380,
        child: Row(
          children: [
            /* the base pack, the fifty languages of the socle */
            packButton(-1, t('pdf-ocr-pack-base')),
            const SizedBox(width: 16),
            /* the scrollable list, sorted in the display
               language, the scrollbar always shows */
            Expanded(
              child: Scrollbar(
                thumbVisibility: true,
                controller: _listCtrl,
                child: ListView(
                  controller: _listCtrl,
                  children: [
                    for (final n in names)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        child: Text(n),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 16),
            /* one button per installed pack, the scrollbar
               answers here too ( the croquis asks the
               scrollbars ) */
            SizedBox(
              width: 230,
              child: Scrollbar(
                thumbVisibility: true,
                controller: _packCtrl,
                child: ListView(
                  controller: _packCtrl,
                  children: [
                    for (var i = 0; i < packs.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: packButton(
                            i,
                            t(ocrPackLabelKeyOf[packs[i].id] ??
                                packs[i].id)),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t('yes')),
        ),
      ],
    );
  }
}

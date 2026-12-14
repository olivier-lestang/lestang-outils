/* Lot 386: the model choice of the text recognition, the croquis
   of the 12/14 walked to Dart. The dialog seats two equal columns
   under a centered title: the automatic model of the fifty
   languages of the socle on the left, one button per installed
   script family on the right, a 54 pixel gap between them, and
   the two columns never mirror under RTL ( the left stays the
   left ). Every family button prints its languages complete, the
   single language families wear their name alone, and every
   column scrolls inside its own frame so the thumb never cuts the
   rounded corners. The open picks alone: the language of the user
   seats the socle when its fifty read it, the family pack of its
   writing otherwise, nothing at all when the OCR reads none of
   it. The ring of the pick, a flat red inset of two pixels drawn
   OVER the border, and the red of the run action sleep half a
   second: the run button stays grey until they wake, a second tap
   on the seat walks the pick out without touching the engine,
   and the Enter key answers the run button. Lot 350 keeps its
   truth: the pick rides to the caller, the pool of the workers
   dies, the next recognize builds the models of the new pack, the
   socle answers a null pick.
   SPDX-License-Identifier: MIT. */

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_assets.dart';
import 'package:lestang_outils/shared/dialogs/dialog_theme.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// The fifty language keys of the base socle of PP-OCRv6 small (
/// the lot 345 ): the left column reads their names through the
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

/// The language key of every interface language: the open of the
/// box seats the automatic pick on the language the user reads.
const Map<String, String> ocrUiLangKeyOf = <String, String>{
  'fr': 'french',
  'en': 'english',
  'es': 'spanish',
  'pt': 'portuguese',
  'it': 'italian',
  'de': 'german',
  'nl': 'dutch',
  'da': 'danish',
  'nb': 'norwegian',
  'sv': 'swedish',
  'fi': 'finnish',
  'pl': 'polish',
  'cs': 'czech',
  'el': 'greek',
  'zh-Hans': 'chinese-simplified',
  'zh-Hant': 'chinese-traditional',
  'ja': 'japanese',
};

/// The label key of the button of every pinned pack: the three
/// script packs wear their script, the language packs their
/// headline language. The arabic pack wears its SCRIPT, never
/// its language: the persan, the ourdou or the kurde share the
/// writing of the arabe, not the arabic tongue.
const Map<String, String> ocrPackLabelKeyOf = <String, String>{
  'korean': 'lang-korean',
  'cyrillic': 'pdf-ocr-script-cyrillic',
  'arabic': 'pdf-ocr-script-arabic',
  'devanagari': 'pdf-ocr-script-devanagari',
  'greek': 'lang-greek',
  'thai': 'lang-thai',
  'tamil': 'lang-tamil',
  'telugu': 'lang-telugu',
};

/// The language keys a pinned pack reads, the croquis of the
/// 12/14 asks the complete lists, no dots: the family button
/// prints them sorted in the display language, a single language
/// wears its name alone, without the parentheses. The kannada of
/// the croquis sits out: its pack never landed in the assets.
const Map<String, List<String>> ocrPackLangKeysOf = <String, List<String>>{
  'korean': <String>['korean'],
  'cyrillic': <String>[
    'abkhazian', 'adyghe', 'avar', 'bashkir', 'belarusian',
    'bulgarian', 'buryat', 'chechen', 'chuvash', 'dargin',
    'ingush', 'kabardian', 'kalmyk', 'karakalpak', 'kazakh',
    'komi', 'kyrgyz', 'lak', 'lezghian', 'macedonian', 'mari',
    'moldovan', 'mongolian', 'ossetian', 'russian', 'serbian',
    'tabasaran', 'tajik', 'tatar', 'tuvan', 'udmurt', 'ukrainian',
    'yakut',
  ],
  'arabic': <String>[
    'arabic', 'balochi', 'kurdish', 'pashto', 'persian',
    'sindhi', 'urdu', 'uyghur',
  ],
  'devanagari': <String>[
    'angika', 'bihari', 'bhojpuri', 'haryanvi', 'hindi',
    'konkani', 'magahi', 'maithili', 'marathi', 'nepali',
    'newari', 'sanskrit', 'santali',
  ],
  'greek': <String>['greek'],
  'thai': <String>['thai'],
  'tamil': <String>['tamil'],
  'telugu': <String>['telugu'],
};

/// The names of [keys] through [t], sorted the way the display
/// language reads them ( the croquis of the 10/12 ): the sort
/// walks the words the user reads, never the keys.
List<String> ocrDialogNames(
    List<String> keys, String Function(String key) t) {
  final names = [for (final k in keys) t('lang-$k')];
  names.sort();
  return names;
}

/// The fifty names of the socle in the display language: the
/// language of the user sits pinned on top when the socle reads
/// it, the rest follows the alphabet of the reader.
List<String> ocrBaseNames(
    String uiLanguage, String Function(String key) t) {
  final names = ocrDialogNames(ocrBaseLangKeys, t);
  final user = ocrUiLangKeyOf[uiLanguage];
  if (user == null || !ocrBaseLangKeys.contains(user)) return names;
  final own = t('lang-$user');
  names
    ..remove(own)
    ..insert(0, own);
  return names;
}

/// The seat the open of the box picks alone ( the croquis of the
/// 12/14 ): minus one answers the socle when its fifty read the
/// language of the user, the seat of a family pack answers the
/// language of its writing, null when the OCR reads none of it.
int? ocrAutoPick(String uiLanguage, List<OcrPack> packs) {
  final user = ocrUiLangKeyOf[uiLanguage];
  if (user == null) return null;
  if (ocrBaseLangKeys.contains(user)) return -1;
  for (var i = 0; i < packs.length; i++) {
    if ((ocrPackLangKeysOf[packs[i].id] ?? const <String>[])
        .contains(user)) {
      return i;
    }
  }
  return null;
}

/// The model choice of the text recognition ( the croquis of the
/// 12/14 ): the automatic socle on the left, the family packs on
/// the right, the run action answers the recognition and the
/// Enter key too.
class OcrLanguagesDialog extends StatefulWidget {
  const OcrLanguagesDialog(
      {super.key,
      required this.translator,
      this.packs,
      this.initialPackId,
      this.onPackChanged});

  /// The translator of the display language, its language seats
  /// the automatic pick of the open.
  final Translator translator;

  /// The installed packs, the pinned list answers the app when
  /// the caller stays silent ( a null default stays the only
  /// const the analyzer accepts here ).
  final List<OcrPack>? packs;

  /// The id of the pack the engine walks today ( null answers the
  /// base socle ): the open syncs the engine on its own pick
  /// when the two walked apart.
  final String? initialPackId;

  /// The pick of the user lands here: the caller kills its
  /// worker pool, the next recognize walks the new models (
  /// the lot 350 made the switch real ). A deselect never rides
  /// here, the engine keeps its truth.
  final void Function(String? id)? onPackChanged;

  @override
  State<OcrLanguagesDialog> createState() => _OcrLanguagesDialogState();
}

class _OcrLanguagesDialogState extends State<OcrLanguagesDialog> {
  /* null answers no seat at all, minus one the socle, the seat
     of a pack answers its own list */
  int? _sel;

  /* the family button under the pointer, the hover wash never
     moves a word */
  int? _hoverSeat;

  /* the ring and the red of the run action sleep half a second
     after the open of the box */
  bool _armed = false;
  late final Timer _armTimer;

  late final List<OcrPack> _packs;

  /* lot 349: one controller per column, the two scrollables of
     the croquis never share the primary one and every thumb
     finds its single position */
  final ScrollController _listCtrl = ScrollController();
  final ScrollController _packCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _packs = widget.packs ?? ocrPacks;
    _sel = ocrAutoPick(widget.translator.language, _packs);
    _armTimer = Timer(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => _armed = true);
    });
    /* the open seats the dialog on the language of the user and
       rides the pick to the engine when its truth walked another
       pack: the pool of the caller dies after the frame, the
       next recognize builds the models of the seat the user
       reads */
    final seat = _sel;
    if (seat != null) {
      final id = seat < 0 ? null : _packs[seat].id;
      if (id != widget.initialPackId) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onPackChanged?.call(id);
        });
      }
    }
  }

  @override
  void dispose() {
    _armTimer.cancel();
    _listCtrl.dispose();
    _packCtrl.dispose();
    super.dispose();
  }

  /* one tap seats the pick and rides it to the engine, a second
     tap on the same seat walks the pick out and never touches
     the engine ( the run button simply sleeps ) */
  void _pick(int seat) {
    if (_sel == seat) {
      setState(() => _sel = null);
      return;
    }
    setState(() => _sel = seat);
    widget.onPackChanged?.call(seat < 0 ? null : _packs[seat].id);
  }

  void _run() => Navigator.of(context).pop(true);

  @override
  Widget build(BuildContext context) {
    final t = widget.translator.t;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final p = editorPalette(dark);
    /* the neutral borders of the box: kBlack40, the black at
       twenty five percent, on the light brightness, the grey of
       the chart on the dark one; the ring of the pick stays the
       flat red of the editor */
    final bd = dark ? p.border : const Color(0x40000000);
    final run = _armed && _sel != null;
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        /* the Enter key answers the run button, the run button
           alone: a sleeping button answers nothing */
        const SingleActivator(LogicalKeyboardKey.enter): () {
          if (run) _run();
        },
        const SingleActivator(LogicalKeyboardKey.numpadEnter): () {
          if (run) _run();
        },
      },
      child: Focus(
        autofocus: true,
        child: AlertDialog(
          titlePadding: kDialogTitlePadding,
          contentPadding: kDialogContentPadding,
          /* the title centers on the whole width of the box, the
             close cross sits on the right and never counts in the
             centering */
          title: SizedBox(
            height: 32,
            child: Stack(
              children: [
                Center(child: Text(t('pdf-ocr-model-title'))),
                Positioned(
                  top: 0,
                  right: 0,
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
          ),
          /* the two columns read a physical left to right, they
             never mirror under RTL ( the croquis of the 12/14 ) */
          content: Directionality(
            textDirection: TextDirection.ltr,
            child: SizedBox(
              width: 660,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _column(
                            t('pdf-ocr-model-base'),
                            _frame(bd,
                                onTap: () => _pick(-1),
                                ring: _sel == -1 && _armed,
                                child: Scrollbar(
                                  thumbVisibility: true,
                                  controller: _listCtrl,
                                  child: ListView(
                                    controller: _listCtrl,
                                    padding: const EdgeInsets.all(4),
                                    children: [
                                      for (final n
                                          in ocrBaseNames(
                                              widget.translator.language, t))
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 5),
                                          child: Text(n,
                                              style: ts(kFsLabel,
                                                  color: p.text2)),
                                        ),
                                    ],
                                  ),
                                )),
                            p.muted),
                      ),
                      const SizedBox(width: 54),
                      Expanded(
                        child: _column(
                            t('pdf-ocr-model-families'),
                            _frame(
                              bd,
                              child: Scrollbar(
                                thumbVisibility: true,
                                controller: _packCtrl,
                                child: ListView(
                                  controller: _packCtrl,
                                  padding: const EdgeInsets.all(4),
                                  children: [
                                    for (var i = 0; i < _packs.length; i++)
                                      Padding(
                                        padding: EdgeInsets.only(
                                            bottom:
                                                i + 1 < _packs.length ? 6 : 0),
                                        child: _familyButton(i, p, bd),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            p.muted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            /* the run action reads the template button, it stays
               grey while the ring sleeps or no seat answers */
            sharedPrimaryButton(
              onPressed: run ? _run : null,
              child: Text(t('pdf-ocr-run')),
            ),
          ],
        ),
      ),
    );
  }

  /* one titled column of the croquis: the label centers over the
     frame */
  Widget _column(String label, Widget frame, Color muted) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(label,
                textAlign: TextAlign.center,
                style: ts(10,
                    weight: FontWeight.w700,
                    letterSpacing: .4,
                    color: muted)),
          ),
          frame,
        ],
      );

  /* the frame owns the border and the rounded corners, the
     column scrolls inside it so the thumb never cuts them. The
     left frame carries the tap of the socle pick, its fifty
     languages stay plain words, never buttons. The ring of the
     pick draws OVER the border, a flat red inset of two pixels,
     never a thicker border: the seats, the lists and their words
     never move when it lights or dies */
  Widget _frame(Color bd,
      {required Widget child, bool ring = false, VoidCallback? onTap}) {
    final borderRadius = BorderRadius.circular(8);
    return MouseRegion(
      cursor: onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 296,
          decoration: BoxDecoration(
            border: Border.all(color: bd),
            borderRadius: borderRadius,
          ),
          foregroundDecoration: ring
              ? BoxDecoration(
                  border: Border.all(
                      color: kDialogPrimary,
                      width: 2,
                      strokeAlign: BorderSide.strokeAlignInside),
                  borderRadius: borderRadius,
                )
              : null,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: child,
          ),
        ),
      ),
    );
  }

  /* one family button: the bold name of the family, its languages
     complete between parentheses, the single language families
     wear their name alone */
  Widget _familyButton(int seat, Palette p, Color bd) {
    final t = widget.translator.t;
    final id = _packs[seat].id;
    final label = t(ocrPackLabelKeyOf[id] ?? id);
    final names = ocrDialogNames(
        ocrPackLangKeysOf[id] ?? const <String>[], t);
    final borderRadius = BorderRadius.circular(7);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hoverSeat = seat),
      onExit: (_) {
        if (_hoverSeat == seat) setState(() => _hoverSeat = null);
      },
      child: GestureDetector(
        onTap: () => _pick(seat),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          decoration: BoxDecoration(
            color: _hoverSeat == seat ? p.hover : null,
            border: Border.all(color: bd),
            borderRadius: borderRadius,
          ),
          foregroundDecoration: _sel == seat && _armed
              ? BoxDecoration(
                  border: Border.all(
                      color: kDialogPrimary,
                      width: 2,
                      strokeAlign: BorderSide.strokeAlignInside),
                  borderRadius: borderRadius,
                )
              : null,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: label,
                  style: ts(11.5,
                      weight: FontWeight.w700, color: p.text),
                ),
                if (names.length > 1)
                  TextSpan(
                    text: ' (${names.join(', ')})',
                    style: ts(11.5, color: p.muted),
                  ),
              ],
            ),
            style: const TextStyle(fontSize: 11.5, height: 1.45),
          ),
        ),
      ),
    );
  }
}

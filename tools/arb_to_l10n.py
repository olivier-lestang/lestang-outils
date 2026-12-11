#!/usr/bin/env python3
"""Regenerates the seventeen glossary files of lib/core/l10n_gen/ from
   the ARB sources ( one per interface language: fr, en, es, pt,
   it, de, nl, da, nb, sv, fi, pl, cs, el, zh-Hans, zh-Hant, ja ). The
   ARB files are the source of truth of the interface
   translations, this script writes the runtime
   glossaries the application imports through lib/core/l10n.dart;
   lib/core/l10n.dart itself ( the scaffold around the imports )
   stays untouched.
   Lot 345: the nine blocks used to live inside lib/core/l10n.dart,
   they moved to one generated file per language of
   lib/core/l10n_gen/, one map l10nGenXxx per language; the regen
   rewrites the files wholesale, the bootstrap jq of the delivery
   wrote the very same bytes.
   Lot 199: the sources live in two folders, the app keys in
   lib/core/l10n/ and the keys of the PDF editor in
   lib/pdf_editor_v2/l10n/; each generated glossary merges them, the
   app keys first then the editor keys, a duplicate key across the
   two folders stops the run.
   The keys are English words joined by hyphens ( for example
   'hsk-words' ): the glossary is read at runtime through the
   translate() function, they are not Dart identifiers, so the
   official gen_l10n code generator would ask for camelCase keys the
   day the app adopts it.
   An ARB file holds JSON: @@locale names the language, an entry
   carries the text of its key, a key with a {placeholder} documents
   it under @key, and the missing keys of a language fall back to
   English at runtime ( lot 215 ).
   Usage: python3 tools/arb_to_l10n.py
   SPDX-License-Identifier: MIT."""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
GEN = os.path.join(HERE, '..', 'lib', 'core', 'l10n_gen')
ARBS = [os.path.join(HERE, '..', 'lib', 'core', 'l10n'),
        os.path.join(HERE, '..', 'lib', 'pdf_editor_v2', 'l10n')]
LOCALES = ['fr', 'en', 'es', 'pt', 'it', 'de', 'nl', 'da', 'nb', 'sv',
           'fi', 'pl', 'cs', 'el', 'zh-Hans', 'zh-Hant', 'ja']

HEADER = ('/* Generated from the ARB sources, the same fusion as\n'
          '   tools/arb_to_l10n.py: do not edit, the ARB files are the\n'
          '   source of truth ( lot 345: one glossary file per language'
          ' ). */\n')


def dart_string(text):
    """the text as a Dart single-quoted literal"""
    return "'" + text.replace('\\', '\\\\').replace("'", "\\'") + "'"


def check_value(locale, path, key, text):
    """the mojibake and language guards: a value that carries the
       signature of a UTF-8 -> Latin-1 -> UTF-8 round trip ( a C1
       control or a lone A-circumflex / A-tilde byte ) or the script
       of another glossary stops the run before the corruption
       reaches the runtime glossary."""
    for ch in text:
        if 0x80 <= ord(ch) <= 0x9f:
            sys.exit('%s: %s holds a C1 control ( mojibake )'
                     % (path, key))
        if ord(ch) in (0xc2, 0xc3):
            sys.exit('%s: %s holds a double-encoded byte'
                     % (path, key))
    kana = any(0x3040 <= ord(c) <= 0x30ff for c in text)
    han = any(0x4e00 <= ord(c) <= 0x9fff for c in text)
    if locale.startswith('zh') and kana:
        sys.exit('%s: %s holds kana in a Chinese glossary'
                 % (path, key))
    if locale in ('fr', 'en', 'es', 'pt', 'it', 'de', 'nl', 'da', 'nb',
                  'sv', 'fi', 'pl', 'cs', 'el') and (kana or han):
        sys.exit('%s: %s holds CJK inside a %s glossary'
                 % (path, key, locale))


def entries_of(locale):
    """the glossary entries of one language, as Dart source: the app
       keys first, then the keys of the PDF editor ( lot 199 )"""
    out = []
    seen = set()
    for folder in ARBS:
        path = os.path.join(folder, locale + '.arb')
        if not os.path.exists(path):
            sys.exit('ARB file missing: %s' % path)
        arb = json.load(open(path, encoding='utf-8'))
        declared = arb.get('@@locale')
        if declared is not None and declared != locale:
            # the app ARB files do not declare @@locale ( the locale is
            # the file name ), the editor ARB files do ( lot 199 )
            sys.exit('%s declares @@locale %s' % (path, declared))
        for key, value in arb.items():
            if key.startswith('@'):
                continue
            if key in seen:
                sys.exit('%s: the key %s lives in two ARB sources'
                         % (path, key))
            if not isinstance(value, str):
                sys.exit('%s: the value of %s is not a string' % (path, key))
            check_value(locale, path, key, value)
            out.append('    %s: %s,' % (dart_string(key), dart_string(value)))
            seen.add(key)
    return out


def main():
    os.makedirs(GEN, exist_ok=True)
    for locale in LOCALES:
        # 'zh-Hans' names its variable l10nGenZhHans, every hyphen
        # piece carries its own capital
        var = 'l10nGen' + ''.join(p.capitalize() for p in locale.split('-'))
        path = os.path.join(GEN, locale.lower().replace('-', '_') + '.dart')
        with open(path, 'w', encoding='utf-8', newline='\r\n') as f:
            f.write(HEADER)
            f.write('const Map<String, String> %s = {\n' % var)
            f.write('\n'.join(entries_of(locale)))
            f.write('\n};\n\n')
        print('%s regenere' % path)
    print('lib/core/l10n_gen/ regenere depuis les ARB (%d langues)'
          % len(LOCALES))


if __name__ == '__main__':
    main()

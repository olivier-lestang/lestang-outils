#!/usr/bin/env python3
"""Regenerates the nine glossary blocks of lib/core/l10n.dart from the ARB
   sources ( one per interface language: fr, en, es, pt, it, de, zh-Hans,
   zh-Hant, ja ). The ARB files are the source of truth of the interface
   translations, this script writes the runtime glossary the application
   reads; the rest of lib/core/l10n.dart ( the scaffold around the blocks )
   stays untouched.
   Lot 199: the sources live in two folders, the app keys in
   lib/core/l10n/ and the keys of the PDF editor in lib/pdf_editor_v2/l10n/;
   the blocks of the runtime glossary merge them, the app keys first
   then the editor keys, a duplicate key across the two folders stops
   the run.
   The keys keep their historical form, hyphens and accents ( for
   example 'hsk-mots' ): the glossary is read at runtime through the
   translate() function, they are not Dart identifiers, so the official
   gen_l10n code generator would ask for camelCase keys the day the app
   adopts it.
   An ARB file holds JSON: @@locale names the language, an entry
   carries the text of its key, a key with a {placeholder} documents it
   under @key, and the missing keys of a partial language ( es, pt,
   it, de ) fall back to the French block at runtime.
   Usage: python3 tools/arb_to_l10n.py
   SPDX-License-Identifier: MIT."""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
L10N = os.path.join(HERE, '..', 'lib', 'core', 'l10n.dart')
ARBS = [os.path.join(HERE, '..', 'lib', 'core', 'l10n'),
        os.path.join(HERE, '..', 'lib', 'pdf_editor', 'l10n')]
LOCALES = ['fr', 'en', 'es', 'pt', 'it', 'de', 'zh-Hans', 'zh-Hant', 'ja']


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
    if locale in ('fr', 'en', 'es', 'pt', 'it', 'de') and (kana or han):
        sys.exit('%s: %s holds CJK inside a %s glossary'
                 % (path, key, locale))


def block(locale):
    """the glossary entries of one language, as Dart source: the app
       keys first, then the keys of the PDF editor ( lot 199 )"""
    out = ["  '%s': {" % locale]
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
    out.append('  },')
    return '\n'.join(out)


def main():
    src = open(L10N, encoding='utf-8').read()
    lines = src.split('\n')
    starts = []
    for i, l in enumerate(lines):
        m = re.match(r"\s*'([^']+)':\s*\{\s*$", l)
        if m and m.group(1) in LOCALES:
            starts.append([i, m.group(1)])
    if len(starts) != len(LOCALES):
        sys.exit('expected %d glossary blocks, found %d'
                 % (len(LOCALES), len(starts)))
    # the blocks are replaced from the last one to the first: the
    # offsets of the file stay valid while it is rewritten
    for i, locale in reversed(starts):
        end = i + 1
        while not re.match(r'\s*\},\s*$', lines[end]):
            end += 1
        lines[i:end + 1] = block(locale).split('\n')
    open(L10N, 'w', encoding='utf-8').write('\n'.join(lines))
    print('lib/core/l10n.dart regenere depuis les ARB (%d langues)' % len(LOCALES))


if __name__ == '__main__':
    main()

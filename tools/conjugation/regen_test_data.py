# Regénère test/data.json depuis tools/raw.json.
#
# Le moteur de test ( test/conj_test.dart ) charge data.json ; aucune
# commande ne le regenerait apres un gravage de raw.json : ce script
# comble le trou. Les definitions fr/en/es voyagent compressees (
# *_DEFS_B64 ) dans raw.json ; data.json les veut en texte clair.
#
# Usage : python3 tools/conjugation/regen_test_data.py [raw.json [data.json]]
# SPDX-License-Identifier : MIT
import base64
import gzip
import json
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
PR = {'fr': 'CONJ', 'en': 'EN', 'es': 'ES', 'de': 'DE', 'it': 'IT',
      'pt': 'PT', 'pl': 'PL', 'cs': 'CS', 'ro': 'RO'}


def cle(p, quoi):
    """Cle brute : CONJ_* pour le fr, sinon <LG>_* ; VSRC toujours <LG>_."""
    if p == 'CONJ':
        return ('FR_' if quoi == 'VSRC_STR' else 'CONJ_') + quoi
    return p + '_' + quoi


def main(chemin_brut, chemin_data):
    b = json.load(open(chemin_brut, encoding='utf-8'))
    out = {}
    for lg, p in PR.items():
        defs = None
        kb = cle(p, 'DEFS_B64')
        if kb in b:
            defs = gzip.decompress(
                base64.b64decode(b[kb])).decode('utf-8')
        else:
            defs = b[cle(p, 'DEFS_STR')]
        out[lg] = {
            'tpl': b[cle(p, 'TPL_STR')],
            'verbs': b[cle(p, 'VERBS_STR')],
            'defs': defs,
            'vsrc': b[cle(p, 'VSRC_STR')],
        }
    with open(chemin_data, 'w', encoding='utf-8') as f:
        json.dump(out, f, ensure_ascii=False, separators=(',', ':'))
    print('data.json regenere : %s' % chemin_data)
    for lg in PR:
        n = len(out[lg]['defs'].split('\x02'))
        print('  %s : %d entrees de defs' % (lg, n))


if __name__ == '__main__':
    main(
        sys.argv[1] if len(sys.argv) > 1 else os.path.join(ICI, '..', 'raw.json'),
        sys.argv[2] if len(sys.argv) > 2 else
        os.path.join(ICI, '..', '..', 'test', 'data.json'))

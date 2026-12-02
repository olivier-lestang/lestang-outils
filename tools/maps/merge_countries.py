#!/usr/bin/env python3
"""Merge Wikidata SPARQL rows (/tmp/wd_*_rows.json) and lipis/flag-icons
SVGs (4x3) into the frozen tools/maps/countries.json.

Sources:
- Wikidata (CC0): names, population, area, official languages,
  currencies, calling codes, for every item with a P297 ISO 3166-1
  alpha-2 code (countries and territories).
- flag-icons collection by lipis, MIT license (flags/4x3/*.svg).

Documented overrides (Wikidata gaps or aggregates, from official
sources): see OVERRIDES below.
"""

import base64
import gzip
import json
import os
from collections import defaultdict

ROWS = "/tmp/wd_%s_rows.json"
FLAGS = "/tmp/flag-icons-main/flags/4x3"
OUT = os.path.join(os.path.dirname(__file__), "countries.json")

# Items dropped: duplicate ISO holders or deleted ISO 3166-1 codes
# (East Germany, Soviet Union, Yugoslavia, Netherlands Antilles,
# "Antarctic Treaty area", secondary "Cyprus" item).
DROP_Q = {"Q644636", "Q10372207", "Q16957", "Q15180", "Q36704", "Q25227"}

# Wikidata gaps or aggregate items corrected from official sources:
# - US: English is the de facto language (federal level); Wikidata only
#   lists territory-level official languages on the US item.
# - FR: XPF/XAF currencies come from overseas collectivities; the
#   currency of France itself is the euro.
# - UY/GP/MQ: no P37 on Wikidata, official languages are known.
# - calling codes of small territories missing on Wikidata (ITU-T
#   E.164 assignments): AC +247, TA +290, AX +358, CX +61, SJ +47,
#   TF +262, CQ +44.
LANG_OVERRIDES = {
    "US": ["English (de facto)"],
    "UY": ["Spanish"],
    "GP": ["French"],
    "MQ": ["French"],
}
CUR_OVERRIDES = {
    "FR": {"EUR": "euro"},
}
PHONE_OVERRIDES = {
    "AC": ["+247"],
    "TA": ["+290"],
    "AX": ["+358"],
    "CX": ["+61"],
    "SJ": ["+47"],
    "TF": ["+262"],
    "CQ": ["+44"],
}


def pick_pop(values):
    """Latest population statement: max point-in-time date, prefer
    preferred rank among ties, else preferred rank, else max value."""
    dated = [v for v in values if v[0]]
    if dated:
        latest = max(v[0] for v in dated)
        same = [v for v in dated if v[0] == latest]
        for _, pop, rank in same:
            if rank == "PreferredRank":
                return int(float(pop))
        return int(float(max(p for _, p, _ in same)))
    for _, pop, rank in values:
        if rank == "PreferredRank":
            return int(float(pop))
    return int(float(max(p for _, p, _ in values)))


def main():
    names = [
        r for r in json.load(open(ROWS % "names"))
        if r["c"].split("/")[-1] not in DROP_Q
    ]
    pops = json.load(open(ROWS % "pops"))
    areas = json.load(open(ROWS % "areas"))
    curs = json.load(open(ROWS % "currencies"))
    langs = json.load(open(ROWS % "languages"))
    phones = json.load(open(ROWS % "phones"))

    pop_by, area_by, cur_by, lang_by, phone_by = (
        defaultdict(list) for _ in range(5)
    )
    for r in pops:
        pop_by[r["iso2"]].append(
            (r.get("date", ""), r["pop"], r["rank"].split("#")[-1])
        )
    for r in areas:
        area_by[r["iso2"]].append(float(r["area"]))
    for r in curs:
        code, label = r.get("code"), r.get("curLabel") or r.get("code")
        if code and (code, label) not in cur_by[r["iso2"]]:
            cur_by[r["iso2"]].append((code, label))
    for r in langs:
        if r["langLabel"] not in lang_by[r["iso2"]]:
            lang_by[r["iso2"]].append(r["langLabel"])
    for r in phones:
        p = r["phone"].strip()
        if p and p not in phone_by[r["iso2"]]:
            phone_by[r["iso2"]].append(p)

    out, missing_flags = [], []
    for r in sorted(names, key=lambda x: x["iso2"]):
        iso2 = r["iso2"]
        path = os.path.join(FLAGS, "%s.svg" % iso2.lower())
        flag = None
        if os.path.exists(path):
            with open(path, "rb") as f:
                flag = base64.b64encode(gzip.compress(f.read(), 9)).decode()
        else:
            missing_flags.append(iso2)
        lang = LANG_OVERRIDES.get(iso2, lang_by[iso2])
        if iso2 in CUR_OVERRIDES:
            cur = [{"code": k, "nom": v} for k, v in CUR_OVERRIDES[iso2].items()]
        else:
            cur = [{"code": k, "nom": l} for k, l in cur_by[iso2]]
        phone = PHONE_OVERRIDES.get(iso2, phone_by[iso2])
        out.append({
            "c2": iso2,
            "nom": r["label"],
            "population": pick_pop(pop_by[iso2]) if pop_by[iso2] else None,
            "langues": lang,
            "monnaies": cur,
            "superficie": round(max(area_by[iso2]), 1) if area_by[iso2] else None,
            "indicatifs": sorted(phone, key=lambda s: (len(s), s)),
            "drapeau": flag,
        })
    with open(OUT, "w") as f:
        json.dump(out, f, ensure_ascii=False, separators=(",", ":"))
    print("entries: %d, missing flags: %s" % (len(out), missing_flags))
    print("nulls - pop: %s" % [e["c2"] for e in out if not e["population"]])
    print("nulls - area: %s" % [e['c2'] for e in out if not e["superficie"]])
    print("nulls - phone: %s" % [e['c2'] for e in out if not e["indicatifs"]])
    print("size: %.2f MB" % (os.path.getsize(OUT) / 1e6))


if __name__ == "__main__":
    main()

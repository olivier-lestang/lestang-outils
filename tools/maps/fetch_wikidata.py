#!/usr/bin/env python3
"""Fetch country facts from Wikidata (CC0) via SPARQL.

Produces /tmp/wd_*.json intermediate files, merged later into
tools/maps/countries.json. Fields: English name, population, area,
official languages, currencies, calling codes. Coverage: every item
with a P297 (ISO 3166-1 alpha-2) code, i.e. countries and territories.
"""

import json
import subprocess
import urllib.parse

UA = "lestang-outils/1.0 (https://github.com/olivier-lestang/lestang-outils)"
ENDPOINT = "https://query.wikidata.org/sparql"

QUERIES = {
    # English label + ISO alpha-2
    "names": """SELECT ?c ?iso2 ?label WHERE {
  ?c wdt:P297 ?iso2 . ?c rdfs:label ?cl . FILTER(LANG(?cl) = "en") .
  ?c rdfs:label ?label .
  FILTER(LANG(?label) = 'en')
}""",
    # All population statements with point in time and rank
    "pops": """SELECT ?c ?iso2 ?pop ?date ?rank WHERE {
  ?c wdt:P297 ?iso2 . ?c rdfs:label ?cl . FILTER(LANG(?cl) = "en") .
  ?c p:P1082 ?st .
  ?st ps:P1082 ?pop .
  OPTIONAL { ?st pq:P585 ?date }
  ?st wikibase:rank ?rank .
}""",
    # Area (km2)
    "areas": """SELECT ?c ?iso2 ?area WHERE {
  ?c wdt:P297 ?iso2 . ?c rdfs:label ?cl . FILTER(LANG(?cl) = "en") .
  ?c wdt:P2046 ?area .
}""",
    # Currencies with ISO 4217 code and English label
    "currencies": """SELECT ?c ?iso2 ?code ?curLabel WHERE {
  ?c wdt:P297 ?iso2 . ?c rdfs:label ?cl . FILTER(LANG(?cl) = "en") .
  ?c wdt:P38 ?cur .
  OPTIONAL { ?cur wdt:P498 ?code }
  OPTIONAL { ?cur rdfs:label ?curLabel . FILTER(LANG(?curLabel) = 'en') }
}""",
    # Official languages
    "languages": """SELECT ?c ?iso2 ?langLabel WHERE {
  ?c wdt:P297 ?iso2 . ?c rdfs:label ?cl . FILTER(LANG(?cl) = "en") .
  ?c wdt:P37 ?lang .
  ?lang rdfs:label ?langLabel .
  FILTER(LANG(?langLabel) = 'en')
}""",
    # Telephone calling codes
    "phones": """SELECT ?c ?iso2 ?phone WHERE {
  ?c wdt:P297 ?iso2 .
  ?c wdt:P474 ?phone .
}""",
}


def run_query(name, query):
    url = ENDPOINT + "?format=json&query=" + urllib.parse.quote(query)
    out = "/tmp/wd_%s.json" % name
    subprocess.run(
        [
            "curl", "-s", "--max-time", "200", "-A", UA,
            "-H", "Accept: application/sparql-results+json",
            "-o", out, url,
        ],
        check=True,
    )
    with open(out) as f:
        data = json.load(f)
    rows = [
        {k: v["value"] for k, v in binding.items()}
        for binding in data["results"]["bindings"]
    ]
    print("%s: %d rows" % (name, len(rows)))
    return rows


def main():
    for name, query in QUERIES.items():
        rows = run_query(name, query)
        with open("/tmp/wd_%s_rows.json" % name, "w") as f:
            json.dump(rows, f)


if __name__ == "__main__":
    main()

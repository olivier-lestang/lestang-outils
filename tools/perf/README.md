# Harnais de la campagne de performance du scanner PDF

Mise en œuvre du protocole `docs/PROTOCOLE-PERF-SCANNER.md` ( v1
du 6/12/2026 ), qui fait foi. Le scanner mesuré est **exactement**
celui du repo : `scanDocInfo` + `riskOf` de
`lib/features/pdf_docinfo/domain/doc_info.dart`, dans un Isolate
dédié, build du même commit ( le SHA git et la version pubspec
sont notés dans chaque JSON ).

## Contenu

| Fichier | Rôle |
|---------|------|
| `bench.dart` | Une passe au choix ( `--corpus`, `--passe`, `--out`, `--seed` ), lots ≤ 300 s + pauses 30 s, RAM échantillonnée, JSON annexe A |
| `perf_common.dart` | Constantes du protocole, strates, manifeste, tirages déterministes |
| `run_passe.ps1` | Harnais Windows ( machine A ) : enchaîne les passes d'une machine |
| `run_passe.sh` | Harnais macOS ( machine B ) : idem |
| `corpus/make_manifest.dart` | Manifeste sha256 + strates ( `make` ), vérification de la copie ( `verify` ) |
| `corpus/ACQUISITION.md` | Acquisition bulk arXiv, pdf.js, échantillon stress, copie A → B |
| `results/` | Les JSON bruts, committables, jamais édités à la main |

Le corpus ( les PDF ) n'est **jamais** committé ; le manifeste
`corpus/manifest.json` l'est.

## Commandes ( depuis la racine du repo )

```
# une passe unique ( annexe B )
dart run tools/perf/bench.dart --corpus tools/perf/corpus --passe P2 --out tools/perf/results/A-ryzen_P2.json --machine A-ryzen

# percentiles ( même seed partout )
dart run tools/perf/bench.dart --corpus tools/perf/corpus --passe P3 --seed 20261206 --out tools/perf/results/B-neo_P3.json --machine B-neo

# harnais d'enchaînement par machine
.\tools\perf\run_passe.ps1 -Machine A-ryzen -Model "Bureau Ryzen 7 9800X3D" -RamGb 64 -Phase J1   # J1 sur A
./tools/perf/run_passe.sh --machine B-neo --model "MacBook Neo ( A18 Pro )" --ram 8 --phase J2    # J2 sur B
.\tools\perf\run_passe.ps1 -Machine A-ryzen -Phase J3   # J3 : P5, APRÈS un redémarrage
```

Options du bench : `--machine`, `--model`, `--ram` ( Go ),
`--vm` ( note consignée si la passe tourne en VM ARM64, tolérée ;
x86 émulée interdite ), `--repo` ( défaut `.` ), `--seed` ( défaut
20261206, partagé par toutes les machines ).

## Déroulé ( protocole, section 8 )

| Jour | Machine | Quoi |
|------|---------|------|
| J0 | A | Acquisition bulk + `make_manifest --mode make` + verify, copie bit à bit vers B + verify ( `ACQUISITION.md` ) |
| J1 | A | `run_passe -Phase J1` = P0, P1, P2, P3, P4 |
| J2 | B | `run_passe --phase J2` = P0, P1, P2, P3, P4 |
| J3 | A puis B | `run_passe -Phase J3` = P5, après redémarrage de la machine |
| J4 | — | Consolidation, tableau A/B/R, `docs/PERFORMANCE.md` |

## Les passes et leur JSON

Un JSON par ( machine, passe ) : `<machine>_<passe>.json`, schéma
de l'annexe A du protocole, plus les champs complémentaires
documentés ici. Les résultats ne sont jamais édités à la main.

- **P0** Traversée : `files`, `bytes`, débit. Le chronométré est
  le parcours + les `stat` de taille. `percentiles_us` et
  `verdicts` sont `null`.
- **P1** Lecture séquentielle : tous les octets lus, sans scan.
  `by_stratum_us` = lecture médiane par strate.
- **P2** Scan complet : préparation ( lecture + flux gonflés +
  latin1, le texte du worker de l'app ) puis `scanDocInfo` +
  `riskOf` chronométrés seuls dans `percentiles_us` /
  `by_stratum_us` ( comparables à la campagne Xeon ). Pour chaque
  alerte, la position des marqueurs ( structurelle ou dans un flux
  compressé, logique du classificateur pdf.js v2 ) :
  `noise_alerts`, `noise_by_stratum`, `files_with_stream_noise`
  ( les fichiers que R2 rendrait silencieux ). `duration_s` inclut
  la préparation et la classification ( hors pauses et échauffement ).
- **P3** Percentiles : 10 000 fichiers tirés du manifeste, tirage
  **fixe** ( `--seed` partagé ), stratifié S1-S5 ( proportionnel,
  plancher 100 par strate non vide ). `percentiles_by_stratum_us`
  donne p50/p95/p99 par strate.
- **P4** Stress : un fichier par lot ( pause 30 s incluse ), chrono
  individuel + RAM pointe par fichier dans `stress_files`
  ( `peak_rss_mb`, `rss_to_bytes` : attendu 10-12x sans R7 ).
- **P5** Répétition : **trois P2 dans la même invocation** ( run 1
  « cold » juste après le redémarrage, runs 2-3 chauds enchaînés ;
  pas d'échauffement général, il effacerait le froid ). Top niveau
  agrégé, détail par run dans `runs`, `drift_pct` = dérive de débit
  run 1 → run 3 ( signal de throttling B / cache A ).
- **P2b** Optionnelle : re-scan **structurel** du même corpus ( le
  squelette : le texte du fichier moins le contenu des flux, le
  texte que R2 scannerait ), via le même `scanDocInfo`. Mesure
  l'accélération et la RAM de R2 ; la différence de verdicts
  P2 → P2b est le bruit que R2 supprime.

Champs complémentaires du JSON : `seed` ( P3 ), `warmup_s`
( 120 s rejetées, 0 pour P5 ), `wall_s` ( invocation complète ),
`scan_s` / `prepare_s`, `strata` ( effectifs), `lots`, `errors` /
`error_files`, `rss_base_mb`, `harness`.

## Conventions de mesure

- MB = 10^6 octets partout ( RAM incluse, cohérent avec
  l'arithmétique de l'annexe A ) ; strates en bornes 1024.
- Lots fermés à 240 s pour rester sous la borne de 300 s même
  avec le dépassement du dernier fichier ; jamais interrompus.
- RAM : `ProcessInfo.currentRss` échantillonné toutes les 100 ms
  dans l'isolate principal pendant les passes mesurées.
- Le tirage P3 et l'échantillon de vérification sont
  déterministes : sha256( `<seed>:<relpath>` ), tri stable, même
  manifeste + même seed = même tirage sur A et B.

## Pièges ( protocole, section 9 )

Corpus sur SSD local, sync cloud coupée, antivirus exclu, machine
au repos, le « froid » de P5 suit un vrai redémarrage, jamais de
mesure du rendu ( le bench appelle `scanDocInfo` directement ).

# Protocole de campagne de performance du scanner PDF

Version 1 du 6/12/2026. Campagne sur corpus réel (~100 000 PDF) et
machines réelles, pour valider les conclusions extrapolées de la
campagne serveur déjà menée ( Xeon 6985P, 213 000 fichiers x 3 passes ).

## 1. Objet et périmètre

Mesurer sur machines réelles ce que les simulations serveur n'ont pu
qu'extrapoler :

- ( a ) le coût réel des gros fichiers ( temps + RAM pointe ),
  base de la recommandation R7 ( plafond de scan ) ;
- ( b ) l'effet du scan structurel R2 ( à comparer passe à passe si
  R2 est implémenté à temps ) ;
- ( c ) le comportement d'une machine fanless ( MacBook Neo ) :
  le throttling ne se neutralise pas, il se mesure et fait partie
  du résultat, car c'est exactement le profil des machines modestes
  que l'app vise.

Dans le périmètre : `scanDocInfo` + `riskOf` + `_infoField`
( `lib/features/pdf_docinfo/domain/doc_info.dart` ), build release.

Hors périmètre : le rendu pdfium ( le GPU n'intervient jamais dans
`scanDocInfo`, le scanner est 100 % CPU : sous-chaînes + zlib ),
l'ouverture de session, l'IO de la vue.

## 2. Machines de test

| Id | Machine | Rôle | Durée mesures attendue |
|----|---------|------|-----------------------|
| A | Bureau Ryzen 7 9800X3D, Windows | Référence haute + acquisition du corpus | 1 à 2 h |
| B | MacBook Neo ( A18 Pro, fanless ), macOS | Machine modeste réaliste, throttling inclus | 2 à 3 h |
| R | Serveur Xeon 6985P 2 vCPU | Référence déjà mesurée ( aucun nouveau run requis ) | 0 |

L'acquisition du corpus ( quelques heures à une nuit ) est dominante
et se fait sur A uniquement ; B reçoit une copie bit à bit.

Règles matérielles :

- Natif en priorité. Si VM indispensable : ARM64 uniquement
  ( Parallels, VMware, UTM virtualisation ), pénalité attendue
  5-15 %, à consigner dans le JSON. Une VM x86 émulée ( UTM QEMU )
  est interdite : 5-20x plus lente, résultats non exploitables.
- Chaque machine : alimentation branchée, mode performance,
  applications fermées, dossier corpus exclu de l'antivirus et de
  toute synchronisation cloud, aucune tâche planifiée pendant les
  passes.
- Sur B ( 8 Go de RAM unifiée partagée avec le GPU ) : fermer tout
  le reste ; la passe P4 doit être surveillée ( voir 4 ).

## 3. Corpus

- Cible : 100 000 PDF réels, dominante arXiv ( PDF générés LaTeX,
  ~1 Mo médian, métadonnées propres ), complétés par :
  - les 679 PDF pdf.js déjà étalonnés ( recalage avec les mesures
    existantes, dont le taux de bruit binaire 25,4 % ) ;
  - un échantillon stress dédié de 10 à 20 fichiers de 30 à 100 Mo
    ( PDF sains : images, cartes, plans ).
- Acquisition : accès bulk arXiv ( S3 requester-pays ou torrent ),
  jamais de moissonnage HTTP fichier par fichier. Stockage final
  sur SSD local des deux machines, jamais un dossier réseau ni
  cloud ( OneDrive, Drive : interdits, ils faussent l'IO et peuvent
  re-télécharger des fichiers en pleine passe ).
- Manifeste `tools/perf/corpus/manifest.json` : pour chaque fichier
  `{ "relpath": ..., "bytes": ..., "sha256": ... }`. Le manifeste fait
  foi pour les strates et l'échantillonnage ; il est vérifié une fois
  par machine ( sha256 sur un échantillon aléatoire de 1 000 fichiers
  + total des tailles ).
- Strates de taille : S1 < 10 Ko, S2 10-100 Ko, S3 100 Ko-1 Mo,
  S4 1-10 Mo, S5 > 10 Mo. L'échantillon stress vit hors manifeste
  général.
- Le corpus n'est jamais committé ; seuls les scripts, le manifeste
  et les résultats le sont.

## 4. Les passes

| Passe | Contenu | A ( 9800X3D ) | B ( Neo ) |
|-------|---------|---------------|-----------|
| P0 | Traversée : lister les 100 000 fichiers | 1-2 min | 1-2 min |
| P1 | Lecture séquentielle de tous les octets, sans scan | < 1 min | 1-2 min |
| P2 | Scan complet : `scanDocInfo` + `riskOf` sur 100 000 fichiers, verdicts comptés | 5-10 min | 10-20 min |
| P3 | Percentiles : 10 000 fichiers tirés du manifeste ( tirage fixe, seed consigné, stratifié S1-S5 ), chrono individuel | 2-5 min | 5-10 min |
| P4 | Stress : 10-20 fichiers de 30 à 100 Mo, chrono + RAM pointe | 5 min | 10 min |
| P5 | Répétition : 3 x P2 ( 1 à froid, 2 à chaud ) | 20-30 min | 40-60 min |
| P2b | Optionnelle, si R2 implémenté : re-scan structurel du même corpus | 5-10 min | 10-20 min |

Ordre obligatoire : P0, P1, P2, P3, P4, puis P5. La passe P2b peut
s'intercaler après P5.

Points précis :

- P3 : le tirage est fait une fois ( seed fixe dans le script ) et
  réutilisé tel quel sur toutes les machines, sinon les percentiles
  ne sont pas comparables.
- P4 : sans R7, la RAM pointe attendue est de 10-12x la taille du
  fichier ( la campagne serveur a mesuré 333-364 Mo pour un PDF de
  30 Mo ) ; avec le plafond R7 ( 8 Mo de scan ), elle doit rester
  quasi constante. Les deux configurations sont mesurées si R7
  existe derrière un flag.
- P5 : la passe « à froid » suit un redémarrage de la machine ( ou
  au minimum la purge des caches disque ) ; les passes chaudes
  enchaînent. La dérive de débit entre passes est le signal de
  throttling ( B ) ou de cache ( A ).

## 5. Harnais et règles de mesure

- Le harnais est en Dart pur ( le CLI `dart` livré avec Flutter ),
  donc exécutable sur A et B sans dépendance. Commandes à lancer
  toi-même, dans un terminal, machine au repos.
- Lots de 300 s maximum, pause de 30 s entre lots. Un lot n'est
  jamais interrompu ; la pause laisse la machine retomber en
  température sans masquer la dérive ( c'est la dérive qu'on mesure
  en P5, pas la pause qui la cache ).
- Build release du même commit sur toutes les machines ; le SHA
  git et la version pubspec sont notés dans chaque JSON.
- Chrono haute résolution ( `Stopwatch` ), microsecondes, passe
  d'échauffement de 2 min rejetée des résultats.
- Scan monocœur dans un `Isolate` dédié : la campagne serveur a
  mesuré CPU/wall = 1,00, l'Isolate est la traduction applicative
  ( le fil UI ne doit jamais scanner ).
- RAM pointe : `ProcessInfo.currentRss` échantillonné toutes les
  100 ms pendant les passes ( P4 surtout ).
- Résultats : un JSON par ( machine, passe ) dans
  `tools/perf/results/`, schéma de l'annexe A, jamais édités à
  la main. Les fichiers résultats sont committables.

## 6. Métriques collectées

- Débit global : fichiers/s et Mo/s, par passe.
- Percentiles individuels ( P3 ) : p50, p95, p99 en microsecondes,
  globaux et par strate S1-S5.
- Par taille ( P2 ) : temps médian par strate, pour comparaison
  avec la référence serveur ( < 1 Ko : 15 µs, 1-10 Ko : 22 µs,
  10-100 Ko : 199 µs, >= 100 Ko : 336 µs, ~2,6 ms/Mo brut,
  ~6 ms/Mo Flate ).
- RAM : pointe `currentRss` par passe ; en P4, par taille de
  fichier ( ratio RAM/taille, attendu 10-12x sans R7 ).
- Verdicts : comptes `none` / `low` / `high` sur 100 000 fichiers,
  et pour chaque alerte la position du marqueur : structurelle ou
  dans un flux compressé ( même logique que le classificateur du
  corpus pdf.js v2 ). Le taux de bruit binaire par strate est le
  chiffre clé du dossier R2.
- Dérive P5 : débit passe 1 vs passe 3, en %.

## 7. Critères d'acceptation ( provisoires, à figer après la première P2 sur A )

- p95 < 500 µs pour les fichiers < 1 Mo, sur B comme sur A.
- Fichier de 30 Mo : < 300 ms en brut sur B ; la campagne serveur
  donne 80 ms sur Xeon pour ce cas ( B a un monocœur comparable,
  le throttling doit être absorbé dans la marge ).
- Scan d'un 100 Mo : jamais plus de 1 Go de RAM allouée ( au-delà,
  R7 devient obligatoire avant tout autre travail ).
- Dérive P5 sur B < 30 % ; au-delà, le throttling est documenté
  comme contrainte de la machine cible plutôt que comme échec.
- Verdicts : le taux d'alertes du corpus arXiv doit être faible
  ( documents sains ) ; toute alerte sur un fichier sain de plus de
  10 Mo est comptée pour le dossier R2.

## 8. Déroulé

- J0 ( A ) : acquisition bulk + manifeste + vérification sha256.
  Copie du corpus vers B ( disque externe ), re-vérification.
- J1 ( A ) : P0 à P4.
- J2 ( B ) : P0 à P4.
- J3 ( A puis B ) : P5 ( redémarrage entre les machines ).
- J4 : consolidation : tableau comparatif A / B / R, mise à jour
  de `docs/PERFORMANCE.md` et du rapport de simulation.

## 9. Pièges connus ( leçons des campagnes précédentes )

- Mesurer « à froid » a un sens : la première lecture après copie
  traverse un cache disque chaud et flatte le débit. La passe
  froid de P5 suit un redémarrage.
- Un dossier réseau ou cloud fausse tout : corpus sur SSD local,
  synchronisation coupée.
- Un antivirus en pleine passe fait tomber le débit de 10x :
  exclure le dossier corpus.
- Ne pas mesurer le rendu : ouvrir les PDF dans l'app n'est pas une
  mesure du scanner ; le bench appelle `scanDocInfo` directement.
- Les strates du manifeste font foi ; ne jamais recompter au vol.
- Sur B, la fermeture de toutes les autres applications fait partie
  du protocole : 8 Go partagés avec le GPU, la P4 d'un 100 Mo
  mobilise ~1 Go sans R7.

## 10. Livrables

- `tools/perf/bench.dart` : une passe au choix
  ( `--corpus`, `--passe P0|P1|P2|P3|P4|P2b`, `--out` ), lots
  bornés, JSON conforme à l'annexe A.
- `tools/perf/run_passe.*` : harnas shell par machine ( enchaînement
  des passes avec pauses ).
- `tools/perf/corpus/` : manifeste + documentation d'acquisition
  bulk arXiv ; le corpus lui-même n'est pas committé.
- `tools/perf/results/` : JSON bruts committés.
- Mise à jour finale de `docs/PERFORMANCE.md` et du rapport.

## Annexe A : schéma JSON d'un résultat

```json
{
  "machine": {
    "id": "B-neo",
    "model": "MacBook Neo ( A18 Pro )",
    "os": "macOS",
    "ram_gb": 8,
    "vm": null,
    "build": "1.7.25+214",
    "commit": "658a3c40"
  },
  "passe": "P2",
  "files": 100000,
  "bytes": 58000000000,
  "duration_s": 640,
  "throughput_fs": 156.2,
  "throughput_mbs": 90.6,
  "percentiles_us": { "p50": 21, "p95": 240, "p99": 310 },
  "by_stratum_us": { "S1": 15, "S2": 24, "S3": 190, "S4": 330, "S5": 900 },
  "peak_rss_mb": 310,
  "verdicts": { "none": 81234, "low": 12000, "high": 6766 },
  "noise_alerts": { "structural": 410, "in_streams": 15200 }
}
```

## Annexe B : commandes de référence ( A et B, depuis la racine du repo )

```
# une passe unique
dart run tools/perf/bench.dart --corpus tools/perf/corpus --passe P2 --out tools/perf/results/B-neo_P2.json

# percentiles ( même seed partout )
dart run tools/perf/bench.dart --corpus tools/perf/corpus --passe P3 --seed 20261206 --out tools/perf/results/B-neo_P3.json

# build autonome ( optionnel, mesure sans le CLI dans le dos )
dart compile exe tools/perf/bench.dart -o tools/perf/bench
```

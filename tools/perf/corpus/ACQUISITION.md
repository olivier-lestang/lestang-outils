# Acquisition du corpus de la campagne

Document d'acquisition du corpus de la campagne de performance du
scanner PDF ( protocole : `docs/PROTOCOLE-PERF-SCANNER.md`,
section 3 ). Le corpus n'est **jamais committé** ; seuls le
manifeste ( `manifest.json`, `manifest-summary.json` ), les
scripts et les résultats le sont.

## Arborescence attendue

```
tools/perf/corpus/
  manifest.json            committé ( la seule vérité de la campagne )
  manifest-summary.json    committé ( fichiers, octets, strates )
  pdfs/arxiv/...           ~100 000 PDF arXiv ( jamais committés )
  pdfs/pdfjs/...           les 679 PDF pdf.js ( jamais committés )
  stress/                  10 à 20 PDF de 30 à 100 Mo ( hors manifeste )
```

Règles générales ( protocole, sections 3 et 9 ) :

- SSD **local** des deux machines, jamais un dossier réseau ni
  cloud ( OneDrive, Drive : interdits, ils re-téléchargent des
  fichiers en pleine passe ) ;
- acquisition **bulk uniquement**, jamais de moissonnage HTTP
  fichier par fichier ;
- dossier du corpus exclu de l'antivirus ;
- la copie de A vers B est **bit à bit** ( disque externe ), puis
  re-vérifiée sur B.

## 1. La dominante arXiv ( ~100 000 PDF )

Le PDF arXiv est exactement le profil visé : généré LaTeX,
~1 Mo médian, métadonnées propres, documents sains. Accès bulk
officiel, requester pays ( le téléchargeur paie la bande
passante, environ 0,09 $/Go + les requêtes ; ~100-150 Go
d'échantillon ≈ 10-15 $ ) :

- bucket S3 `arxiv`, PDF groupés en `.tar` de ~500 Mo :
  `s3://arxiv/pdf/arXiv_pdf_<yymm>_<seq>.tar` ;
- la liste complète des tar avec dates et sommes de contrôle :
  `s3://arxiv/pdf/arXiv_pdf_manifest.xml` ;
- région us-east-1, AWS CLI :
  ```
  aws s3 cp s3://arxiv/pdf/arXiv_pdf_manifest.xml . --request-payer requester
  aws s3 cp s3://arxiv/pdf/arXiv_pdf_2301_001.tar . --request-payer requester
  ```
  ( `s3cmd get --continue` fonctionne aussi ).

Méthode d'échantillonnage recommandée :

1. lire le manifeste des tar, retenir des mois **échantillonnés
   sur toute l'histoire** ( par exemple un mois par an ou par
   trimestre, de 0001 à l'année courante ) pour diversifier
   producteurs et tailles ;
2. télécharger les tar choisis ( quelques centaines de Go au
   total, à mener de nuit sur A ), vérifier les md5 des tar ;
3. extraire ( `tar -xf` ) et déplacer les PDF vers
   `pdfs/arxiv/<yymm>/` ;
4. viser ~100 000 fichiers avec de la présence dans les strates
   S1 à S4 ( S5 > 10 Mo est rare sur arXiv et vient surtout de
   l'échantillon stress ).

Alternative sans compte AWS : les torrents « arXiv PDF »
d'Academic Torrents ( dumps mensuels ), même arborescence
finale ; l'essentiel reste l'accès bulk, jamais HTTP un par un.
Licence arXiv : redistribution interdite, corpus local au repo,
c'est exactement notre usage ; le manifeste committé ne contient
que chemins, tailles et sha256.

## 2. Les 679 PDF pdf.js ( recalage )

Ils étalonnent la campagne avec les mesures existantes ( taux de
bruit binaire 25,4 % des alertes ). C'est un `git clone`, pas un
téléchargement fichier par fichier :

```
git clone --depth 1 https://github.com/mozilla/pdf.js.git
xcopy /s pdf.js\test\pdfs\*.pdf tools\perf\corpus\pdfs\pdfjs\    ( Windows )
rsync -a pdf.js/test/pdfs/ tools/perf/corpus/pdfs/pdfjs/         ( macOS )
```

Ne garder que les `*.pdf` ( les fichiers auxiliaires ne font pas
partie du corpus ).

## 3. L'échantillon stress ( hors manifeste )

10 à 20 PDF **sains** de 30 à 100 Mo dans `stress/` : cartes,
plans, rapports très illustrés, sources institutionnelles
libres. Ils servent la passe P4 ( temps + RAM pointe, le dossier
R7 ). Critères :

- aucun `/Encrypt` réel ( un fichier vraiment chiffré fausserait
  la lecture « gros fichier sain » ) ;
- préférez du contenu réel ( images, cartes ) : c'est le
  vecteur des collisions binaires `/JS`, `/AA` mesurées par la
  campagne serveur ;
- vérifiez-les au scan après le premier manifeste : verdict
  attendu majoritairement `none`, toute alerte sur un fichier
  sain de plus de 10 Mo alimente le dossier R2.

## 4. Le manifeste ( J0, machine A )

Depuis la racine du repo :

```
dart run tools/perf/corpus/make_manifest.dart --corpus tools/perf/corpus --mode make
```

- parcours de `pdfs/`, sha256 de chaque fichier, tri par
  relpath, strates S1-S5 ;
- écrit `manifest.json` ( committé ) et `manifest-summary.json`
  ( committé ) ;
- le dossier `stress/` est volontairement hors manifeste (
  section 3 du protocole ).

## 5. Copie vers B et vérification ( une fois par machine )

Copie bit à bit par disque externe ( `robocopy /MIR` de Windows
vers le disque, puis copie vers le SSD de B ; ou `rsync -a` ),
puis **sur chaque machine** :

```
dart run tools/perf/corpus/make_manifest.dart --corpus tools/perf/corpus --mode verify --sample 1000
```

- existence + taille de **tous** les fichiers ;
- sha256 sur l'échantillon tiré au sort ( seed partagé ) ;
- total des tailles contre le manifeste ;
- échec ≠ 0 : la copie est à reprendre, on ne lance jamais les
  passes sur un corpus non vérifié.

## 6. Checklist J0

- [ ] SSD local choisi, hors OneDrive/Drive, exclus de
      l'antivirus ;
- [ ] ~100 000 arXiv dans `pdfs/arxiv/` ;
- [ ] 679 pdf.js dans `pdfs/pdfjs/` ;
- [ ] 10 à 20 stress de 30-100 Mo dans `stress/` ;
- [ ] `make_manifest.dart --mode make` exécuté, manifeste
      committé ;
- [ ] `--mode verify` OK sur A ;
- [ ] copie bit à bit vers B, `--mode verify` OK sur B ;
- [ ] les deux machines prêtent à J1/J2 ( protocole, section 8 ).

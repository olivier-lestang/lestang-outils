# Lestang Outils

Traduction française du README principal ; la version de référence
est [`README.md`](README.md).

Application multiplateforme (Windows, macOS, Linux, iOS, Android)
issue du projet web Vibetab, en deux identités.

**La boîte à outils** : conjugaisons en neuf langues (fr, en, es, de,
it, pt, pl, cs, ro ; les formes sont calculées sur l'appareil par des
moteurs portés du web ou écrits pour l'app), vocabulaire du chinois
HSK du standard 2021 (10 969 mots, pinyin, radicaux, traductions
française et anglaise, voix de l'appareil, ordre des traits), cartes
géographiques (France, Union européenne, Monde, avec jour/nuit et
cadrages outre-mer), météo multi-sources (open-meteo, Meteo-France,
wttr, met.no, IPMA, JMA, NWS, BOM, HKO), recherche web paramétrable
(47 moteurs), générateur de QR (lien, texte, téléphone, e-mail,
SMS, WhatsApp, adresse ; export JPEG, PNG, SVG), compresseur de PDF,
générateur de mot de passe (100 % local), raccourcis web, réglages
(langue, thème, ordre des cartes, sauvegarde).

**L'éditeur PDF** : un logiciel à part entière, avec ruban, onglets
de documents et rail de panneaux. Ouverture de plusieurs documents
avec refus honnête et mot de passe là où il s'applique, verrou de
session deny-write tenu à l'ouverture (les autres logiciels lisent
le fichier, n'y écrivent jamais), badge et sonde de lecture seule,
annotation ISO 32000-1 (texte, rectangles, ellipses, lignes,
surlignage, encre, polygones, tampons, caviardage) avec undo/redo,
opérations de pages, exports (PDF compressé, PDF/A, série JPEG),
impression avec choix des pages, recherche, signets et OCR embarqué
sans clé ni réseau. Le détail :
[`docs/PDF-EDITOR.md`](docs/PDF-EDITOR.md).

Les données vivent dans des bases SQLite embarquées par domaine, sous
`assets/db/` : `conjugation_xx.db` (une par langue de conjugaison),
`geo.db` (cartes et pays) et `hsk.db` (chinois), chacune recopiée
au premier usage dans le dossier de l'application. L'interface parle
dix-sept langues (fr, en, es, pt, it, de, el, zh-Hans, zh-Hant, ja,
pl, cs, nl, da, nb, sv, fi), régénérée depuis les fichiers ARB de
`lib/core/l10n/` et de `lib/pdf_editor_v2/l10n/` vers
`lib/core/l10n_gen/`.

## Construire et lancer

```bash
flutter pub get
flutter run -d windows    # ou -d macos / -d linux / -d ios / -d android
flutter build apk --release          # Android
flutter build windows --release      # Windows, etc.
```

Sur Windows, le module sécurisé des mots de passe (
flutter_secure_storage, lot 152) demande le composant ATL de Visual
Studio : Installeur Visual Studio, Modifier, Composants individuels,
cocher C++ ATL for latest v143 build tools (x86 & x64), puis flutter
clean et le build repart. Sans ce composant, la compilation s'arrête
sur atlstr.h introuvable.

L'OCR embarqué a besoin de `onnxruntime.dll` : elle vit à la racine du
dépôt pour les tests, à côté de l'exe pour les runs de l'app ; la
variable d'environnement OCR_ORT_LIB force son chemin complet.

Les tests (111 fichiers, 757 tests au moment de cette réorganisation
du README : moteurs de conjugaison, données, ruban, marques, OCR,
verrous, préférences, icônes) :

```bash
flutter test
```

Sur Android, les boîtes de dialogue « enregistrer sous » n'existent
pas : le PDF compressé et l'export des préférences passent par la
feuille de partage du système (Enregistrer dans Téléchargements,
Drive, e-mail… via `share_plus`). Sur bureau, la boîte de dialogue
native est utilisée (`file_selector`).

## Architecture

- `lib/main.dart` : le point d'entrée des deux fenêtres (boîte à
  outils et éditeur, deux process sur le bureau).
- `lib/core/` : les fondations, bases SQLite recopiées des assets au
  premier usage (database.dart), union des préférences entre les
  deux fenêtres (prefs_union.dart : le fichier du disque reste la
  seule vérité), glossaire et l10n (l10n.dart + l10n_gen/),
  mémoire et workers, écriture atomique (backup.dart), fenêtre et
  mono-instance.
- `lib/features/conjugation/` : l'écran et les moteurs de
  conjugaison (portages Dart fidèles des moteurs du web pour
  fr/en/es/de/it/pt, moteurs `Pl`/`Cs`/`Ro` écrits pour l'app) ; la
  base ne stocke que les chaînes brutes, toutes les formes sont
  calculées sur l'appareil.
- `lib/features/chinese/` : le HSK (données, tracé des traits,
  prononciation).
- `lib/features/maps/` : cartes géographiques en `CustomPaint`
  (zoom et déplacement), deux palettes clair/sombre fidèles au web.
- `lib/features/tools/` : météo (Open-Meteo, sans clé), mot de
  passe, QR, raccourcis, recherche web, compresseur de PDF,
  réglages, informations machine, licences.
- `lib/features/pdf_default/`, `pdf_docinfo/`, `pdf_reading/`,
  `pdf_signature/`, `taskbar/`, `app_integrity/`, `diagnostics/` :
  lecteur PDF par défaut sous Windows, informations de document,
  lecture (liens, historique), vérification de signatures (X509,
  CMS), menu de la barre des taches, intégrité de l'app,
  diagnostics.
- `lib/pdf_editor_v2/` : l'éditeur complet (voir
  [`docs/PDF-EDITOR.md`](docs/PDF-EDITOR.md)) : l'écran et ses
  deux parts, `ui/` (shell, titlebar, ruban, onglets, rail,
  visionneuse, barre d'état), `model/`, `io/`, `ocr/`, `l10n/`.
- `lib/pdf_format/` : l'écriture des annotations ISO 32000-1, les
  polices embarquées et leurs licences, le tampon des marques.
- `lib/render_worker/` : pdfium en processus confiné : protocole,
  pool de shards, politique de respawn, cache de tuiles LRU budgété.
- `lib/views/` : les widgets partagés (cartes, panneaux, barres).

## Contenu de la base

Les données vivent dans onze bases par domaine sous `assets/db/` :
`conjugation_xx.db` (une par langue, table `payload` lue par
l'application + tables normalisées de l'atelier pour cette langue),
`geo.db` (tables `features`, `places`, `countries`) et `hsk.db`
(`hsk_words`, `hsk_french`, `hsk_strokes`).

- Conjugaison : en 19 070, it 12 429, pl 9 064, ro 6 970, fr 8 535,
  es 8 957, pt 6 084, de 4 220, cs 4 143 verbes ; aucun doublon ;
  chaque verbe a une définition (le détail par langue, les sources
  et les licences :
  [`docs/CONJUGATION.md`](docs/CONJUGATION.md)).
- France : 160 départements, 2 461 autoroutes, 2 884 nationales,
  50 984 départementales, 54 fleuves, LGV, 178 villes des transports,
  103 tronçons parisiens.
- Union : 322 contours membres, ZEE, 17 routes européennes, LGV,
  capitales et villes.
- Monde : 3 992 frontières (précision 1:10M), grandes villes.

## Documentation

- [`docs/DATA.md`](docs/DATA.md) : reconstruire les bases,
  l'atelier SQL des conjugaisons ; le trajet de chaque source à
  chaque table : [`tools/data_flow.md`](tools/data_flow.md).
- [`docs/CONJUGATION.md`](docs/CONJUGATION.md) : le procédé langue
  par langue, les dictionnaires du domaine public, les lots de
  traduction des gloses, les licences des données.
- [`docs/PDF-EDITOR.md`](docs/PDF-EDITOR.md) : l'éditeur PDF, son
  architecture et ses garanties.
- [`docs/LOTS-CHANGELOG.md`](docs/LOTS-CHANGELOG.md) : le journal
  des lots 261 à 292.
- [`docs/PERFORMANCE.md`](docs/PERFORMANCE.md) : comment l'app
  garde sa mémoire et ses trames légères.
- [`CHARTE-GRAPHIQUE.md`](CHARTE-GRAPHIQUE.md) : l'échelle
  typographique et les couleurs de l'interface.

## Licences

Code de l'application et moteurs de conjugaison (portages Dart des
moteurs du projet web pour fr/en/es/de/it/pt, moteurs `Pl`/`Cs`
écrits pour l'app) : MIT (`LICENSE`). Les données de conjugaison
mélangent le Wiktionary (CC BY-SA), des dictionnaires du domaine
public (Académie, Littré, Webster, RAE, Sanders, Petrocchi,
Figueiredo, Słownik warszawski, Dictionarul Academiei) et le travail
maison : le détail langue par langue vit dans
[`docs/CONJUGATION.md`](docs/CONJUGATION.md).

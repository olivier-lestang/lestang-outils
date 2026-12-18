# La sonde OCR ( lot 476 )

Mesure d'une page sans ouvrir l'éditeur, sans clic et sans choisir un
document dans une boîte de dialogue. La sonde rend la page, la donne aux
vrais modèles d'un worker confiné, lit la couche texte du PDF et écrit
une ligne de JSONL par couple ( page, plafond de détection ), avec le
verdict de chaque mot de la couche : `read`, `missed`, `empty`, `merged`,
`misread`, et les mots lus sans couche (`spurious`).

| Fichier | Rôle |
|---|---|
| `run.ps1` | Le harnais Windows : build debug, sonde, résumé des familles |
| `collect_wer.ps1` | Les événements WER, dumps et entrées de symbolisation après un abort |
| `capture_hang.ps1` | Un mini-dump natif du worker OCR confiné pendant un blocage, sans le tuer |
| `capture_hang_native.cs` | Les appels de dump, compilés avant le début de la surveillance |
| `../../lib/pdf_editor/ocr/ocr_probe.dart` | La sonde elle-même ( mode de boot, environnement ) |
| `../../lib/pdf_editor/ocr/ocr_diag.dart` | Le classifieur pur et le schéma du JSONL |
| `../../docs/paddleocr/DOCTRINE.md` | La doctrine Paddle suivie par le détecteur et le lecteur |

## Commande

Depuis la racine du dépôt :

```
.\tools\ocr_diag\run.ps1 -Doc "$HOME\Downloads\facture.pdf"
```

Plusieurs documents dans la même mesure, et donc dans le même rapport :

```
.\tools\ocr_diag\run.ps1 -Doc "facture.pdf", "contrat.pdf" -Pages 1
```

Options : `-Pages "1,2"`, `-Caps "1568,4000"` ( défaut : nos tuiles et le
`max_side_limit` du yml ), `-Dpi 0` ( défaut : la politique du lot 479 ),
`-Pack <id>`, `-Out <fichier>`, `-NoBuild` ( réutilise l'exe déjà
construit ), `-TraceRec` ( marqueurs sans hash ) et `-TraceRecHash` ( marqueurs
et hash, second opt-in du lot 486 ).

`-Dpi 0` n'est pas « pas de dpi » : c'est la politique de
`ocr_raster.dart`, celle de la marche de l'écran depuis le lot 479. Elle
part de 300 dpi et applique les deux budgets de la référence, le côté
court jamais sous 736 pixels ( `text_det_limit_side_len` ) et le côté
long jamais au-delà de 4000 ( `text_det_max_side_limit` ). Une A4 reste
donc à 300 dpi, une étiquette est agrandie, un A0 est ramené à 2830 ×
4000. `-Dpi 300` fige l'ancien comportement, `-Dpi 150` et `-Dpi 600`
pincent la résolution et disent ce que la finesse achète.

Les deux listes s'écrivent avec ou sans guillemets, `-Caps 1568,2496` et
`-Caps "1568,2496"` reviennent au même : PowerShell lit la première forme
comme un tableau de deux chaînes, le script le rejoint en une seule liste.
Le 18/12 au soir, `-Caps 1568,2496` sans guillemets a fait tomber le
harnais sur `Impossible de convertir la valeur en type System.String`
( `-Pages 1,2` aurait fait pareil ), d'où les deux paramètres en
`[string[]]`.

La sonde ajoute ses lignes, elle ne remet jamais le rapport à zéro : le
script efface le fichier une seule fois, avant son premier document. Le
premier essai du 18/12 a perdu la facture parce que le second lancement
écrasait le rapport du premier.

Le rapport atterrit dans `build\windows\x64\runner\Debug\ocr-probe.jsonl`,
à côté de `design-debug.log`. Les clés d'une ligne : `doc`, `page`,
`cap`, `note`, `pxPerPt`, `size`, `millis`, `boxes`, `tokens`,
`layerTokens`, `score`, `counts`, `spurious`, `floor`, `below`, `words`,
`layer`, `hits`.

`below` compte les boîtes que notre plancher de confiance ( `floor`,
0.5 ) écarte et que Paddle garderait : `text_rec_score_thresh` vaut 0.0
dans sa référence. C'est le seul écart du lecteur, et il se lit là.

## Lecture

- `missed` majoritaire : la détection, donc le plafond (`-Caps`) avant
  toute autre idée.
- `empty` majoritaire : la reconnaissance, donc le plancher de confiance
  et le prétraitement du cadre.
- `merged` majoritaire : le découpage des bandes et l'ordre de lecture.
- `misread` majoritaire sur des mots qui ne portent aucune lettre ( un
  euro seul, un tiret, un guillemet ) : c'est la comparaison qui parle,
  pas les modèles. Depuis la première mesure, ces mots se comparent sur
  leurs marques (`ocrDiagMarks`), pas sur leurs lettres : 14 des 21
  `misread` du contrat le 18/12 étaient de ce faux genre.

Le script imprime déjà les douze premiers mots perdus, avec leur famille,
le mot du PDF, la réponse de la tête et son score : la commande seule
suffit à trancher entre les trois familles. Le détail mot à mot ( texte,
boîte, score, verdict ) reste dans le fichier : aucune mesure ne demande
de relancer l'application pour être relue, et `jq` relit tout.

## Le taux honnête

La couche texte de NAPS2 traîne les filets de ses tableaux : un `|` de
495 sur 11 380 pixels, un `:` de 972 sur 4290, des boîtes de largeur
nulle. Ce ne sont pas des mots et les compter fausse le dénominateur
( 12 sur la facture du 18/12, 2 sur le contrat ). Le tri est géométrique
et se refait à la main, sans toucher au contrat du JSONL : une boîte est
un grain de texte quand sa hauteur ne dépasse pas quatre fois la hauteur
médiane des mots de la page et que ni sa largeur ni sa hauteur ne
tombent sous deux pixels.

```
jq -r 'select(.cap == 1568)
  | (.layer | map(.[5]) | sort) as $h | ($h | length) as $n
  | (if $n % 2 == 1 then $h[(($n - 1) / 2) | floor]
     else (($h[$n / 2 - 1] + $h[$n / 2]) / 2) end) as $med
  | (.hits | map(select(.h > 4 * $med or .w < 2 or .h < 2))) as $junk
  | (.hits - $junk) as $real
  | [$real | group_by(.family) | map([.[0].family, length])]'
  build/windows/x64/runner/Debug/ocr-probe.jsonl
```

Le taux se lit alors `read` sur `layerTokens` moins les déchets : 311 sur
350 sur la facture ( 88,9 % ), 424 sur 434 sur le contrat ( 97,7 % ).

## Le plafond ne règle pas la finesse

À 1568 les tuiles d'une A4 à 300 dpi sont des découpes NATIVES ( deux
colonnes, trois lignes, `r = 1,0` ), et à 4000 le plafond ne découpe plus
rien du tout : une échelle de plafonds ne change pas la résolution d'une
page, seulement la taille des tuiles. Le passage unique de la référence
demande 8,8 Mpx et 201 Mo, et la machine refuse les deux ( voir
`docs/paddleocr/DOCTRINE.md`, 6.1 ). Une ligne de 1700 px ne tient donc
dans aucune tuile carrée de 1568, et c'est là que la sonde a trouvé les
sept mots perdus de la facture ( doctrine, 6.5 ).
## Les bandes, depuis le lot 478

Le plafond de `-Caps` borne désormais une AIRE ( son carré ) et non plus
un côté, et la pièce n'est plus une tuile carrée mais une BANDE de toute
la largeur de la page. Un A4 à 300 dpi ( 2480 × 3503 ) au plafond 1568
répond donc quatre bandes de 2480 × 960, et non six tuiles de 1568 :
2 × 3 = 14,8 Mpx avant, 1 × 4 = 9,5 Mpx après. La ligne de 1713 pixels
de la facture tient entière dans une bande, ce que 1568 ne permettait
dans aucune. Le plafond 4000 est l'aire de la référence ( son
`max_side_limit` au carré ) : à cette valeur un A4 part en une seule
bande, l'entrée exacte que PaddleOCR demande.

Une seule ligne du rapport change de forme en apparence, aucune ne
change de nom : `boxes`, `tokens`, `read`, `missed`, `merged`, `misread`,
`spurious` et `ms` se lisent comme avant. Le temps doit baisser d'un
tiers ( quatre inférences au lieu de six ), et `spurious` doit rester à
zéro : une bande de 2496 colonnes porte seize colonnes de remplissage
noir à droite, le seul endroit où le lot peut inventer de l'encre.

```
.\tools\ocr_diag\run.ps1 -Doc "facture.pdf", "contrat.pdf" -Pages 1 -Caps 1568,2048,4000
```

## La trace opt-in, lots 483 à 486

Ne pas rejouer le plafond 4000 de la commande historique au-dessus. Pour le
contrat 2048 qui expire après 120 secondes, la commande de compilation et de
mesure du lot 484 est dans `docs/paddleocr/DOCTRINE.md`, 13.3.

`-TraceRec` active les diagnostics seulement autour de chaque enfant et les
retire ensuite. Depuis le lot 486, il n'active plus le SHA-256 : le journal
`design-debug.log` écrit les marqueurs bon marché avec `hash=off` :

- `ocr stage trace:` pour les débuts et fins RGB, page et détecteur ;
- `ocr rec begin:` avant chaque inférence de reconnaissance, sans hash ;
- `ocr stage trace: stage=rec phase=return` au retour du lecteur ;
- `ocr rec trace:` après le crop, avec le code, la forme et `hash=off`.

`-TraceRecHash` implique `-TraceRec` et rétablit explicitement l'ancien SHA-256
des octets CHW via `OCR_TRACE_REC_HASH=1`. Ce second opt-in ajoute des copies et
de la pression mémoire. Les deux variables sont nettoyées avant le build, autour
de chaque enfant et après la série.

```
Select-String -Path ".\build\windows\x64\runner\Debug\design-debug.log" -Pattern "ocr stage trace:", "ocr rec begin:", "ocr rec trace:", "TimeoutException"
```

La dernière ligne avant le délai dépassé nomme l'étape bloquée. Hors
`-TraceRec`, aucun marqueur n'est écrit. Avec `-TraceRec` seul, aucun hash n'est
calculé. Les temps tracés ne sont pas comparables aux séries sans trace. La
grille de lecture complète est dans la doctrine, 13.2 et 13.6.

## Le crash du lot 484 et le témoin sans trace terminé

La mesure tracée du lot 484 n'a pas expiré : le worker est mort avec le code
`3221226505` (`0xC0000409`), alors que le rapport ne disait que
`recognize: refused`. Le lot 485 conserve maintenant la cause exacte dans le
client et l'écrit dans `note`, par exemple
`recognize: worker died, exit 3221226505` ou `recognize: TimeoutException after 0:02:00`.
Ce correctif est patché mais pas encore compilé.

Attention au journal : le worker confiné exécute l'exe COPIÉ dans le bundle
AppContainer. Ses marqueurs Dart vont dans le `design-debug.log` DU BUNDLE, pas
dans celui du projet. Le parent ne relaye que `worker-debug.log`. La trace réelle
du bundle montre RGB, trois détecteurs et quatre reconnaissances réussies, puis
le cinquième crop `1593x48` échoue dans ORT sur `Add.204: bad allocation` avant
le crash. Le crash avant RGB est donc écarté.

Le témoin du même contrat 2048 SANS rebuild et SANS `-TraceRec` est maintenant
terminé. Il a produit `120761 ms`, zéro boîte, 436 `missed`, puis un timeout de
deux minutes, pas une réponse `-3` propre. La capture du lancement montre aussi
une boîte CRT `Debug Error!`, `abort() has been called`, pour le programme du
bundle. Ce n'est pas une erreur PowerShell, mais la capture ne donne ni module
ni pile et ne prouve pas encore le code de ce nouvel abort. Le hash de trace ne
suffit donc pas à expliquer le résultat.

Si la boîte est encore ouverte, choisir `Abandonner`, pas `Ignorer`. Puis
collecter les preuves SANS relancer la sonde :

```
.\tools\ocr_diag\collect_wer.ps1 -Minutes 180
```

Olivier a exécuté le script. Le rapport
`build\windows\x64\runner\Debug\ocr-wer-20261218-162204.txt` contient trois
événements et un dump, tous rattachés à l'ancien crash de 15h48 : le PID WER
`0xAD64` vaut 44388, celui du dump. Aucun nouvel événement WER ni dump ne
correspond au timeout de 16h07. À cette étape, `cdb` était encore absent et le
PDB local était présent.

La relecture de `render-debug.log` a néanmoins trouvé la preuve de l'ancien
crash : à 15h48:26, le PID 44388 écrit `Out of memory` dans `allocation.cc`, puis :

```
Crash occurred when compiling dart:typed_data__TypedListBase@8027147__setRange@8027147 in optimizing JIT mode in TypePropagation pass
```

Le hash de `crypto`, qui copie ses chunks avec `setRange`, est un déclencheur
plausible après l'erreur ORT, pas une cause unique démontrée. Le témoin sans
trace reste inexpliqué.

Le lot 486 sépare donc les marqueurs du hash, sans changer le C++, l'ABI ou la
géométrie. Olivier l'a compilé en 12,0 s et a exécuté la mesure avec `-TraceRec`
SANS `-TraceRecHash`. Le rapport `ocr-probe-lot486-contract2048-markers.jsonl`
contient `120709 ms`, zéro boîte, 436 `missed` et
`recognize: TimeoutException after 0:02:00.000000: Future not completed`.

Deux blocages sont visibles dans le journal du bundle. Le premier réussit trois
détecteurs puis six reconnaissances avec `hash=off`, y compris l'ancien crop
`1593x48` qui échoue dans ORT à 15h48. Il s'arrête après le sixième marqueur
`ocr rec trace` à 16:28:00.874. Le second s'arrête après seulement deux `det end`, le
dernier à 16:30:22.832, avant tout troisième détecteur ou toute reconnaissance.
Le hash n'est donc pas nécessaire au timeout. Les dernières lignes sont toutes
écrites dans un callback Dart, avant le callback suivant ; elles ne donnent pas
encore la pile native. Le détail horodaté est dans la doctrine, 13.7.

Ne pas relever les caps et ne pas relancer 4000 : le blocage se déplace déjà à
2048. Capturer le worker pendant qu'il est vivant. Dans une première fenêtre
PowerShell, depuis la racine du dépôt :

```
.\tools\ocr_diag\capture_hang.ps1 -QuietSeconds 20 -TimeoutSeconds 300
```

Puis, dans une seconde fenêtre, réutiliser le même binaire :

```
.\tools\ocr_diag\run.ps1 -Doc "C:\Users\olivl\Downloads\2016-12-17 - Contrat de Réservation - Conditions Particulières - Annexe - OCR NAPS2.pdf" -Pages 1 -Caps 2048 -TraceRec -NoBuild -Out "build/windows/x64/runner/Debug/ocr-probe-lot487-contract2048.jsonl"
```

Le collecteur surveille uniquement le nouveau worker `\AC\bundle-` dont la
ligne de commande porte l'argument exact `--ocr-worker`. Il ignore les anciens
marqueurs d'un bundle réutilisé et attend 20 secondes sans ligne ajoutée après
un marqueur OCR. Il appelle `dbghelp.dll!MiniDumpWriteDump` et écrit un `.dmp`
et un rapport `.txt` dans `build\windows\x64\runner\Debug\ocr-hang-dumps`.
Il n'appelle aucune API de suspension ou de terminaison, ne change pas WER et
ne relance pas la sonde. Les modes automatique et `-TargetProcessId` refusent
les autres rôles. Le rapport écrit `Role` et `Selection`, sans ligne de
commande brute, et masque les jetons de 32 caractères hexadécimaux. Un
PowerShell 64 bits est requis ; si `OpenProcess` refuse l'accès, le code Win32
est conservé dans le rapport.

Le paramètre optionnel d'un PID existant s'appelle `-TargetProcessId` : `$PID`
est une variable automatique PowerShell en lecture seule, et les noms de
variables y sont insensibles à la casse. Un PID explicite qui n'est pas un
worker OCR est refusé avant toute capture.

## Lot 487 : le premier dump visait un autre worker

Olivier a produit le dump du PID 47704 puis exécuté `cdbX64.exe` avec le code de
sortie 0. Les PDB locaux de `LestangPdfEditor.exe` et de `flutter_windows.dll`
sont chargés dans le rapport de 935 lignes. Les 55 piles ne montrent aucun
appel OCR ou ORT et la liste des modules ne contient pas `onnxruntime.dll`.
Surtout, le thread 0 est dans `RunHeadlessWorker`. Or `OcrWorkerClient.start`
lance le worker OCR avec `--ocr-worker`, tandis que cette branche native ne
reconnaît que `--pdf-worker`, `--net-worker` et `--pdf-default-check`. Le PID
47704 n'était donc pas le worker OCR. Ce dump ne prouve ni un blocage ORT, ni
un retour FFI, ni une cause native du timeout.

La sonde correspondante est maintenant terminée dans
`ocr-probe-hang-capture.jsonl` : `75029 ms`, zéro boîte, 436 `missed` et
`recognize: worker died, exit 3`. Le parent enregistre cette mort à 16:47:22,
après le dump de 16:46:31. Ce résultat ne doit pas être confondu avec les
timeouts de 120 secondes des mesures précédentes.

Le lot 487 corrige seulement le collecteur : les deux sélections exigent
`--ocr-worker`, un mauvais PID explicite est refusé et le rapport identifie le
rôle sans conserver la ligne de commande. Le nouveau
`test/pdf_ocr_lot487_test.dart` épingle ces trois contrats. Les fichiers
PowerShell et Dart sont ASCII/CRLF, leurs délimiteurs lexicaux sont équilibrés
et les épingles statiques sont vertes. Aucun build, test Flutter ou script
PowerShell n'a été exécuté par l'agent. Aucun C++, ABI, détecteur, splitter,
plafond ou paramètre géométrique n'a été modifié.

Une nouvelle capture avec les deux commandes ci-dessus est justifiée par ce
défaut de ciblage démontré, pas par une répétition à l'aveugle. Ne pas relever
les caps et ne pas relancer 4000. La cause du blocage reste à établir sur les
piles du vrai worker OCR.

## Lot 488 : diagnostic mesuré, section historique

Le dump du vrai worker OCR est cette fois exploitable. Son thread 0 porte
`pdfo_recognize_rgb` -> `detectPage` -> `pdfo_boxes_from_map` ->
`vector<char> seen` -> `operator new` -> `std::bad_alloc` -> `terminate` ->
`abort()`. Aucun thread ORT actif n'explique le blocage. L'allocation est
normale : `2496 × 1664 = 4 153 344` octets, et `operator new` demande
`4 153 391` octets avec son en-tête Debug. Elle a lieu à la première passe de
post-traitement de la seconde bande, pas dans une dimension corrompue.

Le plafond Debug de 2048 Mio du job est le suspect principal, pas encore une
cause prouvée. Le compteur privé capturé vaut `2 140 217 344` octets et laisse
`7 266 304` octets sous 2 Gio. Si ce compteur, le commit agrégé du job et
l'instant de mesure étaient identiques, l'allocation de `4 153 391` octets
laisserait encore `3 112 913` octets. Le commit du job et le commit système
n'ont pas été mesurés. Ne relever aucun plafond sur cette seule base.

Le lot 488 est donc un correctif de diagnostic seul. `CheckChild` lit
`QueryInformationJobObject` avant le test de mort et avant la fermeture des
handles, puis expose `jobMemoryLimitMb` et `jobPeakMemoryMb`.
`GetPerformanceInfo` ajoute `systemCommitMb`, `systemCommitLimitMb` et
`systemCommitPeakMb`, avec conversion des pages par `PageSize`. Le watchdog OCR
journalise ces valeurs et `commitMb` seulement pendant une requête ou à la mort
du worker, avant les retours précoces. `MakeJob`, les plafonds, les rôles, le
AppContainer, kill-on-close, l'ABI et la géométrie sont inchangés.

Les valeurs sont arrondies au Mio inférieur. Les pics sont des maxima, pas des
compteurs courants. `systemCommitMb` et `systemCommitLimitMb` donnent la marge
système courante ; `commitMb` peut être absent sur un worker déjà mort. Un champ
absent signifie que l'API a refusé la lecture et interdit de conclure.

La mesure du lot 488 a été exécutée avec build obligatoire, sans `-NoBuild`
ni `-TraceRecHash`. Sa commande historique, à ne pas rejouer, était :

```
.\tools\ocr_diag\run.ps1 -Doc "C:\Users\olivl\Downloads\2016-12-17 - Contrat de Réservation - Conditions Particulières - Annexe - OCR NAPS2.pdf" -Pages 1 -Caps 2048 -TraceRec -Out "build/windows/x64/runner/Debug/ocr-probe-lot488-contract2048.jsonl"
```

Le JSONL et les lignes `ocr worker memory:` de
`build/windows/x64/runner/Debug/design-debug.log` ont été lus. Leur résultat
et la décision sont consignés dans la section du lot 489 ci-dessous. Ne pas
rejouer cette commande historique et ne pas relancer le cap détecteur 4000.

La mesure a montré un commit privé à 3 Mio sous la limite de 2048 Mio, un pic
du job au-dessus de cette limite et au moins 15 984 Mio de marge système. Le
lot 489 applique donc l'essai ciblé prévu, seulement au worker OCR Debug. Le
détail des compteurs et les limites de cette interprétation sont ci-dessous.

`windows/runner/os_sandbox.cpp`, `lib/pdf_editor/ocr/ocr_client.dart` et le
nouveau `test/pdf_ocr_lot488_test.dart` (159 lignes, cinq contrats) sont
ASCII/CRLF. La relecture manuelle, les épingles et les contrôles d'ordre sont
verts. Le scan lexical automatique n'a pas abouti dans le shell local. Aucun
build, `flutter test`, harnais ou PowerShell n'a été exécuté par l'agent. Le
`std::bad_alloc` qui traverse encore la FFI et produit la boîte CRT reste un
défaut distinct, dont le périmètre restant est rappelé au lot 489.

## Lot 489 : marge Debug limitée au worker OCR

### Mesure réalisée du lot 488

Olivier a compilé le lot 488 en 17,1 s puis exécuté sa commande historique.
`ocr-probe-lot488-contract2048.jsonl` porte `millis=120629`, le cap détecteur
2048, zéro boîte, zéro token et 436 tokens de couche manqués. La note est
`TimeoutException after 0:02:00`. Le code de sortie de la sonde est 0, mais
cela ne signifie pas que OCR a réussi.

Le journal parent contient 40 échantillons de trois secondes, de 17:24:04.915
à 17:26:01.913 :

- `jobMemoryLimitMb=2048` et `commitMb` entre 2039 et 2045 Mio. Le maximum
  laisse seulement 3 Mio sous le plafond ;
- `jobPeakMemoryMb` atteint 2509 Mio, soit 461 Mio au-dessus de la limite. Ce
  pic peut inclure une comptabilisation provisoire ou refusée : il ne prouve
  pas que 2509 Mio ont été alloués avec succès ;
- `systemCommitMb` varie de 26867 à 27077 Mio pour `systemCommitLimitMb=43061`.
  La marge système minimale est donc 15 984 Mio. `systemCommitPeakMb=52023`
  est un maximum historique, pas la consommation courante ;
- `alive=true` pendant tous les échantillons. Le timeout parent suit à
  17:26:02.542.

Dans le journal du bundle, le dernier marqueur natif est le second `det end`
à 17:24:04.924204 pour une entrée `2496x1664`. Rien ne suit. C'est la même zone
de post-traitement que le `std::bad_alloc` du dump, juste après le second
`det end`. Ces mesures justifient un essai ciblé du plafond OCR Debug, pas une
hausse générale ni une modification de la géométrie.

### Correctif appliqué puis compilé par Olivier

`MakeJob` reçoit maintenant un booléen `ocr`. `Spawn` le définit avec une
boucle sur les arguments et la comparaison exacte, sensible à la casse, à
`--ocr-worker`. Aucun argv ni ligne de commande n'est journalisé.

En Debug, le clamp existant est conservé, puis seul le worker OCR garde le
huitième de RAM au-dessus de l'ancien plafond :
`if (ocr && eighth > 2048ull) capMb = eighth;`. Le plancher de 1024 Mio et le
repli à 1024 Mio si `GlobalMemoryStatusEx` échoue sont inchangés. Sur cette
machine, le plafond OCR Debug attendu passe de 2048 à 3974 Mio, soit +1926 Mio.
Les autres workers Debug restent entre 1024 et 2048 Mio. Release reste entre
256 et 1024 Mio, y compris pour OCR. `(void)ocr;` sous `NDEBUG` évite C4100
avec `/W4 /WX`.

Le job privé, l'AppContainer, `JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE`,
`JOB_OBJECT_LIMIT_JOB_MEMORY` et les diagnostics du lot 488 sont conservés.
Le nouveau `test/pdf_ocr_lot489_test.dart` contient cinq contrats de source.
Le test 488 est adapté seulement pour la signature et la politique que le lot
489 change intentionnellement. Les pins de timeout, score, géométrie, ABI et
contrat d'erreur restent en place.

Les trois fichiers de code touchés par le lot 489 sont ASCII/CRLF et le seul
appel de production à `MakeJob` passe désormais `ocr`. Les épingles et l'ordre
ont été relus statiquement. Le scan lexical automatique n'est pas déclaré
vert. Aucun build, `flutter test`, harnais ou PowerShell n'a été exécuté par
l'agent pour ce lot.

### Mesure tracée du lot 489, historique

La commande exécutée avec build obligatoire était :

```
.\tools\ocr_diag\run.ps1 -Doc "C:\Users\olivl\Downloads\2016-12-17 - Contrat de Réservation - Conditions Particulières - Annexe - OCR NAPS2.pdf" -Pages 1 -Caps 2048 -TraceRec -Out "build/windows/x64/runner/Debug/ocr-probe-lot489-contract2048.jsonl"
```

Le build a réussi en 14,0 s. Ne pas rejouer cette commande historique.

### Résultat de la mesure tracée

`ocr-probe-lot489-contract2048.jsonl` porte `millis=6136`, `note=null`, le cap
2048, 56 boîtes et 439 tokens pour 436 dans la couche. Les familles de la couche
sont read 426, missed 3, empty 0, merged 0 et misread 7. Le score moyen est
0,97618 et `below=0`. Le `spurious=5` de premier niveau compte les mots du
modèle qu'aucun mot de la couche ne couvre à au moins 5 %. Il est distinct du
`counts.spurious=0`, qui compte une famille dans les verdicts de la couche.
Aucun paramètre de qualité n'est changé sur cette seule mesure.

Les deux échantillons parent de 17:33:03.541 et 17:33:06.539 montrent
`jobMemoryLimitMb=3974`, `commitMb=2541` puis 2626 et `jobPeakMemoryMb=2541`
puis 2627. La marge sous le pic est donc 1347 Mio. La marge système minimale
sur ces deux lectures est 15 504 Mio.

Dans le bundle, les lignes 19107 à 19282 contiennent trois couples début/fin
de détecteur avec `code=0`, 56 traces de reconnaissance avec `code=0`, aucun
`fallback=1`, aucun `attempt=1`, puis `page return code=56` à 17:33:06.642364.
Les 56 traces portent `hash=off`. Les sept lignes 2048 antérieures comparées
avaient toutes échoué avec zéro boîte : c'est la première ligne aboutie de cet
ensemble de huit enregistrements.

### Témoin sans trace réalisé, mêmes binaires

Le C++ étant resté inchangé depuis le build de 14,0 s, Olivier a exécuté UN
contrôle sans `TraceRec`. Sa commande historique, à ne pas rejouer, était :

```
.\tools\ocr_diag\run.ps1 -Doc "C:\Users\olivl\Downloads\2016-12-17 - Contrat de Réservation - Conditions Particulières - Annexe - OCR NAPS2.pdf" -Pages 1 -Caps 2048 -NoBuild -Out "build/windows/x64/runner/Debug/ocr-probe-lot489-contract2048-notrace.jsonl"
```

`ocr-probe-lot489-contract2048-notrace.jsonl` porte `millis=5905` et
`note=null`. Après `jq -S 'del(.millis)'` sur chacun des deux JSONL, `diff -q`
ne produit aucune différence : réponse brute, couche, verdicts et scores sont
strictement identiques hors durée. L'écart est de 231 ms sur ce couple de
mesures, 6136 ms avec trace contre 5905 ms sans trace.

L'unique échantillon parent du témoin, à 17:38:55.422, montre
`jobMemoryLimitMb=3974`, `commitMb=2540`, `jobPeakMemoryMb=2540`,
`systemCommitMb=27404`, `systemCommitLimitMb=43061` et `alive=true`. Les marges
à cet instant sont 1434 Mio sous le pic du job et 15 657 Mio sous la limite du
commit système.

La validation du lot 489 est terminée pour ce contrat : build de 14,0 s, essai
tracé abouti en 6136 ms et témoin normal abouti en 5905 ms, avec les mêmes
sorties. Ne plus relancer de sonde pour ce lot. Les défauts de qualité et le
confinement FFI du `std::bad_alloc` restent des sujets distincts. Aucun code
d'erreur ni ABI ne change sans correctif explicite séparé.

Rien n'est commité pour les lots 476 à 489. La branche depuis `main` reste à
créer en dernier, avec commits par Olivier, CI verte puis PR et merge squash.

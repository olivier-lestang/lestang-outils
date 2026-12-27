# La doctrine PaddleOCR du détecteur et du lecteur

État au 18/12/2026, lots 476 à 489. Ce document répond à une question simple :
nos réglages OCR sortent-ils de la référence Paddle, ou la suivent-ils ?
Chaque ligne nomme le paramètre de la référence, la valeur qu'elle
documente, la valeur de notre noyau, et la source. Les sections 6 à 10
conservent les prédictions de leur lot comme historique ; la section 11
donne les premières mesures réelles du 18/12, qui contredisent
plusieurs de ces prédictions. Les sections suivantes consignent les
correctifs et les mesures jusqu'au lot 489.

## 1. Le détecteur

Le détecteur ne raisonne pas en dpi. Il raisonne en **longueur de côté**
du réseau : on lui donne une image dont le côté court ou le côté long
respecte un budget, et c'est ce budget qui décide de la taille des
glyphes qu'il voit.

| Paramètre Paddle | Défaut documenté | Notre noyau | Où |
|---|---|---|---|
| `text_det_limit_type` | `min` | `min` | `kDetMinSideLen`, lot 445 |
| `text_det_limit_side_len` | 736 | 736 | `kDetMinSideLen` |
| `text_det_max_side_limit` | 4000 | 4000 | `kDetLongLimit` |
| `thresh` | 0.2 | 0.2 | `kDetThreshold` |
| `box_thresh` | 0.45 | 0.45 | `kDetBoxThreshold` |
| `unclip_ratio` | 1.4 | 1.4 | `kDetUnclipRatio` |
| `max_candidates` | 3000 | 3000 | `kDetMaxCandidates` |
| `min_size` | 3 | 3 | `kDetMinSide` |
| `NormalizeImage` | ImageNet, ordre BGR | ImageNet, ordre BGR | `kMean`, `kStd` |
| cap d'une inférence | `max_side_limit` seul, aucune tuile | une AIRE de 2,46 Mpx, bandes du lot 478 | `kDetCapDefault`, `pdfo_set_det_cap` |

Les valeurs de la colonne « défaut documenté » ne sont pas lues dans une
page de documentation mais dans **le yml du modèle que nous embarquons**,
`assets/ocr/ppocrv6_small_det.yml` : l'API 3.x de PaddleOCR laisse tous
ces paramètres à `None` et résout alors la configuration du modèle, donc
ce fichier EST la référence pour nos poids. Son bloc `PostProcess` porte
`box_thresh: 0.45`, `thresh: 0.2`, `unclip_ratio: 1.4`,
`max_candidates: 3000`, et ses `dynamic_shapes` lisent 32, 736 et 4000.

La règle exacte, lue dans le code de la référence et non dans une
reformulation (`ppocr/data/imaug/operators.py`, `DetResizeForTest.
resize_image_type0`) : avec `limit_type = min`, une page dont le côté
court dépasse déjà `limit_side_len` n'est **pas** réduite ( `ratio = 1.0`
quand `min(h, w) >= limit_side_len` ), le `min` n'est qu'un plancher qui
agrandit les petites pages ; `max_side_limit` ne tranche qu'ensuite, si
le côté long dépasse 4000 ; et les deux côtés sont arrondis au multiple
de 32 le plus proche ( `round(x / 32) * 32`, jamais un `ceil` ), les
boîtes revenant dans la page par `resize_h / h` et `resize_w / w`, un
ratio par axe. Une page A4 à 300 dpi part donc bien entière au modèle,
en 2496 x 3520 pixels.

Trois écarts de géométrie restent dans notre préparation de la
détection (`prepDetRect`), tous mesurés dans le code de la référence et
aucun encore corrigé, parce qu'aucune mesure ne les a encore accusés :

1. nous arrondissons au multiple de 32 par excès ( `ceil` ), la
   référence arrondit au plus proche ;
2. nous rendons UN ratio pour les deux axes, la référence en rend deux
   ( `resize_h / h` et `resize_w / w` ), donc ses boîtes ne sont jamais
   décalées quand les deux arrondis diffèrent ;
3. nous redimensionnons la tuile à sa taille utile puis nous complétons
   en NOIR jusqu'au multiple de 32, la référence redimensionne d'emblée
   à la taille multiple de 32 ( aucun remplissage, donc aucune bande
   d'encre qui n'existe pas dans la page ).

Si la prochaine mesure montre des `missed` collés au bord droit ou au
bord bas, ou un `misread` systématique des cellules de droite dans un
tableau, c'est ce trio qu'il faudra aligner sur la référence, et rien
d'autre.

La seule divergence assumée est le plafond d'une inférence : Paddle ne
découpe jamais la page, il la donne entière au modèle et borne seulement
le côté long (4000). Nous découpons en tuiles de 1568 avec un recouvrement
de 96 pixels (lot 424), ce qui garde la résolution native d'une page A4 à
300 dpi au lieu de la réduire. Le lot 476 rend ce plafond mesurable
(`pdfo_set_det_cap`) et la sonde compare les deux valeurs sur la même
page, dans la même exécution.

Références :
- module `text_detection` : http://www.paddleocr.ai/v3.4.1/en/version3.x/module_usage/text_detection.html
- PP-OCRv5, défaut `min` + 736 et conseil 960 / 1216 : https://paddlepaddle.github.io/PaddleOCR/main/en/version3.x/algorithm/PP-OCRv5/PP-OCRv5.html
- pipeline `OCR` : https://github.com/PaddlePaddle/PaddleOCR/blob/main/docs/version3.x/pipeline_usage/OCR.en.md

## 2. Le lecteur

| Paramètre Paddle | Défaut documenté | Notre noyau | Où |
|---|---|---|---|
| hauteur de l'image | 48 | 48 | `kRecHeight` |
| largeur | `int(48 * max_wh_ratio)`, jamais sous 320 | idem, cap 16384 ( lots 480 et 481, §9 et §10 ) | `pdfo_prep_rec` |
| normalisation | `(v/255 - 0.5)/0.5`, ordre BGR | idem | `normalizeRecPixel` |
| `text_rec_score_thresh` | 0.0, le pipeline ne jette rien | 0.5, notre plancher | `kOcrMinScore` |
| décodage | CTC greedy, dictionnaire du yml | idem | `pdfo_ctc_decode` |

Le plancher de 0,5 est notre seule règle propre : Paddle ne jette aucun
mot, nous jetons ceux que la tête doute. Le diagnostic compte ces mots
dans la famille `empty`, avec leur score, et chaque ligne du JSONL porte
`floor` (le plancher appliqué) et `below` (le nombre de boîtes qu'il
écarte) : ce plancher se discute sur un chiffre, jamais sur une
impression. Si `below` est le gros de l'écart mesuré, le correctif est
`text_rec_score_thresh = 0.0`, la valeur de la référence, et non un
réglage inventé.

## 3. Les modèles auxiliaires

Le pipeline 3.x de Paddle expose trois modèles auxiliaires ( orientation
du document, redressement de la page, orientation de la ligne de texte ).
Ils sont **désactivés par défaut**, et la documentation prévient que
« les fonctionnalités auxiliaires comme le redressement peuvent
dégrader la précision : plus de fonctionnalités ne veut pas dire
meilleur résultat ». Nous ne les embarquons pas, ce qui suit la
référence au lieu de la dépasser. Si une page tournée devenait un jour
un cas réel, la sonde le dirait avant nous : une page à 90 degrés rend
`missed` partout ou `misread` partout, jamais un mélange.

## 4. La sonde

`lib/pdf_editor/ocr/ocr_probe.dart` rend chaque page à l'échelle de la
politique du §8 ( 300 dpi pour les deux A4 mesurées, sauf `-Dpi` qui
fixe un extrême ), les passe aux vrais modèles d'un worker confiné, lit
la couche texte de la même page avec pdfium, et écrit une ligne JSONL
par couple ( page, plafond ). Chaque mot de la couche reçoit sa famille :
`read`, `missed` (aucune boîte ne le couvre), `empty` (boîte muette ou
sous le plancher), `merged` (une boîte a lu deux mots en une chaîne),
`misread` (la boîte est là, le texte est autre), et les mots lus là où
la couche n'a rien sont `spurious`.

Commande, depuis la racine du dépôt :

```
.\tools\ocr_diag\run.ps1 -Doc "$HOME\Downloads\facture.pdf" -Pages 1
```

Le rapport atterrit dans `build\windows\x64\runner\Debug\ocr-probe.jsonl`,
à côté de `design-debug.log`. Les deux plafonds (1568 et 4000) tiennent
dans une seule exécution : chaque plafond spawn son worker.

## 5. Ce que la mesure décidera

- `missed` majoritaire : le ressort est la détection, et le premier
  levier est le plafond (les tuiles contre le passage unique de la
  référence), avant toute autre idée.
- `empty` majoritaire : le ressort est la reconnaissance, donc le
  plancher de 0,5 et le prétraitement du lot 467.
- `merged` majoritaire : le ressort est le découpage des bandes et
  l'ordre de lecture, donc le lot 470 (`sorted_boxes`).

Aucun de ces trois correctifs ne se code avant que la sonde ait nommé
le majoritaire.

## 6. La première mesure, le 18/12

Deux documents mesurés ( page 1, 300 dpi, les versions « OCR NAPS2 » qui
portent la couche texte de référence ), 2 × 2 plafonds, une seule
exécution, le rapport en ajout :

| Document | Plafond | Boîtes | Mots | Couche | read | missed | empty | merged | misread | ms |
|---|---|---|---|---|---|---|---|---|---|---|
| facture | 1568 | 102 | 329 | 362 | 316 | 18 | 0 | 2 | 26 | 5751 |
| facture | 4000 | 0 | 0 | 362 | 0 | 362 | 0 | 0 | 0 | 3037 |
| contrat | 1568 | 76 | 442 | 436 | 426 | 1 | 0 | 2 | 7 | 6276 |
| contrat | 4000 | 0 | 0 | 436 | 0 | 436 | 0 | 0 | 0 | 2923 |

### 6.1 Le passage unique de la référence ne tient pas en mémoire

Les deux lignes du plafond 4000 ne mesurent rien : le détecteur est
refusé, et la raison est maintenant écrite noir sur blanc dans
`design-debug.log` :

```
detector 2496x3520: onnxruntime 1: Non-zero status code returned while
running Add node. Name:'Add.176' ... Failed to allocate memory for
requested buffer of size 210862080
```

210 862 080 octets, 201 Mo, pour une entrée de 2496 sur 3520 pixels,
soit 8,8 Mpx. C'est exactement ce que fait la référence : la page d'une
A4 à 300 dpi ( 2480 sur 3507 ) entre en un seul morceau, `r` vaut 1,0,
et l'arrondi au multiple de 32 donne 2496 sur 3520. Le noyau ne peut
pas, la machine ne peut pas, donc **les tuiles de 1568 restent**, et ce
n'est pas un choix esthétique : c'est la mémoire disponible.

### 6.2 Ce que le plafond fait vraiment

Une lecture hâtive ferait du plafond un levier de résolution. C'est
faux, et le calcul le dit : à 1568 les tuiles d'une A4 à 300 dpi sont
des découpes NATIVES ( deux colonnes, trois lignes, `r = 1,0`,
1568 = 32 × 49, donc pas une seule bande de remplissage ), et à 4000 le
plafond ne découpe plus rien du tout. Le plafond règle la TAILLE des
tuiles, jamais leur finesse. Une échelle de plafonds ne peut donc rien
acheter en résolution, et une ligne large ne tient dans une tuile que
si la tuile est large : une ligne de cette facture court sur 1700 px.

### 6.3 Les deux défauts de la mesure, corrigés

- Les 21 `misread` du contrat étaient pour 14 d'entre eux un défaut de
  la COMPARAISON, pas des modèles : sept euros, deux tirets, deux
  guillemets, un deux-points et un « %. » ne portent aucune lettre,
  donc leur forme aplatie était vide et le verdict tombait faux.
  `ocrDiagMarks` les compare sur leurs marques depuis, et le `read` du
  contrat passe de 412 à 426 sur 436, soit 97,7 %, les 7 restants étant
  réels : `l'honneur` lu `I'honneur`, `CGI` lu `CGl`, et des déchets de
  la couche NAPS2.
- La couche NAPS2 traîne les filets de ses tableaux : des mots qui ne
  sont pas des mots, un `|` de 495 sur 11 380 pixels, un `:` de 972 sur
  4290, des boîtes de largeur nulle. Ils ne se comparent à rien et
  faussaient le dénominateur. Le tri est géométrique et se refait à la
  main, sans toucher au contrat du JSONL : une boîte de mot est un grain
  de texte quand sa hauteur ne dépasse pas quatre fois la hauteur
  médiane des mots de la page et que ni sa largeur ni sa hauteur ne
  tombent sous deux pixels.

Donc les taux honnêtes, déchets de couche sortis :

| Document | Couche | Déchets | Couche utile | read | taux |
|---|---|---|---|---|---|
| facture | 362 | 12 | 350 | 311 | 88,9 % |
| contrat | 436 | 2 | 434 | 424 | 97,7 % |

### 6.4 Où la facture perd ses mots

Le contrat est à parité. La facture non, et ses pertes se rangent en
trois familles :

- 11 des 25 `misread` sont des glyphes de 5 à 6 points dans le pied de
  page légal ( `·`, `•`, `+`, `»`, le symbole du téléphone ) que le
  lecteur rend en lettres. Ce n'est pas du texte, aucun moteur ne les
  lit, et la mesure ne doit pas les compter comme des mots perdus.
- 6 des 25 viennent d'UNE ligne de petites conditions lue d'un trait à
  0,84, « 10poindepourenageet40€pourfraisdrecoumen orsquele Clien
  aientant que » : les espaces ont disparu et des lettres avec eux.
- 12 `missed`, dont 7 sont une phrase entière, à la taille du corps du
  texte : « Notre technicien effectuera le metre le 28/01/19 entre
  09:00 et 11:00 » et « Metre valable pour une installation effectuee
  par nos soins », lues « e metre le 28/01/19 entre 09:00 et 11:00 » et
  « lation effectuee par nos soins ».

### 6.5 La couture, mesurée au pixel

Les deux lignes de la troisième famille sont coupées exactement sur la
couture des tuiles : les boîtes commencent sur le 911 et la tuile de la
colonne 1 commence sur le 912. Une troisième ligne de la même page,
« l'usage des biens objets des présentes à titre », finit sur le 1568,
qui est le bord droit de la tuile de la colonne 0. Le mécanisme est
arithmétique et il n'y a rien à deviner : une ligne de 1700 px ne tient
pas dans les 1568 d'une tuile, donc l'une des deux copies est toujours
tronquée. Reste à savoir laquelle survit.

- Le lot 477 ferme le premier cas possible : quand les deux copies
  existent et que le milieu de chacune tombe dans la cellule de la
  colonne 1, la règle gardait la copie tronquée et jetait celle qui
  portait le début de la ligne. Une copie que la cellule refuse n'est
  plus jetée, elle est mise de côté puis fondue dans la boîte de sa
  ligne quand elle partage sa bande et son encre : la reconnaissance lit
  la ligne entière, une seule fois. La mesure du 18/12 ne permet pas de
  dire si les deux lignes venaient de là, une copie jetée ne laisse
  aucune trace dans le rapport : le relancement tranchera. Et une ligne
  qui gagne ainsi sa largeur entière peut sortir du cadre de 2048 du
  lecteur, qui la serre au-delà d'un rapport de 42 sur 1, exactement
  comme le `max_wh_ratio` de la référence : le plafond du cadre, lui
  aussi, a une raison.
- Quand la tuile qui tient la tête de la ligne ne rend rien du tout, la
  copie de côté n'a pas de partenaire et le lot 477 ne peut rien : la
  ligne « l'usage des biens… » est dans ce cas, la copie de la colonne
  1 n'apparaît nulle part dans le rapport de la mesure, alors que deux
  copies de la même ligne survivraient toutes deux au test d'encre.

### 6.6 Le second passage, le 18/12 à 21h53

Même commande, plafonds 1568, 2496 et 4000, le lot 477 compilé :

| Document | Plafond | Boîtes | Mots | Couche | read | missed | merged | misread | ms |
|---|---|---|---|---|---|---|---|---|---|
| facture | 1568 | 102 | 329 | 362 | 316 | 18 | 2 | 26 | 5638 |
| contrat | 1568 | 76 | 444 | 436 | 428 | 1 | 0 | 7 | 6095 |
| facture | 2496 | 0 | 0 | 362 | 0 | 362 | 0 | 0 | 1949 |
| contrat | 2496 | 0 | 0 | 436 | 0 | 436 | 0 | 0 | 1921 |

- Le lot 477 fait son travail là où les deux copies EXISTENT : le contrat
  passe de 426 à 428 mots lus sur 436, ses deux `merged` tombent à zéro,
  et ses mots passent de 442 à 444 ( la fusion a élargi une ligne, la
  reconnaissance y a retrouvé l'espace entre deux mots ).
- Sur la facture, rien ne bouge : 316 mots lus, et les deux lignes sont
  toujours coupées sur le 911. Les hauteurs des deux boîtes gagnent
  pourtant 6 pixels ( 76 vers 82, 66 vers 72 ), donc la fusion a bien
  fondu un jumeau, mais un jumeau de COUTURE DE LIGNE, pas la copie de
  colonne. Le diagnostic est donc confirmé et non contourné : dans
  aucune tuile le détecteur ne rend quoi que ce soit à l'ouest du 912
  sur ces deux lignes, ni dans celle où elles sont à 442 pixels de son
  bord haut. Le ressort n'est pas la règle de la cellule, c'est l'encre
  de cette zone que la carte du détecteur ne voit pas.
- Le plafond 2496 est refusé aussi, et plus tôt que 4000 :
  `detector 2496x2496: onnxruntime 6: ... ReorderInput ... bad
  allocation`. 6,23 Mpx ne passent pas, 2,46 Mpx ( les tuiles de 1568 )
  passent. Le plafond mémoire de cette machine est donc ENTRE les deux,
  et c'est la seule inconnue qui reste avant de choisir une géométrie.

### 6.7 La suite, une seule mesure à faire

Une tuile de 2048 contiendrait la ligne entière ( 196 à 1909, soit
1713 pixels ) : deux colonnes à 0 et 432, deux lignes à 0 et 1459, les
cellules à 1240 et 1753, et la ligne tombe dans la tuile du coin bas
gauche, à 922 pixels de son bord haut, donc entière et bien au large.
Aucune ligne de code ne manque pour l'essayer, `-Caps` suffit, et
`-NoBuild` rend l'essai gratuit :

```
.\tools\ocr_diag\run.ps1 -Doc "facture.pdf", "contrat.pdf" -Pages 1 -Caps 1700,1900,2048 -NoBuild
```

Trois plafonds, trois réponses : la mémoire tient-elle à 3,0 Mpx
( 1700 ), à 3,6 Mpx ( 1900 ) et à 4,2 Mpx ( 2048 ), et la phrase perdue
revient-elle à 2048. Si 2048 passe, la géométrie est trouvée sans une
ligne de code. Si elle refuse et que 1900 passe, la ligne perd ses neuf
derniers pixels, donc le dernier zéro de « 11:00 » ( 1803 à 1909 ),
et c'est alors le découpage en bandes de toute la largeur qu'il faudra
écrire, en séparant la taille d'une tuile de la finesse de l'entrée, ce
que le noyau confond aujourd'hui dans `gDetCap`.

Ce découpage est écrit, et il ne demande aucune mémoire de plus : voir
la section 7. La mesure de 1700 / 1900 / 2048 reste utile, mais elle ne
décide plus de la géométrie, elle décide seulement de la TAILLE des
bandes ( une aire plus grande, donc moins de bandes, donc moins de
secondes par page ).
## 7. Les bandes, la mémoire, et le fichier de tout type

État au 18/12/2026, lot 478. Cette section répond aux trois demandes de
la même heure : suivre PaddlePaddle autant que possible, ajouter la
mémoire qu'il demande, et accepter tout fichier, y compris un scan à
600 dpi.

### 7.1 Ce que Paddle répond à une page trop grande

Deux faits, lus dans la documentation du module et non reformulés
ailleurs :

- sa FAQ donne UNE recette : « Use parameters `limit_type` and
  `limit_side_len` to constrain image dimensions. […] For
  higher-resolution images requiring larger detection scales, set
  `limit_side_len` to desired values (e.g., 1216). »
- ses valeurs par défaut le confirment : `limit_side_len`,
  `limit_type` et `max_side_limit` valent `None`, donc le yml du modèle
  décide ( 736 du `min`, 4000 du `max_side_limit` ), et `cpu_threads`
  vaut 10.

Traduction : la référence n'a qu'un levier contre une grande image,
**réduire ses dimensions à l'entrée**. Elle ne découpe jamais. Sa
mémoire croît donc comme le carré de la page, et un scan à 600 dpi lui
coûte exactement ce que coûte une page de même taille : le `limit_type
min` le ramène à 736 pixels de côté court, soit 1041 pixels de haut
pour un A4, et il perd les deux tiers de sa finesse.

### 7.2 Le chiffre qui manquait

Un A4 à 300 dpi mesure 2480 × 3507 pixels. Le `DetResizeForTest` du yml
ne le réduit pas ( son côté court passe le 736 ), il ne tranche que sur
le côté long : 3507 tient sous 4000, donc **rien ne bouge**, et
l'arrondi au multiple de 32 donne 2496 × 3520, soit **8,79 Mpx dans une
seule inférence**. Notre sonde refuse 6,23 Mpx ( 2496 × 2496 ) et passe
2,46 ( 1568 × 1568 ). « Faire comme Paddle » à la lettre demanderait
donc une inférence de 8,79 Mpx là où 6,23 est déjà refusé : un facteur
1,4 au-delà du mur.

### 7.3 Ce que nous pouvons réellement ajouter

La mémoire d'une inférence tient à quatre tampons, dont deux sont à
nous :

| Où | Quoi | À 2496² ( 6,23 Mpx ) | À 2496 × 3520 ( 8,79 Mpx ) |
|---|---|---|---|
| C++ `detIn` | 3 × pW × pH floats, notre tampon | 75 Mo | 105 Mo |
| Dart `chw.asTypedList` | une VUE du tampon C++, aucune copie | 0 | 0 |
| `run()` de `ocr_ort.dart` | `malloc` + `setAll`, une copie pleine | 75 Mo | 105 Mo |
| le graphe ( nœud `ReorderInput` ) | la sortie du nœud, une copie de plus | 75 Mo | 105 Mo |

Le lot 478 ne retire rien du pic d'une inférence, et il le dit : la
carte du détecteur est allouée **avant** que le runtime soit appelé,
donc le tampon de la bande et elle coexistent de toute façon, et les
libérer entre deux bandes ne ferait que remettre un `malloc` de 30 Mo
dans la boucle. Ce qu'il retire, c'est la répétition : une page de 69
bandes ( un A0 à 300 dpi ) demandait 69 allocations de 30 Mo pour des
tampons qui ne vivaient qu'une bande. La copie de
`run()` est notre seule copie franche, et c'est le seul « ajout de
mémoire » qui existe ici : la supprimer, en passant à onnxruntime le
pointeur du noyau au lieu d'une `Float32List` recopiée, rend 105 Mo à
8,79 Mpx. C'est le lot 479. Le troisième terme n'est pas à nous.

Conclusion honnête : même cette copie supprimée, une inférence de
8,79 Mpx garde le pic d'activations du réseau, qui est ce que la machine
refuse. Nous ne pouvons pas ajouter la mémoire de la référence ; nous
pouvons rendre son RÉSULTAT avec moins de mémoire, en découpant là où
le texte ne court pas.

### 7.4 Le plafond devient une aire, la pièce devient une bande

Cinq règles, toutes dans `pdf_ocr_native.cpp` :

1. `gDetCap` borne désormais une **aire**, son carré, et non un côté ;
   `pdfo_det_cap` garde son nom et sa valeur par défaut de 1568, donc
   la sonde ne change pas d'un caractère.
2. La **largeur** d'une bande prend toute la place que la référence lui
   donnerait : la page, ou son `max_side_limit` de 4000. Une page plus
   large que 4000 partage ses colonnes également ( 4960 donne deux
   colonnes de 2528, jamais deux de 4000 qui verraient 3040 pixels
   deux fois ).
3. La **hauteur** est ce que l'aire laisse de cette largeur, arrondie
   au plus bas au multiple de 32 : aucune bande de remplissage noir sur
   sa propre hauteur.
4. Deux bandes voisines partagent toujours les 96 pixels de couture,
   donc **toute ligne plus courte que 96 pixels** ( 23 points à
   300 dpi ) tient entière dans au moins une bande. C'est l'invariant
   qui manquait aux tuiles carrées, où une ligne de 1713 pixels ne
   pouvait tenir dans 1568, quelle que soit la position des coutures.
5. La préparation **n'écrase plus** un rectangle que la grille a déjà
   borné : `prepDetRect` obéit au côté qu'on lui donne ( `sideLimit` ),
   le ratio d'une bande vaut 1,0, et la bande arrive au modèle à la
   résolution de la page. `pdfo_prep_det` continue de passer le
   plafond : son contrat de l'ABI ne bouge pas.

Ce que la géométrie donne, calculé sur les deux pages mesurées et sur
les deux cas extrêmes ( Mpx = somme des aires réellement lues ) :

| Page | Plafond | Lot 424, tuiles | Lot 478, bandes |
|---|---|---|---|
| A4 300 dpi, 2480 × 3503 | 1568 | 2 × 3 = 6 tuiles, 14,8 Mpx | 1 × 4 de 2480 × 960, 9,5 Mpx |
| | 2048 | 2 × 2 = 4 tuiles, 16,8 Mpx | 1 × 3 de 2480 × 1664, 12,4 Mpx |
| | 4000 | 1 tuile, 8,7 Mpx | 1 bande, 8,7 Mpx ( l'entrée de la référence ) |
| A4 600 dpi, 4960 × 7016 | 1568 | 4 × 5 = 20 tuiles, 49,2 Mpx | 2 × 9 de 2528 × 960, 43,7 Mpx |
| | 2048 | 3 × 4 = 12 tuiles, 50,3 Mpx | 2 × 5 de 2528 × 1632, 41,3 Mpx |
| | 4000 | 2 × 2 = 4 tuiles, 64,0 Mpx | 2 × 2 de 2528 × 3556, 36,0 Mpx |
| A0 à 300 dpi, 9933 × 14042 | 1568 | 7 × 10 = 70 tuiles, 172 Mpx | 3 × 23 de 3375 × 704, 164 Mpx |
| | 2048 | 6 × 8 = 48 tuiles, 201 Mpx | 3 × 13 de 3375 × 1216, 160 Mpx |

Le gain n'est pas la surface, il est la COUTURE : à 1568 le lot 478 lit
36 % de pixels en moins sur un A4, et surtout la ligne de 1713 pixels de
la facture tombe entière dans la bande qui va du 1695 au 2655. Ce que
la mesure doit dire, c'est si les sept mots perdus reviennent.

### 7.5 Le fichier de tout type, y compris 600 dpi

- **Un raster de n'importe quelle taille passe** : la grille se déduit
  de la page, la mémoire d'une inférence ne bouge pas, donc un scan à
  600 dpi ( 4960 × 7016 ) se lit à sa résolution native en 18 bandes au
  plafond par défaut, 10 à 2048, 4 à 4000.
- **Le prix est le temps**, pas la mémoire : 18 inférences de 2,43 Mpx
  valent 44 Mpx, soit à peu près trois fois un A4 à 300 dpi.
- **L'application ne rend pourtant qu'à 300 dpi** ( `screen_ocr.dart`,
  `const pxPerPt = 300 / 72` ), donc un scan à 600 dpi lui arrive
  aujourd'hui comme un raster de 300 dpi et coûte les 4 bandes d'un
  A4. C'est le compromis que Paddle prend aussi, par l'autre bout : lui
  réduit l'entrée à 736 pixels de côté court, nous réduisons le raster
  à 300 dpi et gardons la finesse relative.
- **Le levier suivant est là** : une page de 9933 × 14042 pixels ( un
  A0 rendu à 300 dpi ) coûte 164 Mpx et 69 bandes, six minutes, et son
  raster pèse 418 Mo en RGB. Le plafond de dpi au rendu ( un budget de
  mégapixels, la même idée que `limit_side_len`, appliquée au raster et
  non au réseau ) n'appartient pas au noyau : il est écrit au lot 479,
  voir la section 8.

### 7.6 La mesure à faire

**Note du lot 482 : cette prédiction est historique et elle a été
contredite par le rapport du 18/12. Les chiffres réels et la commande
courante sont dans le §11.**

Sans rebuild, l'exécutable du 13h53 ne contient pas le lot 478 : il faut
donc UN build, puis la même commande qu'en 6.7.

```
.\tools\ocr_diag\run.ps1 -Doc "facture.pdf", "contrat.pdf" -Pages 1 -Caps 1568,2048,4000
```

Trois réponses :

1. **La facture remonte** : les sept mots de « Notre technicien
   effectuera le metre le 28/01/19 entre 09:00 et 11:00 » et de « Metre
   valable pour une installation effectuee par nos soins » reviennent,
   `missed` tombe de 18 à 11 ( les onze misread du pied de page légal,
   que rien dans ce lot ne touche ).
2. **Le contrat ne perd rien** : il doit rester à 428 mots lus sur 436,
   `merged` à zéro, et le champ `spurious` doit rester à zéro : une
   bande de 2496 colonnes porte 16 colonnes de remplissage noir à
   droite, c'est le seul endroit où le lot peut inventer de l'encre.
3. **Le temps baisse** : 4 inférences au lieu de 6 sur un A4, donc
   environ 3,8 s au lieu de 5,6 s par page.

### 7.7 Ce que ce lot ne règle pas

1. **Le plafond du lecteur.** `kRecFrameCap` borne le cadre de la
   reconnaissance à 2048 pixels de large, soit 42 fois la hauteur de
   48 : une ligne de 1713 pixels dont les glyphes montent 25 pixels
   demande un cadre de 3289, et se fait donc écraser à 62 %. La
   référence n'a pas ce plafond, elle construit le cadre naturel
   ( `resize_norm_img` ), et le lot 477 élargissait déjà des lignes
   que les bandes élargissent plus souvent. À surveiller sur la
   prochaine mesure : si les mots retrouvés reviennent en `misread`
   sur les lignes longues, c'est ce plafond, et le correctif est une
   ligne ( 4096 ) avec les deux assertions du smoke.
2. **La mémoire de la référence.** 8,79 Mpx dans une inférence reste
   hors d'atteinte de cette machine ; le lot 479 rend 105 Mo à la
   même taille, ce qui rapproche sans suffire.
3. **Le dpi du rendu.** 300 fixes dans `screen_ocr.dart` au moment de
   ce lot. Une page immense ( A0 ) coûtait 418 Mo de raster et six
   minutes ; le lot 479 remplace ce 300 figé par les budgets de la
   référence, voir la section 8.

## 8. Le raster de tout fichier, et la mémoire du run

État au 18/12/2026, lot 479. Cette section répond à la demande « il
faut accepter tout type de DPI, que ce soit DPI 150 ou DPI 600 », et
elle rend la copie que la référence demandait.

### 8.1 Une page n'a pas de dpi

Un PDF ne porte aucune résolution : il porte une taille en points, et
l'image qui couvre la page peut être un scan à 150, 300 ou 600 dpi sans
que la page change d'un point. La référence ne lit pas ce dpi non plus :
son pipeline rend la page à un dpi choisi, puis contraint les dimensions
de l'entrée du réseau ( §7.1 ). Le dpi du fichier n'entre donc dans
aucune décision, ni chez elle, ni chez nous, et c'est ce qui rend la
réponse honnête : accepter 150 comme 600 dpi ne veut pas dire lire à
600 dpi, cela veut dire ne jamais produire un raster hors des bornes du
réseau, quelle que soit la page et quel que soit le fichier.

### 8.2 La règle, en trois constantes

`lib/pdf_editor/ocr/ocr_raster.dart`, une fonction pure,
`ocrRasterScale` :

| Constante | Valeur | Paramètre de la référence |
|---|---|---|
| `kOcrRasterDpi` | 300 | le haut du 200-300 dpi conseillé pour un PDF ( lot 399 ) |
| `kOcrRasterMinSide` | 736 | `text_det_limit_side_len`, `limit_type min` : un PLANCHER, qui agrandit |
| `kOcrRasterMaxSide` | 4000 | `text_det_max_side_limit` : un PLAFOND, qui rétrécit |

La fonction part de 300 dpi, agrandit jusqu'à ce que le côté court
atteigne 736 ( sans jamais pousser le côté long au-delà de 4000 ), puis
rétrécit jusqu'à ce que le côté long tienne dans 4000 : l'ordre du
`DetResizeForTest` de la référence. Ce que cela donne :

| Page ( points ) | 300 dpi | Politique | Raster | Mpx |
|---|---|---|---|---|
| A4 595 × 842 | 2480 × 3508 | inchangé | 2480 × 3508 | 8,7 |
| A6 298 × 420 | 1242 × 1750 | inchangé | 1242 × 1750 | 2,2 |
| étiquette 72 × 36 | 300 × 150 | × 4,9 | 1472 × 736 | 1,1 |
| A0 2384 × 3370 | 9933 × 14042 | ÷ 3,5 | 2830 × 4000 | 11,3 |
| bande 100 × 5000 | 417 × 20833 | ÷ 5,2 | 80 × 4000 | 0,3 |

La colonne Politique donne le facteur appliqué au raster de 300 dpi de
la colonne précédente.

L'A4 ne bouge pas, et c'est délibéré : la mesure des lots 476 à 478
reste comparable, donc une régression ne pourra venir que des modèles.
Un A0 passe de 164 Mpx et 69 bandes à 11,3 Mpx et 6 bandes, et son
raster de 418 Mo à 34 Mo.

Un invariant qui vaut d'être écrit : le côté long de la politique est
borné à 4000 et le côté court ne le dépasse jamais, donc le plus grand
raster qu'elle demande vaut 4000 × 4000 = 16,0 Mpx, sous les
16 777 216 pixels du `kGiantTilePixels` du worker de rendu ( lot 232 ).
Le raster demandé est donc **toujours** le raster rendu, ce qui n'était
vrai d'aucune autre politique : au delà de ce budget, le worker
rétrécit sans le dire, et une sonde cartographierait ses boîtes à
travers une taille que personne n'a rendue.

### 8.3 Ce que devient un fichier à 600 dpi

- **Un scan 600 dpi sur une A4** : la page fait toujours 595 × 842
  points, donc le raster reste 2480 × 3508, soit 300 dpi. Ce que la
  référence garderait d'un tel fichier, c'est son côté long borné à
  4000, soit 342 dpi : nous sommes 12 % en dessous, un demi-pixel de
  hauteur de glyphe sur les 5 points du pied de page légal. Le fichier
  est accepté, ses glyphes restent ceux du corps de texte, et les
  bandes du lot 478 lisent le raster à sa résolution native.
- **Un scan 150 dpi sur la même A4** : il est rendu à 300 dpi, donc
  agrandi sans invention de détail ; la référence ne l'agrandit pas
  ( son côté court de 1240 pixels passe le 736 ), mais son réseau voit
  les mêmes 1240 pixels d'information.
- **Un rendu à 600 dpi** n'est de toute façon pas atteignable dans
  cette application : 34,8 Mpx pour une A4, soit plus du double du
  budget de 16,8 Mpx que le worker de rendu applique à chaque réponse
  ( `kGiantTilePixels`, lot 232 ). Le worker ramènerait l'ask à
  3444 × 4869, soit environ 417 dpi. **417 dpi est donc la finesse
  maximale qu'une A4 puisse atteindre ici**, et le 600 dpi d'un fichier
  reste hors de portée quelle que soit la politique de la sonde. Il
  n'est pas pris : rien dans la mesure ne l'a demandé, et le §5 veut
  qu'un chiffre le demande avant le code.

### 8.4 La mémoire du run

Le tableau du §7.3 comptait quatre tampons ; celui de `run()` était
notre seule copie franche, et le lot 479 la supprime. `ocr_ort.dart`
publie `runPointer` : le tenseur du runtime pointe les octets du noyau,
aucun `malloc` ni `setAll` ne recopie l'entrée. Le vieux `run` reste
pour un appelant qui n'a qu'une `Float32List`, et l'OCR ne l'appelle
plus.

| Tampon | Bande de 2480 × 992 ( 2,46 Mpx ) | A4 à 300 dpi ( 8,7 Mpx ) |
|---|---|---|
| C++ `detIn`, notre tampon | 29,5 Mo | 104 Mo |
| la copie de `run()` du lot 338 | **0 Mo**, supprimée | **0 Mo** |
| la sortie du nœud `ReorderInput` | 29,5 Mo | 104 Mo |
| `_readTensor`, sa `Float32List.fromList` | 9,8 Mo | 35 Mo |
| le trampoline, qui recopie dans le noyau | 9,8 Mo | 35 Mo |

Les deux dernières lignes décrivaient la SORTIE à l'état du lot 479.
Le lot 481 les solde : `runPointerBorrowed` prête le pointeur, la
longueur et les dimensions du tenseur que le runtime possède, et le
noyau lit ce pointeur directement. Ni `detSync`, ni `recSync`, ni les
trampolines ne construisent une copie. Le tableau ci-dessus reste la
photographie d'avant le lot 481, pas le budget actuel ; le §10 donne
le nouveau contrat.

Avant le lot 481, une ligne de reconnaissance de 2048 colonnes
répondait 256 pas d'environ 18 700 classes, soit 19 Mo par copie. Le
tampon de logits du noyau valait 41 Mo au lot 442 ( `kRecStepsCap`
512 fois `kRecClassesCap` 20 000 floats ), puis le lot 480 l'avait
fait suivre le dictionnaire du yml, voir le §9.3. Le lot 481 supprime
ces copies et les plafonds de sortie, sans supprimer le tenseur que
le runtime alloue pour la forme réelle de la tête.

### 8.5 Le plafond du cadre, levé au lot 480

Au moment du lot 479, `kRecFrameCap` valait 2048 et `kRecStepsCap`
512 : une ligne de 2480 pixels dont les glyphes montent 25 pixels
demande un cadre de 4761, elle était donc encore COUPÉE en morceaux
par `pdfo_split_band` ( et non écrasée, puisque le morceau est borné
AVANT le cadre : le §7.7 annonçait un écrasement à 62 %, le §8.5 a
montré une coupe ). Le levier existait ( `pdfo_set_rec_max_width` ),
et le porter haut demandait de lever `kRecStepsCap` avec lui : c'est
exactement ce que fait le lot 480, avec la mémoire du logits qui suit
le dictionnaire au lieu du plafond des classes. Voir le §9 pour cet
état intermédiaire et le §10 pour la suppression des plafonds de
sortie au lot 481.

### 8.6 La mesure

**Note du lot 482 : la non-régression prédite ci-dessous n'a pas eu
lieu. Voir le §11 pour les mesures à 300, 150 et 417 dpi.**

Une seule commande, un build obligatoire ( l'exe du 13h53 n'a ni le
lot 478, ni le 479, ni le 480, ni le 481 ) :

```
.\tools\ocr_diag\run.ps1 -Doc "facture.pdf", "contrat.pdf" -Pages 1 -Caps 1568,2048,4000
```

Ce que la politique doit dire : **rien ne bouge sur les deux A4**. Les
chiffres du lot 478 doivent se reproduire au mot près, et c'est le
signe que le lot n'a touché que la géométrie du raster, pas la lecture.
Puis, pour mesurer les deux extrêmes sans rebuild ni écrasement :

```
.\tools\ocr_diag\run.ps1 -Doc "facture.pdf" -Pages 1 -Caps 1568 -Dpi 150 -NoBuild -Out "build/windows/x64/runner/Debug/ocr-probe-dpi150.jsonl"
.\tools\ocr_diag\run.ps1 -Doc "facture.pdf" -Pages 1 -Caps 1568 -Dpi 600 -NoBuild -Out "build/windows/x64/runner/Debug/ocr-probe-dpi600.jsonl"
```

`-Dpi 0` ( le défaut ) rend la politique, `-Dpi 150` et `-Dpi 600`
pincent la résolution et disent ce que la finesse achète : le temps par
page, et le sort des onze glyphes de 5 à 6 points du pied de page légal
( §6.4 ). Attention à la lecture du second : `-Dpi 600` sur une A4
demande 34,8 Mpx, le worker le ramène à 3444 × 4869 sous son budget de
16,8 Mpx, donc la ligne mesure **417 dpi** et non 600. C'est le plafond
réel de l'application, et il vaut la peine d'être connu : un chiffre en
hausse à `-Dpi 600` justifierait de lire le dpi natif de l'image de la
page, c'est-à-dire la taille de son XObject image ( `/Width`,
`/Height` ) et sa matrice, soit un lecteur d'objets de plus ; un chiffre
identique laisse le raster à 300.

### 8.7 Un dernier point, trouvé en écrivant ce lot

Le pool multiplie **toujours** la scale qu'on lui demande par le
`dpiScale` de son profil de machine ( 1,0 sur une machine standard,
0,85 sur une petite, 0,75 en économie d'énergie, lot 242 ). L'OCR
cartographiait ses boîtes avec la scale DEMANDÉE : sur une petite
machine, tous ses mots tombaient 15 % à côté, et la sonde comparait
deux géométries dont une seule avait été rendue. Le lot 479 publie
`PdfRenderClient.renderScaleFactor` et multiplie par lui, dans
`screen_ocr.dart` comme dans `ocr_probe.dart`.

## 9. Les plafonds du lecteur, levés

État intermédiaire au 18/12/2026, lot 480. Cette section répond à
l'ordre « s'il faut relever des plafonds voire les supprimer, fais-le
ou augmente-les énormément ». Deux plafonds du lecteur tombaient au
milieu d'une ligne imprimée ( `kRecFrameCap` 2048 ) et de son tampon
( `kRecStepsCap` 512 ) : ils sont levés, et la mémoire qui les
justifiait suit la ligne lue au lieu du plafond. Le lot 481 est venu
ensuite supprimer les plafonds de sortie et les copies qui les
justifiaient encore ; le §10 décrit cet état actuel. Cette section
conserve le détail du lot 480 pour ne pas réécrire l'historique.

### 9.1 Ce que la référence ne borne pas

`resize_norm_img` du lecteur construit le cadre de l'image à partir de
`max_wh_ratio`, le rapport largeur / hauteur le plus large du lot :

`imgW = floor( imgH * max( w / h ) )`, avec `imgH` = 48 et un plancher
de 320 colonnes. Aucun plafond de
largeur n'apparaît dans ce calcul : une ligne de 2480 pixels dont les
glyphes montent 25 pixels demande 4761 colonnes, et la référence les
lui donne. Le plafond de 2048 du lot 442 était donc une décision
locale, prise pour la mémoire d'un tampon, et il coupait la ligne en
morceaux avant de la lire : `pdfo_split_band` bornait le morceau à
`kRecFrameCap × hauteur / 48` pixels, soit 1066 pixels pour une ligne
de 25 pixels de haut, et trois cadres au lieu d'un.

### 9.2 Les deux constantes, et ce qui tient dedans

| Constante | Avant ( lot 442 ) | Lot 480 | Ce que cela veut dire |
|---|---|---|---|
| `kRecFrameCap` | 2048 | **16384** | 340 fois la hauteur de 48 : la ligne de 4000 pixels du raster le plus large ( `max_side_limit` du lot 479 ) est lue ENTIÈRE jusqu'à 12 pixels de glyphe |
| `kRecStepsCap` | 512 | **`kRecFrameCap / 4 + 16` = 4112** | dérivée du cadre, les deux ne peuvent plus dériver l'une de l'autre ( le pire cas du lecteur divise par 4, plus les 16 pas de remplissage ) |

Le plafond de 16384 ne coupe plus rien de réel : aucune boîte du
détecteur ne descend sous 12 pixels de haut sur un raster de 4000
pixels de large, et une ligne plus fine n'est de toute façon pas
lisible. Il reste comme garde d'une pièce dégénérée : un filet de
4000 pixels de large et 1 pixel de haut demanderait 192 000 colonnes
de cadre, et c'est ce que le plafond intercepte.

Le setter suit : `pdfo_set_rec_max_width` borne désormais à 16384,
`pdfo_rec_max_width` répond 16384 par défaut, et le repli sur les 320
du lot 402 ( pour un modèle exporté sur une largeur fixe ) ne change
pas d'un caractère. La seconde ligne du tableau est historique : le
lot 481 supprime `kRecStepsCap` avec le tampon qu'il dimensionnait,
tandis que `kRecFrameCap` et ce repli restent en place ( §10.2 ).

### 9.3 La mémoire suit la ligne, pas le plafond

Le tampon des logits valait `kRecStepsCap × kRecClassesCap`, soit
512 × 20 000 floats, **41 Mo alloués pour toute ligne**, quelle que
soit sa largeur. Le lot 480 le dimensionne sur ce que la ligne demande
vraiment :

- le nombre de pas suit le cadre au rapport mesuré du modèle, qui
  divise la largeur par huit ( la mesure du lot 442 lit 2048 colonnes
  comme 256 pas ) ;
- le nombre de classes suit le dictionnaire du yml plus huit ( le
  blanc, l'espace et la marge d'un export ), le dictionnaire embarqué
  `ppocrv6_small_rec.yml` portant 18 708 entrées ( `ocrBaseDictChars` ),
  soit 18 710 classes, contre les 20 000 du plafond ;
- `gRecClassesSeen` retient ce que la tête a répondu, pour qu'un
  modèle de 18 710 classes ne paie pas deux fois la croissance du
  tampon.

| Ligne lue | Cadre | Pas | Logits ( 18 710 classes ) |
|---|---|---|---|
| ligne d'A4 de 1066 pixels ( avant, coupée ) | 2046 | 512 | 41 Mo |
| ligne d'A4 de 2480 pixels, ENTIÈRE ( lot 480 ) | 4761 | 611 | **45,7 Mo** |
| ligne de 4000 pixels d'un raster au maximum | 8000 | 1016 | 76,0 Mo |
| pièce dégénérée au plafond | 16384 | 2064 | 154,5 Mo |

Lire la ligne entière coûte donc 4,7 Mo de plus sur une A4, et les
deux dernières lignes ne se paient que si la page les demande.

Une tête qui répondirait plus de pas ou plus de classes que le
dictionnaire de son yml n'est jamais appelée « refusée » : le tampon
prend le pire cas du cadre ( un pas pour quatre pixels, jamais les
4112 du plafond, qui réserveraient 329 Mo pour 320 colonnes ) et le
plafond des classes, puis l'appel repart une fois. C'est le garde du
lot : un refus, ici, ferait retomber toute la page sur les 320 du lot
402, c'est-à-dire perdre la page pour un tampon trop court.

Tout ce dimensionnement décrivait le lot 480. Au lot 481, la forme
dynamique de la tête est lue après `Run` dans le tenseur possédé par
ONNX Runtime : le noyau emprunte ce tenseur au lieu d'en allouer un
second, et les copies Dart disparaissent avec lui. Les chiffres du
tableau restent utiles pour donner l'ordre de grandeur du tenseur réel,
mais ils ne décrivent plus un tampon du noyau. Voir le §10.3.

### 9.4 Ce qui reste borné, et pourquoi

1. **Le plafond du détecteur**, 1568 pixels de côté par défaut, reste
   en place. Ce n'est pas un plafond de lecture : le lot 478 lit la
   page en BANDES à sa résolution native, ce que la référence ne fait
   pas ( elle réduit la page entière sous son `max_side_limit` ). Le
   plafond borne une seule inférence, et cette machine refuse 6,23 Mpx
   ( mesuré, lot 476 ) contre 8,79 Mpx pour une A4 à 300 dpi. Le
   relever au-delà de 2500 ferait tomber l'application, pas lire mieux.
   La sonde peut déjà demander 4000 ( `-Caps 4000` ), le jour où la
   mesure d'une autre machine le justifiera.
2. **Le plancher de confiance**, `kOcrMinScore` 0.5, reste en place :
   c'est un plancher, pas un plafond, et la référence ne jette rien
   ( `text_rec_score_thresh` 0.0 ). La sonde compte déjà les boîtes
   sous ce plancher ( champ `below` ), donc la décision appartient à
   une mesure, pas à ce lot.
3. **`kRecClassesCap` 20000** était encore, au lot 480, le plafond
d'une tête qui répondrait plus de classes que son propre yml. Le lot
481 le supprime : la tête prête son nombre réel de classes et le noyau
valide sa longueur, sans plafond local ( §10.2 ).

### 9.5 La mesure

**Note du lot 482 : les compteurs ont régressé au lieu de rester
stables. Cette prédiction est conservée pour l'historique, le §11 donne
la mesure et le correctif courant.**

Un seul build, puis la même commande que le lot 479, et la prédiction
est double :

```
.\tools\ocr_diag\run.ps1 -Doc "facture.pdf", "contrat.pdf" -Pages 1 -Caps 1568,2048,4000
```

- sur les deux A4, les compteurs ne doivent pas bouger ( facture
  `read` 316 / `missed` 18, contrat 428 sur 436, `merged` 0 ) : le
  raster est le même et une ligne de 2480 pixels tenait déjà dans les
  deux cadres ;
- le temps par page doit BAISSER un peu : une ligne longue répond un
  cadre au lieu de trois, donc trois inférences en moins par bande
  dense.

Le gain du lot se lit sur une page qui porte une ligne plus large que
1066 pixels, c'est-à-dire les pieds de page légaux et les lignes de
tableau, exactement les endroits où le §6.4 comptait onze glyphes
perdus.

## 10. Les sorties empruntées, lot 481

### 10.1 La forme dynamique interdit de deviner un tampon

Paddle ne borne ni le nombre de pas ni le nombre de classes de la tête
de reconnaissance. La forme de sa sortie est dynamique, `[-1, -1,
18710]` pour le modèle épinglé : les pas ne sont connus qu'après le
`Run` d'ONNX Runtime. Préallouer ce tenseur obligerait donc soit à
deviner sa forme, soit à faire une première inférence pour la mesure
puis une seconde pour la lire. Les plafonds des lots 442 à 480 étaient
les deux réponses locales à ce problème, et elles coupaient ou
refusaient des lignes que la référence lit.

L'API C d'ONNX Runtime offre la troisième réponse. `Run` accepte des
sorties nulles et alloue alors les `OrtValue` ; `GetTensorMutableData`
donne un pointeur valide jusqu'à la destruction de la valeur. Les
en-têtes 1.32 présents dans `Downloads` le spécifient : `Run` pour
l'allocation des sorties, `CreateTensorWithDataAsOrtValue` pour la
durée de vie de l'entrée empruntée, et `GetTensorMutableData` pour
celle du pointeur de sortie. Le lot 481 emprunte ce pointeur au lieu
de le copier.

Les deux callbacks C répondent maintenant `const float** out`,
`int* outLength` et les dimensions réelles. `runPointerBorrowed`
conserve l'`OrtValue` dans sa session ; le noyau C++ lit `prob` et
`logits` directement pour le post-traitement, l'argmax et le score.
Le chemin OCR de Dart ne fait plus ni `Float32List.fromList`, ni
`setAll` sur une sortie.

### 10.2 Les plafonds supprimés, et ceux qui restent

- `kRecStepsCap` est supprimé. Les pas sont ceux de la forme réelle.
- `kRecClassesCap` et `gRecClassesSeen` sont supprimés. Les classes
  sont celles de la tête, comparées à chaque `recSync` au nombre attendu
  par le dictionnaire, et `outLength == steps * classes` valide leur
  longueur.
- La boucle de retry qui agrandissait le tampon de logits est
  supprimée. Une tête de 40 classes avec un yml de 4 entrées est lue
  en UN appel, ce que le smoke épingle.
- `kRecFrameCap` reste à **16384**. Il borne le vecteur d'ENTRÉE
  `recFrame` et une pièce dégénérée, pas la sortie du runtime.
- Le repli sur 320 reste réservé à un vrai refus du modèle, par
  exemple un export à largeur fixe. Ce n'est plus un retry de tampon.
- Le plafond détecteur reste à **1568** par défaut : la mémoire
  mesurée du §9.4 ne permet pas de le relever aveuglément. La sonde
  peut toujours demander 4000.
- `kOcrMinScore` reste à 0.5 : c'est un plancher de filtre, pas un
  plafond de forme, et la sonde compte déjà les mots sous ce seuil.

### 10.3 La durée de vie et la mémoire

Le worker ne traite qu'une reconnaissance à la fois. `releaseOutputs`
libère les sorties des deux sessions avant chaque nouvelle inférence,
la closure native l'appelle dans son `finally`, et `close` libère
encore les valeurs avant les sessions. Un pointeur n'est donc jamais
lu après sa libération : le noyau termine le post-traitement d'une
carte ou d'une ligne avant que le callback suivant ne réutilise le
runner.

Les anciens `run` et `runPointer` restent pour compatibilité avec un
appelant qui veut une `Float32List`. L'OCR ne les appelle plus : il
marche `runPointerBorrowed` pour le détecteur comme pour le lecteur.

| Copie dupliquée supprimée | Exemple | Avant lot 481 | Maintenant |
|---|---|---:|---:|
| `_readTensor`, détecteur | bande de 2,46 Mpx | 9,8 Mo | **0 Mo** |
| trampoline du détecteur | bande de 2,46 Mpx | 9,8 Mo | **0 Mo** |
| vecteur C++ `prob` | bande de 2,46 Mpx | 9,8 Mo | **0 Mo** |
| `_readTensor`, détecteur | A4 à 300 dpi | 35 Mo | **0 Mo** |
| vecteur C++ `logits` | cadre 4761, 611 × 18 710 | 45,7 Mo | **0 Mo** |
| copie Dart puis trampoline | même ligne | 45,7 Mo chacune | **0 Mo chacune** |

Zéro ici veut dire zéro COPIE DUPLIQUÉE, pas zéro tenseur. ONNX
Runtime alloue toujours la sortie à sa forme réelle, et ses
activations restent dans le pic mémoire. Le gain est la suppression
des secondes et troisièmes exemplaires, pas la suppression du calcul.

### 10.4 La mesure, résultat

La mesure a tourné avec l'exécutable de 14h52, postérieur aux sources
de 14h41 et 14h46, et avec les rapports de 14h57 et 14h58. Elle
contredit la non-régression prédite : le lot 481 supprime bien des
copies, mais les compteurs de lecture ne sont pas restés stables. Le
§11 conserve les chiffres et ouvre le lot 482.

## 11. La régression mesurée et le contrat d'erreur, lot 482

### 11.1 Les chiffres réels du 18/12

Référence du lot 477 : facture `read` 316 / `missed` 18 / `merged` 2 /
`misread` 26 ; contrat `read` 428 / `merged` 0 / `misread` 7. Les
rapports courants donnent :

| Document et raster | Cap | Boîtes | read | missed | empty | merged | misread | ms |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| facture, 300 dpi | 1568 | 98 | 305 | 38 | 0 | 2 | 17 | 4456 |
| facture, 300 dpi | 2048 | 97 | 303 | 33 | 0 | 2 | 24 | 5469 |
| contrat, 300 dpi | 1568 | 56 | 427 | 1 | 0 | 2 | 6 | 4870 |
| contrat, 300 dpi | 2048 | 235 | 410 | 3 | 8 | 4 | 11 | 6363 |
| facture, 150 dpi | 1568 | 101 | 256 | 33 | 0 | 4 | 69 | 3187 |
| facture, 417 dpi | 1568 | 96 | 299 | 42 | 0 | 2 | 19 | 6726 |

La couche vaut 362 mots pour la facture et 436 pour le contrat. Le champ
`below` vaut zéro partout sauf au contrat 2048, où il vaut 1. Le champ
`spurious` de premier niveau vaut 2 sur la facture à 300 dpi, 4 puis 5
sur le contrat à 1568 puis 2048, et 3 sur les deux rasters extrêmes.
Les deux caps 4000 sont refusés après 120002 ms et ne mesurent rien ;
ils ne sont pas relancés avant d'avoir traité le mur mémoire.

Le temps du cap 1568 baisse par rapport au lot 477, mais la qualité
baisse aussi. Comme les lots 478 à 481 ont changé la géométrie, le
raster et les copies en même temps, cette série ne permet pas d'attribuer
le gain de temps à une seule d'entre elles.

### 11.2 Ce que les mots bruts isolent

- Les 20 mots des deux lignes « Notre technicien ... 11:00 » et « Metre
  valable ... soins » sont absents aux caps 1568 et 2048, à 150 dpi et
  à 417 dpi. Les bandes du lot 478 ne les ont donc pas fait revenir,
  contrairement à sa prédiction.
- Les six mots de « DEPLACEMENT METRE REMBOURSABLE A LA POSE » sont
  absents à 1568 et à 417 dpi, mais présents à 2048 et à 150 dpi. Le
  seul découpage en cellules ne suffit pas à expliquer ce comportement.
- Au contrat, le titre a la même boîte `[507, 419, 1461, 44]` aux deux
  caps. À 1568 il est lu « ANNEXE AUX CONDITIONS PARTICULIERES DU
  CONTRAT DE RESERVATION » avec le score 0.997746 ; à 2048 il ne
  répond qu'un espace, avec le score 0.405465. À coordonnées et raster
  identiques, le recadrage devrait être identique : la géométrie seule
  n'explique pas cette différence.
- Les 49 boîtes strictement identiques de la facture gardent le même
  texte et le même score entre les deux caps. Six des sept boîtes
  communes du contrat sont également identiques au bit près. Il n'y a
  donc pas de corruption générale des sorties empruntées.
- Le contrat 2048 produit 235 boîtes contre 56 à 1568, avec des
  troncatures comme `CONSISTANC`, `NISTRATIVE`, `station` et
  `RESERVATAI`. Cela fait penser à un état de reconnaissance qui change
  en cours de page, pas à une simple couture du détecteur.

Ces faits ne permettent pas encore d'accuser le trio `ceil`, ratio
unique et remplissage noir du §1. Le lot 482 ne change donc aucune de
ces trois règles.

### 11.3 Le défaut de contrat corrigé

Avant le lot 482, tout `!lineRead` posait `refused`, y compris une
erreur ORT -3. Le noyau baissait alors `gRecMaxWidth` à 320 pour toute
la page, réessayait le crop, puis abandonnait ses mots si le repli
échouait aussi, tandis que la page retournait un succès. Le plafond
abaissé pouvait dégrader toutes les lignes suivantes. Ce chemin pouvait
donc produire exactement une perte silencieuse avec `note: null`.

Le correctif est volontairement étroit :

- seul le code 4, refus EXPLICITE de la largeur, peut déclencher le
  repli à 320 et conserver la compatibilité d'un export à largeur fixe ;
- toute autre erreur négative du callback est renvoyée inchangée,
  sauf -1, réservé aux tampons de sortie trop courts et converti en -6
  pour ne jamais déclencher leur retry Dart ;
- un code zéro avec une sortie nulle, des dimensions invalides ou une
  longueur incohérente répond -6 ;
- une erreur inattendue positive répond aussi -6, jamais un nombre de
  mots qui ferait lire hors du tampon Dart ;
- le `RecCapGuard` restaure le plafond quand la page sort, y compris
  sur ces nouveaux chemins d'erreur.

Le smoke injecte maintenant `broken.error = -3`,
`reserved.error = -1` et `malformed.badOutput = 1`. Il épingle un seul
appel, les codes -3 et -6, les compteurs de sortie à zéro et le plafond
toujours à 16384. Le binding Dart journalise également `steps`,
`classes`, `length` et le pointeur nul d'une sortie malformée au lieu de
retourner un -1 silencieux. Les anciens cas `narrow.maxW = 320` et
`dead.maxW = 1` restent en place. `test/pdf_ocr_lot482_test.dart`
épingle ce contrat dans les sources.

Ce correctif ne prétend pas encore avoir expliqué la régression. La
prochaine mesure tranchera : une `note` de lecteur révèlera l'erreur
précédemment masquée ; des compteurs identiques avec `note: null`
excluront ce chemin et imposeront une trace `recW`, code, pas, classes
et repli pour chaque boîte. Dans les deux cas, on mesure avant de
toucher à la géométrie.

### 11.4 Les commandes de la mesure du lot 482

Un build est obligatoire pour le C++ du lot 482. Les sorties sont
nommées pour ne pas écraser les rapports qui prouvent la régression :

```
.\tools\ocr_diag\run.ps1 -Doc "C:\Users\olivl\Downloads\2019-01-12 - Lapeyre - Factures - OCR NAPS2.pdf", "C:\Users\olivl\Downloads\2016-12-17 - Contrat de Réservation - Conditions Particulières - Annexe - OCR NAPS2.pdf" -Pages 1 -Caps 1568,2048 -Out "build/windows/x64/runner/Debug/ocr-probe-lot482.jsonl"
.\tools\ocr_diag\run.ps1 -Doc "C:\Users\olivl\Downloads\2019-01-12 - Lapeyre - Factures - OCR NAPS2.pdf" -Pages 1 -Caps 1568 -Dpi 150 -NoBuild -Out "build/windows/x64/runner/Debug/ocr-probe-lot482-dpi150.jsonl"
.\tools\ocr_diag\run.ps1 -Doc "C:\Users\olivl\Downloads\2019-01-12 - Lapeyre - Factures - OCR NAPS2.pdf" -Pages 1 -Caps 1568 -Dpi 600 -NoBuild -Out "build/windows/x64/runner/Debug/ocr-probe-lot482-dpi600.jsonl"
```

`-Dpi 600` mesure toujours environ 417 dpi sur cette A4 sous le budget
du worker. Il ne faut pas relancer 4000 dans cette série.

### 11.5 L'état des validations

Les contrôles statiques du lot 482 vérifient le CRLF, l'ASCII du nouveau
code, l'équilibre des délimiteurs des fichiers de production et l'unicité
des nouvelles épingles. Les anciennes épingles principales sont
conservées. Aucun `dart`, `flutter`, compilateur C++ ou `git` n'est
disponible dans cet environnement : ni le build, ni `flutter test`, ni
le smoke natif n'ont été exécutés ici. La CI devra les juger. À ce stade,
rien n'était commité pour les lots 476 à 482.

### 11.6 La mesure après le correctif

Olivier a compilé le lot 482 : l'exécutable de 15h14 est postérieur aux
sources de 15h10 à 15h12. Le rapport `ocr-probe-lot482.jsonl` contient
quatre lignes et `ocr-probe-lot482-dpi150.jsonl` une ligne. Aucun nouveau
rapport `lot482-dpi600` n'a été trouvé.

| Document et raster | Cap | Boîtes | read | missed | empty | merged | misread | ms |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| facture, 300 dpi | 1568 | 98 | 305 | 38 | 0 | 2 | 17 | 4554 |
| facture, 300 dpi | 2048 | 97 | 303 | 33 | 0 | 2 | 24 | 5557 |
| contrat, 300 dpi | 1568 | 56 | 427 | 1 | 0 | 2 | 6 | 5032 |
| facture, 150 dpi | 1568 | 101 | 256 | 33 | 0 | 4 | 69 | 3297 |

Après `jq -S 'del(.millis)'`, les `diff` ne trouvent aucune différence
dans les sorties brutes de la facture à 1568 et 2048, du contrat à 1568
et de la facture à 150 dpi. Seuls les temps changent sur ces chemins.
Le contrat d'erreur du lot 482 n'a donc rien changé sur les chemins
valides mesurés.

Le contrat à 2048 a cette fois répondu zéro boîte avec
`note: "recognize: refused"` après 120004 ms. La ligne 18949 de
`design-debug.log` porte seulement `TimeoutException after 0:02:00`, sans
erreur ORT ni sortie malformée. L'ancienne série avait produit 235 boîtes
en 6363 ms. Ce timeout ne peut pas être attribué au patch sans nouvelle
mesure. Il ne faut toujours pas relancer 4000.

La condition prévue pour ajouter une trace par crop est donc remplie :
les chemins valides sont identiques et le cas qui reste inexpliqué est
un timeout. Le lot 483 ajoute cette observation sans changer la
géométrie.

## 12. La trace de reconnaissance opt-in, lot 483

### 12.1 Le principe

La trace répond à une question mesurable : pour une même boîte, le crop
et ses octets normalisés sont-ils identiques, et que répond la session ?
Elle ne modifie ni le détecteur, ni le splitter, ni le trio `ceil`, ratio
unique et remplissage noir du §1. Elle ne change ni `kRecFrameCap = 16384`,
ni le détecteur 1568, ni `kOcrMinScore = 0.5`.

- même boîte et même hash mais sortie différente : privilégier l'état de
  la session et la durée de vie des tenseurs ;
- hash différent : comparer crop, prétraitement et raster avant toute
  modification ;
- `fallback = 1` : confirmer la baisse du plafond de page à 320 ;
- `attempt = 1` : identifier le retry après un refus explicite code 4 ;
- dernière trace avant un timeout : identifier le crop bloquant.

### 12.2 Le contrat ajouté

La structure native `PdfoRecTrace` porte six `int32` : `x`, `y`, `w`,
`h`, `attempt`, `fallback`. Le noyau remplit les coordonnées depuis
`seg`, le numéro depuis la boucle et `fallback` depuis
`gRecMaxWidth == kRecMaxWidth`. Le dernier paramètre du callback
existant `PdfoRecFn` reçoit cette structure. Aucun export natif n'est
ajouté. L'ABI change : le C++ et le Dart doivent être recompilés
ensemble.

Le module Dart séparé `ocr_rec_trace.dart` porte la structure FFI, le
booléen désactivé par défaut, le setter et le helper. Cette séparation
préserve le contrat du lot 479 : `ocr_native.dart` ne contient toujours
aucun `chw.asTypedList`. Quand la trace est active seulement, le helper
crée une vue des `3 * recW * recH * 4` octets CHW, calcule leur SHA-256
avec `package:crypto` et journalise boîte, `recW`, `recH`, code, steps,
classes, length, attempt, fallback et hash. Il capture toutes ses
exceptions, y compris celles du journal, pour ne jamais casser
l'inférence.

Le callback trace le succès code 0, le contexte absent -2, l'erreur
d'exécution -3 et la sortie malformée -6. `steps`, `classes` et `length`
sont nuls lorsqu'aucune sortie n'existe. Le worker lit
`Platform.environment['OCR_TRACE_REC'] == '1'`. Le harnais reçoit
`[switch]$TraceRec`. Le script efface toute variable résiduelle avant le
build, ne la pose qu'autour de chaque enfant et la retire dans un `finally`.
Hors diagnostic, il n'y a ni hash ni ligne de trace.

Le smoke capture `firstTrace` et `secondTrace`. Il épingle les
coordonnées de `forty.firstTrace` contre `words[0]`, le passage de
`narrow` de attempt 0 / fallback 0 à attempt 1 / fallback 1, et un seul
appel tracé pour `broken`. `test/pdf_ocr_lot483_test.dart` épingle ces
contrats et l'activation fermée par défaut.

### 12.3 Les commandes de mesure

Commencer par le contrat 2048 seul. Cette commande compile l'ABI nouvelle
puis active la trace, avec une sortie qui n'écrase aucun rapport
précédent :

```
.\tools\ocr_diag\run.ps1 -Doc "C:\Users\olivl\Downloads\2016-12-17 - Contrat de Réservation - Conditions Particulières - Annexe - OCR NAPS2.pdf" -Pages 1 -Caps 2048 -TraceRec -Out "build/windows/x64/runner/Debug/ocr-probe-lot483-contract2048.jsonl"
Select-String -Path ".\build\windows\x64\runner\Debug\design-debug.log" -Pattern "ocr rec trace:"
```

Mesurer ensuite les autres cas sans recompiler et sans relancer 4000 :

```
.\tools\ocr_diag\run.ps1 -Doc "C:\Users\olivl\Downloads\2019-01-12 - Lapeyre - Factures - OCR NAPS2.pdf", "C:\Users\olivl\Downloads\2016-12-17 - Contrat de Réservation - Conditions Particulières - Annexe - OCR NAPS2.pdf" -Pages 1 -Caps 1568 -TraceRec -NoBuild -Out "build/windows/x64/runner/Debug/ocr-probe-lot483-caps1568.jsonl"
.\tools\ocr_diag\run.ps1 -Doc "C:\Users\olivl\Downloads\2019-01-12 - Lapeyre - Factures - OCR NAPS2.pdf" -Pages 1 -Caps 2048 -TraceRec -NoBuild -Out "build/windows/x64/runner/Debug/ocr-probe-lot483-invoice2048.jsonl"
.\tools\ocr_diag\run.ps1 -Doc "C:\Users\olivl\Downloads\2019-01-12 - Lapeyre - Factures - OCR NAPS2.pdf" -Pages 1 -Caps 1568 -Dpi 150 -TraceRec -NoBuild -Out "build/windows/x64/runner/Debug/ocr-probe-lot483-dpi150.jsonl"
.\tools\ocr_diag\run.ps1 -Doc "C:\Users\olivl\Downloads\2019-01-12 - Lapeyre - Factures - OCR NAPS2.pdf" -Pages 1 -Caps 1568 -Dpi 600 -TraceRec -NoBuild -Out "build/windows/x64/runner/Debug/ocr-probe-lot483-dpi600.jsonl"
```

Le SHA-256 de chaque cadre peut ralentir la série et aggraver un timeout.
Les millisecondes tracées ne sont pas comparables aux séries sans trace.
Si le timeout change, rejouer le même cas sans `-TraceRec` comme témoin.
La trace reste désactivée hors diagnostic.

### 12.4 L'état des validations

Les contrôles statiques vérifient le CRLF, l'ASCII, les délimiteurs du
code hors chaînes et commentaires, les nouvelles épingles et les
épingles de source des lots 476 à 483. Les calculs purs des lots 479 et
480 ont été recalculés séparément. `releaseOutputs();` vaut toujours 3,
`releaseBorrowed();` reste au moins 2, les anciens plafonds de sortie
sont absents et aucun export `PdfoRecTrace` n'a été ajouté.

Une épingle obsolète du lot 478 a aussi été corrigée : le test attend
maintenant `g.ex = axisExtent(w)` et
`if (size <= kDetLongLimit) return size;`, au lieu de l'ancienne
expression inlinée. Aucun code de production n'a changé pour cette
correction de test.

Aucun `dart`, `flutter`, compilateur C++, `git` ou PowerShell n'est
disponible ici : ni le build, ni `flutter test`, ni le smoke natif ni le
harnais n'ont été exécutés dans cet environnement. La CI et le build
d'Olivier devront les juger. Rien n'est commité pour les lots 476 à 483.

## 13. Les marqueurs d'étape, lot 484

### 13.1 Ce que la première trace du lot 483 a mesuré

Olivier a compilé le lot 483 : `LestangPdfEditor.exe` date de 15h36, après
les sources C++ et Dart de 15h23 à 15h24 et le harnais de 15h34. Le rapport
`ocr-probe-lot483-contract2048.jsonl` contient une ligne : zéro boîte,
`note: "recognize: refused"`, 436 mots manqués et 120692 ms.

Le journal porte bien `recognition trace enabled`, puis la demande et
`engine ready, 18710 classes`. Il ne porte aucune ligne `ocr rec trace:`
et aucune `ocr rec trace refused:`. Le helper du lot 483 n'écrivait qu'après
`infer.recSync` : cette absence ne permettait donc pas de distinguer une
détection bloquée, une conversion RGB bloquée ou une première reconnaissance
bloquée. Il ne faut rien déduire de plus de ce résultat.

Après `jq -S 'del(.millis)'`, ce rapport est strictement identique à la
ligne contrat 2048 du lot 482. Les deux séries répondent zéro boîte avec
les mêmes 436 mots manqués, en 120004 ms puis 120692 ms. Le symptôme est
reproductible, sa cause reste inconnue. Aucun plafond 4000 n'a été relancé.

### 13.2 Les marqueurs ajoutés sans changer la géométrie

Le lot 484 ne modifie ni le C++, ni l'ABI, ni le détecteur, ni le splitter,
ni le trio `ceil` / ratio unique / remplissage noir. Il conserve
`kRecFrameCap = 16384`, le détecteur 1568 et `kOcrMinScore = 0.5`.

Toujours sous le même interrupteur `OCR_TRACE_REC == '1'`, donc sous
`-TraceRec` et désactivé par défaut :

- `ocr stage trace: stage=rgb phase=begin / end` encadre la conversion
  pixel par pixel de `OcrEngine.recognize` ;
- `stage=page phase=begin / return / retry` encadre l'appel natif complet ;
- `stage=det phase=begin / end` encadre chaque inférence du détecteur ;
- `ocr rec begin:` écrit la boîte, `recW`, `recH`, `attempt` et `fallback`
  AVANT `infer.recSync`, sans lire les octets CHW et sans calculer de hash ;
- `stage=rec phase=return` écrit le retour de `recSync`, avant la validation
  de la sortie et avant le SHA-256 ;
- la ligne `ocr rec trace:` du lot 483 reste la trace de fin, avec le code,
  la forme de sortie et le SHA-256 des octets normalisés.

Toutes ces fonctions capturent leurs propres exceptions. La dernière ligne
avant expiration se lit ainsi :

- `rgb begin` sans `rgb end` : conversion RGB ;
- `rgb end` sans `page begin` : frontière entre la conversion et l'appel natif ;
- `page begin` sans `det begin` : copie ou préparation dans le binding natif ;
- `det begin` sans `det end` : inférence du détecteur ;
- `ocr rec begin:` sans `stage=rec phase=return` : inférence du lecteur ;
- `stage=rec phase=return` sans `ocr rec trace:` : validation, hash ou
  journalisation de fin du crop ;
- `page return` sans réponse du worker : décodage ou libération de fin de page.

Le parcours de la sonde déclare maintenant son worker hors du `try` et le
dispose dans un `finally`. Une exception de rendu, de couche texte ou de
rapport ne laisse donc plus une inférence active avant le plafond suivant.

`test/pdf_ocr_lot484_test.dart` ajoute quatre contrats de source : interrupteur
et coût du marqueur de début, ordre des marqueurs, nettoyage du worker et
préservation de la géométrie et de l'ABI du lot 483.

### 13.3 La mesure suivante

Recompiler le Dart modifié, puis rejouer SEUL le contrat 2048 avec une sortie
neuve. Ne pas utiliser `-NoBuild` pour cette première mesure du lot 484 :

```
.\tools\ocr_diag\run.ps1 -Doc "C:\Users\olivl\Downloads\2016-12-17 - Contrat de Réservation - Conditions Particulières - Annexe - OCR NAPS2.pdf" -Pages 1 -Caps 2048 -TraceRec -Out "build/windows/x64/runner/Debug/ocr-probe-lot484-contract2048.jsonl"
Select-String -Path ".\build\windows\x64\runner\Debug\design-debug.log" -Pattern "ocr stage trace:", "ocr rec begin:", "ocr rec trace:", "TimeoutException"
```

Les autres cas de §12.3 attendent la lecture de cette trace. Ne pas relancer
4000 et ne pas modifier la géométrie avant que la dernière ligne nomme une
étape. Les temps tracés restent non comparables aux séries sans trace.

Les contrôles statiques du lot 484 vérifient le CRLF, l'ASCII, les délimiteurs
hors commentaires et chaînes, les 19 contrats ciblés des lots 476, 479 et
481 à 484, et les quatre tests du nouveau fichier. Aucun `dart`, `flutter`, compilateur C++,
`git` ou PowerShell n'est disponible ici : ni build, ni `flutter test`, ni
smoke natif ni harnais n'ont été exécutés. Rien n'est commité pour les lots
476 à 484.

### 13.4 La mesure du lot 484 : quatre crops lus, puis ORT et un crash

Olivier a lancé la commande du §13.3. Flutter a annoncé un build Debug réussi
en 14,6 s et la sonde est sortie avec le code 0. Le rapport
`ocr-probe-lot484-contract2048.jsonl` contient zéro boîte, zéro mot pour 436
dans la couche, 9030 ms et l'ancienne note générique `recognize: refused`.
Ces 9030 ms ne prouvent pas que le timeout est corrigé : le client écrit ensuite
`the client dies (worker died, exit 3221226505)`. Le code décimal vaut
`0xC0000409`, `STATUS_STACK_BUFFER_OVERRUN`.

Les artefacts ont été relus avant d'accuser un build obsolète. Le noyau date de
15h48, l'exe et `pdf_ocr_native.obj` de 15h36. Les journaux de compilation et de
liaison incluent bien le source OCR, et l'objet contient `PdfoRecTrace`. Le
couple natif 483 / Dart 484 partage donc la même ABI. Surtout, le contrôle
corrigé `Select-String -SimpleMatch -Quiet`, sans `-Raw`, renvoie `True` pour
`ocr stage trace: stage=` dans le noyau du bundle : le Dart du lot 484 est bien
chargé. L'ancienne forme `-Raw -Quiet` est invalide et ne doit pas être reprise.

Le premier journal du projet ne montrait aucun marqueur, mais cette observation
était au mauvais endroit. Le worker confiné exécute l'exe copié dans le bundle
AppContainer. `designDebugLog` écrit à côté de `Platform.resolvedExecutable`,
donc les marqueurs du worker vont dans le `design-debug.log` DU BUNDLE. Le parent
ne relaye que `worker-debug.log` dans `_die`. L'absence de marqueurs dans le
journal du projet ne prouve donc pas un crash avant RGB.

Le journal du bundle nommé par WER contient au contraire toute la séquence. RGB
commence et finit, la page commence, trois appels du détecteur commencent et
finissent, puis quatre reconnaissances réussissent avec leur `rec return` et
leur `ocr rec trace:`. Le cinquième crop donne la fin décisive :

```
2026-12-18T15:48:26.512882 ocr rec begin: box=507,419,1461,44 recW=1593 recH=48 attempt=0 fallback=0
2026-12-18T15:48:26.565883 ocr native: the reader 1593x48: Bad state: onnxruntime 6: Non-zero status code returned while running Add node. Name:'Add.204' Status Message: bad allocation
```

Après cette erreur ORT, il n'y a ni `stage=rec phase=return`, ni trace d'erreur
`ocr rec trace:`, ni `page return`. Le worker meurt ensuite avec
`0xC0000409`. L'événement Application 1000 de 15h48:26 et l'événement 1001
nomment `flutter_windows.dll`, offset `0x0000000001263149`, code `0xc0000409`.
C'est le point de détection, pas encore la preuve de l'origine de la corruption.

Le crash avant RGB est donc écarté. À ce stade, le chemin qui suit l'exception
ORT était un suspect, pas une cause prouvée. Le témoin sans trace du §13.5 a
ensuite expiré sans réponse `-3` : le hash CHW ne suffit donc pas à expliquer le
témoin. Le wrapper ORT libère le tenseur d'entrée dans `finally` et ne libère
pas les floats appartenant à l'appelant ; le vecteur C++ `recFrame` reste vivant
pendant le callback. Aucun use-after-free n'est prouvé. Aucune géométrie n'a été
changée et 4000 n'a pas été relancé.

### 13.5 Le témoin sans trace : timeout et boîte abort()

Olivier a exécuté le même contrat 2048 sur le binaire et le noyau du lot 484,
SANS recompiler et SANS `-TraceRec`. Cette mesure est terminée, ne pas la
relancer à l'aveugle :

```
.\tools\ocr_diag\run.ps1 -Doc "C:\Users\olivl\Downloads\2016-12-17 - Contrat de Réservation - Conditions Particulières - Annexe - OCR NAPS2.pdf" -Pages 1 -Caps 2048 -NoBuild -Out "build/windows/x64/runner/Debug/ocr-probe-lot484-contract2048-notrace.jsonl"
```

Le rapport est un JSONL valide d'une ligne : page 1, cap 2048, zéro boîte, zéro
mot pour 436 dans la couche, `millis=120761`, `missed=436` et
`note="recognize: refused"`. La note générique est attendue : le binaire mesuré
reste le lot 484, antérieur à la propagation de la cause du lot 485.

Le journal du parent montre le worker démarré à 16:05:18, `engine ready, 18710
classes`, puis `TimeoutException after 0:02:00` à 16:07:18 et `the client dies
(worker died)`. Il n'y a pas eu de retour `-3` propre. Hors `-TraceRec`,
`traceOcrStage`, `traceOcrRecBegin` et `traceOcrRec` retournent immédiatement :
l'absence de nouveaux marqueurs est donc attendue. La ligne `ocr native:` du
catch est inconditionnelle, mais son absence ne prouve pas que le catch a été
atteint.

La capture fournie pour ce lancement montre `Microsoft Visual C++ Runtime
Library`, `Debug Error!`, `abort() has been called`, avec le programme dans le
bundle AppContainer. Ce n'est pas une erreur de syntaxe PowerShell. La capture
ne donne toutefois ni PID, ni module fautif, ni code d'exception, ni pile. Sa
correlation précise avec le timeout et avec l'ancien `0xC0000409` reste à
établir par un événement WER ou un dump horodaté.

Le hash de trace ne suffit donc pas à expliquer le témoin. Les pistes restent la
gestion native de l'erreur ORT, le retour FFI et le nettoyage, sans conclusion
prématurée. Si la boîte CRT est encore ouverte, choisir `Abandonner` pour
terminer le worker bloqué. Ne pas choisir `Ignorer` ; `Recommencer` seulement si
un débogueur est volontairement attaché.

Collecter les événements et les dumps SANS relancer la sonde :

```
.\tools\ocr_diag\collect_wer.ps1 -Minutes 180
```

Olivier a exécuté le collecteur, qui a écrit
`build\windows\x64\runner\Debug\ocr-wer-20261218-162204.txt` : trois événements
et un fichier de crash. Les trois événements sont ceux de l'ancien crash de
15h48. L'événement 1000 porte le PID `0xAD64`, soit 44388, exactement le PID du
dump `LestangPdfEditor.exe.44388.dmp` daté de 15h48:28. Ce dump appartient donc
à l'ancien crash, pas au témoin de 16h05. Aucun nouvel événement 1000/1001 ni
dump ne correspond au timeout de 16h07. Le rapport ne permet donc pas d'attribuer
la boîte CRT à ce témoin. Le PDB local de `flutter_windows.dll` est présent, mais
`cdb` n'a été trouvé ni sur le PATH ni dans le répertoire Windows Kits habituel.

### 13.6 La preuve VM du crash de 15h48 et le lot 486

La relecture ciblée de `build\windows\x64\runner\Debug\render-debug.log` a trouvé
une preuve que le seul rapport WER ne contenait pas. À 15h48:26, le même PID
44388 que l'événement WER et le dump écrit :

```
2026-12-18T15:48:26.570 pipe| ../../../flutter/third_party/dart/runtime/platform/allocation.cc: 22: error: Out of memory.
2026-12-18T15:48:26.570 pipe| pid=44388, thread=96732, isolate_group=main(...), isolate=(nil)(...)
2026-12-18T15:48:26.572 pipe| === Crash occurred when compiling dart:typed_data__TypedListBase@8027147__setRange@8027147 in optimizing JIT mode in TypePropagation pass
```

La ligne ORT `Add.204: bad allocation` du parent précède ces lignes de quelques
millisecondes et celle du bundle est horodatée 15h48:26.565883. L'événement WER
arrive environ 224 ms après cette dernière. Le crash de 15h48 est donc bien un
Out of memory du VM Dart pendant la compilation JIT optimisante de
`TypedListBase.setRange`, pas seulement une corruption native anonyme. L'offset
`flutter_windows.dll + 0x1263149` reste le point de détection WER.

Le chemin Dart est compatible avec cette preuve sans la démontrer à lui seul :
après le catch ORT, `_recTrampoline` appelle `traceOcrRec(..., -3, ...)`, qui
hashait encore les octets CHW avec `sha256.convert(bytes)`. Le code de `crypto`
embarqué dans le hook Dart du projet copie ses chunks avec `_chunk.setRange`.
Le hash est donc un déclencheur plausible de ce Out of memory JIT, mais l'erreur ORT
`bad allocation` reste la première erreur mesurée et sa cause mémoire n'est pas
résolue. Aucun use-after-free n'est démontré : `recFrame` reste vivant dans le
C++ et le tenseur d'entrée ORT ne possède pas les floats de l'appelant.

Le témoin sans trace a néanmoins expiré sans nouveau WER. Le hash ne suffit donc
toujours pas à expliquer tous les symptômes. Le lot 486 sépare désormais les
diagnostics au lieu de choisir entre une trace muette et un hash potentiellement
coûteux :

- `-TraceRec` active les marqueurs RGB, page, détecteur et reconnaissance, avec
  `hash=off` et sans vue `asTypedList` ni appel SHA-256 ;
- `-TraceRecHash` active aussi les marqueurs et rétablit explicitement l'ancien
  hash via `OCR_TRACE_REC_HASH=1` ;
- les deux variables sont nettoyées avant le build, autour de chaque enfant et
  après la série. Le hash est désactivé par défaut dans `ocr_rec_trace.dart`.

`test/pdf_ocr_lot486_test.dart` ajoute quatre contrats de source. Les fichiers
Dart et PowerShell modifiés sont ASCII/CRLF et les épingles du traceur, du worker,
du harnais, de l'ABI et de la géométrie sont vertes. Aucun build ni test Flutter
n'a été exécuté par l'agent. Aucun C++, ABI, détecteur, splitter, `kRecFrameCap`
16384, détecteur 1568, repli 320 ou `kOcrMinScore` 0.5 n'a été modifié.

La mesure de ce chemin précis est maintenant terminée et consignée au §13.7.
Elle ne justifie ni un relevage des plafonds ni une nouvelle exécution à l'aveugle.

### 13.7 La mesure du lot 486 : deux blocages sans hash

Olivier a compilé le lot 486 en 12,0 s puis exécuté :

```
.\tools\ocr_diag\run.ps1 -Doc "C:\Users\olivl\Downloads\2016-12-17 - Contrat de Réservation - Conditions Particulières - Annexe - OCR NAPS2.pdf" -Pages 1 -Caps 2048 -TraceRec -Out "build/windows/x64/runner/Debug/ocr-probe-lot486-contract2048-markers.jsonl"
```

Le rapport contient une ligne JSONL valide : `millis=120709`, zéro boîte, zéro
mot pour 436 dans la couche, `read=0`, `missed=436` et la note exacte
`recognize: TimeoutException after 0:02:00.000000: Future not completed`.
Le parent écrit `recognition trace enabled, markers only`, puis
`engine ready, 18710 classes`. Le nouveau Dart est donc chargé. L'exe stub peut
garder son ancien horodatage puisque seul le noyau Dart change.

Deux tentatives figurent dans le `design-debug.log` du bundle. La première
commence à 16:27:58 : RGB et page commencent, trois détecteurs `2496x1664`
commencent et finissent, puis six reconnaissances réussissent avec `hash=off`.
L'ancien cinquième crop fautif `box=507,419,1461,44 recW=1593` réussit cette
fois avec `code=0 steps=199 classes=18710 length=3723290` à 16:28:00.831. Le
sixième, `box=293,562,925,41 recW=1082`, réussit aussi avec `code=0 steps=135`
et `length=2525850` à 16:28:00.874. Aucun marqueur ne suit. Le parent enregistre
un worker `exit 3` à 16:29:56 ; le lien exact avec le clic sur `Abandonner` n'est
pas prouvé.

La seconde tentative commence à 16:30:21 : RGB et page commencent, deux
détecteurs commencent et finissent seulement. Le second `det end` date de
16:30:22.832. Aucun troisième `det begin` et aucune reconnaissance ne suit, puis
le timeout parent arrive à 16:32:20. Les inférences tracées répondent donc en
moins d'une seconde, alors que le worker reste muet pendant environ 117 secondes.

Le hash n'est pas nécessaire au timeout. Son retrait a permis à l'ancien
cinquième crop de réussir une fois, mais ne démontre pas qu'il était l'unique
déclencheur de l'ancien crash. Les blocages ne sont pas au même endroit. Leur
point commun est une dernière ligne écrite dans un callback Dart, avant le
callback suivant. Après `det end`, le C++ lit deux fois la carte empruntée dans
`pdfo_boxes_from_map` puis prépare la bande suivante. Après `ocr rec trace`, il
fait l'argmax, le CTC et la confiance, puis découpe et prépare le crop suivant.
Cela peut concerner le retour FFI, le post-traitement natif ou la préparation du
callback suivant. Aucune cause native précise n'est encore démontrée.

L'audit statique de la durée de vie ne montre pas de release prématurée :
`OrtModelSession._borrowedOutput` conserve le `OrtValue` jusqu'à
`releaseBorrowed`, à l'inférence suivante ou au `finally` de la page.
`designDebugLog` écrit pourtant de façon synchrone en absorbant ses erreurs : la
dernière ligne est le dernier marqueur écrit avec succès, pas une pile ni la
preuve de l'instruction exacte du blocage. Une recherche ciblée après 16:20 n'a
trouvé aucun nouveau `.dmp`, `.hdmp` ou `.mdmp` dans les dossiers WER,
CrashDumps et Debug habituels. Les événements Application postérieurs restent à
collecter si un nouvel abort se produit.

Ne pas relever les caps : à 2048 le blocage se déplace déjà entre la détection et
la reconnaissance, et aucune mesure ne justifie de relancer 4000. Conserver
`kRecFrameCap=16384`, le détecteur 1568, `kOcrMinScore=0.5`, le repli 320, l'ABI
et la géométrie. La première capture native à chaud a ciblé un autre worker ;
sa lecture et le correctif du collecteur sont consignés au §14.4. Ne corriger
le chemin OCR que sur les piles du vrai worker `--ocr-worker`.

## 14. La cause d'erreur dans le rapport, lot 485

### 14.1 Le correctif de propagation

Le lot 485 ne touche ni au C++, ni à l'ABI, ni au détecteur, ni au splitter,
ni au trio géométrique. Il conserve le timeout de 120 secondes et la politique
du pool qui reçoit toujours `null` après un refus.

`OcrWorkerClient` expose maintenant `lastRecognizeError`. Chaque appel le
réinitialise, puis conserve la cause d'un client déjà mort, le champ `error`
d'une réponse négative, une réponse sans liste de mots ou l'exception du
timeout. Le texte exact reste aussi dans `design-debug.log`.

La sonde appelle la fonction pure `ocrProbeRecognizeNote` avec cette cause.
Le JSONL portera par exemple `recognize: worker died, exit 3221226505` ou
`recognize: TimeoutException after 0:02:00`. Seule une cause absente ou vide
donne encore `recognize: refused`. Un crash et un timeout ne seront donc plus
comptés comme le même résultat générique.

`test/pdf_ocr_lot485_test.dart` ajoute quatre contrats : les exemples purs de
la note, la conservation de chaque cause dans le client, l'ordre stockage
avant `return null`, et l'écriture de cette cause par la sonde.

### 14.2 Les contrôles PowerShell corrigés, désormais acquis

La recherche dans un noyau binaire utilise `Select-String -SimpleMatch -Quiet`
SANS `-Raw`. Les paramètres `-Raw` et `-Quiet` sont incompatibles. Sur le noyau
du bundle du crash, la commande suivante a renvoyé `True` :

```
Select-String -Path "$bundle\data\flutter_assets\kernel_blob.bin" -SimpleMatch -Quiet -Pattern 'ocr stage trace: stage='
```

Les événements Application 1000 et 1001 ont aussi été lus avec le filtre
suivant. Ils ont fourni le module `flutter_windows.dll`, l'offset
`0x0000000001263149` et le code `0xc0000409`, consignés au §13.4 :

```
Get-WinEvent -FilterHashtable @{
  LogName = 'Application'
  Id = @(1000, 1001)
  StartTime = (Get-Date).AddHours(-3)
} | Where-Object {
  $_.Message -match 'LestangPdfEditor|3221226505|C0000409'
} | Select-Object -First 8 TimeCreated, Id, Message | Format-List
```

Ces deux contrôles sont terminés. Le témoin sans trace du §13.5 est terminé aussi :
il a donné un timeout, pas un `-3` propre, et le collecteur n'a trouvé aucun
nouvel événement WER pour ce témoin. La preuve VM du crash de 15h48 et la mesure
ciblée du lot 486 sont maintenant consignées aux §13.6 et §13.7. Ne pas répéter
les anciennes lectures ni relancer 4000.

### 14.3 L'état des validations

Les trois fichiers Dart du lot 485 sont ASCII avec fins CRLF. Le vérificateur
lexical ignore les chaînes et commentaires et ne trouve aucun délimiteur
déséquilibré. Les épingles du client, de la sonde, du timeout, de l'ABI et des
anciens marqueurs sont présentes ; `chw.asTypedList` reste absent de
`ocr_native.dart` et les quatre traces de résultat du lot 483 restent en place.

Le `tools/ocr_diag/collect_wer.ps1` est ASCII avec fins CRLF. Olivier l'a exécuté
et le rapport du §13.5 a été relu ; l'agent ne l'a pas exécuté lui-même.

Pour le lot 486, `ocr_rec_trace.dart`, `ocr_worker_main.dart`, `run.ps1` et le
nouveau test sont ASCII avec fins CRLF. Les épingles statiques du hash séparé, du
nettoyage des deux variables, des quatre traces de résultat, de l'ABI et de la
géométrie sont vertes. Le nouveau test n'a pas été exécuté.

Le `tools/ocr_diag/capture_hang.ps1` et son helper `capture_hang_native.cs`
sont ASCII/CRLF, avec des délimiteurs lexicaux équilibrés. Le collecteur
surveille uniquement un nouveau worker dont le chemin contient `\AC\bundle-`
et dont la ligne de commande porte l'argument exact `--ocr-worker`. Les modes
automatique et `-TargetProcessId` refusent les autres rôles. Il ignore les
anciens marqueurs d'un bundle réutilisé, puis attend 20 secondes sans ligne
ajoutée au `design-debug.log` après un marqueur OCR. Son helper, compilé avant
la surveillance, appelle `OpenProcess`, `CreateFile` avec `CREATE_NEW` et
`dbghelp.dll!MiniDumpWriteDump`. Les flags ajoutent les segments de données, la
mémoire privée en lecture/écriture, les régions mémoire et les informations de
threads aux piles et à la liste de modules du mini-dump normal. Le script
n'appelle aucune API de suspension ou de terminaison, ne change pas WER et ne
relance aucune sonde. Son rapport écrit `Role` et `Selection`, sans ligne de
commande brute, masque les jetons de 32 caractères hexadécimaux et référence les
PDB locaux. Les fichiers temporaires du helper restent dans
`ocr-hang-dumps/compile-temp`. Il impose un PowerShell 64 bits. Olivier a compilé
le helper et produit un premier dump ; l'agent ne l'a ni compilé ni exécuté.

Dans une première fenêtre PowerShell, depuis la racine du dépôt :

```
.\tools\ocr_diag\capture_hang.ps1 -QuietSeconds 20 -TimeoutSeconds 300
```

Puis, dans une seconde fenêtre, réutiliser le binaire déjà compilé :

```
.\tools\ocr_diag\run.ps1 -Doc "C:\Users\olivl\Downloads\2016-12-17 - Contrat de Réservation - Conditions Particulières - Annexe - OCR NAPS2.pdf" -Pages 1 -Caps 2048 -TraceRec -NoBuild -Out "build/windows/x64/runner/Debug/ocr-probe-lot487-contract2048.jsonl"
```

Le collecteur écrit dans `build\windows\x64\runner\Debug\ocr-hang-dumps`.
Fournir le rapport `.txt` et le chemin du `.dmp` pour une commande `cdb` locale,
sans transmettre le dump binaire ni recopier de jeton de session. Si
`OpenProcess` refuse l'accès, le rapport conserve le code Win32 ; il faudra alors
reprendre la capture dans un PowerShell 64 bits élevé, sans changer les caps.
`cdbX64.exe` est maintenant installé. Une capture n'est déclarée symbolisée
qu'après lecture des piles de tous les threads avec le débogueur et les PDB.

### 14.4 Lot 487 : le premier dump visait un autre worker

Olivier a capturé le PID 47704 à 16:46:31 puis exécuté `cdbX64.exe`, code de
sortie 0. Le rapport `ocr-hang-pid-47704-20261218-164631-stacks.txt` contient
935 lignes. `lm` charge les PDB privés locaux de `LestangPdfEditor.exe` et de
`flutter_windows.dll`, sans erreur d'appariement pour ces deux modules. Les 55
piles ne montrent aucun appel OCR ou ORT et la liste des modules ne contient pas
`onnxruntime.dll`, que `ocr_ort.dart` charge dynamiquement.

La preuve de ciblage est le thread 0 : `NtUserMsgWaitForMultipleObjectsEx`, puis
`RunHeadlessWorker+0x54b`, puis `wWinMain+0x103`. Or `OcrWorkerClient.start`
construit `argv = [kOcrWorkerArg, workDir.path, token]`, avec
`kOcrWorkerArg = '--ocr-worker'`. La branche `RunHeadlessWorker` de
`windows/runner/main.cpp` ne reconnaît que `--pdf-worker`, `--net-worker` et
`--pdf-default-check`. Le PID 47704 était donc un worker headless d'un autre
rôle, pas le worker OCR. Ce dump ne démontre ni un blocage ORT, ni un retour
FFI, ni une cause native du timeout.

La sonde correspondante est ensuite arrivée à son terme dans
`ocr-probe-hang-capture.jsonl` : `millis=75029`, zéro boîte, 436 `missed` et
`note="recognize: worker died, exit 3"`. Le parent enregistre la mort à
16:47:22, après le dump. L'ancienne observation d'un JSONL vide est donc
remplacée par ce résultat mesuré, distinct des timeouts de 120 secondes.

Le lot 487 corrige uniquement le collecteur et ses contrats. Les deux sélections
exigent `--ocr-worker`, un mauvais PID explicite lève une erreur avant toute
capture, et le rapport identifie le rôle sans conserver la ligne de commande.
`test/pdf_ocr_lot487_test.dart` épingle ces comportements et l'argument réel du
client. Le script de 293 lignes et le test de 57 lignes sont ASCII/CRLF ; leurs
délimiteurs hors chaînes et commentaires sont équilibrés et les épingles
statiques sont vertes. Les constantes `kRecFrameCap=16384`, détecteur 1568,
ratio unique, `ceil`, repli 320 et contrat d'erreur sont inchangées. Aucun
build, test Flutter ou script PowerShell n'a été exécuté par l'agent.

La nouvelle capture des commandes du §14.3 est justifiée par ce défaut de
ciblage démontré, pas par une répétition à l'aveugle. Vérifier `Role: OCR worker`
dans son rapport, puis symboliser tous les threads du nouveau dump sur place.
La cause du blocage OCR reste inconnue. Ne relever aucun plafond et ne pas
relancer 4000.

## 15. Le commit du job et du système, lot 488 (historique mesuré)

La mesure et la décision sont consignées au §16. Ne pas rejouer la commande
historique du §15.3.

### 15.1 Ce que le vrai dump prouve, et sa limite

La capture corrigée du lot 487 a produit 35 threads. Seul le thread 0 porte
OCR : `pdfo_recognize_rgb` -> `detectPage` -> `pdfo_boxes_from_map` ->
`vector<char> seen` -> `operator new` -> `std::bad_alloc` -> `terminate` ->
`abort()`. Les autres threads sont des threads Flutter, système ou NVIDIA au
repos. Aucun thread ORT actif n'explique le blocage. Les avertissements de
symboles pdfium ou NVIDIA ne changent pas cette pile.

Les variables locales donnent `mw=2496`, `mh=1664`, `out=null`, `cap=0`. Le
vecteur demande `0x3f6000` = `4 153 344` octets, exactement `2496 × 1664`.
`operator new` demande `0x3f602f` = `4 153 391` octets, avec 47 octets de Debug
CRT. Le défaut est à `pdf_ocr_native.cpp:456`, appelé depuis la ligne 1017,
première passe `pdfo_boxes_from_map` de la seconde bande, juste après le second
`det end`. `detectPage` porte `ty=1`, `tx=0`, `y0=922`, `tw=2480`, `th=1664`,
`detNeed=12460032` et `probLength=4153344`. Les dimensions ne sont donc pas
corrompues et ce n'est pas la seconde passe de la ligne 1020.

Sur `main` bbea508d84900baff2b2757892f9f39f9f40b17a, `MakeJob` applique
`JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE | JOB_OBJECT_LIMIT_JOB_MEMORY`. En Debug,
son plafond est borné entre 1024 et 2048 Mio. La documentation Microsoft
définit `JobMemoryLimit` comme la mémoire virtuelle validée de tous les
processus du job, pas comme son working set physique. Sur cette machine, un
huitième de la RAM donnerait 3974 Mio avant le clamp Debug de 2048 Mio.

Cette concordance fait du plafond un suspect principal, pas une cause prouvée.
Le worker capturé utilisait `2 140 217 344` octets privés = 1,99323 Gio, soit
`7 266 304` octets sous 2 Gio. L'allocation fautive de `4 153 391` octets
laisserait encore `3 112 913` octets si le compteur privé, le commit agrégé du
job et l'instant de mesure étaient identiques. Ils ne le sont pas nécessairement :
le job agrége ses processus et la capture est postérieure à la seconde bande.
Le commit système n'a pas été mesuré. Ne relever aucun plafond sur cette base.

### 15.2 Le correctif du lot 488 est uniquement un diagnostic

Dans `CheckChild`, `QueryInformationJobObject` lit maintenant
`JobMemoryLimit` et `PeakJobMemoryUsed` avant `WaitForSingleObject` et avant
la fermeture des handles. Les champs `jobMemoryLimitMb` et `jobPeakMemoryMb`
survivent donc à la branche qui constate la mort du worker.

`GetPerformanceInfo` lit `CommitTotal`, `CommitLimit` et `CommitPeak`. Leur
conversion en Mio utilise le `PageSize` renvoyé par Windows, jamais un 4096
supposé. Les champs ajoutés sont `systemCommitMb`, `systemCommitLimitMb` et
`systemCommitPeakMb`. Microsoft rattache `GetPerformanceInfo` au même
mécanisme PSAPI que `GetProcessMemoryInfo`, déjà utilisé dans ce fichier :
`K32GetPerformanceInfo` dans Kernel32 avec PSAPI 2 ou le wrapper Psapi avec
PSAPI 1.

Le watchdog OCR journalise `commitMb` et ces cinq compteurs seulement si
`_pending` est non vide ou si le worker est mort. La ligne `ocr worker memory:`
précède le retour `alive` et le retour confiné. Elle ne contient ni jeton ni
ligne de commande. Les valeurs sont des Mio entiers arrondis vers le bas. Les
pics sont des maxima, pas des valeurs courantes. La marge système courante se
lit avec `systemCommitMb` et `systemCommitLimitMb`. Un champ absent signifie
que l'API a refusé la lecture.

`MakeJob`, ses planchers et plafonds, les autres rôles, Release, le repli si
`GlobalMemoryStatusEx` échoue, l'AppContainer et kill-on-close sont inchangés.
Aucun argument `--ocr-worker` n'est ajouté au lanceur dans ce lot. Le timeout
de 120 s, `kRecFrameCap=16384`, le détecteur 1568, le repli 320,
`kOcrMinScore=0.5`, l'ABI, la géométrie et le contrat d'erreur sont épinglés.

### 15.3 La reproduction historique du lot 488

La commande historique, maintenant exécutée et à ne pas rejouer, était :

```
.\tools\ocr_diag\run.ps1 -Doc "C:\Users\olivl\Downloads\2016-12-17 - Contrat de Réservation - Conditions Particulières - Annexe - OCR NAPS2.pdf" -Pages 1 -Caps 2048 -TraceRec -Out "build/windows/x64/runner/Debug/ocr-probe-lot488-contract2048.jsonl"
```

Il n'y a volontairement ni `-NoBuild` ni `-TraceRecHash`. Le C++ du runner
doit être recompilé. Cette reproduction est justifiée par les compteurs
nouveaux, pas par une répétition à l'aveugle. Ne pas relancer le cap détecteur
4000 et ne pas faire une nouvelle capture avant la lecture de ces compteurs.

Le JSONL `ocr-probe-lot488-contract2048.jsonl`, les lignes `ocr worker memory:`
de `build/windows/x64/runner/Debug/design-debug.log` et le résultat visible ont
été lus. Leurs valeurs sont consignées au §16.1. Ne transmettre ni jeton de
session ni ligne de commande brute.

### 15.4 La décision conditionnelle d'avant mesure

Le premier cas ci-dessous est celui qui a été mesuré ; sa réalisation et le
patch sont documentés au §16. Les autres cas restent des règles d'arrêt.

- Si `jobMemoryLimitMb` vaut environ 2048 et `jobPeakMemoryMb` sature cette
  limite, tandis que la marge entre `systemCommitMb` et `systemCommitLimitMb`
  couvre l'augmentation envisagée, le lot 489 pourra cibler seulement le worker
  OCR Debug. Il conservera le huitième de RAM déjà prévu, soit environ 3974 Mio
  ici, sans changer les autres workers Debug ni Release. L'augmentation de
  plafond serait de 1926 Mio.
- Si `systemCommitMb` approche `systemCommitLimitMb`, ne pas relever le job :
  analyser le commit machine et les autres consommateurs.
- Si le pic du job reste nettement sous sa limite et que le système conserve
  de la marge, le plafond n'explique pas le refus. Arrêter et analyser
  l'allocation au lieu d'inventer un nouveau plafond.
- Si les champs sont absents, le diagnostic est incomplet. Corriger la lecture
  avant toute conclusion, sans changer les limites.

### 15.5 Validations et risque restant

`windows/runner/os_sandbox.cpp`, `lib/pdf_editor/ocr/ocr_client.dart` et le
nouveau `test/pdf_ocr_lot488_test.dart` sont ASCII/CRLF. Le test de 159 lignes
contient cinq contrats : compteurs du job avant la mort, commit système avec
`PageSize`, politiques et drapeaux inchangés, journal avant les retours
précoces, géométrie/ABI/erreur épinglées. La relecture manuelle, les épingles
et les contrôles d'ordre sont verts. Le scan lexical automatique n'a pas
abouti dans le shell local ; il n'est donc pas déclaré vert.

Conformément à la répartition du lot 488, l'agent n'a exécuté ni build, ni
`flutter test`, ni smoke natif, ni harnais, ni PowerShell. Olivier a ensuite
exécuté la compilation et la mesure consignées au §16. Le `std::bad_alloc`
natif traverse encore la frontière FFI et produit la boîte modale CRT puis
`abort()`. Le relèvement du lot 489 traite un déclencheur possible, pas cette
propagation d'exception. Ne pas changer l'ABI ou le contrat d'erreur sans un
correctif explicite après relecture du source local.

## 16. La marge du job OCR Debug, lot 489

### 16.1 La mesure du lot 488 lève le doute sur le compteur

Olivier a compilé le diagnostic du lot 488 en 17,1 s puis lancé la commande du
§15.3. Le JSONL porte `millis=120629`, le cap détecteur 2048, zéro boîte, zéro
token et 436 tokens de couche manqués. La note est `TimeoutException after
0:02:00`. Le code de sortie 0 de la sonde ne doit pas être lu comme un succès
OCR.

Les lignes 19055 à 19094 du journal parent contiennent 40 échantillons de
trois secondes, de 17:24:04.915 à 17:26:01.913. `jobMemoryLimitMb` vaut 2048.
`commitMb` varie de 2039 à 2045 Mio : le maximum ne laisse que 3 Mio sous le
plafond. `jobPeakMemoryMb` atteint 2509 Mio, soit 461 Mio au-dessus de la
limite. Ce pic peut comprendre une comptabilisation provisoire ou refusée ; il
ne prouve pas que 2509 Mio ont été alloués avec succès.

`systemCommitMb` varie de 26867 à 27077 Mio et `systemCommitLimitMb` vaut
43061 Mio. La marge système minimale est donc de 15 984 Mio.
`systemCommitPeakMb=52023` est un maximum historique, pas une consommation
courante. `alive=true` pendant les 40 échantillons et le timeout parent suit à
17:26:02.542.

Le journal du bundle s'arrête après le second `det end`, à 17:24:04.924204,
pour une entrée détecteur de `2496x1664`. Aucun marqueur ne suit. Cette position
est la même que celle du `std::bad_alloc` symbolisé dans le dump : première
passe de post-traitement de la seconde bande. La concordance du compteur, du
plafond et de l'emplacement justifie maintenant UN essai ciblé du plafond OCR
Debug. Elle ne justifie ni une hausse pour tous les rôles, ni un changement de
géométrie, ni une nouvelle valeur arbitraire.

### 16.2 Le correctif ne concerne que le rôle OCR en Debug

`MakeJob(bool ocr)` reçoit le rôle depuis `Spawn`. Une boucle compare chaque
argument à `--ocr-worker` avec une égalité exacte et sensible à la casse. Le
lanceur ne journalise ni argv ni ligne de commande.

Le calcul Debug existant reste en place, puis seule la condition suivante
relève le plafond du rôle OCR :
`if (ocr && eighth > 2048ull) capMb = eighth;`. Le huitième de RAM est donc
conservé au-dessus de l'ancien plafond, sans nouvelle constante machine. Le
plancher Debug de 1024 Mio et le repli à 1024 Mio si `GlobalMemoryStatusEx`
échoue restent inchangés. Le repli Release reste à 512 Mio.

Sur cette machine, `eighth=3974`, donc le plafond OCR Debug attendu passe de
2048 à 3974 Mio, soit +1926 Mio. Les autres workers Debug conservent le clamp
1024-2048 Mio. Release conserve le clamp 256-1024 Mio, y compris pour le rôle
OCR. `(void)ocr;` sous `NDEBUG` évite l'avertissement C4100 traité en erreur par
`/W4 /WX`.

> Update (2026-12-27): this historical paragraph is superseded for OCR.
> Release and Profile now use a fixed 2734 MiB budget on Windows, Linux and
> macOS; Debug is unchanged. Existing explicit memory overrides are unchanged,
> and Linux keeps its address-space headroom on top of the budget.

Le job privé, l'AppContainer, `JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE`,
`JOB_OBJECT_LIMIT_JOB_MEMORY`, l'assignation du processus au job et les
diagnostics du lot 488 sont conservés. Le timeout de 120 s,
`kRecFrameCap=16384`, le détecteur par défaut 1568, le repli 320,
`kOcrMinScore=0.5`, l'ABI, la géométrie et le contrat d'erreur sont épinglés.
Le cap détecteur 4000 n'est pas relancé.

### 16.3 Contrats et validations statiques

Le nouveau `test/pdf_ocr_lot489_test.dart` contient cinq contrats : sélection
par l'argument exact, seul relèvement OCR Debug, sandbox et diagnostics armés,
timeout/score/géométrie, puis ABI/contrat d'erreur. Il vérifie aussi l'absence
de la valeur machine 3974 dans `MakeJob`. Le test du lot 488 est adapté
uniquement pour la nouvelle signature, le nouvel appel et la politique que le
lot 489 change intentionnellement.

`windows/runner/os_sandbox.cpp`, `test/pdf_ocr_lot488_test.dart` et
`test/pdf_ocr_lot489_test.dart` sont ASCII avec fins CRLF complètes. La
relecture manuelle confirme un seul appel de production à `MakeJob`, avec
`MakeJob(ocr)`. Les épingles et l'ordre des opérations ont été vérifiés par
lectures et recherches ciblées. Le scan lexical automatique n'a pas abouti de
façon fiable dans le shell local et n'est donc pas déclaré vert.

Conformément à la répartition du lot, l'agent n'a exécuté ni build, ni
`flutter test`, ni smoke natif, ni harnais, ni PowerShell pour le lot 489.
Olivier a ensuite compilé en 14,0 s et exécuté la mesure tracée consignée au
§16.5.

### 16.4 La reproduction tracée du lot 489, historique

La commande exécutée avec BUILD OBLIGATOIRE était :

```
.\tools\ocr_diag\run.ps1 -Doc "C:\Users\olivl\Downloads\2016-12-17 - Contrat de Réservation - Conditions Particulières - Annexe - OCR NAPS2.pdf" -Pages 1 -Caps 2048 -TraceRec -Out "build/windows/x64/runner/Debug/ocr-probe-lot489-contract2048.jsonl"
```

Le build a réussi en 14,0 s et la mesure a abouti. Ne pas rejouer cette
commande historique. Les compteurs et marqueurs natifs sont consignés au §16.5,
le témoin sans trace au §16.6. Ne transmettre ni jeton de session ni ligne de
commande brute du worker.

### 16.5 La mesure tracée aboutit et mesure le besoin réel

Le build d'Olivier a réussi en 14,0 s. `ocr-probe-lot489-contract2048.jsonl`
porte `millis=6136`, `note=null`, le cap 2048, 56 boîtes et 439 tokens pour 436
dans la couche. Les familles sont read 426, missed 3, empty 0, merged 0 et
misread 7. Le score moyen est 0,9761776421874713 et `below=0`. Le
`spurious=5` de premier niveau vient de `ocrDiagSpurious` : ce sont des mots du
modèle qu'aucun mot de la couche ne couvre à au moins 5 %. Il ne faut pas le
confondre avec `counts.spurious=0`, qui compte une famille des verdicts de la
couche. Aucun paramètre de qualité ne change sur cette seule mesure.

À 17:33:03.541 puis 17:33:06.539, le parent lit `jobMemoryLimitMb=3974`,
`commitMb=2541` puis 2626 et `jobPeakMemoryMb=2541` puis 2627. La marge sous le
pic est 1347 Mio et la marge sous le commit maximal est 1348 Mio. Le commit
système monte de 27479 à 27557 Mio pour une limite de 43061 Mio : la marge
système minimale est 15 504 Mio. Le succès requiert donc bien plus de commit
que les 2039 à 2045 Mio figés pendant le blocage du lot 488.

Les lignes 19107 à 19282 du bundle forment une fin native complète : trois
couples début/fin de détecteur avec `code=0`, 56 traces de reconnaissance avec
`code=0`, zéro `fallback=1`, zéro `attempt=1` et 56 `hash=off`. Le dernier
marqueur est `page return code=56` à 17:33:06.642364. Les sept lignes 2048
antérieures comparées avaient toutes échoué avec zéro boîte. Le lot 489 est la
première ligne aboutie de cet ensemble de huit enregistrements.

### 16.6 Le témoin sans trace valide le chemin normal

Le C++ étant resté inchangé depuis le build de 14,0 s, Olivier a exécuté UN
contrôle sur les mêmes binaires, sans `TraceRec`. Sa commande historique, à ne
pas rejouer, était :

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
sorties. Ne plus relancer de sonde pour ce lot. Tout nouvel échec imposera
l'arrêt des relèvements et l'analyse de nouvelles mesures.

Le `std::bad_alloc` n'est pas apparu dans l'essai tracé et le témoin sans trace
aboutit également. Son confinement à la frontière FFI reste néanmoins un défaut
distinct et inchangé : le lot 489 a traité le déclencheur mémoire mesuré, pas la
propagation de l'exception. Ne pas changer l'ABI, les codes d'erreur ou le
contrat existant sans un correctif explicite séparé après relecture du source
local.

Les lots 476 à 489 sont regroupés sur la branche `lot-489-ocr-job-memory`,
créée depuis `main` après la validation. Olivier réalise le commit et le push ;
la CI verte conditionne la PR et le merge squash. Aucune nouvelle sonde n'est
requise pour ce contrat.

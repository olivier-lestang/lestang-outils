# Robustesse FFI et preuves dynamiques

Ce document suit les lots de durcissement de la frontière Dart / C++.
Il distingue les défauts démontrés par la lecture du code, les risques
réduits par des gardes et les preuves effectivement exécutées par la CI.

## Règles communes pour les preuves

- Les tests utilisent uniquement des tampons synthétiques, des modèles
  factices et des vecteurs cryptographiques publics. Aucun mot de passe,
  document personnel, secret ou journal sensible n'est nécessaire.
- Aucun test dynamique n'envoie de donnée sur le réseau.
- L'injection de panne d'allocation utilise un allocateur factice Dart.
  Elle provoque une erreur à un appel précis et compte les libérations.
  Elle ne modifie ni les algorithmes cryptographiques ni leurs entrées.
- ASan et UBSan recherchent les accès mémoire invalides et les
  comportements indéfinis. Ils ne démontrent ni l'absence de canaux
  auxiliaires ni la résistance cryptographique d'un algorithme.
- Les sanitizers modifient la disposition mémoire et les temps d'exécution.
  Les vecteurs à réponse connue et les comparaisons entre noyaux restent donc
  exécutés aussi sans sanitizer. Ils font autorité pour les octets produits.
- Les tampons secrets ne sont jamais écrits dans les journaux de test.

## Lot 495 : scopes de tampons OCR et ONNX Runtime

### Défaut traité

Le réessai OCR libérait `wordsP` et `textP`, puis allouait leurs
successeurs sans retirer les anciens pointeurs du nettoyage final. Si une
allocation du réessai échouait, le `finally` pouvait libérer deux fois
l'ancienne adresse. Plusieurs allocations précédaient également leur
`try`, ce qui laissait fuiter les tampons déjà créés en cas d'échec tardif.

### Correction

`NativeBufferScope`, dans `lib/core/native_buffer.dart`, possède tous les
pointeurs d'un appel. Il les libère une fois, en ordre inverse, et son
`close()` est idempotent. `replace()` retire l'ancien pointeur du scope
avant de le libérer et avant la nouvelle allocation. Une panne de cette
nouvelle allocation ne peut donc plus produire de double libération.

`nativeProduct()` vérifie chaque multiplication par une division avant
l'opération. `nativeCapacity()` borne les compteurs de réessai venus du
noyau. Les plafonds ne changent pas les allocations normales des pages :
ils refusent seulement les valeurs corrompues ou hostiles.

ONNX Runtime utilise le même scope pour les allocations temporaires. Les
chaînes C sont lues avec un plafond, les rangs et produits de tenseurs sont
validés, et `inputShape` doit décrire exactement `length` floats. Le status
d'erreur est libéré dans un `finally`. Les fermetures des sessions et du
runner sont idempotentes.

### Preuves ajoutées

`test/native_buffer_test.dart` injecte une panne au troisième appel
d'allocation et vérifie que les deux tampons précédents sont libérés. Un
second cas fait échouer le remplacement du tampon de réessai et vérifie que
l'ancienne adresse n'est libérée qu'une fois. Les doubles `close()`, les
produits qui débordent et les capacités négatives sont également testés.

`test/pdf_ocr_lot495_test.dart` vérifie le produit d'octets du hash OCR
optionnel et épingle les appels de validation dans les bindings. Ces tests
de source complètent les tests dynamiques, ils ne les remplacent pas.

### Limite

La CI compile et exécute ces tests Dart. Elle ne prétend pas avoir reproduit
une exhaustion mémoire réelle du poste Windows. Le confinement du worker OCR,
sa géométrie, ses plafonds mesurés et les recommandations PaddlePaddle sont
inchangés.

## Lot 496 : longueurs natives et buffers secrets

### Défaut traité

La copie de `nativeCryptSessionClearBytes` allouait le `Uint8List` avant de
tester le code de retour, et `freeSecure` n'était pas protégé par un `finally`.
Une erreur Dart pouvait donc laisser le clair natif alloué et non effacé.
Plusieurs bindings lisaient aussi `outLen` sans capacité indépendante.

### Correction et justification cryptographique

Les exports `pdfc_decrypt_pdf_ex` et `pdfc_session_decrypt_pdf_ex` appellent
le même helper `pdfcDecryptRaw` que les anciens exports. Ils ajoutent seulement
`outCap`, la capacité réelle du malloc. Les anciens exports et leurs ABI
restent disponibles. Un noyau plus ancien qui ne publie pas `_ex` fait retomber
l'appelant sur son jumeau Dart, jamais sur une copie non bornée.

Pour un flux, RC4 conserve la longueur, tandis qu'AES-CBC et AES-GCM retirent
l'IV, le padding ou le tag : le clair ne dépasse donc jamais le chiffré. Pour
un document entier, cette borne ne suffit pas, car une table xref est ajoutée ;
la capacité `_ex` est alors obligatoire. Les longueurs négatives ou incohérentes
sont refusées avant `asTypedList`. Une longueur suspecte ne sert jamais de
taille d'effacement. Sur un document dont la capacité est valide, `freeSecure`
reçoit cette capacité dans un `finally`. Une allocation de document non nulle
doit faire au moins un octet et au plus 2 Gio ; une capacité nulle, négative ou
géante est rejetée. Si la capacité est invalide, ou si les métadonnées d'un flux
sont incohérentes, le buffer est libéré par `pdfc_free` du même noyau, sans
changer d'allocateur C et sans écrire hors limites. Cette borne et la capacité
`_ex`, qui vient aussi du noyau, détectent des métadonnées incohérentes : elles
ne protègent pas contre un noyau natif volontairement malveillant, qui partage
déjà l'espace d'adressage du processus. Les longueurs des clés de fichier et
d'objet sont également comparées à leurs tampons fixes de 32 octets avant toute
lecture.

Cela ne modifie ni les clés, ni les IV, ni les algorithmes, ni les octets
clairs. Le smoke C++ compare l'ancien export et `_ex` sur les mêmes vecteurs
synthétiques, y compris une session. Les vecteurs publics à réponse connue
restent exécutés sans sanitizer et font autorité pour les octets. ASan/UBSan
cherchent les erreurs mémoire et les comportements indéfinis ; ils ne prouvent
ni l'absence de canaux auxiliaires ni la sécurité d'un algorithme.

### Preuves ajoutées

`test/pdf_crypt_lot496_test.dart` injecte des longueurs négatives ou excessives,
un pointeur nul, des capacités nulles ou géantes et une panne de copie Dart.
Il vérifie la libération unique et la taille effacée. Aucun secret, document personnel, journal sensible ou réseau
n'entre dans ces preuves. Les résultats d'exécution seront consignés ici après
le vert de la CI, pas avant.

## Lot 497 : capacités des tampons et formes des tenseurs OCR

### Défaut traité

Plusieurs exports OCR recevaient un pointeur et des dimensions, mais aucune
capacité indépendante pour le tampon d'entrée. Une dimension négative, un
produit qui débordait ou une forme de tenseur incohérente pouvait donc devenir
une lecture hors limites. Le `try/catch` C++ intercepte les exceptions C++; il
n'intercepte ni une access violation, ni une erreur SEH, ni un stack overflow,
ni un abort. L'isolation du worker OCR reste donc nécessaire.

### Correction

Dix variantes `_ex` ont été ajoutées sans retirer les anciens exports, afin de
préserver l'ABI. Les capacités des tableaux d'entiers, de floats et de `PdfoBox`
s'expriment en éléments. Les capacités RGB et YAML s'expriment en octets; la
capacité YAML comprend le NUL final. Les wrappers valident les dimensions, les
capacités et les produits avant d'appeler l'algorithme historique.

`pdfoTensorLength()` calcule les produits en `size_t` avec un contrôle par
division et refuse un nombre d'éléments qui ne tient pas dans le contrat `int`
des callbacks. Les index de la carte de probabilités sont désormais des
`size_t`. Le ratio REC est borné en `double` avant toute conversion en `int`.
Les offsets et longueurs de texte utilisent un narrowing vérifié. Dart résout
`pdfo_recognize_rgb_ex` et passe `rgb.length` ainsi que
`ymlBytes.length + 1`, y compris lors du réessai. Un noyau qui ne publie pas la
variante `_ex` est refusé au lieu d'être appelé sans capacité.

La géométrie OCR, les modèles PaddlePaddle recommandés, les plafonds mémoire
mesurés et les règles de décodage ne changent pas. Les anciens exports restent
donc utilisables par d'anciens appelants, mais ils ne peuvent pas déduire la
taille réelle d'un pointeur; les nouveaux appelants doivent utiliser `_ex`.

### Preuves dynamiques et limite cryptographique

Le smoke natif compare les anciens appels et les variantes `_ex` sur des images,
dictionnaires et tenseurs synthétiques. Il vérifie les octets et les scores,
puis refuse une capacité trop courte, un YAML sans NUL dans sa limite, un produit
`INT_MAX * INT_MAX`, un ratio REC extrême en requête sans lecture de pixels et
une entrée RGB invalide avant tout appel du détecteur. La CI exécute ce smoke
sans sanitizer puis avec ASan/UBSan, et vérifie les tables d'exports MinGW et
MSVC.

Ces preuves ne changent aucun algorithme cryptographique et n'utilisent aucun
secret. Les vecteurs à réponse connue exécutés sans sanitizer restent la
référence pour les octets; ASan/UBSan portent sur les accès mémoire et les
comportements indéfinis détectés. Comme pour le lot 496, une capacité fournie
par le même noyau ne protège pas contre un noyau malveillant qui ment sur ses
propres tampons. La frontière vérifie les appelants et les callbacks factices,
elle ne prétend pas contenir un processus natif déjà compromis.

## Lot 498 : handles, UTF et chemins du sandbox Windows

### Défaut traité

Plusieurs refus du `Spawn` Windows laissaient le Job Object ouvert. Les
conversions UTF utilisaient une taille implicite qui pouvait écrire un élément
au-delà du buffer, la ligne de commande ne respectait pas les règles de quoting
de Windows, et les chemins acceptés par le sandbox n'étaient pas canonicalisés.
Une exception C++ après la création du processus pouvait également échapper aux
nettoyages manuels.

### Correction

`ScopedHandle` donne un propriétaire unique aux handles du job, des pipes et du
processus. `ScopedAttributeList` libère la liste d'attributs par son API Windows
dédiée. Le processus rejoint le job avant toute allocation C++ ultérieure; si
une allocation ou l'insertion dans la table des enfants échouent, la fermeture
du job applique `KILL_ON_JOB_CLOSE`. Les conversions explicites refusent l'UTF-8
invalide, y compris pour un argument non vide, et distinguent ce refus d'un
argument vide valide.

`QuoteWindowsArg` double les barres obliques inverses devant un guillemet ou en
fin d'argument et échappe les guillemets selon les règles lues par
`CommandLineToArgvW`. La ligne complète est refusée avant 32 767 caractères.
Les chemins de l'exécutable, du répertoire de travail, de `hardenDir` et de
`dirAcl` doivent être des descendants canoniques du dossier du container. Les
appels Dart légitimes utilisent déjà `createTemp('lestang-render-')` sous cette
racine et `containerBundleExe()` pour l'exécutable.

### Preuves dynamiques et limites

`win_command_line_smoke.cpp` exécute des vecteurs portables sous Linux. Le job
MSVC compile le même source avec `/W4 /WX`, le lie à `shell32` et effectue un
aller-retour réel avec `CommandLineToArgvW`, sans lancer de processus. Les
contrats Dart vérifient la présence des gardes et des frontières, mais ne
prétendent pas exécuter les ACL ou AppContainer sous Linux.

La canonicalisation est un durcissement, pas une protection contre une course
de remplacement de chemin entre le contrôle et l'usage. Les ACL, l'AppContainer,
la signature et le cycle de vie réel des handles restent à prouver sur le runner
Windows. Ces changements ne touchent ni aux clés, ni aux algorithmes, ni aux
octets cryptographiques. Aucun secret, document personnel ou réseau n'entre
dans les vecteurs.

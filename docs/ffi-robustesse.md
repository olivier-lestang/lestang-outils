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

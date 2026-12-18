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

# Lot 500 : insertion d'images PDF

## Deux commandes distinctes

Le ruban **Insérer** expose deux actions :

- **Image en page** (
  `b_imagePage`) : décode la photo dans le worker confiné, construit un PDF d'une page A4 avec le JPEG en `/DCTDecode`, puis insère cette page dans le document ;
- **Image depuis un fichier** (
  `b_imageFromFile`) : décode la photo dans le même worker confiné et place le JPEG comme annotation native **Stamp** sur la page courante.

La seconde action ne crée pas de page. Elle réutilise le modèle de marques, l'historique annulé/rétabli et l'export des annotations existants.

## Chaîne de décodage

Aucun décodage Dart de repli n'est accepté pour une photo importée. Le client `ImageSandboxClient` lance le module partagé `lib/core/os_sandbox` avec l'argument `--image-worker`. Le worker utilise la bibliothèque `image`, applique `bakeOrientation`, contrôle les dimensions et le budget, convertit en RGB puis encode un JPEG. Le parent reçoit uniquement ce JPEG déjà encodé.

Sur Windows, le processus reste dans le Job Object du sandbox et reçoit un plafond mémoire optionnel. Les autres plateformes refusent le worker image au lieu d'utiliser un décodage non confiné. Les valeurs par défaut des autres workers ne changent pas.

## Annotation image

Une marque `PdfMarkType.image` porte les octets JPEG et leurs dimensions. L'export la convertit en annotation `/Stamp` :

- un objet image XObject unique contient le JPEG avec `/Filter [/ASCIIHexDecode /DCTDecode]` ;
- le flux d'apparence dessine cet XObject dans le rectangle de la marque ;
- les clés privées `/LImageRef`, `/LImageW` et `/LImageH` permettent de relire la marque sans parser le flux d'apparence ;
- les autres lecteurs ignorent ces clés privées et affichent l'apparence standard.

Les octets ne sont donc pas dupliqués entre l'apparence et le dictionnaire de l'annotation. La réimportation passe par `readAnnots`, qui résout `/LImageRef` et redonne les octets JPEG au modèle.

## Photos très grandes

Les photos de 108 Mpx ou plus sont traitées comme une étape suivante. Les plafonds du worker image sont surchargeables par `ImageSandboxOptions`, et le sandbox accepte un argument optionnel `memoryMb`. Il faudra ensuite choisir ensemble :

- la taille maximale avant décodage ;
- le budget RGBA et le timeout ;
- une réduction avant encodage JPEG ;
- le comportement en mode fermé si une photo dépasse les limites.

Aucun contournement par un décodeur non confiné ne sera ajouté.

## Vérifications

Les tests synthétiques couvrent la conversion marque/annotation, le lien entre l'apparence et l'XObject, la réimportation par `readAnnots` et la conservation des champs dans les maps. Les tests du worker et du smoke WIC restent ceux du lot. La CI doit valider l'analyse Dart, les tests et les runners Windows natifs avant le merge.

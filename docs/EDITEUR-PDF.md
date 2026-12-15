# L'éditeur PDF ( v2 )

L'éditeur est un logiciel à part entière dans l'app : sa fenêtre sans
cadre assemble une barre de titre, un ruban, une bande d'onglets de
documents, un rail de panneaux latéral, une visionneuse de pages et
une barre d'état. Il vit dans `lib/pdf_editor/` et s'appuie sur
`lib/pdf_format/` ( l'écriture des annotations ) et
`lib/render_worker/` ( le rendu pdfium ).

## Ouverture, verrous et lecture seule

- L'ouverture est honnête : un fichier verrouillé, interdit, disparu,
  injoignable sur le réseau ou cassé dit sa raison dans un dialogue ;
  seul un fichier réellement protégé demande son mot de passe
  ( 3 essais ). Les fichiers récents se nettoient : un fichier
  disparu peut être oublié de la liste.
- Le verrou de session ( `io/file_lock.dart` ) : dès l'ouverture,
  l'éditeur tient un verrou deny-write sur le fichier ( CreateFileW
  sans partage d'écriture sous Windows, flock sous POSIX ). Les
  autres logiciels peuvent LIRE le fichier, jamais écrire dessus ni
  le supprimer. Le verrou part à la fermeture de l'onglet, au crash
  ( le noyau ferme les handles ) et suit le fichier dans les
  renommages de la sauvegarde atomique.
- Lecture seule : si le verrou échoue ( fichier déjà ouvert ailleurs,
  attribut lecture seule, partage réseau occupé ), le badge
  « Lecture seule » répond dans la barre d'état et une sonde
  périodique ( 10 s sur disque local, 60 s sur chemin réseau )
  rend la main par le badge « Édition disponible », qui recharge le
  fichier frais du disque.

## Le rendu

pdfium vit dans des processus confinés ( `lib/render_worker/` ) :
le protocole, le pool de shards ( 2 à 3 selon la charge ), la
politique de respawn honnête ( une page piégée tue un shard qui
renaît, jamais l'app ) et le cache de tuiles LRU budgété ( 64 à
256 Mo selon la RAM de la machine ). Seules les tuiles visibles
demandent un rendu ; le zoom suit le trackpad, pincement continu
pendant le geste.

## Les marques et les pages

- Annotation ISO 32000-1 ( `model/pdf_mark_annots.dart`,
  `lib/pdf_format/pdf_annots.dart` ) : texte ( FreeText ), rectangles,
  ellipses, lignes, surlignage ( /QuadPoints ), encre, polygones,
  tampons et caviardage, écrites avec leur flux d'apparence /AP :
  tous les lecteurs les listent, les sélectionnent, les déplacent
  et les modifient, auteur et dates compris. Undo/redo unifié.
- L'onglet Format du ruban est contextuel ( rien, objet, texte
  sélectionné ) et ses boutons agissent : gras et italique du texte,
  alignement ( /Q ), interligne ( /DS ), couleur de bord et de
  remplissage par une palette maison de 12 pastilles ( aucun
  ColorPicker ), rotation des objets à 90°, réglages par défaut des
  marques. L'opacité des objets cycle par paliers ( 100/75/50/25 % ).
- Opérations de pages : rotation, suppression, duplication,
  insertion ( page blanche ou PDF entier ) et extraction, par des
  plans purs testés sans moteur ; les marques suivent leurs pages
  dans le remap. Les sessions des marques voyagent avec la
  sauvegarde ( rotation et runs du texte compris ).

## Les fils de commentaires

- Les fils vivent DANS le fichier, comme les écrivent Acrobat,
  Foxit et PDF-XChange : le message racine voyage sur l'annotation
  de son objet ( /Contents, /T, /M, /CreationDate, /NM ), chaque
  réponse est sa propre annotation /Text dont le /IRT pointe l'objet
  du message qu'elle répond, avec /RT /R ( ISO 32000-1, 12.5.6.2 ).
  L'arbre s'imbrique à tous les niveaux et tous les lecteurs du
  métier l'affichent ; /Popup reste dehors, aucun lecteur ne
  l'exige.
- Les états de revue sont la paire standard /StateModel /Review et
  /State ( None, Accepted, Rejected, Cancelled, Completed,
  ISO 32000-1, 12.5.6.5 ) ; le verrou d'un message passe par le
  bit 8 de /F ( Locked, table 165 ).
- Les mots d'une zone de texte gardent leur propre /Contents ( une
  zone EST son commentaire ), le commentaire de la zone voyage dans
  la clé privée /LThread de la sauvegarde : /Root porte ses mots,
  /Marked son marquage. Les autres éditeurs ignorent la clé privée,
  l'aller-retour de l'app lit les deux.
- L'ouverture lit les fils qu'un fichier porte déjà : les annotations
  qui portent des mots ( ou la racine privée ) sont les racines,
  celles dont le /IRT répond à un siège de la page sont les
  réponses, une note collante d'un tiers ouvre son propre fil ( elle
  ne possède aucun objet de la page, son épingle la place ).
- Une réponse ne devient jamais un objet de la scène, et les
  commentaires comptent dans l'état « modifié » de l'onglet comme
  les marques.

## La sauvegarde

- Toujours « enregistrer sous » : l'app n'écrit jamais sur le
  fichier qu'elle lit ; l'écriture est atomique ( fichier temporaire
  frère puis renommé, aucun frère ne survit à un échec ).
- La sauvegarde réécrit le document : tampon des informations, puis
  compression ; le second /ID est régénéré à chaque écriture, le
  premier est conservé.
- Un fichier protégé répond un refus honnête plutôt qu'un échec
  silencieux ; les brouillons de séance se reprennent à la
  réouverture.

## L'OCR embarqué

PP-OCRv6 small tourne sur l'appareil ( onnxruntime, aucun réseau,
aucune clé ) : le socle couvre 50 langues, les packs installés
étendent la liste ( 21 codes, scripts cyrillique et devanagari ), le
dialogue présente chaque pack dans la langue d'affichage. Chaque
session est épinglée à un thread d'inférence ; le nombre de workers
répond à la machine ( moitié des coeurs, cap 8, règle de RAM à
384 Mo par worker, 1 Go réservés ) et un veto mémoire vive retient
les spawns quand la machine est pressée. Le rendu des pages nourrit
l'OCR au fil de l'eau ( streaming, jamais en bloc ).

La DLL `onnxruntime.dll` vit à la racine du dépôt pour les tests et
à côté de l'exe pour les runs de l'app ; la variable d'environnement
OCR_ORT_LIB force son chemin complet.

## Exports et impression

PDF compressé, PDF/A, série JPEG au DPI choisi, copie annotée et
impression avec choix des pages ; sur Android, les destinations
passent par la feuille de partage du système.

## La structure

- `screen.dart` : la fenêtre et ses états ; deux parts
  la délestant ( `screen_io.dart` : les marches de
  fichiers et de sauvegarde ; `screen_ocr.dart` : le
  dialogue OCR ).
- `ui/` : shell, titlebar, ribbon ( un fichier par bouton, modèle
  pur testable sans binding ), doctabs, rail, viewer, statusbar,
  dialogs.
- `model/` : marques, store, plans de pages, undo, actions, état,
  défauts.
- `io/` : verrou de fichier, brouillons, exports, PDF/A, journal.
- `ocr/` : moteur, pool, machine, langues, worker.
- `l10n/` : les neuf ARB de l'éditeur, fusionnés dans
  `lib/core/l10n_gen/` avec le glossaire du coeur.

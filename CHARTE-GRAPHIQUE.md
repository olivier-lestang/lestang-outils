# Charte graphique de Lestang Outils ( lot 144 )

Une seule échelle typographique pour toute l interface, définie dans
`lib/style.dart` ; les textes d interface écrivent `fontSize: kFsBody`
au lieu de nombres épars. Les toiles peintes ( cartes, icônes, PDF,
glyphes hanzi ) gardent leurs tailles propres : ce sont des dessins,
pas du texte d interface.

## Échelle typographique ( 10 paliers )

| Constante        | Taille | Usage                                        |
| ---------------- | ------ | -------------------------------------------- |
| `kFsMicro`       | 10     | barre d état, micro-labels                   |
| `kFsCaption`     | 11     | en-têtes de groupes du panneau, tooltips     |
| `kFsLabel`       | 12     | boutons, pastilles, étiquettes de tuiles      |
| `kFsBody`        | 13     | texte courant                                |
| `kFsBodyStrong`  | 14     | lignes de réglages, listes                   |
| `kFsSubhead`     | 16     | sous-titres, champ de recherche              |
| `kFsHeading`     | 18     | titres de section                            |
| `kFsTitle`       | 20     | titres de cartes                             |
| `kFsScreenTitle` | 22     | titre d écran                                |
| `kFsDisplay`     | 26     | grand affichage ( texte du logo, glyphes )   |

Raccourci : `ts(kFsBody, weight: FontWeight.w600)` construit un
`TextStyle` en un appel.

## Couleurs

- Famille bleue du site ( PATCH213 de styles.css ) : dégradé
  `#2563eb → #3b82f6 → #60a5fa` pour la barre d application, semence
  `#3b82f6` du thème Material 3, fond clair `#eff6ff → #dbeafe →
  #bfdbfe`, fond sombre `#101c33 → #16233f → #1b2a4a`.
- Panneau latéral : dégradé vertical `#dbeafe → #bfdbfe` ( clair )
  ou `#0b1220 → #101c33` ( sombre ), bordure `#93c5fd` / blanc 12 %.

## Formes et espacements

- Rayon des cartes et tuiles : 18 px, bordure fine 1.5 px.
- Cible tactile des boutons du panneau : 52 px.
- Marge intérieure du panneau : 16 px, du contenu : 14 px.
- Panneau latéral : 232 px, 320 px pendant l écran d accueil.
- Barre d état : texte de `kFsCaption`, rafraîchie toutes les 5 s.

## Typographie système

Police du site partout : « Segoe UI », system-ui, -apple-system
( `kLatinFont` dans `lib/numerals.dart` ), avec les compagnons CJK
en repli pour les hanzi ( `kFontFallback` ). Pas de police embarquée.

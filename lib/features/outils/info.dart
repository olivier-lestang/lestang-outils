/* Information: licences and heritage of the project, plus the live
   panel of the memory ( lot 141 ).
   SPDX-License-Identifier: MIT. */
import 'dart:async';

import 'package:flutter/material.dart';

import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/memory.dart';
import 'package:lestang_outils/core/style.dart';

class InfoScreen extends StatelessWidget {
  final Translator translator;
  const InfoScreen(this.translator, {super.key});

  @override
  Widget build(BuildContext context) {
    final style = const TextStyle(fontSize: kFsBody);
    return SingleChildScrollView(
        /* the right padding keeps the scrollbar of the desktop clear
           of the text: the thumb rides over the margin */
        padding: const EdgeInsets.only(right: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Lestang - Boîte à outils',
          style: TextStyle(fontSize: kFsScreenTitle, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      const Text(
          'Conjugaison : anglais 19 070, italien 12 429, polonais 9 064, '
          'roumain 6 970, '
          'français 8 535, espagnol 8 957, '
          'portugais 6 084, allemand 4 220, tchèque 4 143 ; '
          'enrichis et vérifiés depuis le Wiktionary via kaikki.org '
          '(CC BY-SA 4.0), verbes du Wiktionary intégralement conservés, '
          'chaque verbe a une définition (les verbes sans définition '
          'ont été comblés depuis les Wiktionary monolingues, '
          'CC BY-SA 4.0) ; '
          'définitions françaises du Dictionnaire de l Académie française '
          '( 8e éd., 1932-1935 ) et du Littré, anglaises du Webster 1913 '
          '(domaine public, numérisation lunixbochs/webster) et espagnoles '
          'de la Real Academia ( 1913-1914 ) : domaine public ; '
          'pour l allemand, l italien et le portugais : glossaires anglais '
          'du Wiktionary ( CC BY-SA 4.0 ) ; pour le polonais, le tchèque et '
          'le roumain : définitions natives des Wiktionary monolingues '
          '( CC BY-SA 4.0 ), complétées par les glossaires anglais du '
          'Wiktionary ; '
          'chaque fiche indique la source du verbe ; temps composés '
          'calculés sur votre appareil.',
          style: TextStyle(fontSize: kFsBody)),
      const SizedBox(height: 8),
      Text(
          'Cartes géographiques : départements, régions, routes '
          '( 2 461 autoroutes, 2 884 nationales, 50 984 départementales ), '
          'fleuves, ZEE et lignes à grande vitesse de France ; membres et '
          'voisins de l Union européenne, routes européennes, lacs et îles '
          'Anglo-Normandes ; frontières du monde.',
          style: style),
      const SizedBox(height: 8),
      const Text('Sources des cartes', style: TextStyle(fontWeight: FontWeight.w600)),
      Text(
          'Contours des départements et régions de France : IGN, Admin '
          'Express, via geo.api.gouv.fr. Régions et départements des autres '
          'pays de l Union européenne : Eurostat, unités NUTS 2 et NUTS 3, '
          'via le portail GISCO de la Commission européenne. Pays voisins : '
          'Eurostat NUTS 0 1:1M via GISCO, complétés par Natural Earth '
          '1:10M. Fleuves : HydroRIVERS v10, 15 arc-secondes, via '
          'data.hydrosheds.org ( seuil 150 m³/s pour l Union, 80 m³/s pour '
          'la France ). Routes européennes : UNECE, accord AGR, itinéraires '
          'recalculés entre les ancrages UNECE. ZEE ( Zone Économique '
          'Exclusive, 200 milles marins ) : MarineRegions, Flanders Marine '
          'Institute ( VLIZ ). Villes de plus de 50 000 habitants : '
          'GeoNames. Tracés des lignes à grande vitesse : OpenStreetMap, '
          'extraits Geofabrik. Lacs : Natural Earth 1:50M et 1:10M '
          '( domaine public ). Guernesey et Jersey : Natural Earth 1:10M '
          '( domaine public ). Frontières du monde : Natural Earth 1:10M.',
          style: style),
      const SizedBox(height: 8),
      const Text('Pays et drapeaux',
          style: TextStyle(fontWeight: FontWeight.w600)),
      Text(
          'La base des cartes ( assets/db/geo.db ) embarque une table des '
          'pays et territoires de la norme '
          'ISO 3166-1 ( 255 entrées, code à deux lettres ) : nom anglais, '
          'population, langues officielles, monnaies, superficie en km² '
          'et indices téléphoniques internationaux, plus le drapeau en '
          'SVG. Les faits viennent de Wikidata ( licence CC0 ), qui cite '
          'les instituts statistiques nationaux ; chaque population est '
          'le dernier décompte daté disponible. Les drapeaux viennent de '
          'la collection flag-icons de lipis ( licence MIT ). Quelques '
          'corrections manuelles documentées dans tools/merge_countries.py : '
          'l anglais des États-Unis ( langue de fait, le fédéral n en '
          'ayant aucune ), l euro retenu pour la France ( le franc CFP '
          'n vaut que pour les collectivités du Pacifique ), l espagnol '
          'de l Uruguay, le français de la Guadeloupe et de la '
          'Martinique, et les indices de sept petits territoires '
          '( ITU-T E.164 ). Trois territoires sans drapeau dans la '
          'collection : Ascension, Sark et Tristan da Cunha.',
          style: style),
      const SizedBox(height: 8),
      const Text('Chinois HSK',
          style: TextStyle(fontWeight: FontWeight.w600)),
      Text(
          'Le vocabulaire du test officiel de chinois selon le standard de '
          '2021 ( HSK 3.0, Guojia Hanyu Jiaoyu Zhongwen Shuiping Dengji '
          'Biaozhun, GF 0025-2021 ) : 10 969 mots écrits en hanzi '
          'simplifiés avec leur lecture en pinyin et le radical de leur '
          'premier caractère, en sept onglets ( niveaux 1 à 6, puis les '
          'trois niveaux avancés 7 à 9 que la liste officielle publie '
          'ensemble ). Chaque mot porte sa traduction anglaise du '
          'CC-CEDICT ( licence CC BY-SA 4.0 ) et, quand la revue humaine '
          'du dictionnaire CFDICT de Chine Informations la couvre '
          '( 10 633 mots, licence CC BY-SA ), une traduction française ; '
          'les autres langues de l interface retombent sur l anglais. '
          'La lecture affichée est la forme courante du mot, la première '
          'lecture en minuscules du dictionnaire ; seuls les noms propres '
          'gardent leur majuscule, les premières formes du dictionnaire '
          'sont souvent patronymiques ( Bái ou Sān comme nom de famille ) '
          'et restent de côté. Les mots, les traductions françaises et '
          'les médianes des traits vivent dans la base embarquée du '
          'chinois ( assets/db/hsk.db, tables hsk_words, hsk_french '
          'et hsk_strokes, écrites par tools/migrate_dbs.py ), '
          'l écran les charge en une passe à sa première '
          'ouverture. '
          'Les listes officielles de mots sont des faits ; '
          'l édition électronique vérifiée vient du dépôt '
          'complete-hsk-vocabulary de drkameleon ( licence MIT ), qui '
          'compile les listes du standard. L ordre des traits anime les '
          'médianes de Make Me a Hanzi ( dépôt skishore/makemeahanzi ), '
          'dérivées des polices Arphic PL KaitiM GB et UKai qu Arphic '
          'Technology a publiées en 1999 sous la Arphic Public License : '
          'les 2 970 caractères du vocabulaire, simplifiés par un passage '
          'de Douglas-Peucker, vivent dans une table compacte en base 36 '
          '( lib/hsk/hanzi_strokes.dart ) ; l axe y des données sources '
          'pointe vers le haut, la lecture retourne chaque ordonnée. Le '
          'pinceau qui écrit est simulé : le profil de largeur enfle à '
          'l attaque, s effile à la sortie et rétrécit les traits courts '
          'en points en feuille sur les médianes, ce ne sont pas les '
          'contours réels de la calligraphie Kaiti. La voix qui lit les '
          'mots est celle de l appareil, via le paquet flutter_tts '
          '( licence MIT ) : aucune piste audio ne voyage avec '
          'l application, il faut une voix chinoise installée sur '
          'l appareil.',
          style: style),
      const SizedBox(height: 8),
      const Text('Niveaux de précision',
          style: TextStyle(fontWeight: FontWeight.w600)),
      Text(
          'Les lacs de la carte de l Union offrent deux niveaux : « Lacs » '
          'dessine les grands lacs de la feuille 1:50M de Natural Earth '
          '( 82 lacs ), léger et allumé d office ; « Lacs détaillés » '
          'ajoute les lacs de la feuille 1:10M ( 259 lacs ), éteint d '
          'office pour épargner les machines modestes, allumable dans les '
          'réglages de la carte. Les deux niveaux sont simplifiés par un '
          'passage de Douglas-Peucker ( 0,004° pour le niveau simple, '
          '0,002° pour le détaillé ) et arrondis au millième de degré.',
          style: style),
      const SizedBox(height: 8),
      Text(
          'Précision des tracés : contours administratifs, ZEE, fleuves, '
          'autoroutes, routes nationales et départementales au millième de '
          'degré ( environ 70 mètres en latitude, 110 en longitude au '
          'centre de la carte ) ; lignes à grande vitesse et tranches fines '
          'des routes européennes hors de France au dix-millième de degré '
          '( environ 7 à 11 mètres ). Les traits du monde entier de la '
          'carte du monde suivent les contours Natural Earth 1:10M.',
          style: style),
      const SizedBox(height: 8),
      Text(
          'Licences : le code est sous licence MIT. Les conjugaisons et les '
          'définitions allemandes viennent du '
          'glossaire du générateur du projet ( SPDX-License-Identifier : MIT ). '
          'Les définitions françaises viennent du Dictionnaire de l Académie '
          'française ( 8e édition, 1932-1935 ) et du Littré ( 1872-1877 ), '
          'les anglaises du Webster 1913 ( numérisation '
          'lunixbochs/webster, code MIT ) et les espagnoles de la Real '
          'Academia ( 1913-1914 ) : domaine public, complétées par des '
          'rédactions du projet ; les définitions italiennes et portugaises '
          'sont les glossaires anglais du Wiktionary '
          '( CC BY-SA 4.0 ) ; les définitions polonaises, tchèques et '
          'roumaines viennent en priorité des Wiktionary monolingues '
          '( dumps pl., cs. et ro.wiktionary, CC BY-SA 4.0 ) et pour le '
          'reste des glossaires anglais du Wiktionary en traduction '
          '( CC BY-SA 4.0, attribution « Wiktionary contributors », '
          'extraction kaikki.org ). La compression PDF rastérise page par page '
          'via pdfium ( package printing ), JPEG via package image, '
          'reconstruction via package pdf ; ces bibliotheques, ainsi que '
          'share_plus ( feuille de partage sous Android ), sont sous '
          'licence MIT ou apparentee Apache.',
          style: style),
      const SizedBox(height: 8),
      const Text('Taille de la fenêtre',
          style: TextStyle(fontWeight: FontWeight.w600)),
      Text(
          'La fenêtre s ouvre en pixels logiques, pas en pixels '
          'physiques : la mise à l échelle du moniteur ( le DPI de '
          'Windows ) convertit les uns en les autres, la taille '
          'apparente de la fenêtre est la même pour une même diagonale '
          'd écran, seule la netteté change avec la définition. Un écran '
          'qui offre au plus 1080 pixels logiques de hauteur ouvre la '
          'fenêtre sur toute sa hauteur utile ( la barre des tâches '
          'reste en dehors ), les écrans plus généreux ouvrent aux '
          'trois quarts de leur taille utile. Sur Android il n y a pas de '
          'fenêtre : l application occupe l écran de l appareil, ce '
          'réglage ne concerne que les ordinateurs. Le tableau donne '
          'la mise à l échelle que Windows recommande pour chaque '
          'diagonale de 8 à 32 pouces et chaque définition courante ; '
          'la recommandation varie un peu selon le fabricant de '
          'l écran, et le 1366 × 768 n existe pas au-delà des portables '
          'de 16 pouces.',
          style: style),
      const SizedBox(height: 6),
      Table(
        border: TableBorder.all(width: 0.5, color: Colors.grey),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        columnWidths: const {
          0: FlexColumnWidth(1.2),
          1: FlexColumnWidth(1.8),
          2: FlexColumnWidth(1.1),
          3: FlexColumnWidth(1.1),
          4: FlexColumnWidth(1.1),
          5: FlexColumnWidth(1.1),
        },
        children: [
          for (final row in const [
            [
              'Diagonale',
              'Fenêtre à l ouverture',
              '1366 × 768',
              '1920 × 1080',
              '2560 × 1440',
              '3840 × 2160',
            ],
            [
              '8 pouces\n(20,3 cm)',
              '1280 × hauteur utile',
              '150 %',
              '150 %',
              '200 %',
              '300 %',
            ],
            [
              '10 pouces\n(25,4 cm)',
              '1280 × hauteur utile',
              '125 %',
              '150 %',
              '200 %',
              '300 %',
            ],
            [
              '12 pouces\n(30,5 cm)',
              '1280 × hauteur utile',
              '100 %',
              '150 %',
              '200 %',
              '250 %',
            ],
            [
              '14 pouces\n(35,6 cm)',
              '1280 × hauteur utile',
              '100 %',
              '125 %',
              '150 %',
              '200 %',
            ],
            [
              '16 pouces\n(40,6 cm)',
              '1280 × hauteur utile',
              '100 %',
              '125 %',
              '150 %',
              '200 %',
            ],
            [
              '20 pouces\n(50,8 cm)',
              '1080p : hauteur utile\nsinon : 3/4 de l écran',
              '—',
              '100 %',
              '125 %',
              '150 %',
            ],
            [
              '24 pouces\n(61,0 cm)',
              '1080p : hauteur utile\nsinon : 3/4 de l écran',
              '—',
              '100 %',
              '125 %',
              '150 %',
            ],
            [
              '27 pouces\n(68,6 cm)',
              '1080p : hauteur utile\nsinon : 3/4 de l écran',
              '—',
              '100 %',
              '100 %',
              '150 %',
            ],
            [
              '32 pouces\n(81,3 cm)',
              '1080p : hauteur utile\nsinon : 3/4 de l écran',
              '—',
              '100 %',
              '100 %',
              '150 %',
            ],
          ])
            TableRow(
              decoration: row[0] == 'Diagonale'
                  ? const BoxDecoration(
                      color: Color.fromARGB(20, 128, 128, 128))
                  : null,
              children: [
                for (final cell in row)
                  Padding(
                      padding: const EdgeInsets.all(6),
                      child: Text(cell,
                          style: row[0] == 'Diagonale'
                              ? const TextStyle(
                                  fontSize: kFsLabel, fontWeight: FontWeight.w600)
                              : style)),
              ],
            ),
        ],
      ),
      const SizedBox(height: 8),
      const Text('Mémoire',
          style: TextStyle(fontWeight: FontWeight.w600)),
      Text(
          'La barre d état affiche la mémoire vive libre de la machine '
          'à côté de celle de l application. Les caches des écrans '
          'quittés retournent à la machine après une période '
          'd inactivité ( dix minutes sous un gigaoctet libre, vingt '
          'minutes sous quatre, trente minutes sinon ), la fenêtre '
          'réduite rend tout de suite, et la machine qui tombe sous un '
          'gigaoctet libre perd ses caches inactifs sur le champ, la '
          'surveillance passe la porte toutes les cinq secondes et '
          'laisse une minute à la mémoire libérée avant de '
          'recommencer. Seul l écran actif garde ses données '
          'décodées, un écran revisité les redécode en une fraction '
          'de seconde.',
          style: style),
      const SizedBox(height: 6),
      const _MemoryPanel(),
      const SizedBox(height: 8),
      Text(
          'Météo : Météo-France, MET Norvège, IPMA Portugal, JMA Japon, NWS États-Unis, BOM Australie, HKO Hong Kong, Open-Meteo et wttr.in ; source nationale par pays, sans clé.',
          style: style),
    ]));
  }
}

/* the live panel of the memory: the free RAM of the machine refreshes
   every five seconds like the status bar, the button hands the idle
   caches back at once through the hook of the main window */
class _MemoryPanel extends StatefulWidget {
  const _MemoryPanel();

  @override
  State<_MemoryPanel> createState() => _MemoryPanelState();
}

class _MemoryPanelState extends State<_MemoryPanel> {
  Timer? _timer;
  SystemMemory? _memory;

  @override
  void initState() {
    super.initState();
    _memory = systemMemory();
    _timer =
        Timer.periodic(const Duration(seconds: 5), (_) => _refresh());
  }

  void _refresh() {
    final m = systemMemory();
    final old = _memory;
    if (!mounted) return;
    if (old != null && m != null &&
        old.availableBytes == m.availableBytes &&
        old.totalBytes == m.totalBytes) {
      return;
    }
    setState(() => _memory = m);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = _memory;
    final style = const TextStyle(fontSize: kFsBody);
    final lines = m == null
        ? 'Mémoire de la machine : inconnue sur cette plateforme.'
        : 'Mémoire libre : ${memoryLabel(m.availableBytes)} sur '
            '${memoryLabel(m.totalBytes)} ( ${(m.load * 100).round()} % '
            'en cours d usage )\n'
            'Délai des caches inactifs : '
            '${idleCacheDelay(m).inMinutes} minutes';
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(lines, style: style),
          const SizedBox(height: 6),
          OutlinedButton.icon(
              /* the trim answers only when the main window installed
                 its hook: the panel of a preview build stays quiet */
              onPressed: memoryTrimHook == null
                  ? null
                  : () {
                      memoryTrimHook!();
                      _refresh();
                    },
              icon: const Icon(Icons.memory_outlined, size: 18),
              label: const Text('Rendre les caches maintenant')),
        ]);
  }
}

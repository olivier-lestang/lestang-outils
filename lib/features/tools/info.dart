/* Information: licences and heritage of the project, plus the live
   panel of the memory ( lot 141 ).
   */
import 'package:flutter/material.dart';

import 'package:lestang_outils/core/app_scope.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/launch_modes.dart' show toolsTitle;
import 'package:lestang_outils/core/memory.dart';
import 'package:lestang_outils/core/style.dart';

class InfoScreen extends StatelessWidget {
  final Translator translator;
  const InfoScreen(this.translator, {super.key});

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: kFsBody);
    return SingleChildScrollView(
        /* the right padding keeps the scrollbar of the desktop clear
           of the text: the thumb rides over the margin */
        padding: const EdgeInsets.only(right: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      /* lot 214: the title of this window follows its role, the tools
         since the rename ( the tools was "Lestang - Boîte à
         outils" ) */
      Text(toolsTitle(translator.language),
          style: const TextStyle(
              fontSize: kFsScreenTitle, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      const Text(
          'Licences : le code est sous la licence Lestang Outils License. '
          'La compression PDF rastérise page par page '
          'via pdfium ( package printing ), JPEG via package image, '
          'reconstruction via package pdf ; ces bibliothèques, ainsi que '
          'share_plus ( feuille de partage sous Android ), sont sous '
          'licence MIT ou apparentee Apache.',
          style: style),
      const SizedBox(height: 8),
      const Text('Taille de la fenêtre',
          style: TextStyle(fontWeight: FontWeight.w600)),
      const Text(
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
      const Text(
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
    ]));
  }
}

/* the live panel of the memory: the free RAM of the machine follows
   the controller of the root scope ( lot 147 ), refreshed by the
   watch of the main window every five seconds, and the button hands
   the idle caches back at once through the same controller */
class _MemoryPanel extends StatelessWidget {
  const _MemoryPanel();

  @override
  Widget build(BuildContext context) {
    final ctl = AppScope.of(context).memory;
    const style = TextStyle(fontSize: kFsBody);
    return ListenableBuilder(
        listenable: ctl,
        builder: (context, _) {
          final m = ctl.memory;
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
                    onPressed: () => ctl.trimIdle(),
                    icon: const Icon(Icons.memory_outlined, size: 18),
                    label: const Text('Rendre les caches maintenant')),
              ]);
        });
  }
}

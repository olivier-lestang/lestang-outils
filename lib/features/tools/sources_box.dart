/* The table of the licences of the application: the Licences card of
   the side panel ( lot 163, to the right of the information card )
   shows this table in the main block of the window. Each row of the
   table names a source, its license, its web site ( a tap opens the
   browser ), the date of the publication and the role the source
   plays in the application. The data of the conjugation comes from
   assets/db/sources.json, the maps and the HSK from the texts of the
   info screen, the weather providers from the weather screen, the
   Dart libraries from pubspec.yaml. The content stays in French,
   like the info screen; only the title and the headers of the
   columns follow the interface language.
   */
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';

/* one row of the table: name, license, web site, publication, use in
   the application; the site opens in the browser when tapped */
class _SourceRow {
  final String name, licence, site, date, use;
  const _SourceRow(this.name, this.licence, this.site, this.date, this.use);
}

/* every source the application reads, grouped by domain: conjugation
   and definitions, maps, countries and flags, HSK, weather */
const appSources = <_SourceRow>[
  // conjugation and definitions ( assets/db/sources.json )
  _SourceRow('angl. Wiktionary', 'CC BY-SA 4.0', 'kaikki.org', 'en continu',
      'glossaire anglais des verbes'),
  _SourceRow('angl. Wiktionary, trad.', 'CC BY-SA 4.0', 'en.wiktionary.org',
      'en continu', 'traductions françaises du glossaire anglais'),
  _SourceRow('fr. Wiktionnaire', 'CC BY-SA 4.0', 'fr.wiktionary.org',
      'en continu', 'renvois et formes alternatives du français'),
  _SourceRow('fr. Wiktionnaire (définitions)', 'CC BY-SA 4.0',
      'fr.wiktionary.org', 'en continu', 'définitions natives du français'),
  _SourceRow('es. Wiktionary', 'CC BY-SA 4.0', 'es.wiktionary.org',
      'en continu', 'définitions natives de l espagnol'),
  _SourceRow('it. Wiktionary', 'CC BY-SA 4.0', 'it.wiktionary.org',
      'en continu', 'définitions natives de l italien'),
  _SourceRow('pt. Wiktionary', 'CC BY-SA 4.0', 'pt.wiktionary.org',
      'en continu', 'définitions natives du portugais'),
  _SourceRow('de. Wiktionary', 'CC BY-SA 4.0', 'de.wiktionary.org',
      'en continu', 'définitions natives de l allemand'),
  _SourceRow('pl. Wiktionary', 'CC BY-SA 4.0', 'pl.wiktionary.org',
      'en continu', 'définitions natives du polonais'),
  _SourceRow('cs. Wiktionary', 'CC BY-SA 4.0', 'cs.wiktionary.org',
      'en continu', 'définitions natives du tchèque'),
  _SourceRow('ro. Wiktionary', 'CC BY-SA 4.0', 'ro.wiktionary.org',
      'en continu', 'définitions natives du roumain'),
  _SourceRow('projet', 'Lestang Outils License', 'github.com/olivier-lestang', 'en continu',
      'rédaction propre du projet ( glossaires et traductions )'),
  _SourceRow('Glossaire du générateur du projet', 'Lestang Outils License',
      'github.com/olivier-lestang', 'en continu',
      'glossaires anglais et allemands du générateur du site web'),
  _SourceRow('Académie 8e', 'domaine public', 'academie-francaise.fr',
      '1932-1935', 'définitions françaises historiques'),
  _SourceRow('Littré', 'domaine public', 'github.com/oeuvres/littre',
      '1872-1877', 'définitions françaises historiques'),
  _SourceRow('Webster 1913 ( GCIDE )', 'domaine public',
      'github.com/lunixbochs/webster', '1913', 'glossaire anglais'),
  _SourceRow('Real Academia 1913-1914', 'domaine public', 'dle.rae.es',
      '1913-1914', 'définitions espagnoles'),
  _SourceRow('Petrocchi 1887', 'domaine public', 'archive.org', '1887',
      'définitions italiennes'),
  _SourceRow('Figueiredo 1913', 'domaine public', 'archive.org', '1913',
      'définitions portugaises'),
  _SourceRow('Sanders 1876', 'domaine public', 'archive.org', '1876',
      'définitions allemandes'),
  _SourceRow('Słownik warszawski', 'domaine public', 'archive.org',
      '1900-1927', 'définitions polonaises'),
  _SourceRow('Dictionarul Academiei', 'domaine public', 'dlr1.solirom.ro',
      '1913-1949', 'définitions roumaines historiques'),
  // the Czech dictionary of the attestations: the badge of the
  // conjugation screen and the historic pool of the Czech draw read
  // its attestations from kott.db, the OCR text comes from the
  // digital library of the national library of the Czech Republic
  _SourceRow('Dictionnaire tchéco-allemand · Kott', 'domaine public',
      'kramerius5.nkp.cz',
      '1878-1893', 'attestations tchèques ( badge et tirage au hasard )'),
  // institutes behind the digitizations of the dictionaries
  _SourceRow(
      'Academia Romana ( Institutul de Filologie Romana A. Philippide )',
      'accès libre, citation souhaitée', 'clre.solirom.ro', '2010-2013',
      'numérisation du Dictionarul Academiei ( corpus CLRE, Iași )'),
  _SourceRow('Internet Archive', 'domaine public', 'archive.org',
      'en continu',
      'scans des dictionnaires historiques ( Petrocchi, Figueiredo, Sanders, Słownik warszawski )'),
  _SourceRow('Project Gutenberg', 'domaine public', 'gutenberg.org',
      'en continu', 'transcription du Webster 1913 ( source du GCIDE )'),
  _SourceRow('Wikimedia Foundation', 'CC BY-SA 4.0',
      'wikimediafoundation.org', 'en continu',
      'les Wiktionnaires et Wikidata ( fondation qui les héberge )'),
  // maps ( texts of the info screen )
  _SourceRow('IGN Admin Express', 'licence ouverte ( Etalab )',
      'geo.api.gouv.fr', 'en continu', 'communes et départements de France'),
  _SourceRow('Eurostat GISCO', 'libre avec attribution', 'ec.europa.eu',
      'NUTS 2021', 'régions NUTS 2 et NUTS 3 de l Union européenne'),
  _SourceRow('Natural Earth', 'domaine public', 'naturalearthdata.com', '-',
      'frontières du monde, lacs, pays voisins'),
  _SourceRow('HydroRIVERS v10', 'libre avec attribution', 'hydrosheds.org',
      'v10', 'fleuves des cartes'),
  _SourceRow('UNECE ( accord AGR )', 'libre avec attribution', 'unece.org',
      '-', 'routes européennes'),
  _SourceRow('MarineRegions ( VLIZ )', 'libre avec attribution',
      'marineregions.org', '-', 'zones économiques exclusives'),
  _SourceRow('GeoNames', 'CC BY 4.0', 'geonames.org', 'en continu',
      'villes de plus de 50 000 habitants'),
  _SourceRow('OpenStreetMap', 'ODbL', 'openstreetmap.org', 'en continu',
      'tracés des lignes à grande vitesse ( extraits Geofabrik )'),
  // countries and flags
  _SourceRow('Wikidata', 'CC0', 'wikidata.org', 'en continu',
      'faits des pays ( capitale, superficie, population )'),
  _SourceRow('flag-icons ( lipis )', 'MIT', 'github.com/lipis/flag-icons',
      'en continu', 'drapeaux des pays'),
  // HSK
  _SourceRow('Norme HSK ( GF 0025-2021 )', 'faits', '-', '2021',
      'liste des mots du HSK 1 à 9'),
  _SourceRow('complete-hsk-vocabulary ( drkameleon )', 'MIT',
      'github.com/drkameleon/complete-hsk-vocabulary', '-',
      'pinyin et sens anglais des mots HSK'),
  _SourceRow('CC-CEDICT', 'CC BY-SA 4.0', 'mdbg.com', 'en continu',
      'sens anglais des mots HSK'),
  _SourceRow('CFDICT ( Chine Informations )', 'CC BY-SA',
      'chine-nouvelle.com', 'en continu', 'revue humaine des sens français'),
  _SourceRow('Make Me a Hanzi ( skishore )', 'MIT',
      'github.com/skishore/makemeahanzi', '-',
      'tracés et médianes des traits des hanzi'),
  _SourceRow('Arphic PL KaitiM GB, UKai', 'Arphic Public License', '-', '1999',
      'polices des hanzi du dialogue des traits'),
  // weather ( direct APIs of the institutes, Open-Meteo and wttr.in )
  _SourceRow('Open-Meteo', 'libre avec attribution', 'open-meteo.com',
      'en continu',
      'prévisions météo et géocodage des villes ( sept jours ), porte du modèle Météo-France à horizon de quatre jours'),
  _SourceRow('Météo-France', 'libre avec attribution', 'meteofrance.com',
      'en continu',
      'prévisions des villes de France ( via Open-Meteo, quatre jours )'),
  _SourceRow('MET Norvège', 'CC BY 4.0', 'met.no', 'en continu',
      'prévisions de Norvège ( API directe )'),
  _SourceRow('IPMA', 'libre avec attribution', 'ipma.pt', 'en continu',
      'prévisions du Portugal ( API directe, cinq à sept jours )'),
  _SourceRow('JMA', 'libre avec attribution', 'jma.go.jp', 'en continu',
      'prévisions du Japon ( API directe, un à deux jours )'),
  _SourceRow('NWS', 'domaine public ( États-Unis )', 'weather.gov',
      'en continu', 'prévisions des États-Unis ( API directe )'),
  _SourceRow('BOM', 'libre avec attribution', 'bom.gov.au', 'en continu',
      'prévisions de l Australie ( API directe )'),
  _SourceRow('HKO', 'libre avec attribution', 'hko.gov.hk', 'en continu',
      'prévisions de Hong Kong ( API directe )'),
  _SourceRow('wttr.in', 'libre avec attribution', 'wttr.in', 'en continu',
      'prévisions de repli ( trois jours ) quand les autres sources se taisent'),
  // the Dart libraries of pubspec.yaml the screens lean on
  _SourceRow('pdf ( DavBfr )', 'Apache-2.0', 'pub.dev', '-',
      'écriture des fiches PDF des conjugaisons et reconstruction des PDF de l organiseur'),
  _SourceRow('printing ( DavBfr, pdfium )', 'Apache-2.0', 'pub.dev', '-',
      'rastérisation des pages du compresseur PDF'),
  _SourceRow('image', 'MIT', 'pub.dev', '-',
      'décodage et encodage JPEG du compresseur PDF'),
  _SourceRow('pdfrx', 'BSD-3-Clause', 'pub.dev', '-',
      'affichage des pages et vignettes des PDF de l organiseur'),
  _SourceRow('share_plus', 'MIT', 'pub.dev', '-',
      'feuille de partage des fichiers sous Android'),
  _SourceRow('flutter_tts', 'MIT', 'pub.dev', '-',
      'voix de l appareil qui lit les mots du HSK'),
  _SourceRow('sqlite3 ( SQLite : domaine public )', 'MIT', 'pub.dev', '-',
      'lecture des bases embarquées'),
];

/* the table of the licences fills the main block of the window and
   scrolls on its own: the header of the columns follows the interface
   language, the content stays in French like the info screen */
class LicencesScreen extends StatelessWidget {
  final Translator translator;
  const LicencesScreen(this.translator, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = translator;
    return SingleChildScrollView(
        /* the right padding keeps the scrollbar of the desktop clear
           of the table: the thumb rides over the margin */
        padding: const EdgeInsets.only(right: 12),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
          Text(t('sources'),
              style: const TextStyle(
                  fontSize: kFsSubhead, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Table(
        border: TableBorder.all(width: 0.5, color: Colors.grey),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        columnWidths: const {
          0: FlexColumnWidth(1.3),
          1: FlexColumnWidth(0.9),
          2: FlexColumnWidth(1),
          3: FlexColumnWidth(0.7),
          4: FlexColumnWidth(1.5),
        },
        children: [
          TableRow(
              decoration:
                  const BoxDecoration(color: Color.fromARGB(20, 128, 128, 128)),
              children: [
                for (final h in [
                  t('name'),
                  t('src-license'),
                  t('src-site'),
                  t('src-date'),
                  t('src-utility'),
                ])
                  Padding(
                      padding: const EdgeInsets.all(6),
                      child: Text(h,
                          style: const TextStyle(
                              fontSize: kFsLabel, fontWeight: FontWeight.w600))),
              ]),
          for (final s in appSources)
            TableRow(children: [
              Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(s.name,
                      style: const TextStyle(fontSize: kFsCaption))),
              Padding(
                  padding: const EdgeInsets.all(6),
                  child:
                      Text(s.licence, style: const TextStyle(fontSize: kFsCaption))),
              Padding(
                  padding: const EdgeInsets.all(6),
                  child: s.site == '-'
                      ? const Text('-',
                          style: TextStyle(fontSize: kFsCaption))
                      : InkWell(
                          onTap: () async {
                            final u = Uri.tryParse('https://${s.site}');
                            if (u != null && await canLaunchUrl(u)) {
                              await launchUrl(u,
                                  mode: LaunchMode.externalApplication);
                            }
                          },
                          child: Text(s.site,
                              style: TextStyle(
                                  fontSize: kFsCaption,
                                  color: theme.colorScheme.primary,
                                  decoration: TextDecoration.underline)))),
              Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(s.date, style: const TextStyle(fontSize: kFsCaption))),
              Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(s.use, style: const TextStyle(fontSize: kFsCaption))),
            ]),
        ],
      ),
            ]));
  }
}

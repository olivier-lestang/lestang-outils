/* The table of the licences of the application: the Licences card of
   the side panel shows this table in the main block of the window.
   Each row names a source, its license, its web site ( a tap opens
   the browser ), the date of the publication and the role the source
   plays in the application. The content stays in French,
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

/* every source the application reads, grouped by domain */
const appSources = <_SourceRow>[
  // the Dart libraries of pubspec.yaml the PDF editor leans on
  _SourceRow('pdf ( DavBfr )', 'Apache-2.0', 'pub.dev', '-',
      'écriture et reconstruction des PDF'),
  _SourceRow('printing ( DavBfr, pdfium )', 'Apache-2.0', 'pub.dev', '-',
      'rastérisation des pages PDF'),
  _SourceRow('image', 'MIT', 'pub.dev', '-',
      'décodage et encodage JPEG'),
  _SourceRow('pdfrx', 'BSD-3-Clause', 'pub.dev', '-',
      'affichage des pages et vignettes des PDF'),
  _SourceRow('share_plus', 'MIT', 'pub.dev', '-',
      'feuille de partage des fichiers sous Android'),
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

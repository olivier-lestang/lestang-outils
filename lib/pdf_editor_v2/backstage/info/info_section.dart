/* Lot 284: the Informations section of the backstage, the mockup's
   info pane: product, version, developer, contact, one row each.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';

/// The Informations section of the backstage.
class InfoSection extends StatelessWidget {
  const InfoSection({
    super.key,
    required this.translator,
    required this.version,
  });

  final Translator translator;

  /// The version of the app ( from pubspec, handed by the shell ).
  final String version;

  @override
  Widget build(BuildContext context) {
    final t = translator;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(t('pdf-bs-infos-titre'),
            style: const TextStyle(
                fontSize: kFsHeading, fontWeight: FontWeight.w600)),
        const SizedBox(height: 18),
        _row(t('pdf-bs-produit'), t('pdf-tb-app')),
        _row(t('pdf-bs-version'), version),
        _row(t('pdf-bs-developpeur'), 'Olivier Lestang'),
        _row(t('pdf-bs-contact'), 'contact@lestang-outils.fr'),
      ],
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        SizedBox(
            width: 220,
            child: Text(label,
                style: const TextStyle(fontWeight: FontWeight.w600))),
        Flexible(
            child: Text(value, style: ts(kFsBody, color: Colors.grey))),
      ]),
    );
  }
}

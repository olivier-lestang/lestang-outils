/* Lot 284: the License section of the backstage, the mockup's lic
   pane: the license of the app, of the PDF engine and of the fonts,
   plus the open-source note. One row each.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';

/// The License section of the backstage.
class LicenseSection extends StatelessWidget {
  const LicenseSection({super.key, required this.translator});

  final Translator translator;

  @override
  Widget build(BuildContext context) {
    final t = translator;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(t('pdf-bs-licence-titre'),
            style: const TextStyle(
                fontSize: kFsHeading, fontWeight: FontWeight.w600)),
        const SizedBox(height: 18),
        _row(t('pdf-bs-licence-app'), t('pdf-bs-licence-app-valeur')),
        _row(t('pdf-bs-licence-pdf'), t('pdf-bs-licence-pdf-valeur')),
        _row(t('pdf-bs-licence-fontes'), t('pdf-bs-licence-fontes-valeur')),
        const SizedBox(height: 10),
        Text(t('pdf-bs-licence-note'),
            style: ts(kFsCaption, color: Colors.grey)),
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

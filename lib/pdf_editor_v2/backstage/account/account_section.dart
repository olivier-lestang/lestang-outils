/* Lot 284: the Account section of the backstage, the mockup's
   account pane: the identity card of the user and the storage
   gauge. The identity comes from the shell ( the signed-in
   account ), the storage is read-only here.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';

/// The Account section of the backstage.
class AccountSection extends StatelessWidget {
  const AccountSection({
    super.key,
    required this.translator,
    required this.userName,
    required this.userEmail,
  });

  final Translator translator;

  /// The display name of the signed-in account.
  final String userName;

  /// The email of the signed-in account.
  final String userEmail;

  @override
  Widget build(BuildContext context) {
    final t = translator;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(t('pdf-bs-compte-titre'),
            style: const TextStyle(
                fontSize: kFsHeading, fontWeight: FontWeight.w600)),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey.withValues(alpha: .3)),
          ),
          child: Row(children: [
            CircleAvatar(
                radius: 22,
                child: Text(_initials(userName),
                    style: const TextStyle(fontWeight: FontWeight.w700))),
            const SizedBox(width: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(userName,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(userEmail, style: ts(kFsCaption, color: Colors.grey)),
            ]),
          ]),
        ),
        const SizedBox(height: 16),
        _row(t('pdf-bs-stockage'), t('pdf-bs-stockage-valeur')),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
              value: 0.42,
              minHeight: 6,
              backgroundColor: Colors.grey.withValues(alpha: .25)),
        ),
      ],
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    final a = parts.isNotEmpty ? parts.first : '';
    final b = parts.length > 1 ? parts.last : '';
    return (a.isNotEmpty ? a[0] : '') + (b.isNotEmpty ? b[0] : '');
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

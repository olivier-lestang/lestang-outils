/* Lot 256: the wide entry button of the backstage, one per action
   of the File menu ( New, Open, Save... ): a full-width outlined
   button, the icon on the left, the same look on every platform. */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';

/// A backstage entry: the [icon] and the [label] of the action,
/// asleep while [enabled] is false.
Widget backstageEntry(
    IconData icon, String label, bool enabled, VoidCallback onTap) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: enabled ? onTap : null,
        icon: Icon(icon),
        label: Text(label),
      ),
    ),
  );
}

/* Lot 284: the file meta of the status bar, the mockup's size and
   protection clusters: the human-readable size of the open file,
   then the lock badge ( protected or not ) whose menu travels the
   runCommand door ( b_password, b_protRestrict ... ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_actions.dart';
import 'package:lestang_outils/views/palette_editor.dart';

/// The size plus the protection badge of the status bar.
class FileMeta extends StatelessWidget {
  const FileMeta({
    super.key,
    required this.translator,
    required this.palette,
    required this.actions,
    required this.fileSizeLabel,
    required this.isProtected,
    required this.isReadOnly,
    required this.isFreed,
    this.cryptKey = '',
    this.sigStatus = 'none',
    this.certified = false,
  });

  final Translator translator;
  final Palette palette;
  final PdfEditorActions actions;
  final String fileSizeLabel;
  final bool isProtected;

  /// Lot 354: the original refuses its write today, the badge
  /// answers beside the protection badge.
  final bool isReadOnly;

  /// Lot 355: the probe found the write back, the badge answers
  /// the click of a reload.
  final bool isFreed;

  /// Lot 367: the l10n key of the crypt scheme ( '' when the file
  /// is plain or the scheme is unknown ): the badge translates it
  /// instead of the generic protected word.
  final String cryptKey;

  /// Lot 371: the signature status of the open document ( 'none',
  /// 'valid', 'partial' ): the signed badge rides beside the lock,
  /// green when valid, amber on a partial coverage.
  final String sigStatus;

  /// Lot 371: true when the document is locked by a certificate: the
  /// certified badge rides beside the signed one.
  final bool certified;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (fileSizeLabel.isNotEmpty)
        Text(fileSizeLabel, style: statusText(palette)),
      if (fileSizeLabel.isNotEmpty) const SizedBox(width: 10),
      PopupMenuButton<String>(
        tooltip: translator(!isProtected
            ? 'pdf-sb-unprotected'
            : cryptKey.isEmpty
                ? 'pdf-sb-protected'
                : cryptKey),
        onSelected: (id) => actions.runCommand(id),
        itemBuilder: (context) => [
          PopupMenuItem(
              value: 'b_password',
              child: Text(translator('pdf-sb-prot-password'))),
          PopupMenuItem(
              value: 'b_protRestrict',
              child: Text(translator('pdf-sb-prot-restrict'))),
          PopupMenuItem(
              value: 'b_protSigs',
              child: Text(translator('pdf-sb-prot-sign'))),
          const PopupMenuDivider(),
          PopupMenuItem(
              value: 'b_protMore',
              child: Text(translator('pdf-sb-prot-more'))),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: isProtected ? palette.accentSoft : null,
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(isProtected ? Icons.lock : Icons.lock_open_outlined,
                size: kStatusIcon, color: palette.text2),
            const SizedBox(width: 4),
            Text(
                translator(!isProtected
                    ? 'pdf-sb-unprotected'
                    : cryptKey.isEmpty
                        ? 'pdf-sb-protected'
                        : cryptKey),
                style: statusText(palette)),
          ]),
        ),
      ),
      /* lot 354: the read only badge rides beside the protection
         badge, the file refuses its write today, lot 355: the
         freed file hides it */
      if (isReadOnly && !isFreed)
        const SizedBox(width: 10),
      if (isReadOnly && !isFreed)
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: palette.accentSoft,
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.edit_off,
                size: kStatusIcon, color: palette.text2),
            const SizedBox(width: 4),
            Text(translator('pdf-sb-readonly'),
                style: statusText(palette)),
          ]),
        ),
      /* lot 355: the probe found the write back, the badge turns
         clickable, the reload walks the runCommand door like the
         protection menu */
      if (isFreed) const SizedBox(width: 10),
      if (isFreed)
        InkWell(
          onTap: () => actions.runCommand('b_reloadFreed'),
          /* lot 366: the shared feedback language of the buttons
             of the bar */
          hoverColor: palette.hover,
          highlightColor: palette.accent,
          splashColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: palette.accentSoft,
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.edit,
                  size: kStatusIcon, color: palette.text2),
              const SizedBox(width: 4),
              Text(translator('pdf-sb-freed'),
                  style: statusText(palette)),
            ]),
          ),
        ),
      /* lot 371: the explicit status badges ( the decision of
         Olivier, 12/12 ): signed ( green valid, amber partial )
         then certified, beside the protection badge */
      if (sigStatus == 'valid' || sigStatus == 'partial')
        const SizedBox(width: 10),
      if (sigStatus == 'valid' || sigStatus == 'partial')
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: sigStatus == 'valid'
                ? palette.accentSoft
                : const Color(0xFFFFF3CD),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(
                sigStatus == 'valid'
                    ? Icons.verified_outlined
                    : Icons.warning_amber_outlined,
                size: kStatusIcon,
                color: palette.text2),
            const SizedBox(width: 4),
            Text(
                translator(sigStatus == 'valid'
                    ? 'pdf-sig-valid'
                    : 'pdf-sig-partial'),
                style: statusText(palette)),
          ]),
        ),
      if (certified) const SizedBox(width: 10),
      if (certified)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: palette.accentSoft,
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.workspace_premium_outlined,
                size: kStatusIcon, color: palette.text2),
            const SizedBox(width: 4),
            Text(translator('pdf-sig-certified'),
                style: statusText(palette)),
          ]),
        ),
    ]);
  }
}

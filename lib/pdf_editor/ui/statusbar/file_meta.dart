/* Lot 284: the file meta of the status bar, the mockup's size and
   protection clusters: the human-readable size of the open file,
   then the lock badge ( protected or not ) whose menu travels the
   runCommand door ( b_password, b_protRestrict ... ).
   Lot 436: every badge of the cluster reads the shared StatusBadge,
   one fixed height, one centred row, bold words and a 1 px frame in
   the tone of its family ( Olivier asked for the same rule on every
   badge, the modified flag of the title bar included ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'status_badge.dart';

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

  String get _lockLabel => !isProtected
      ? 'pdf-sb-unprotected'
      : cryptKey.isEmpty
          ? 'pdf-sb-protected'
          : cryptKey;

  bool get _signed => sigStatus == 'valid' || sigStatus == 'partial';

  @override
  Widget build(BuildContext context) {
    final t = translator;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (fileSizeLabel.isNotEmpty)
        Text(fileSizeLabel, style: statusText(palette)),
      if (fileSizeLabel.isNotEmpty) const SizedBox(width: kStatusBadgeGap),
      PopupMenuButton<String>(
        tooltip: t(_lockLabel),
        onSelected: (id) => actions.runCommand(id),
        itemBuilder: (context) => [
          PopupMenuItem(
              value: 'b_password',
              child: Text(t('pdf-sb-prot-password'))),
          PopupMenuItem(
              value: 'b_protRestrict',
              child: Text(t('pdf-sb-prot-restrict'))),
          PopupMenuItem(
              value: 'b_protSigs',
              child: Text(t('pdf-sb-prot-sign'))),
          const PopupMenuDivider(),
          PopupMenuItem(
              value: 'b_protMore',
              child: Text(t('pdf-sb-prot-more'))),
        ],
        child: StatusBadge(
          icon: isProtected ? Icons.lock : Icons.lock_open_outlined,
          label: t(_lockLabel),
          palette: palette,
          tone: kRedPrimary,
          /* a plain file keeps an empty pill, only its frame speaks */
          fill: isProtected ? palette.accentSoft : Colors.transparent,
        ),
      ),
      /* lot 354: the read only badge rides beside the protection
         badge, the file refuses its write today, lot 355: the
         freed file hides it */
      if (isReadOnly && !isFreed) ...[
        const SizedBox(width: kStatusBadgeGap),
        StatusBadge(
          icon: Icons.edit_off,
          label: t('pdf-sb-readonly'),
          palette: palette,
          tone: kRedPrimary,
          fill: palette.accentSoft,
        ),
      ],
      /* lot 355: the probe found the write back, the badge turns
         clickable, the reload walks the runCommand door like the
         protection menu */
      if (isFreed) ...[
        const SizedBox(width: kStatusBadgeGap),
        StatusBadge(
          icon: Icons.edit,
          label: t('pdf-sb-freed'),
          palette: palette,
          tone: kRedPrimary,
          fill: palette.accentSoft,
          onTap: () => actions.runCommand('b_reloadFreed'),
        ),
      ],
      /* lot 371: the explicit status badges ( the decision of
         Olivier, 12/12 ): signed ( green valid, amber partial )
         then certified, beside the protection badge */
      if (_signed) ...[
        const SizedBox(width: kStatusBadgeGap),
        StatusBadge(
          icon: sigStatus == 'valid'
              ? Icons.verified_outlined
              : Icons.warning_amber_outlined,
          label: t(sigStatus == 'valid' ? 'pdf-sig-valid' : 'pdf-sig-partial'),
          palette: palette,
          tone: sigStatus == 'valid' ? kRedPrimary : kAmberInk,
          fill: sigStatus == 'valid' ? palette.accentSoft : kAmberFill,
        ),
      ],
      if (certified) ...[
        const SizedBox(width: kStatusBadgeGap),
        StatusBadge(
          icon: Icons.workspace_premium_outlined,
          label: t('pdf-sig-certified'),
          palette: palette,
          tone: kRedPrimary,
          fill: palette.accentSoft,
        ),
      ],
    ]);
  }
}

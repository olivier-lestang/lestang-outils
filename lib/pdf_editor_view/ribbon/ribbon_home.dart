/* Lot 256: the Home strip: open, the Windows default viewer, the
   close of the tab, then the reading aids of the stage ( search,
   outline, view mode, rail, print, history ). */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import '../pdf_editor_actions.dart';
import '../pdf_editor_state.dart';
import 'pdf_ribbon.dart';

Widget ribbonHome(
    Translator t, PdfEditorViewState s, PdfEditorActions a) {
  final idle = !s.busy;
  final doc = s.hasDocument;
  return Wrap(spacing: 10, runSpacing: 8, children: [
    ribbonButton(t,
        icon: Icons.folder_open,
        labelKey: 'pdf-pages-ouvrir',
        filled: true,
        enabled: idle,
        onTap: () {
          a.open();
        }),
    if (s.canMakeDefault)
      ribbonButton(t,
          icon: Icons.app_registration,
          labelKey: 'pdf-pages-defaut',
          enabled: idle,
          onTap: () {
            a.makeDefault();
          }),
    if (doc) ...[
      ribbonButton(t,
          icon: Icons.close,
          labelKey: 'pdf-pages-fermer',
          enabled: idle,
          onTap: () {
            a.closeDocument();
          }),
      ribbonButton(t,
          icon: s.searchOpen ? Icons.search_off : Icons.search,
          labelKey: 'pdf-recherche',
          enabled: idle,
          onTap: () {
            a.toggleSearch();
          }),
      ribbonButton(t,
          icon: s.outlineOpen ? Icons.list_alt : Icons.list,
          labelKey: 'pdf-sommaire',
          enabled: idle,
          onTap: () {
            a.toggleOutline();
          }),
      ribbonButton(t,
          icon: s.viewMode == 0
              ? Icons.grid_view
              : s.viewMode == 1
                  ? Icons.view_agenda
                  : Icons.chrome_reader_mode,
          labelKey: s.viewMode == 0
              ? 'pdf-mode-grille'
              : s.viewMode == 1
                  ? 'pdf-mode-continu'
                  : 'pdf-mode-double',
          enabled: idle,
          onTap: () {
            a.cycleViewMode();
          }),
      ribbonButton(t,
          icon: s.railOpen ? Icons.view_sidebar : Icons.view_sidebar_outlined,
          labelKey: 'pdf-rail',
          enabled: idle,
          onTap: () {
            a.toggleRail();
          }),
      ribbonButton(t,
          icon: Icons.print,
          labelKey: 'pdf-imprimer',
          enabled: idle && s.pageCount > 0,
          onTap: () {
            a.printDocument();
          }),
      ribbonButton(t,
          icon: Icons.history,
          labelKey: 'pdf-historique',
          enabled: idle,
          onTap: () {
            a.showHistory();
          }),
    ],
  ]);
}

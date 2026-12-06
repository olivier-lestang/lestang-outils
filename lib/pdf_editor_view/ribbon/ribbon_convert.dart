/* Lot 256: the Convert strip: the archives and the rasters ( PDF/A,
   JPEG, the compressed copy ) plus the DPI and the JPEG quality
   the rasters read, moved here from the main stage. */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import '../pdf_editor_actions.dart';
import '../pdf_editor_state.dart';
import 'pdf_ribbon.dart';

Widget ribbonConvert(
    Translator t, PdfEditorViewState s, PdfEditorActions a) {
  final idle = !s.busy && s.hasDocument && s.pageCount > 0;
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(spacing: 10, runSpacing: 8, children: [
        ribbonButton(t,
            icon: Icons.picture_as_pdf,
            labelKey: 'pdf-pages-origine',
            filled: true,
            enabled: idle,
            onTap: () {
              a.exportOriginal();
            }),
        ribbonButton(t,
            icon: Icons.compress,
            labelKey: 'pdf-pages-compression',
            enabled: idle,
            onTap: () {
              a.exportCompressed();
            }),
        ribbonButton(t,
            icon: Icons.archive_outlined,
            labelKey: 'pdf-pdfa',
            enabled: idle,
            onTap: () {
              a.exportPdfa();
            }),
        ribbonButton(t,
            icon: Icons.image,
            labelKey: 'pdf-pages-export-jpeg',
            enabled: idle,
            onTap: () {
              a.exportJpeg();
            }),
      ]),
      const SizedBox(height: 6),
      Row(children: [
        Text('${t('pdf-dpi')} : '),
        DropdownButton<int>(
          value: s.dpi,
          items: const [
            DropdownMenuItem(value: 72, child: Text('72')),
            DropdownMenuItem(value: 96, child: Text('96')),
            DropdownMenuItem(value: 150, child: Text('150')),
            DropdownMenuItem(value: 220, child: Text('220')),
          ],
          onChanged: s.busy
              ? null
              : (v) => a.setDpi(v ?? s.dpi),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Row(children: [
            Text('${t('pdf-qualite')} : '),
            Expanded(
              child: Semantics(
                label: t('pdf-qualite'),
                child: Slider(
                  value: s.quality.toDouble(),
                  min: 30,
                  max: 95,
                  divisions: 13,
                  label: '${s.quality}',
                  onChanged: s.busy
                      ? null
                      : (v) => a.setQuality(v.round()),
                ),
              ),
            ),
            SizedBox(width: 30, child: Text('${s.quality}')),
          ]),
        ),
      ]),
      Text(t('pdf-pages-reglages-note'),
          style:
              const TextStyle(fontSize: kFsMicro, color: Colors.grey)),
    ],
  );
}

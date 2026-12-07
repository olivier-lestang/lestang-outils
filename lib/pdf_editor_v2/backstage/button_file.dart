/* Lot 284: the File menu of the editor ( the backstage of the
   mockup ): a red navigation rail on the left ( back, then the
   sections: New, Open, Save, Save as, Print, Share, Optimize,
   Settings, General, Informations, License, Account ), the main
   area on the right shows the recent documents or the picked
   section. Every entry lives in its own folder with the logic it
   owns. The taps are logged in design-debug.log ( debug runs
   alone ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor_view/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_view/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor_view/pdf_view_log.dart';
import 'account/account_section.dart';
import 'general/general_section.dart';
import 'info/info_section.dart';
import 'license/license_section.dart';
import '../../pdf_editor_view/backstage/new/new_document.dart'
    show createBlankDocument;
import '../../pdf_editor_view/backstage/open/recent_details.dart';
import '../../pdf_editor_view/backstage/open/recent_documents.dart';
import '../../pdf_editor_view/backstage/settings/settings_button.dart';

/// The red of the navigation rail ( the accent of the mockup ).
const kBackstageNavColor = Color(0xFFD21339);

/// The sections of the rail that open a pane instead of running an
/// action: the main area shows them until the user picks another.
enum BsSection { general, info, license, account }

/// The backstage: covers the stage, closes on the entry the user
/// picks ( Settings keeps it open under its dialog ).
class ButtonFile extends StatefulWidget {
  const ButtonFile({
    super.key,
    required this.translator,
    required this.dark,
    required this.state,
    required this.actions,
    required this.onClose,
  });

  final Translator translator;
  final bool dark;
  final PdfEditorViewState state;
  final PdfEditorActions actions;
  final VoidCallback onClose;

  @override
  State<ButtonFile> createState() => _ButtonFileState();
}

class _ButtonFileState extends State<ButtonFile> {
  /// The recent document the details column reads ( null: the
  /// current document answers instead ).
  String? _pickedRecent;

  /// The section shown in the main area ( null: the recents ).
  BsSection? _section;

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    final s = widget.state;
    final a = widget.actions;
    void close() {
      pdfViewLog('backstage closes');
      widget.onClose();
    }
    void pick(BsSection sec) {
      pdfViewLog('backstage section: ${sec.name}');
      setState(() {
        _section = _section == sec ? null : sec;
      });
    }
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: Row(children: [
        _navRail(t, s, a, close, pick),
        const VerticalDivider(width: 1),
        Expanded(child: _mainArea(t, s, a, close)),
      ]),
    );
  }

  /// The red navigation rail of the mockup.
  Widget _navRail(Translator t, PdfEditorViewState s, PdfEditorActions a,
      void Function() close, void Function(BsSection) pick) {
    Widget item(IconData icon, String label, VoidCallback onTap,
        {bool active = false, bool enabled = true}) {
      return InkWell(
        onTap: enabled ? onTap : null,
        child: Container(
          color: active ? Colors.white.withValues(alpha: .2) : null,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          child: Row(children: [
            Icon(icon,
                size: 17,
                color: enabled ? Colors.white : Colors.white54),
            const SizedBox(width: 12),
            Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(kFsBody,
                        weight: active ? FontWeight.w600 : FontWeight.normal,
                        color: enabled ? Colors.white : Colors.white54))),
          ]),
        ),
      );
    }

    return Container(
      width: 232,
      color: kBackstageNavColor,
      child: ListView(children: [
        const SizedBox(height: 10),
        item(Icons.arrow_back, t('pdf-bs-retour'), close),
        const SizedBox(height: 30),
        item(Icons.note_add_outlined, t('pdf-bs-nouveau'), () {
          pdfViewLog('backstage: new document');
          close();
          createBlankDocument(t, a);
        }),
        item(Icons.folder_open_outlined, t('pdf-bs-ouvrir'), () {
          pdfViewLog('backstage: open');
          setState(() => _section = null);
          a.open();
          close();
        }, active: _section == null),
        item(Icons.save_outlined, t('pdf-bs-enregistrer'), () {
          pdfViewLog('backstage: save: marks=${s.marksCount}');
          close();
          a.save();
        }, enabled: !s.busy && s.hasDocument),
        item(Icons.save_as_outlined, t('pdf-bs-enregistrer-sous'), () {
          pdfViewLog('backstage: save as');
          close();
          a.saveAs();
        }, enabled: !s.busy && s.hasDocument),
        item(Icons.print_outlined, t('pdf-bs-imprimer'), () {
          pdfViewLog('backstage: print');
          close();
          a.printDocument();
        }, enabled: !s.busy && s.hasDocument),
        item(Icons.share_outlined, t('pdf-bs-partager'), () {
          pdfViewLog('backstage: share');
          close();
          a.share();
        }, enabled: !s.busy && s.hasDocument),
        item(Icons.compress_outlined, t('pdf-bs-optimiser'), () {
          pdfViewLog('backstage: optimize');
          close();
          a.optimize();
        }, enabled: !s.busy && s.hasDocument),
        const SizedBox(height: 24),
        item(Icons.settings_outlined, t('pdf-bs-parametres'), () {
          pdfViewLog('backstage: settings');
          buildSettingsButton(context, t, s, a);
        }),
        item(Icons.tune, t('pdf-bs-general'), () => pick(BsSection.general),
            active: _section == BsSection.general),
        item(Icons.info_outline, t('pdf-bs-infos'), () => pick(BsSection.info),
            active: _section == BsSection.info),
        item(Icons.shield_outlined, t('pdf-bs-licence'),
            () => pick(BsSection.license),
            active: _section == BsSection.license),
        item(Icons.account_circle_outlined, t('pdf-bs-compte'),
            () => pick(BsSection.account),
            active: _section == BsSection.account),
      ]),
    );
  }

  /// The main area: the picked section, or the recent documents.
  Widget _mainArea(Translator t, PdfEditorViewState s, PdfEditorActions a,
      void Function() close) {
    switch (_section) {
      case BsSection.general:
        return GeneralSection(translator: t, state: s);
      case BsSection.info:
        return InfoSection(translator: t, version: '1.7.26+284');
      case BsSection.license:
        return LicenseSection(translator: t);
      case BsSection.account:
        return AccountSection(
            translator: t, userName: 'Olivier Lestang', userEmail: '');
      case null:
        return LayoutBuilder(builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: recentDocuments(t, s,
                  selected: _pickedRecent,
                  onSelect: (p) => setState(() => _pickedRecent = p)),
            ),
            if (wide) ...[
              const VerticalDivider(width: 1),
              Expanded(
                child: recentDetails(t, s,
                    path: _pickedRecent,
                    onOpen: _pickedRecent == null || s.busy
                        ? null
                        : () {
                            close();
                            a.openPath(_pickedRecent!);
                          }),
              ),
            ],
          ]);
        });
    }
  }
}

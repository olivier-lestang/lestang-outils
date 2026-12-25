/* Lot 284: the File menu of the editor ( the backstage of the
   mockup ): a red navigation rail on the left ( back, then the
   sections: New, Open, Save, Save as, Print, Share, Optimize,
   Settings, General, Informations, License, Account ), the main
   area on the right shows the recent documents or the picked
   section. Every entry lives in its own folder with the logic it
   owns. The taps are logged in design-debug.log ( debug runs
   alone ).
    */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/pixel_snap.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'account_section.dart';
import 'general_section.dart';
import 'info_section.dart';
import 'license_section.dart';
import 'new_document.dart'
    show createBlankDocument;
import 'recent_details.dart';
import 'recent_documents.dart';
import 'settings_button.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import '../ribbon/ribbon_style.dart'
    show kRibbonTabHeight, kRibbonTabStripHeight;

/// The red of the navigation rail ( the accent of the mockup ).
const kBackstageNavColor = Color(0xFFD21339);

/// The sections of the rail that open a pane instead of running an
/// action: the main area shows them until the user picks another.
enum BsSection { general, info, license, account }

/// The backstage: covers the stage, closes on the entry the user
/// picks ( Settings keeps it open under its dialog ).
class FileBackstage extends StatefulWidget {
  const FileBackstage({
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
  State<FileBackstage> createState() => _FileBackstageState();
}

class _FileBackstageState extends State<FileBackstage> {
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
      /* lot 366: the backstage reads the strip grey of the ribbon
         tab bar of the palette ( the mockup's backstage floor ),
         the M3 surface of the ColorScheme painted a rosy white */
      color: editorPalette(widget.dark).strip,
      child: Row(children: [
        _navRail(t, s, a, close, pick),
        /* lot 607: the filet walks the nearest whole physical rows */
        VerticalDivider(width: snapPx(1, dprOf(context))),
        Expanded(child: _mainArea(t, s, a, close)),
      ]),
    );
  }

  /// The red navigation rail of the mockup.
  Widget _navRail(Translator t, PdfEditorViewState s, PdfEditorActions a,
      void Function() close, void Function(BsSection) pick) {
    Widget item(IconData icon, String label, VoidCallback onTap,
        {bool active = false, bool enabled = true, bool bold = false,
        double? height}) {
      /* lot 366: a fixed height seats the words in the middle of
         the row ( the back button of the top ), the free rows keep
         their vertical padding */
      final fixed = height != null;
      return InkWell(
        onTap: enabled ? onTap : null,
        /* lot 366: the white wash of the red rail answers the
           hover, one step stronger holds the press, the grey
           defaults of Material never read on the red */
        hoverColor: Colors.white.withValues(alpha: .12),
        highlightColor: Colors.white.withValues(alpha: .2),
        splashColor: Colors.transparent,
        child: Container(
          color: active ? Colors.white.withValues(alpha: .2) : null,
          height: height,
          alignment: fixed ? Alignment.centerLeft : null,
          padding: fixed
              ? const EdgeInsets.symmetric(horizontal: 20)
              : const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          child: Row(children: [
            Icon(icon,
                size: 16,
                color: enabled ? Colors.white : Colors.white54),
            const SizedBox(width: 12),
            Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(kFsBody,
                        weight: active || bold
                            ? FontWeight.w600
                            : FontWeight.normal,
                        color: enabled ? Colors.white : Colors.white54))),
          ]),
        ),
      );
    }

    return SizedBox(
      width: 232,
      /* lot 366: the rail reads a Material, not a Container: the
         ink of its rows paints on it, the opaque Container of the
         old road sat ON it and the feedback never showed */
      child: Material(
        color: kBackstageNavColor,
        child: ListView(children: [
        /* lot 366: the back button reads the seat of the File tab,
           the title bar stays visible over the backstage */
        const SizedBox(
            height: kRibbonTabStripHeight - kRibbonTabHeight),
        /* lot 423: the back button reads the SAME row as the
           sections under it ( the free padding of the item, not the
           height of a tab ): it stood 14 px shorter than its
           neighbours, everything under it walks down with it */
        item(Icons.arrow_back, t('pdf-bs-back'), close, bold: true),
        const SizedBox(height: 30),
        item(Icons.note_add_outlined, t('pdf-bs-new'), () {
          pdfViewLog('backstage: new document');
          close();
          createBlankDocument(t, a);
        }),
        item(Icons.folder_open_outlined, t('pdf-bs-open'), () {
          pdfViewLog('backstage: open');
          setState(() => _section = null);
          a.open();
          close();
        }, active: _section == null),
        item(Icons.save_outlined, t('pdf-bs-save'), () {
          pdfViewLog('backstage: save: marks=${s.marksCount}');
          close();
          a.save();
        }, enabled: !s.busy && s.hasDocument),
        item(Icons.save_as_outlined, t('pdf-bs-save-as'), () {
          pdfViewLog('backstage: save as');
          close();
          a.saveAs();
        }, enabled: !s.busy && s.hasDocument),
        item(Icons.print_outlined, t('pdf-bs-print'), () {
          pdfViewLog('backstage: print');
          close();
          a.printDocument();
        }, enabled: !s.busy && s.hasDocument),
        item(Icons.share_outlined, t('pdf-bs-share'), () {
          pdfViewLog('backstage: share');
          close();
          a.share();
        }, enabled: !s.busy && s.hasDocument),
        item(Icons.compress_outlined, t('pdf-bs-optimize'), () {
          pdfViewLog('backstage: optimize');
          close();
          a.optimize();
        }, enabled: !s.busy && s.hasDocument),
        const SizedBox(height: 24),
        item(Icons.settings_outlined, t('pdf-bs-settings'), () {
          pdfViewLog('backstage: settings');
          buildSettingsButton(context, t, s, a);
        }),
        item(Icons.tune, t('pdf-bs-general'), () => pick(BsSection.general),
            active: _section == BsSection.general),
        item(Icons.info_outline, t('pdf-bs-info'), () => pick(BsSection.info),
            active: _section == BsSection.info),
        item(Icons.shield_outlined, t('pdf-bs-license'),
            () => pick(BsSection.license),
            active: _section == BsSection.license),
        item(Icons.account_circle_outlined, t('pdf-bs-account'),
            () => pick(BsSection.account),
            active: _section == BsSection.account),
      ]),
      ),
    );
  }

  /// The main area: the picked section, or the recent documents.
  Widget _mainArea(Translator t, PdfEditorViewState s, PdfEditorActions a,
      void Function() close) {
    switch (_section) {
      case BsSection.general:
        return GeneralSection(
            translator: t,
            state: s,
            author: a.authorName,
            onAuthor: a.setAuthor,
            onLanguage: a.setInterfaceLang,
            dark: widget.dark);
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
                  onSelect: (p) => setState(() => _pickedRecent = p),
                  /* lot 346: the removal button walks a stale recent
                     out of the list, a removed pick empties the
                     details column */
                  onRemove: (p) {
                    pdfViewLog('backstage: forget recent');
                    setState(() {
                      if (_pickedRecent == p) _pickedRecent = null;
                    });
                    a.forgetRecent(p);
                  }),
            ),
            if (wide) ...[
              /* lot 607: the filet walks the nearest whole physical rows */
        VerticalDivider(width: snapPx(1, dprOf(context))),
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

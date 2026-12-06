/* The menu the shell hangs on the icon of the app ( lot 262 ): the
   right click of the taskbar on Windows ( the jump list of Acrobat
   and of the Store games ), the dock menu of macOS, the long press
   of the launcher icon on Android and iOS. The product asks three
   sections: the ten last opened or converted pdf files, the three
   daily tools, the pair of the pdf features. The lot 262 writes
   the MODEL alone, pure dart without any engine: the builder reads
   the glossary labels and the recent files, the test suite walks
   every line of it, the screens never wait on it.
   The platform doors, each with its own reach:
     - Windows ( the lot 263 answers ): the runner owns the COM
       jump list ( ICustomDestinationList ), one list per
       AppUserModel ID, the identity of the two roles already
       exists ( app_identity ); a file entry opens through the
       file association and the hand over of the single instance
       already carries it, a command entry relaunches the exe
       with its arguments ( --toolbox --card <id> );
     - macOS: NSApplicationDockMenu, dynamic at every call, the
       same three sections with the paths of the recents;
     - Linux: the Actions of the .desktop launcher ( static text
       alone, the recent files stay inside the app );
     - Android: the shortcuts of the launcher ( static shortcuts
       of the tools, dynamic ones for the recents, five shown );
     - iOS: the quick actions of the home screen ( four shown ),
       static and dynamic, the decision of the product waits.
   SPDX-License-Identifier: MIT. */
import 'package:lestang_outils/core/launch_modes.dart' show kToolboxArg;
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/features/pdf_reading/domain/recent_files.dart'
    show recentLabel;

/// How many recent files the section carries: the product asks for
/// the ten last opened or converted files.
const int kTaskbarRecentCap = 10;

/// The argument that opens the toolbox on one card ( the lot 263
/// wires the parsing ): the ids answer the card keys of the
/// registry ( 'motdepasse', 'météo', 'raccourcis', 'pdf' ).
const String kCardArg = '--card';

/// The command line that opens the toolbox on [card]: a jump list
/// entry relaunches the exe with this line.
String toolboxCardCommand(String card) => '$kToolboxArg $kCardArg $card';

/// One line of the menu: a FILE entry opens its path through the
/// file association of the shell, a COMMAND entry relaunches the
/// executable with its argument line, an empty line opens the
/// default window ( the editor, the main app since the lot 213 ).
class TaskbarEntry {
  const TaskbarEntry.file(this.label, this.path) : argument = '';
  const TaskbarEntry.command(this.label, this.argument) : path = null;

  /// The label the shell shows, already translated.
  final String label;

  /// The file of a file entry, null for a command entry.
  final String? path;

  /// The argument line of a command entry, an empty line opens the
  /// default window.
  final String argument;
}

/// One section of the menu: the shell shows [label] above
/// [entries], the sections arrive in their display order.
class TaskbarSection {
  const TaskbarSection(this.label, this.entries);

  /// The translated label of the section.
  final String label;

  /// The lines of the section, the newest file first.
  final List<TaskbarEntry> entries;
}

/// Builds the menu of the app icon: the recent files first ( the
/// ten last, the newest first, the label keeps its base name ),
/// the three daily tools, then the pair of the pdf features.
/// Pure: the same inputs build the same menu on every platform.
List<TaskbarSection> taskbarMenuOf(Translator t, List<String> recents) {
  return [
    TaskbarSection(t('tache-recent'), [
      for (final path in recents.take(kTaskbarRecentCap))
        TaskbarEntry.file(recentLabel(path), path),
    ]),
    TaskbarSection(t('tache-outil'), [
      TaskbarEntry.command(
          t('motdepasse'), toolboxCardCommand('motdepasse')),
      TaskbarEntry.command(t('meteo'), toolboxCardCommand('météo')),
      TaskbarEntry.command(
          t('raccourcis'), toolboxCardCommand('raccourcis')),
    ]),
    TaskbarSection(t('tache-pdf'), [
      /* the compressor is the pdf card of the registry, the editor
         is the default window, an empty command line */
      TaskbarEntry.command(t('compresseur'), toolboxCardCommand('pdf')),
      TaskbarEntry.command(t('pdf-editeur-bouton'), ''),
    ]),
  ];
}

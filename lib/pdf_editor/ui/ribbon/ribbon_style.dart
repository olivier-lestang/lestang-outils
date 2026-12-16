/* Lot 283: the geometry of the ribbon strip, read from the HTML
   mockup of the editor: the 100 px ribbon, the 36 px tab strip,
   the button sizes. The palette of the whole editor window lives
   in lib/shared/palette_editor.dart ( lot 294 ), the sizes of
   the interface text come from lib/core/style.dart.
   SPDX-License-Identifier: MIT. */

/// The height of the ribbon strip ( the mockup: 100 px ).
const double kRibbonHeight = 100.0;

/// The height of the tab strip above it ( the mockup: 36 px ).
const double kRibbonTabStripHeight = 36.0;

/// The height of one tab of the strip ( lot 366: the seat of the
/// tabs walks alone, the backstage reads it to align its back
/// button on the center of the File tab ).
const double kRibbonTabHeight = 31.0;

/// The height of the full-height hover block of a normal button.
const double kRibbonButtonHoverHeight = 74.0;

/// The width of a big button.
const double kRibbonBigButtonWidth = 72.0;

/// The square icon zone of a big button ( lot 294 ): fixed on both
/// axes, aligned at the top of the button, the icon centered in it,
/// so the first label line of every button sits on the same row.
const double kRibbonIconZone = 30.0;

/// The width of the chevron half of a split button.
const double kRibbonChevronWidth = 22.0;

/// The icon size of a big button ( 16 in compact modes ).
const double kRibbonIconSize = 20.0;
const double kRibbonIconSizeCompact = 18.0;
const double kRibbonIconSizeCompact2 = 13.0;

/// The height of the box that carries the title of a category
/// ( lot 436 ): the title sits at the bottom of the group, in one
/// box of the same height for every category, so the titles of a
/// strip read on one single baseline whatever the size of the
/// tools above them.
const double kRibbonLabelHeight = 15.0;

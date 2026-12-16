/* Lot 425: the metrics of the quick access row of the title bar, in
   their own file so the button, the chevron of the history and the
   list of the steps read the SAME numbers. The bar draws one row:
   a button of 45 px, its chevron of 16, a separator of 1, and the
   heights that keep them on one line ( Olivier asked for 45 in the
   lot 424, the height of 30 never moved ).
   SPDX-License-Identifier: MIT. */

/// The width of one quick access button ( the mockup drew 31, the
/// user asked for 45 at the lot 424 ).
const double kQatButtonWidth = 45;

/// The height of a quick access button, of its chevron and of the
/// theme button of the same row.
const double kQatButtonHeight = 30;

/// The width of the chevron that opens the steps of the history.
const double kQatChevronWidth = 16;

/// The height of a separator of the row and its vertical inset.
const double kQatSeparatorHeight = 20;

/// The width of the list of the history, the height of one row, and
/// the tallest the list grows before its scrollbar walks in.
const double kQatHistoryWidth = 190;
const double kQatHistoryRow = 28;
const double kQatHistoryMaxHeight = 252;

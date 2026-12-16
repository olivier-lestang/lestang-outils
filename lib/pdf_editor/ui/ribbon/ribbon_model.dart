/* Lot 283: the pure model of the ribbon, the maquette of the PDF
   editor converted to data. One file per button lives under the
   tab folders ( ribbon/home/undo_button.dart ... ), the tab
   assemblers gather them into categories here, and the widgets
   only render what this model declares: no layout decision lives
   in a widget. The model is pure, the tests walk it without a
   Flutter binding.
   SPDX-License-Identifier: MIT. */

/// The tabs that own a strip ( File opens the backstage instead ).
/// Lot 423: Protect joins the row after View ( renamed Display ),
/// it owns the protection category and the password button, both
/// taken from the Organize tab.
enum PdfRibbonTab {
  home,
  insert,
  comment,
  view,
  protect,
  organize,
  convert,
  format
}

/// How a button draws inside its category.
enum RibbonButtonKind {
  /// The big icon button of the mockup ( icon over label ).
  big,

  /// A slim horizontal row of the stacked pair ( undo / redo ).
  stack,

  /// A big button with a chevron half that opens a menu.
  split,
}

/// One button of the ribbon: the [id] of the mockup, the [icon]
/// name the widget layer resolves to an IconData, the [labelKey]
/// of the glossary.
class RibbonButtonSpec {
  const RibbonButtonSpec({
    required this.id,
    required this.icon,
    required this.labelKey,
    this.kind = RibbonButtonKind.big,
  });

  final String id;
  final String icon;
  final String labelKey;
  final RibbonButtonKind kind;
}

/// One labeled category of a tab ( the groups of the mockup ):
/// the [labelKey] of the glossary ( null for the unlabeled stack
/// of undo/redo ), the [priority] the compaction walks ( the
/// highest priority collapses first when the window narrows ),
/// and the [buttons] in display order.
class RibbonCategorySpec {
  const RibbonCategorySpec({
    this.labelKey,
    required this.priority,
    required this.buttons,
  });

  final String? labelKey;
  final int priority;
  final List<RibbonButtonSpec> buttons;
}

/// One tab of the ribbon: its categories, left to right.
class RibbonTabSpec {
  const RibbonTabSpec({required this.tab, required this.categories});

  final PdfRibbonTab tab;
  final List<RibbonCategorySpec> categories;
}

/// The compaction level of a category, from the mockup: normal,
/// compact ( icons on two rows ), compact2 ( tiny icons, the
/// ~600 px windows ) and menu ( a chip that opens the full tools ).
enum RibbonCategoryMode { normal, compact, compact2, menu }

/// The estimated width of one button in normal mode.
double _buttonWidth(RibbonButtonSpec b) {
  switch (b.kind) {
    case RibbonButtonKind.big:
      return 72;
    case RibbonButtonKind.stack:
      return 92; // the stacked pair draws as one column
    case RibbonButtonKind.split:
      return 94; // the big half plus the chevron half
  }
}

/// The estimated width of [c] drawn in [mode], in logical pixels.
/// Estimates only: the compaction decision needs an order of
/// magnitude, not a paint-perfect measure.
double categoryWidth(RibbonCategorySpec c, RibbonCategoryMode mode) {
  const pad = 21.0; // group padding plus the separator
  final n = c.buttons.length;
  switch (mode) {
    case RibbonCategoryMode.normal:
      if (n == 0) return pad;
      final stacked =
          c.buttons.every((b) => b.kind == RibbonButtonKind.stack);
      if (stacked) return pad + 92;
      return pad + c.buttons.fold(0.0, (w, b) => w + _buttonWidth(b));
    case RibbonCategoryMode.compact:
      return pad + (n / 2).ceil() * 38;
    case RibbonCategoryMode.compact2:
      return pad + (n / 2).ceil() * 24;
    case RibbonCategoryMode.menu:
      return pad + 84; // the chip: name plus chevron
  }
}

/// The compaction of every category of [cats] for [available]
/// logical pixels: all normal while they fit, then the highest
/// priority category degrades one step ( normal, compact,
/// compact2, menu ) until the row fits or nothing can degrade.
/// Pure, the tests walk it.
List<RibbonCategoryMode> computeCategoryModes(
    double available, List<RibbonCategorySpec> cats) {
  final modes =
      List<RibbonCategoryMode>.filled(cats.length, RibbonCategoryMode.normal);
  double total() => cats.asMap().entries.fold(
      0.0, (w, e) => w + categoryWidth(e.value, modes[e.key]));
  while (total() > available) {
    var best = -1;
    for (var i = 0; i < cats.length; i++) {
      final can = modes[i].index < RibbonCategoryMode.menu.index;
      if (!can) continue;
      if (best < 0 || cats[i].priority > cats[best].priority) best = i;
    }
    if (best < 0) break; // nothing left to degrade
    modes[best] = RibbonCategoryMode.values[modes[best].index + 1];
  }
  return modes;
}

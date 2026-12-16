/* Lot 283: the layout of the ribbon, the mockup's RIBBON table in
   Dart: every tab assembler ( ribbon/home/home_tab.dart ... )
   builds its categories from the one-file-per-button specs, this
   file only lists the tabs in the mockup order. Pure data.
   SPDX-License-Identifier: MIT. */

import 'home/home_tab.dart';
import 'insert/insert_tab.dart';
import 'comment/comment_tab.dart';
import 'view/view_tab.dart';
import 'protect/protect_tab.dart';
import 'organize/organize_tab.dart';
import 'convert/convert_tab.dart';
import 'format/format_tab.dart';
import 'ribbon_model.dart';

/// The tabs of the ribbon in display order ( File opens the
/// backstage, it owns no strip ). The [formatSelKind] of the
/// selection ( lot 347 ) walks into the Format tab alone.
List<RibbonTabSpec> ribbonLayout(String formatSelKind) => [
      homeTabSpec(),
      insertTabSpec(),
      commentTabSpec(),
      viewTabSpec(),
      protectTabSpec(),
      organizeTabSpec(),
      convertTabSpec(),
      formatTabSpec(formatSelKind),
    ];

/// The spec of [tab], home when unknown.
RibbonTabSpec tabSpecOf(PdfRibbonTab tab, String formatSelKind) {
  for (final spec in ribbonLayout(formatSelKind)) {
    if (spec.tab == tab) return spec;
  }
  return homeTabSpec();
}

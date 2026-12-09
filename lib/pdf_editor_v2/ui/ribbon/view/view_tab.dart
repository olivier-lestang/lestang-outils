/* Lot 283: the View tab, the mockup's view strip: display, the
   layouts, the zoom quartet, the theme trio. The buttons live in one declaration file next to this
   assembler ( lot 334 ).
   SPDX-License-Identifier: MIT. */

import '../ribbon_model.dart';
import 'view_buttons.dart';

/// The categories of the View tab, left to right.
RibbonTabSpec viewTabSpec() => const RibbonTabSpec(
      tab: PdfRibbonTab.view,
      categories: [
        RibbonCategorySpec(
            labelKey: 'pdf-group-display',
            priority: 4,
            buttons: [viewRulers, viewFocus]),
        RibbonCategorySpec(
            labelKey: 'pdf-group-layout',
            priority: 3,
            buttons: [
              viewLayoutSingle,
              viewLayoutTwo,
              viewLayoutContinuous,
              viewRail
            ]),
        RibbonCategorySpec(
            labelKey: 'pdf-groupe-zoom',
            priority: 2,
            buttons: [
              viewZoomIn,
              viewZoomOut,
              viewFitWidth,
              viewFitPage
            ]),
        RibbonCategorySpec(
            labelKey: 'pdf-groupe-theme',
            priority: 1,
            buttons: [
              viewThemeLight,
              viewThemeDark,
              viewThemeSystem
            ]),
      ],
    );

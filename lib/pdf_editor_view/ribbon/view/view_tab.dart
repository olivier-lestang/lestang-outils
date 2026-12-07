/* Lot 283: the View tab, the mockup's view strip: display, the
   layouts, the zoom quartet, the theme trio. One file per button
   lives next to this assembler.
   SPDX-License-Identifier: MIT. */

import '../ribbon_model.dart';
import 'fit_page_button.dart';
import 'fit_width_button.dart';
import 'focus_button.dart';
import 'layout_continuous_button.dart';
import 'layout_single_button.dart';
import 'layout_two_button.dart';
import 'rail_button.dart';
import 'rulers_button.dart';
import 'theme_dark_button.dart';
import 'theme_light_button.dart';
import 'theme_system_button.dart';
import 'zoom_in_button.dart';
import 'zoom_out_button.dart';

/// The categories of the View tab, left to right.
RibbonTabSpec viewTabSpec() => RibbonTabSpec(
      tab: PdfRibbonTab.view,
      categories: [
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-affichage',
            priority: 4,
            buttons: [viewRulers, viewFocus]),
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-mise-en-page',
            priority: 3,
            buttons: [
              viewLayoutSingle,
              viewLayoutTwo,
              viewLayoutContinuous,
              viewRail
            ]),
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-zoom',
            priority: 2,
            buttons: [
              viewZoomIn,
              viewZoomOut,
              viewFitWidth,
              viewFitPage
            ]),
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-theme',
            priority: 1,
            buttons: [
              viewThemeLight,
              viewThemeDark,
              viewThemeSystem
            ]),
      ],
    );

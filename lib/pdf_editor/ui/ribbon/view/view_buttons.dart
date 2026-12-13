/* Lot 283: the buttons of the View tab of the mockup. Lot
   334: the one file per button folds into this single
   declaration per tab, the assembler next door gathers the
   categories, the specs keep their names and their ids stay on
   the wire. */
// SPDX-License-Identifier: MIT.

import '../ribbon_model.dart';

/// The spec of the b_rulers ribbon button.
const viewRulers = RibbonButtonSpec(
  id: 'b_rulers',
  icon: 'ruler',
  labelKey: 'pdf-ribbon-rulers',
);

/// The spec of the b_focus ribbon button.
const viewFocus = RibbonButtonSpec(
  id: 'b_focus',
  icon: 'focus',
  labelKey: 'pdf-ribbon-focus',
  kind: RibbonButtonKind.split,
);

/// The spec of the b_layoutSingle ribbon button.
const viewLayoutSingle = RibbonButtonSpec(
  id: 'b_layoutSingle',
  icon: 'page1',
  labelKey: 'pdf-ribbon-single-page',
);

/// The spec of the b_layoutTwo ribbon button.
const viewLayoutTwo = RibbonButtonSpec(
  id: 'b_layoutTwo',
  icon: 'page2',
  labelKey: 'pdf-ribbon-two-pages',
);

/// The spec of the b_layoutContinuous ribbon button.
const viewLayoutContinuous = RibbonButtonSpec(
  id: 'b_layoutContinuous',
  icon: 'pageC',
  labelKey: 'pdf-ribbon-continuous',
);

/// The spec of the b_railV ribbon button.
const viewRail = RibbonButtonSpec(
  id: 'b_railV',
  icon: 'railV',
  labelKey: 'pdf-ribbon-rail-thumbnails',
);

/// The spec of the b_zoomIn ribbon button.
const viewZoomIn = RibbonButtonSpec(
  id: 'b_zoomIn',
  icon: 'zoomIn',
  labelKey: 'pdf-nav-zoom-in',
);

/// The spec of the b_zoomOut ribbon button.
const viewZoomOut = RibbonButtonSpec(
  id: 'b_zoomOut',
  icon: 'zoomOut',
  labelKey: 'pdf-nav-zoom-out',
);

/// The spec of the b_fitWidth ribbon button.
const viewFitWidth = RibbonButtonSpec(
  id: 'b_fitWidth',
  icon: 'fitWidth',
  labelKey: 'pdf-ribbon-full-width',
);

/// The spec of the b_fitPage ribbon button.
const viewFitPage = RibbonButtonSpec(
  id: 'b_fitPage',
  icon: 'fitPage',
  labelKey: 'pdf-ribbon-fit-page',
);

/// The spec of the b_themeLight ribbon button.
const viewThemeLight = RibbonButtonSpec(
  id: 'b_themeLight',
  icon: 'sun',
  labelKey: 'pdf-ribbon-theme-light',
);

/// The spec of the b_themeDark ribbon button.
const viewThemeDark = RibbonButtonSpec(
  id: 'b_themeDark',
  icon: 'moon',
  labelKey: 'pdf-ribbon-theme-dark',
);

/// The spec of the b_themeSystem ribbon button.
const viewThemeSystem = RibbonButtonSpec(
  id: 'b_themeSystem',
  icon: 'gear',
  labelKey: 'pdf-ribbon-theme-system',
);

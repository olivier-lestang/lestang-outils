/* Lot 283: the buttons of the Organize tab of the mockup. Lot
   334: the one file per button folds into this single
   declaration per tab, the assembler next door gathers the
   categories, the specs keep their names and their ids stay on
   the wire. */
// SPDX-License-Identifier: MIT.

import '../ribbon_model.dart';

/// The spec of the b_password ribbon button.
const organizePassword = RibbonButtonSpec(
  id: 'b_password',
  icon: 'lock',
  labelKey: 'pdf-ribbon-password',
);

/// The spec of the b_insertPage ribbon button.
const organizeInsertPage = RibbonButtonSpec(
  id: 'b_insertPage',
  icon: 'insertPage',
  labelKey: 'pdf-ribbon-insert-page',
);

/// The spec of the b_deletePage ribbon button.
const organizeDeletePage = RibbonButtonSpec(
  id: 'b_deletePage',
  icon: 'deletePage',
  labelKey: 'pdf-ribbon-delete-page',
);

/// The spec of the b_extractPage ribbon button.
const organizeExtractPage = RibbonButtonSpec(
  id: 'b_extractPage',
  icon: 'extractPage',
  labelKey: 'pdf-ribbon-extract-pages',
);

/// The spec of the b_movePage ribbon button.
const organizeMovePage = RibbonButtonSpec(
  id: 'b_movePage',
  icon: 'movePage',
  labelKey: 'pdf-ribbon-move-page',
);

/// The spec of the b_duplicatePage ribbon button.
const organizeDuplicatePage = RibbonButtonSpec(
  id: 'b_duplicatePage',
  icon: 'duplicatePage',
  labelKey: 'pdf-ribbon-duplicate-page',
);

/// The spec of the b_cropPage ribbon button.
const organizeCropPage = RibbonButtonSpec(
  id: 'b_cropPage',
  icon: 'cropPage',
  labelKey: 'pdf-ribbon-crop-page',
);

/// The spec of the b_rotateR ribbon button.
const organizeRotateRight = RibbonButtonSpec(
  id: 'b_rotateR',
  icon: 'rotateR',
  labelKey: 'pdf-ribbon-rotate-right',
);

/// The spec of the b_split ribbon button.
const organizeSplit = RibbonButtonSpec(
  id: 'b_split',
  icon: 'split',
  labelKey: 'pdf-ribbon-split',
);

/// The spec of the b_merge ribbon button.
const organizeMerge = RibbonButtonSpec(
  id: 'b_merge',
  icon: 'merge',
  labelKey: 'pdf-ribbon-merge',
);

/// The spec of the b_addBookmark ribbon button.
const organizeAddBookmark = RibbonButtonSpec(
  id: 'b_addBookmark',
  icon: 'bookmark',
  labelKey: 'pdf-ribbon-add-bookmark',
);

/// The spec of the b_bookmarkPanel ribbon button.
const organizeBookmarkPanel = RibbonButtonSpec(
  id: 'b_bookmarkPanel',
  icon: 'list',
  labelKey: 'pdf-ribbon-bookmarks-panel',
);

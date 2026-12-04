/* Barrel of the standalone PDF editor ( lot 198 ): the app imports
   only this file, the editor keeps its own directory under lib/ ( a
   Dart package exposes lib/ only, so the sources cannot live in a
   folder at the root of the project ). The editor screen with its
   model, its fonts, its marks, its stamper and the render worker
   ( render_worker/, lot 199 ) all live here. SPDX-License-Identifier: MIT. */
export 'pdf_pages.dart' show PdfPagesScreen;

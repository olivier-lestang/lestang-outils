/* The reading and navigation feature of the PDF organiser ( lot
   186 ): text search, outline, links, recently opened files, the
   view modes, the night mode, the detailed history, and the url
   policy of the external links ( lot 189 ), the selectable text of the pages ( lot 235 ).
   The layers:
   domain ( pure, tested ), the worker answers through the sandbox
   client of the lot 181/182. SPDX-License-Identifier: MIT. */
export 'domain/display.dart';
export 'domain/history.dart';
export 'domain/links.dart';
export 'domain/outline.dart';
export 'domain/recent_files.dart';
export 'domain/text_search.dart';
export 'domain/page_text.dart';
export 'domain/selection.dart';
/* lot 195: the url policy is shared with the internet category, it
   lives in core now */
export 'package:lestang_outils/core/url_policy.dart';

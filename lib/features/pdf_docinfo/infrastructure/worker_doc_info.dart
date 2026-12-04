/* The infrastructure of the trust panel ( lot 187 ): the fetch goes
   through the confined render worker ( lot 199 ), the raw file
   never leaves the child.
   SPDX-License-Identifier: MIT. */
import 'package:lestang_outils/pdf_editor/render_worker/pdf_render_client.dart';

import '../application/fetch_doc_info.dart';
import '../domain/doc_info.dart';

/// The fetcher of the worker: the client asks the confined child,
/// the domain parses its answer.
DocInfoFetcher workerDocInfo(PdfRenderClient client) =>
    (String path) async {
      final m = await client.docInfoRaw(path);
      return m == null ? null : DocInfo.fromMap(m);
    };

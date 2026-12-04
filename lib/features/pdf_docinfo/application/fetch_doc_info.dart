/* The application layer of the trust panel ( lot 187 ): the use
   case walks the port, no rule lives here.
   SPDX-License-Identifier: MIT. */
import '../domain/doc_info.dart';

/// Reads the information of one PDF file, null when the read fails.
typedef DocInfoFetcher = Future<DocInfo?> Function(String path);

/// Fetches the information of one document through [fetcher].
class FetchDocInfoUseCase {
  const FetchDocInfoUseCase(this.fetcher);

  final DocInfoFetcher fetcher;

  Future<DocInfo?> call(String path) => fetcher(path);
}

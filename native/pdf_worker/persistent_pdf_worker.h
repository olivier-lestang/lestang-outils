/* Persistent, headless PDF file-protocol worker shared by desktop ports.
   SPDX-License-Identifier: MIT.

   The worker owns PDFium, document handles, request ordering and pixel
   sidecars in C++. No Flutter engine, Dart isolate or FFI callback lives in
   this process. The application keeps only its client-side channel bridge. */
#ifndef LESTANG_NATIVE_PDF_WORKER_PERSISTENT_PDF_WORKER_H
#define LESTANG_NATIVE_PDF_WORKER_PERSISTENT_PDF_WORKER_H

namespace lestang::pdf_worker {

// Runs --pdf-worker <workDir> <token> [pdfiumLibrary]. The optional library
// path is explicit; an empty path uses only the executable's pinned bundle.
// Returns a process exit code and never falls back to another renderer.
int RunPersistentPdfWorker(int argc, char** argv);

// Runs --pdf-worker-startup-smoke <workDir> <token>. This proves process
// entry and confined file access without loading PDFium, opening a PDF or
// starting the request loop. The parent releases the child with a token-bound
// marker file; the smoke exits zero only after that exact release.
int RunPersistentPdfWorkerStartupSmoke(int argc, char** argv);

// Parser and protocol self-tests that need no PDFium library. The confined
// integration probe separately proves real document opening and pixel hashes.
int RunPersistentPdfWorkerSelfTest();

}  // namespace lestang::pdf_worker

#endif  // LESTANG_NATIVE_PDF_WORKER_PERSISTENT_PDF_WORKER_H

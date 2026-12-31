/* Dedicated headless PDF worker process. No Flutter runtime is linked. */
#include "persistent_pdf_worker.h"

#include <string>

int main(int argc, char** argv) {
  if (argc == 2 && std::string(argv[1]) == "--pdf-worker-self-test") {
    return lestang::pdf_worker::RunPersistentPdfWorkerSelfTest();
  }
  return lestang::pdf_worker::RunPersistentPdfWorker(argc, argv);
}

// Apple one-shot wrapper around the shared existing-document read body.
// Textually included inside the anonymous namespace and its Apple platform
// conditional; not a standalone translation unit.
#include "structure_read.inc"

int ReadPdfStructure(const std::string& input_path,
                     const std::string& output_path,
                     const RenderJobParams& open_params,
                     const ReadJobParams& read_params,
                     JobResult* outcome) {
  struct Session {
    void* library = nullptr;
    PdfiumApi* api = nullptr;
    void* document = nullptr;
    bool initialized = false;
    ~Session() {
      if (api != nullptr && document != nullptr) {
        api->close_document(document);
      }
      if (api != nullptr && initialized) api->destroy_library();
      if (library != nullptr) dlclose(library);
    }
  } session;
  const std::string library_path = PdfiumLibraryPath();
  session.library = dlopen(library_path.c_str(), RTLD_NOW | RTLD_LOCAL);
  if (session.library == nullptr) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "pdfium_unavailable",
                           "the pinned pdfium library cannot be opened"};
    }
    return 3;
  }
  PdfiumApi api{};
  session.api = &api;
  std::string missing;
  if (!ResolvePdfium(session.library, &api, &missing)) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "pdfium_unavailable",
                           "the pdfium symbol " + missing + " is absent"};
    }
    return 3;
  }
  api.init_library();
  session.initialized = true;
  session.document = api.load_document(
      input_path.c_str(),
      open_params.password.empty() ? nullptr : open_params.password.c_str());
  if (session.document == nullptr && read_params.kind != "docinfo" &&
      read_params.kind != "signatures") {
    const unsigned long load_error = api.get_last_error();
    if (outcome != nullptr) {
      *outcome = JobResult{
          lestang::worker::kExitJobCallbackFailed,
          load_error == 4 ? "password_refused" : "read_failed",
          load_error == 4
              ? "the document refuses the supplied password or asks for one"
              : "the document is not a loadable PDF"};
    }
    return 4;
  }
  return ReadPdfStructureDocument(
      api, session.document, input_path, output_path, open_params, read_params,
      nullptr, outcome);
}

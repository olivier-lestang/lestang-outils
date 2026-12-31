#include "document_open.h"

#include "../common/pdf_render_c_api_internal.h"
#include "../common/pdf_render_platform.h"
#include "../pdf_crypt/pdf_crypt_native.h"
#include "page_type_repair.h"

#include <algorithm>
#include <cctype>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <exception>
#include <filesystem>
#include <fstream>
#include <limits>
#include <string>
#include <utility>
#include <vector>

namespace {

#if defined(_MSC_VER)
#pragma warning(push)
#pragma warning(disable : 4505)
#elif defined(__GNUC__)
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wunused-function"
#endif
#include "../worker/main/docinfo.inc"
#include "../worker/main/crypt_parser.inc"
#if defined(_MSC_VER)
#pragma warning(pop)
#elif defined(__GNUC__)
#pragma GCC diagnostic pop
#endif

void WipeKey(uint8_t* key, std::size_t size) {
  volatile uint8_t* bytes = key;
  for (std::size_t i = 0; i < size; ++i) bytes[i] = 0;
}

bool ReadSandboxCopy(const std::string& path, std::string* bytes,
                     std::string* error) {
  const std::filesystem::path native_path =
      lestang::pdf_render::FilesystemPathFromUtf8(path);
  std::ifstream input(native_path, std::ios::binary);
  if (!input) {
    *error = "the sandbox document cannot be read";
    return false;
  }
  input.seekg(0, std::ios::end);
  const std::streamoff end = input.tellg();
  if (end <= 0 || static_cast<unsigned long long>(end) >
                      lestang::pdf_render::kMaxPortableDocumentBytes ||
      static_cast<unsigned long long>(end) >
          static_cast<unsigned long long>(
              std::numeric_limits<std::size_t>::max())) {
    *error = "the sandbox document exceeds the portable open bound";
    return false;
  }
  input.seekg(0, std::ios::beg);
  bytes->resize(static_cast<std::size_t>(end));
  input.read(&(*bytes)[0], static_cast<std::streamsize>(bytes->size()));
  if (!input) {
    bytes->clear();
    *error = "the sandbox document cannot be read exactly";
    return false;
  }
  return true;
}

bool WriteRepairedCopy(const std::string& path, const std::string& bytes,
                       std::string* error) {
  // The persistent client always supplies its own sandbox copy. The user's
  // original never walks through this repair, exactly like the Dart route.
  const std::filesystem::path native_path =
      lestang::pdf_render::FilesystemPathFromUtf8(path);
  std::ofstream output(native_path,
                       std::ios::binary | std::ios::trunc);
  if (!output) {
    *error = "the repaired sandbox document cannot be written";
    return false;
  }
  output.write(bytes.data(), static_cast<std::streamsize>(bytes.size()));
  output.flush();
  output.close();
  if (!output) {
    *error = "the repaired sandbox document cannot be written exactly";
    return false;
  }
  return true;
}

std::string UpperAscii(std::string value) {
  for (char& c : value) {
    c = static_cast<char>(
        std::toupper(static_cast<unsigned char>(c)));
  }
  return value;
}

std::string RefusalReason(bool has_crypt, const EncryptScanInfo& crypt,
                          lestang::pdf_render::RenderError direct_status,
                          bool key_unlocked) {
  using lestang::pdf_render::RenderError;
  if (!has_crypt) {
    return direct_status == RenderError::kPasswordRefused ? "password"
                                                           : "broken";
  }
  const std::string filter = UpperAscii(crypt.filter);
  if (filter.find("PPK") != std::string::npos ||
      filter.find("PUBSEC") != std::string::npos) {
    return "certificate";
  }
  if (!crypt.dict_resolved || crypt.scheme == PDFC_SCHEME_UNKNOWN) {
    return "unsupported";
  }
  // A validated key followed by a decrypt or memory-open failure is a broken
  // or unsupported document path, not a wrong-password answer.
  return key_unlocked ? "broken" : "password";
}

void AddKeyLockedReport(std::string* report, bool locked) {
  if (report == nullptr || report->size() < 2 || report->back() != '}') return;
  report->insert(report->size() - 1,
                 std::string(",\"keyLocked\":") +
                     (locked ? "true" : "false"));
}

void AddOpenCryptDiagnostics(std::string* report,
                             const EncryptScanInfo& crypt,
                             std::size_t password_size, int core_rc,
                             int user_ok, int owner_ok,
                             std::size_t file_key_size, bool session_open) {
  // Temporary lot 646 investigation data: sizes and verdicts only, never the
  // password, key or crypt entries themselves.
  if (report == nullptr || report->size() < 2 || report->back() != '}') return;
  report->insert(report->size() - 1,
                 ",\"openDebug\":{\"u\":" +
                     std::to_string(crypt.u.size()) + ",\"o\":" +
                     std::to_string(crypt.o.size()) + ",\"id\":" +
                     std::to_string(crypt.id0.size()) + ",\"pw\":" +
                     std::to_string(password_size) + ",\"rc\":" +
                     std::to_string(core_rc) + ",\"user\":" +
                     std::to_string(user_ok) + ",\"owner\":" +
                     std::to_string(owner_ok) + ",\"key\":" +
                     std::to_string(file_key_size) + ",\"session\":" +
                     (session_open ? "true" : "false") + "}");
}

struct ClearBufferGuard {
  uint8_t* data = nullptr;
  std::size_t capacity = 0;
  ~ClearBufferGuard() {
    if (data != nullptr) pdfc_free_secure(data, capacity);
  }
};

void CloseCryptSession(std::uint64_t handle) {
  (void)pdfc_session_close(handle);
}

struct SessionGuard {
  std::uint64_t handle = 0;
  ~SessionGuard() {
    if (handle != 0) pdfc_session_close(handle);
  }
  std::uint64_t release() {
    const std::uint64_t released = handle;
    handle = 0;
    return released;
  }
};

struct DocumentGuard {
  explicit DocumentGuard(LestangPdfRenderContext* owner) : context(owner) {}
  ~DocumentGuard() {
    if (document == nullptr) return;
    if (document->handle != nullptr && context != nullptr) {
      context->core.CloseDocument(document->handle);
      document->handle = nullptr;
    }
    LestangPdfRenderContext::ReleaseDocumentExtras(document);
    LestangPdfRenderContext::VolatileZero(document->memory);
    delete document;
  }
  LestangPdfDocument* release() {
    LestangPdfDocument* released = document;
    document = nullptr;
    return released;
  }

  LestangPdfRenderContext* context;
  LestangPdfDocument* document = nullptr;
};

}  // namespace

namespace lestang::pdf_worker {

LestangPdfDocument* OpenNativeDocument(LestangPdfRenderContext* context,
                                       const std::string& input_path,
                                       const std::string& password,
                                       std::string* error,
                                       std::string* refusal_reason) {
  using lestang::pdf_render::RenderError;
  if (error != nullptr) error->clear();
  if (refusal_reason != nullptr) refusal_reason->clear();
  SessionGuard session;
  DocumentGuard document(context);
  const auto refuse = [&](const std::string& message,
                          const std::string& reason) {
    if (error != nullptr) *error = message;
    if (refusal_reason != nullptr) *refusal_reason = reason;
    return static_cast<LestangPdfDocument*>(nullptr);
  };

  try {
    if (context == nullptr || input_path.empty() ||
        input_path.find('\0') != std::string::npos) {
      return refuse("invalid native document open", "broken");
    }
    std::string bytes;
    std::string io_error;
    if (!ReadSandboxCopy(input_path, &bytes, &io_error)) {
      return refuse(io_error, "broken");
    }
    std::string repaired;
    if (page_repair::RepairPageTypeStrings(bytes, &repaired)) {
      if (!WriteRepairedCopy(input_path, repaired, &io_error)) {
        return refuse(io_error, "broken");
      }
      bytes = std::move(repaired);
    }

    const std::string skeleton = PdfSkeletonOf(bytes);
    EncryptScanInfo crypt{};
    const bool has_crypt =
        ParseEncryptOf(skeleton, std::vector<unsigned char>(), &crypt);
    std::string crypt_report;
    if (has_crypt) {
      int user_ok = 0;
      int owner_ok = 0;
      uint8_t file_key[32] = {};
      std::size_t file_key_size = 0;
      int crypt_core_rc = -999;
      CryptCheckPasswordOf(crypt, password, &user_ok, &owner_ok, file_key,
                           &file_key_size, &crypt_core_rc);
      if ((user_ok != 0 || owner_ok != 0) && file_key_size != 0) {
        session.handle = pdfc_session_adopt(
            crypt.scheme, crypt.length_bytes, crypt.encrypt_metadata ? 1 : 0,
            file_key, file_key_size);
      }
      WipeKey(file_key, sizeof file_key);
      const std::string* password_ptr =
          password.empty() ? nullptr : &password;
      CryptReportOfJson(skeleton, crypt, &crypt_report, password_ptr);
      AddOpenCryptDiagnostics(&crypt_report, crypt, password.size(),
                              crypt_core_rc, user_ok, owner_ok, file_key_size,
                              session.handle != 0);
      if (session.handle != 0) {
        AddKeyLockedReport(&crypt_report,
                           pdfc_session_locked(session.handle) == 1);
      }
    } else {
      crypt_report = "null";
    }

    document.document = new LestangPdfDocument();
    document.document->context = context;
    document.document->close_crypt_session = &CloseCryptSession;
    const RenderError direct = context->core.OpenDocument(
        input_path, password, &document.document->handle);
    if (direct == RenderError::kNone) {
      document.document->crypt_session = session.release();
      document.document->ciphertext_path = input_path;
      document.document->crypt_report_json = std::move(crypt_report);
      context->documents.insert(document.document);
      return document.release();
    }

    const RenderError direct_status = direct;
    std::string open_error = context->core.last_error();
    if (session.handle != 0) {
      uint8_t* clear = nullptr;
      std::size_t clear_size = 0;
      std::size_t clear_capacity = 0;
      int all_clear = 0;
      const int decrypted = pdfc_session_decrypt_pdf_ex(
          session.handle, reinterpret_cast<const uint8_t*>(input_path.data()),
          input_path.size(), &clear, &clear_size, &all_clear,
          &clear_capacity);
      ClearBufferGuard clear_guard;
      clear_guard.data = clear;
      clear_guard.capacity = clear_capacity == 0 ? clear_size : clear_capacity;
      if (decrypted == 0 && all_clear == 1 && clear != nullptr &&
          clear_size != 0 &&
          clear_size <= lestang::pdf_render::kMaxPortableDocumentBytes) {
        document.document->memory.assign(clear, clear + clear_size);
        const RenderError memory_open = context->core.OpenDocumentMemory(
            document.document->memory.data(), document.document->memory.size(),
            "", &document.document->handle);
        if (memory_open == RenderError::kNone) {
          document.document->crypt_session = session.release();
          document.document->ciphertext_path = input_path;
          document.document->crypt_report_json = std::move(crypt_report);
          context->documents.insert(document.document);
          return document.release();
        }
        open_error = context->core.last_error();
      } else {
        open_error =
            "the native crypt core refused the encrypted document copy";
      }
    }
    return refuse(open_error,
                  RefusalReason(has_crypt, crypt, direct_status,
                                session.handle != 0));
  } catch (const std::exception& exception) {
    return refuse(exception.what(), "broken");
  } catch (...) {
    return refuse("unknown native document open failure", "broken");
  }
}

}  // namespace lestang::pdf_worker

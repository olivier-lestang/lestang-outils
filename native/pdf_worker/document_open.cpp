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

const unsigned char kPersistentOpenPasswordPad[32] = {
    0x28, 0xBF, 0x4E, 0x5E, 0x4E, 0x75, 0x8A, 0x41,
    0x64, 0x00, 0x4E, 0x56, 0xFF, 0xFA, 0x01, 0x08,
    0x2E, 0x2E, 0x00, 0xB6, 0xD0, 0x68, 0x3E, 0x80,
    0x2F, 0x0C, 0xA9, 0xFE, 0x64, 0x53, 0x69, 0x7A};

std::string PersistentOpenPasswordBytes(const EncryptScanInfo& crypt,
                                        const std::string& password) {
  if (crypt.r >= 5) return password.substr(0, 127);
  // The shared report fragment keeps its one-shot Apple behavior. This
  // persistent Windows route hands it a complete revision-encoded buffer:
  // its 32-byte R2-R4 input is then copied verbatim by the core. The padding
  // starts at pad[0] after the password, never at pad[password.size()].
  std::string encoded(32, '\0');
  const std::size_t length = std::min<std::size_t>(password.size(), 32);
  for (std::size_t i = 0; i < encoded.size(); ++i) {
    encoded[i] = static_cast<char>(i < length
                                       ? static_cast<unsigned char>(password[i])
                                       : kPersistentOpenPasswordPad[i - length]);
  }
  return encoded;
}

struct SecretStringGuard {
  explicit SecretStringGuard(std::string* value) : text(value) {}
  ~SecretStringGuard() {
    if (text != nullptr) LestangPdfRenderContext::VolatileZero(*text);
  }
  std::string* text;
};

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
  std::string crypt_password;
  SecretStringGuard crypt_password_guard(&crypt_password);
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
      crypt_password = PersistentOpenPasswordBytes(crypt, password);
      int user_ok = 0;
      int owner_ok = 0;
      uint8_t file_key[32] = {};
      std::size_t file_key_size = 0;
      CryptCheckPasswordOf(crypt, crypt_password, &user_ok, &owner_ok,
                           file_key, &file_key_size);
      if ((user_ok != 0 || owner_ok != 0) && file_key_size != 0) {
        session.handle = pdfc_session_adopt(
            crypt.scheme, crypt.length_bytes, crypt.encrypt_metadata ? 1 : 0,
            file_key, file_key_size);
      }
      WipeKey(file_key, sizeof file_key);
      const std::string* password_ptr =
          password.empty() ? nullptr : &crypt_password;
      CryptReportOfJson(skeleton, crypt, &crypt_report, password_ptr);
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

int RunOpenNativeDocumentSelfTest() {
  EncryptScanInfo crypt{};
  crypt.r = 2;
  std::string encoded = PersistentOpenPasswordBytes(crypt, "user123");
  SecretStringGuard encoded_guard(&encoded);
  bool ok = encoded.size() == 32 && encoded.compare(0, 7, "user123") == 0 &&
            static_cast<unsigned char>(encoded[7]) == 0x28 &&
            static_cast<unsigned char>(encoded[8]) == 0xBF &&
            static_cast<unsigned char>(encoded[31]) == 0x2F;

  const std::string full_width(32, 'x');
  std::string full_encoded = PersistentOpenPasswordBytes(crypt, full_width);
  SecretStringGuard full_guard(&full_encoded);
  ok = ok && full_encoded == full_width;

  crypt.r = 6;
  const std::string long_password(128, 'y');
  std::string raw_encoded = PersistentOpenPasswordBytes(crypt, long_password);
  SecretStringGuard raw_guard(&raw_encoded);
  ok = ok && raw_encoded.size() == 127 &&
       raw_encoded == std::string(127, 'y');
  return ok ? 0 : 1;
}

}  // namespace lestang::pdf_worker

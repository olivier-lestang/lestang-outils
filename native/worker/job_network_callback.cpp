/* Native network-role job handler: bounded input, SHA-256 hex output.
   SPDX-License-Identifier: MIT. */
#include "job_callback.h"

#include "../pdf_crypt/pdf_crypt_native.h"

#include <cstddef>
#include <cstdint>
#include <string>

namespace lestang::worker {
namespace {

JobResult NetworkHashCallback(const JobRequest& request) {
  std::string input;
  const JobResult read_result = ReadJobInput(request, &input);
  if (read_result.exit_code != 0) return read_result;

  std::uint8_t digest[32]{};
  const std::uint8_t* bytes =
      input.empty()
          ? reinterpret_cast<const std::uint8_t*>("")
          : reinterpret_cast<const std::uint8_t*>(input.data());
  if (pdfc_sha256(bytes, input.size(), digest) != 0) {
    return JobResult{kExitJobCallbackFailed, "network_hash_failed",
                     "pdfc_sha256 refused the job input"};
  }

  static const char kHex[] = "0123456789abcdef";
  std::string output(64, '0');
  for (std::size_t i = 0; i < sizeof(digest); ++i) {
    output[2 * i] = kHex[(digest[i] >> 4) & 0x0f];
    output[2 * i + 1] = kHex[digest[i] & 0x0f];
  }
  return WriteJobOutput(request, output, 64);
}

[[maybe_unused]] const bool g_network_handler_registered =
    RegisterJobCallbackHandler(lestang::sandbox::WorkerRole::kNetwork,
                               NetworkHashCallback);

}  // namespace
}  // namespace lestang::worker

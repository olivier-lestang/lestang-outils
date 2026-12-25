/* Portable job callback registry.  */
#include "job_callback.h"

#include <string>

namespace lestang::worker {
namespace {

struct CallbackRegistryEntry {
  lestang::sandbox::WorkerRole role;
  JobCallbackHandler handler;
};

CallbackRegistryEntry g_callback_registry[] = {
    {lestang::sandbox::WorkerRole::kRender, nullptr},
    {lestang::sandbox::WorkerRole::kOcr, nullptr},
    {lestang::sandbox::WorkerRole::kImage, nullptr},
    {lestang::sandbox::WorkerRole::kNetwork, nullptr},
    // Lot 600: the document structure reads keep their own registry slot,
    // the role stays refused until a platform registers its handler.
    {lestang::sandbox::WorkerRole::kRead, nullptr},
};

bool IsKnownRole(lestang::sandbox::WorkerRole role) {
  return std::string(lestang::sandbox::WorkerRoleName(role)) != "unknown";
}

}  // namespace

bool RegisterJobCallbackHandler(lestang::sandbox::WorkerRole role,
                                JobCallbackHandler handler) {
  if (handler == nullptr || !IsKnownRole(role)) return false;
  for (auto& entry : g_callback_registry) {
    if (entry.role == role) {
      entry.handler = handler;
      return true;
    }
  }
  return false;
}

bool HasJobCallbackHandler(lestang::sandbox::WorkerRole role) {
  for (const auto& entry : g_callback_registry) {
    if (entry.role == role) return entry.handler != nullptr;
  }
  return false;
}

JobResult RunJobCallback(const JobRequest& request) {
  std::string error;
  if (!ValidateJobRequest(request, &error)) {
    return JobResult{kExitInvalidRequest, "invalid_request", error};
  }
  for (const auto& entry : g_callback_registry) {
    if (entry.role == request.role) {
      if (entry.handler == nullptr) {
        return JobResult{kExitJobCallbackFailed, "role_handler_unavailable",
                         "no native handler is registered for this role"};
      }
      return entry.handler(request);
    }
  }
  return JobResult{kExitJobCallbackFailed, "role_handler_unavailable",
                   "no native handler is registered for this role"};
}

}  // namespace lestang::worker

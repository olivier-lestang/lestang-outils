/* Portable job callback registry. SPDX-License-Identifier: MIT. */
#ifndef LESTANG_NATIVE_WORKER_JOB_CALLBACK_H
#define LESTANG_NATIVE_WORKER_JOB_CALLBACK_H

#include "job_io.h"

namespace lestang::worker {

/* A role handler performs the real transformation of a confined job. Handlers
   are registered during static initialization; no implicit copy or Dart
   in-process fallback exists. A missing handler is an explicit refusal. */
using JobCallbackHandler = JobResult (*)(const JobRequest& request);

bool RegisterJobCallbackHandler(lestang::sandbox::WorkerRole role,
                                JobCallbackHandler handler);
bool HasJobCallbackHandler(lestang::sandbox::WorkerRole role);
JobResult RunJobCallback(const JobRequest& request);

}  // namespace lestang::worker

#endif  // LESTANG_NATIVE_WORKER_JOB_CALLBACK_H

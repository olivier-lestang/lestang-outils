/* Smoke-only portable job callback. SPDX-License-Identifier: MIT. */
#ifndef LESTANG_NATIVE_WORKER_JOB_CALLBACK_H
#define LESTANG_NATIVE_WORKER_JOB_CALLBACK_H

#include "job.h"

namespace lestang::worker {

constexpr int kExitJobCallbackFailed = 4;
constexpr int kExitInputTooLarge = 5;

/* This function is compiled only into sandbox smoke tests. It validates
   the portable request, copies input to output and enforces max_input_bytes.
   The Linux launcher applies CPU limits in the smoke tests; memory and
   process limits are not enforced here. It must never be used for hostile
   production jobs; the production RunJob API remains fail-closed. */
JobResult RunJobCallback(const JobRequest& request);

}  // namespace lestang::worker

#endif  // LESTANG_NATIVE_WORKER_JOB_CALLBACK_H

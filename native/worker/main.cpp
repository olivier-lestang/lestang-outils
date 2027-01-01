/* Headless entry point of the confined native worker.
   SPDX-License-Identifier: MIT. */
#include "job.h"
#include "job_callback.h"

#include "../pdf_crypt/pdf_crypt_native.h"

#include "../common/worker_measurement.h"
#include "../common/pdf_render_contract.h"
#include "../common/pdf_render_core.h"

#include <cerrno>
#include <cstring>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <algorithm>
#include <fstream>
#include <limits>
#include <sstream>
#include <string>
#include <utility>
#include <vector>

#if defined(_WIN32)
#include <process.h>
#else
#include <unistd.h>
#endif

#if defined(__APPLE__)
#include <arpa/inet.h>
#include <dlfcn.h>
#include <fcntl.h>
#include <mach-o/dyld.h>
#include <netdb.h>
#include <netinet/in.h>
#include <signal.h>
#include <sys/resource.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <sys/types.h>
#include <sys/wait.h>
// Lot 606: the image role handler rides the same vendored core as the
// smoke of the image_convert module; the capability macros of
// imgc_codec.cpp decide which codec tables the build owns.
#include "../image_convert/image_convert.h"
#endif

namespace {
#include "main/core.inc"
#include "main/docinfo.inc"
#include "main/crypt_parser.inc"
#include "main/signature.inc"
#include "main/image_params.inc"
#if defined(__APPLE__)
#include "main/image_apple.inc"
#include "main/render_apple.inc"
#include "main/structure_apple.inc"
#include "main/process_apple.inc"
#endif

}  // namespace

int main(int argc, char** argv) {
#include "main/entry_platform.inc"
#include "main/self_test.inc"
#include "main/dispatch.inc"
}


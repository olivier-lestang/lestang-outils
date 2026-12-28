// Fragment of native/worker/main.cpp: Apple process probes, sandbox handling, and role registration.
//
// Textually included inside the anonymous namespace and its Apple platform conditional; not a standalone translation unit.
// Keep the original statement order when editing this fragment.
int RunXPCProcessProbe() {
  if (setpgid(0, 0) != 0) {
    std::fprintf(stderr, "{\"event\":\"xpc_process_probe\",\"ok\":false,\"error\":\"setpgid_failed\"}\n");
    return 2;
  }
  const pid_t child = fork();
  if (child < 0) {
    std::fprintf(stderr, "{\"event\":\"xpc_process_probe\",\"ok\":false,\"error\":\"fork_failed\"}\n");
    return 3;
  }
  if (child == 0) {
    sleep(30);
    _exit(0);
  }
  int status = 0;
  if (waitpid(child, &status, 0) < 0) {
    kill(child, SIGKILL);
    return 4;
  }
  return 0;
}

int RunXPCNetworkProbe() {
  const int fd = socket(AF_INET, SOCK_STREAM, 0);
  if (fd < 0) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_network_probe\",\"network_client\":\"socket_error\",\"errno\":%d}\n",
                 errno);
    return 2;
  }
  sockaddr_in address{};
  address.sin_family = AF_INET;
  address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
  address.sin_port = htons(9);
  struct timeval timeout;
  timeout.tv_sec = 1;
  timeout.tv_usec = 0;
  setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &timeout, sizeof(timeout));
  errno = 0;
  const int connected = connect(fd, reinterpret_cast<sockaddr*>(&address), sizeof(address));
  const int connect_error = errno;
  close(fd);
  if (connected == 0 || connect_error == ECONNREFUSED) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_network_probe\",\"network_client\":\"allowed\",\"errno\":%d}\n",
                 connect_error);
    return 0;
  }
  if (connect_error == EPERM || connect_error == EACCES) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_network_probe\",\"network_client\":\"refused\",\"errno\":%d}\n",
                 connect_error);
    return 3;
  }
  std::fprintf(stderr,
               "{\"event\":\"xpc_network_probe\",\"network_client\":\"socket_error\",\"errno\":%d}\n",
               connect_error);
  return 4;
}

int RunXPCExternalNetworkProbe() {
  // Diagnostic only: prove that NetworkXPC can perform a real external HTTP
  // request. The destination is fixed so the XPC probe cannot be used as a
  // generic network relay.
  signal(SIGPIPE, SIG_IGN);
  struct addrinfo hints {};
  hints.ai_family = AF_UNSPEC;
  hints.ai_socktype = SOCK_STREAM;
  struct addrinfo* addresses = nullptr;
  const int dns_result =
      getaddrinfo("example.com", "80", &hints, &addresses);
  if (dns_result != 0) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_external_network_probe\",\"ok\":false,\"error\":\"dns_failed\",\"detail\":\"%s\"}\n",
                 gai_strerror(dns_result));
    return 2;
  }

  int last_error = 0;
  bool permission_denied = false;
  for (struct addrinfo* address = addresses; address != nullptr;
       address = address->ai_next) {
    const int fd = socket(address->ai_family, address->ai_socktype,
                          address->ai_protocol);
    if (fd < 0) {
      last_error = errno;
      continue;
    }
    struct timeval timeout;
    timeout.tv_sec = 5;
    timeout.tv_usec = 0;
    setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &timeout, sizeof(timeout));
    setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &timeout, sizeof(timeout));
    if (connect(fd, address->ai_addr, address->ai_addrlen) != 0) {
      last_error = errno;
      permission_denied = permission_denied || last_error == EPERM ||
                          last_error == EACCES;
      close(fd);
      continue;
    }

    static const char request[] =
        "GET / HTTP/1.1\r\n"
        "Host: example.com\r\n"
        "User-Agent: LestangXPCProbe/1.0\r\n"
        "Connection: close\r\n\r\n";
    size_t sent = 0;
    bool send_failed = false;
    while (sent < sizeof(request) - 1) {
      int flags = 0;
#ifdef MSG_NOSIGNAL
      flags = MSG_NOSIGNAL;
#endif
      const ssize_t count =
          send(fd, request + sent, sizeof(request) - 1 - sent, flags);
      if (count <= 0) {
        last_error = errno;
        send_failed = true;
        break;
      }
      sent += static_cast<size_t>(count);
    }

    std::string response;
    if (!send_failed) {
      char buffer[2048];
      while (response.size() < 16384) {
        const ssize_t count = recv(fd, buffer, sizeof(buffer), 0);
        if (count <= 0) break;
        response.append(buffer, static_cast<size_t>(count));
        if (response.find("Example Domain") != std::string::npos) break;
      }
    }
    close(fd);
    if (!send_failed && response.find("HTTP/") == 0 &&
        response.find("Example Domain") != std::string::npos) {
      freeaddrinfo(addresses);
      std::fprintf(stderr,
                   "{\"event\":\"xpc_external_network_probe\",\"ok\":true,\"network_client\":\"allowed\"}\n");
      return 0;
    }
    if (send_failed && (last_error == EPERM || last_error == EACCES)) {
      permission_denied = true;
    }
  }
  freeaddrinfo(addresses);

  if (permission_denied || last_error == EPERM || last_error == EACCES) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_external_network_probe\",\"ok\":false,\"network_client\":\"refused\",\"errno\":%d}\n",
                 last_error);
    return 3;
  }
  std::fprintf(stderr,
               "{\"event\":\"xpc_external_network_probe\",\"ok\":false,\"network_client\":\"unavailable\",\"errno\":%d}\n",
               last_error);
  return 4;
}

// Production backend of the macOS worker ( lot 595 ). The helper process is
// the sandbox: it inherits the App Sandbox of its XPC service, the trampoline
// lowered the CPU and file bounds before exec, and the service supervisor
// owns the process tree, the resident footprint ceiling and the wall clock.
// The adapter refuses unless that supervised context is physically present,
// then runs the capability audit backed by the measured gates of ADR 0013
// (lots 589 to 594) and hands the job to the role handler registry. Since
// lot 596 the render role handler is registered behind the adapter; the
// other roles still answer role_handler_unavailable.
bool SupervisedXPCContextPresent(std::string* detail) {
  const char* service = std::getenv("XPC_SERVICE_NAME");
  if (service == nullptr || service[0] == '\0') {
    if (detail != nullptr) *detail = "the XPC service context marker is absent";
    return false;
  }
  struct rlimit cpu_bounds {};
  if (getrlimit(RLIMIT_CPU, &cpu_bounds) != 0) {
    if (detail != nullptr) *detail = "the CPU bound cannot be read";
    return false;
  }
  if (cpu_bounds.rlim_cur == RLIM_INFINITY ||
      cpu_bounds.rlim_max == RLIM_INFINITY) {
    if (detail != nullptr) *detail = "the supervised CPU bound is missing";
    return false;
  }
  struct rlimit file_bounds {};
  if (getrlimit(RLIMIT_FSIZE, &file_bounds) != 0) {
    if (detail != nullptr) *detail = "the file bound cannot be read";
    return false;
  }
  if (file_bounds.rlim_cur == RLIM_INFINITY ||
      file_bounds.rlim_max == RLIM_INFINITY) {
    if (detail != nullptr) *detail = "the supervised file bound is missing";
    return false;
  }
  return true;
}

JobResult RunMacOSJobBackend(const JobRequest& request) {
  std::string supervision_detail;
  if (!SupervisedXPCContextPresent(&supervision_detail)) {
    return JobResult{lestang::worker::kExitSandboxUnavailable, "sandbox_supervision_unverified",
                     supervision_detail +
                         "; the macOS backend only runs jobs launched by a "
                         "supervised XPC service"};
  }
  // The measured capability gates of ADR 0013: the App Sandbox container and
  // the PowerBox document scope for the filesystem, the absent network
  // entitlement of the documents service for the network, the trampoline
  // bounds for the CPU, the supervisor footprint ceiling for the memory and
  // the supervised process tree for the per-job process limit.
  lestang::worker::SandboxBackendCapabilities capabilities;
  capabilities.filesystem_isolation = true;
  capabilities.network_isolation = true;
  capabilities.cpu_limit = true;
  capabilities.memory_limit = true;
  capabilities.process_limit = true;
  JobResult refusal;
  if (!lestang::worker::AuthorizeJobBackend(
          request, lestang::worker::SandboxBackend::kMacOSAppSandbox,
          capabilities, &refusal)) {
    return refusal;
  }
  if (!lestang::worker::HasJobCallbackHandler(request.role)) {
    return JobResult{lestang::worker::kExitSandboxUnavailable, "role_handler_unavailable",
                     "no native handler is registered for this role"};
  }
  return lestang::worker::RunJobCallback(request);
}

// Registration happens during static initialization, like the Linux backend.
// Without a registered adapter RunJob stays fail-closed.
[[maybe_unused]] const bool g_macos_backend_registered =
    lestang::worker::RegisterJobBackend(
        lestang::worker::SandboxBackend::kMacOSAppSandbox, RunMacOSJobBackend);

// Lot 596: the render role handler activation, citing the physical render
// evidence of lot 594. The handler only runs beneath the supervised backend
// adapter: an unsupervised binary answers sandbox_supervision_unverified
// before any handler is consulted, and the pinned pdfium keeps running only
// inside the sandboxed helper. OCR, image and the network production route
// stay refused until their own validation lots. Lot 597: the channel route
// hands its validated page and dpi parameters through the role params
// string; anything the strict parser refuses never reaches pdfium.
JobResult RunRenderJobCallback(const JobRequest& request) {
  RenderJobParams render_params;
  // Empty params keep the lot 596 defaults; only a present string that the
  // strict parser refuses answers invalid_params.
  if (!request.role_params.empty() &&
      !ParseRenderJobParams(request.role_params, &render_params)) {
    return JobResult{lestang::worker::kExitInvalidRequest, "invalid_params",
                     "the role params are not an accepted render request"};
  }
  // Lot 599: the opening secret of the document walks the params of the
  // core, the role params JSON never carries it.
  render_params.password = request.password;
  JobResult outcome;
  const int render_exit = RenderPdfPageToBitmap(
      request.input_path, request.output_path, render_params, &outcome);
  if (render_exit != 0 && outcome.error_code.empty()) {
    return JobResult{lestang::worker::kExitJobCallbackFailed, "render_failed",
                     "the render handler refused the job"};
  }
  return outcome;
}

// The one activated role handler of the macOS backend registers during
// static initialization, like the backend adapter itself.
[[maybe_unused]] const bool g_render_handler_registered =
    lestang::worker::RegisterJobCallbackHandler(
        lestang::sandbox::WorkerRole::kRender, RunRenderJobCallback);

// Lot 600: the read role handler activation, the structure sibling of
// the render handler. The handler only runs beneath the supervised
// backend adapter, reads the outline, the links, the page text or the
// search hits of the document through the same pinned pdfium, and never
// touches a page bitmap: the render parser keeps refusing a kind key and
// the read parser accepts a page for the text kind and a query for the
// search kind alone, so the two roles stay isolated. A locked document
// answers the same honest password refusal as the render route.
JobResult RunReadJobCallback(const JobRequest& request) {
  ReadJobParams read_params;
  // The kind is required: a read job without a named structure is a
  // refusal, never a silent default.
  if (!ParseReadJobParams(request.role_params, &read_params)) {
    return JobResult{lestang::worker::kExitInvalidRequest, "invalid_params",
                     "the role params are not an accepted read request"};
  }
  // The opening secret of the document walks the same per-job file of
  // lot 599, the role params JSON never carries it.
  RenderJobParams open_params;
  open_params.password = request.password;
  JobResult outcome;
  const int read_exit = ReadPdfStructure(
      request.input_path, request.output_path, open_params, read_params,
      &outcome);
  if (read_exit != 0 && outcome.error_code.empty()) {
    return JobResult{lestang::worker::kExitJobCallbackFailed, "read_failed",
                     "the read handler refused the job"};
  }
  return outcome;
}

// The read role handler registers beside the render handler during
// static initialization; the other platforms keep the role refused.
[[maybe_unused]] const bool g_read_handler_registered =
    lestang::worker::RegisterJobCallbackHandler(
        lestang::sandbox::WorkerRole::kRead, RunReadJobCallback);

// Lot 606: the image role handler activation, the third native handler
// of the macOS backend. The handler only runs beneath the supervised
// backend adapter, exactly like the render and the read handlers: an
// unsupervised binary answers sandbox_supervision_unverified before any
// handler is consulted. The helper build of this lot owns the stb
// subset of the vendored core ( the capability macros of imgc_codec.cpp
// decide ), so it decodes JPEG, PNG, BMP, GIF, ICO and TGA and encodes
// JPEG and PNG; a WebP, AVIF or JPEG XL input answers the honest
// image_no_codec refusal of the core, the same shape the TIFF read
// already answers, and the HEIC family keeps its royalty refusal. The
// sanitisation rides the pipeline of the core by construction:
// everything the decoder ignores never reaches the answer.
const size_t kImageScanBytes = 64u * 1024u * 1024u;

int ConvertImageFile(const std::string& input_path,
                     const std::string& output_path,
                     const ImageJobParams& image_params,
                     JobResult* outcome) {
  std::string raw;
  if (!ReadWholeFile(input_path, kImageScanBytes, &raw)) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "image_failed",
                           "the input image cannot be read inside the "
                           "64 MiB bound"};
    }
    return 4;
  }
  ImgcProbeResult probe{};
  const int probe_rc = imgc_probe(
      reinterpret_cast<const unsigned char*>(raw.data()),
      static_cast<int>(raw.size()), &probe);
  if (probe_rc == IMGC_ERR_UNSUPPORTED) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "image_unsupported",
                           "the HEIC family rides the HEVC royalty, the "
                           "core never decodes it"};
    }
    return 4;
  }
  if (probe_rc != IMGC_OK) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "image_failed",
                           "the input is not a probeable image"};
    }
    return 4;
  }
  ImgcConvertParams convert{};
  convert.targetFormat = image_params.target_format;
  convert.quality = image_params.quality;
  convert.maxSide = image_params.max_side;
  convert.keepIcc = 1;
  int encoded_len = 0;
  const int plan_rc = imgc_convert(
      reinterpret_cast<const unsigned char*>(raw.data()),
      static_cast<int>(raw.size()), &convert, nullptr, 0, &encoded_len);
  if (plan_rc < 0 || encoded_len <= 0) {
    const char* detail = imgc_last_error();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           plan_rc == IMGC_ERR_NO_CODEC
                               ? "image_no_codec"
                               : "image_failed",
                           std::string("the image core refused the job: ") +
                               (detail == nullptr ? "" : detail)};
    }
    return 4;
  }
  std::vector<unsigned char> encoded(static_cast<size_t>(encoded_len));
  const int convert_rc = imgc_convert(
      reinterpret_cast<const unsigned char*>(raw.data()),
      static_cast<int>(raw.size()), &convert, encoded.data(),
      static_cast<int>(encoded.size()), &encoded_len);
  if (convert_rc != IMGC_OK) {
    const char* detail = imgc_last_error();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "image_failed",
                           std::string("the image core refused the encode: ") +
                               (detail == nullptr ? "" : detail)};
    }
    return 4;
  }
  std::ofstream output(output_path, std::ios::binary);
  output.write(reinterpret_cast<const char*>(encoded.data()),
               static_cast<std::streamsize>(encoded.size()));
  if (!output.good()) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "image_failed",
                           "the converted image cannot be written"};
    }
    return 4;
  }
  if (outcome != nullptr) {
    char message_line[160];
    const int message_written = std::snprintf(
        message_line, sizeof(message_line),
        "converted the image to %s, %dx%d pixels, %d bytes",
        image_params.target_format == 2 ? "png" : "jpeg", probe.width,
        probe.height, encoded_len);
    *outcome = JobResult{0, "",
                         std::string(message_line,
                                     static_cast<size_t>(message_written))};
  }
  return 0;
}

JobResult RunImageJobCallback(const JobRequest& request) {
  ImageJobParams image_params;
  // Empty params keep the jpeg defaults of the import ask; only a
  // present string that the strict parser refuses answers
  // invalid_params.
  if (!request.role_params.empty() &&
      !ParseImageJobParams(request.role_params, &image_params)) {
    return JobResult{lestang::worker::kExitInvalidRequest, "invalid_params",
                     "the role params are not an accepted image request"};
  }
  JobResult outcome;
  const int image_exit = ConvertImageFile(
      request.input_path, request.output_path, image_params, &outcome);
  if (image_exit != 0 && outcome.error_code.empty()) {
    return JobResult{lestang::worker::kExitJobCallbackFailed, "image_failed",
                     "the image handler refused the job"};
  }
  return outcome;
}

// The image role handler registers beside the render and the read
// handlers during static initialization; the other platforms keep the
// role refused.
[[maybe_unused]] const bool g_image_handler_registered =
    lestang::worker::RegisterJobCallbackHandler(
        lestang::sandbox::WorkerRole::kImage, RunImageJobCallback);

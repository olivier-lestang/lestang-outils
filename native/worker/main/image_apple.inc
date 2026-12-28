// Fragment of native/worker/main.cpp: Apple image encoding and XPC image probes.
//
// Textually included inside the anonymous namespace and its Apple platform conditional; not a standalone translation unit.
// Keep the original statement order when editing this fragment.
// Diagnostic plumbing of the resource probe: the events ride a raw fd so
// the SIGXCPU handler keeps its write async-signal-safe.
int g_probe_fd = -1;
char g_cpu_event[256] = {0};
size_t g_cpu_event_len = 0;

void WriteProbeFd(const char* data, size_t size) {
  if (g_probe_fd < 0 || data == nullptr || size == 0) return;
  size_t written = 0;
  while (written < size) {
    const ssize_t count = write(g_probe_fd, data + written, size - written);
    if (count <= 0) return;
    written += static_cast<size_t>(count);
  }
}

void HandleCpuLimit(int) {
  WriteProbeFd(g_cpu_event, g_cpu_event_len);
  _exit(0);
}

// Trampoline of the XPC supervisor: the helper lowers its own rlimits
// before exec'ing the real worker command line. The soft and hard bounds
// match, so a job cannot raise them back. The per-user process rlimit
// of POSIX stays out: the supervisor owns the per-job process ceiling.
// RLIMIT_AS is
// best-effort because modern macOS kernels reject or ignore it: the
// trampoline records the outcome and the supervisor footprint ceiling
// keeps the per-job memory boundary instead.
int RunXPCApplyLimits(int argc, char** argv) {
  std::int64_t cpu_seconds = -1;
  std::int64_t cpu_hard_seconds = -1;
  std::int64_t memory_mib = -1;
  std::int64_t fsize_mib = -1;
  int split = -1;
  for (int i = 2; i < argc; ++i) {
    const std::string argument = argv[i];
    if (argument == "--") {
      split = i;
      break;
    }
    if (i + 1 >= argc) {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_apply_limits\",\"ok\":false,"
                   "\"error\":\"missing_value\"}\n");
      return 2;
    }
    const std::string value = argv[++i];
    std::int64_t parsed = -1;
    if (!ParseNonNegative(value, &parsed)) {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_apply_limits\",\"ok\":false,"
                   "\"error\":\"invalid_value\"}\n");
      return 2;
    }
    if (argument == "--cpu-seconds") {
      cpu_seconds = parsed;
    } else if (argument == "--cpu-hard-seconds") {
      cpu_hard_seconds = parsed;
    } else if (argument == "--memory-mib") {
      memory_mib = parsed;
    } else if (argument == "--fsize-mib") {
      fsize_mib = parsed;
    } else {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_apply_limits\",\"ok\":false,"
                   "\"error\":\"unknown_option\"}\n");
      return 2;
    }
  }
  if (split < 0 || split + 1 >= argc || cpu_seconds <= 0 ||
      memory_mib <= 0 || fsize_mib <= 0) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_apply_limits\",\"ok\":false,"
                 "\"error\":\"invalid_request\"}\n");
    return 2;
  }
  if (cpu_hard_seconds < cpu_seconds) {
    cpu_hard_seconds = cpu_seconds;
  }
  // The supervised runs swallow stderr, so the refusals ride the probe log
  // the real command line already carries.
  for (int i = split + 1; i + 1 < argc; ++i) {
    if (std::string(argv[i]) == "--probe-json") {
      g_probe_fd = open(argv[i + 1], O_CREAT | O_APPEND | O_WRONLY, 0644);
      break;
    }
  }
  char line[512];
  int written = 0;
  struct rlimit cpu_bounds {};
  cpu_bounds.rlim_cur = static_cast<rlim_t>(cpu_seconds);
  cpu_bounds.rlim_max = static_cast<rlim_t>(cpu_hard_seconds);
  if (setrlimit(RLIMIT_CPU, &cpu_bounds) != 0) {
    written = std::snprintf(line, sizeof(line),
                            "{\"event\":\"xpc_apply_limits\",\"ok\":false,"
                            "\"error\":\"cpu_limit_failed\",\"errno\":%d}\n",
                            errno);
    WriteProbeFd(line, static_cast<size_t>(written));
    std::fprintf(stderr, "%s", line);
    return 3;
  }
  const rlim_t memory_bytes = static_cast<rlim_t>(memory_mib) * 1024 * 1024;
  struct rlimit memory_bounds {};
  memory_bounds.rlim_cur = memory_bytes;
  memory_bounds.rlim_max = memory_bytes;
  const int memory_errno =
      setrlimit(RLIMIT_AS, &memory_bounds) == 0 ? 0 : errno;
  const rlim_t file_bytes = static_cast<rlim_t>(fsize_mib) * 1024 * 1024;
  struct rlimit file_bounds {};
  file_bounds.rlim_cur = file_bytes;
  file_bounds.rlim_max = file_bytes;
  if (setrlimit(RLIMIT_FSIZE, &file_bounds) != 0) {
    written = std::snprintf(line, sizeof(line),
                            "{\"event\":\"xpc_apply_limits\",\"ok\":false,"
                            "\"error\":\"file_limit_failed\",\"errno\":%d}\n",
                            errno);
    WriteProbeFd(line, static_cast<size_t>(written));
    std::fprintf(stderr, "%s", line);
    return 3;
  }
  written = std::snprintf(
      line, sizeof(line),
      "{\"event\":\"xpc_apply_limits\",\"cpu\":true,\"memory\":%s,"
      "\"memory_errno\":%d,\"file\":true}\n",
      memory_errno == 0 ? "true" : "false", memory_errno);
  WriteProbeFd(line, static_cast<size_t>(written));
  std::fprintf(stderr, "%s", line);
  // The bounds survive execve, so the real command line cannot lift them.
  std::vector<char*> rest;
  rest.push_back(argv[0]);
  for (int i = split + 1; i < argc; ++i) {
    rest.push_back(argv[i]);
  }
  rest.push_back(nullptr);
  execv(argv[0], rest.data());
  written = std::snprintf(line, sizeof(line),
                          "{\"event\":\"xpc_apply_limits\",\"ok\":false,"
                          "\"error\":\"exec_failed\",\"errno\":%d}\n",
                          errno);
  WriteProbeFd(line, static_cast<size_t>(written));
  std::fprintf(stderr, "%s", line);
  return 4;
}

// Physical measurement of the enforced limits beneath App Sandbox: the
// domains ride the command line so one supervised run proves one boundary,
// and the sleep branch lets the supervisor prove the wall clock.
int RunXPCResourceProbe(int argc, char** argv) {
  std::string probe_json;
  std::int64_t sleep_seconds = 0;
  bool probe_file = false;
  bool probe_memory = false;
  bool probe_cpu = false;
  for (int i = 2; i < argc; ++i) {
    const std::string argument = argv[i];
    if (argument == "--probe-file") {
      probe_file = true;
      continue;
    }
    if (argument == "--probe-memory") {
      probe_memory = true;
      continue;
    }
    if (argument == "--probe-cpu") {
      probe_cpu = true;
      continue;
    }
    if (i + 1 >= argc) {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                   "\"error\":\"missing_value\"}\n");
      return 2;
    }
    const std::string value = argv[++i];
    if (argument == "--probe-json") {
      probe_json = value;
    } else if (argument == "--sleep-seconds") {
      if (!ParseNonNegative(value, &sleep_seconds)) {
        std::fprintf(stderr,
                     "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                     "\"error\":\"invalid_value\"}\n");
        return 2;
      }
    } else {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                   "\"error\":\"unknown_option\"}\n");
      return 2;
    }
  }
  if (probe_json.empty()) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                 "\"error\":\"probe_json_required\"}\n");
    return 2;
  }
  if (!probe_file && !probe_memory && !probe_cpu && sleep_seconds == 0) {
    probe_file = true;
    probe_memory = true;
    probe_cpu = true;
  }
  // The trampoline already appended its events, so keep them and add ours.
  g_probe_fd = open(probe_json.c_str(), O_CREAT | O_APPEND | O_WRONLY, 0644);
  if (g_probe_fd < 0) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                 "\"error\":\"probe_open_failed\",\"errno\":%d}\n",
                 errno);
    return 2;
  }
  char line[512];
  int written = std::snprintf(line, sizeof(line),
                              "{\"event\":\"resource_probe_start\",\"pid\":%d,"
                              "\"file\":%s,\"memory\":%s,\"cpu\":%s}\n",
                              CurrentPid(), probe_file ? "true" : "false",
                              probe_memory ? "true" : "false",
                              probe_cpu ? "true" : "false");
  WriteProbeFd(line, static_cast<size_t>(written));
  if (sleep_seconds > 0) {
    written = std::snprintf(line, sizeof(line),
                            "{\"event\":\"resource_probe_sleep\","
                            "\"seconds\":%lld}\n",
                            static_cast<long long>(sleep_seconds));
    WriteProbeFd(line, static_cast<size_t>(written));
    sleep(static_cast<unsigned int>(sleep_seconds));
    return 0;
  }

  if (probe_file) {
    struct rlimit file_bounds {};
    if (getrlimit(RLIMIT_FSIZE, &file_bounds) != 0) {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                   "\"error\":\"file_read_failed\",\"errno\":%d}\n",
                   errno);
      return 2;
    }
    const std::int64_t file_limit_mib =
        file_bounds.rlim_cur == RLIM_INFINITY
            ? -1
            : static_cast<std::int64_t>(file_bounds.rlim_cur / (1024 * 1024));
    signal(SIGXFSZ, SIG_IGN);
    const std::string file_path = probe_json + ".fsize";
    const int fd = open(file_path.c_str(), O_CREAT | O_TRUNC | O_WRONLY, 0644);
    if (fd < 0) {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                   "\"error\":\"file_open_failed\",\"errno\":%d}\n",
                   errno);
      return 2;
    }
    const std::int64_t chunk_bytes = 256 * 1024;
    std::vector<char> chunk(static_cast<size_t>(chunk_bytes), 0x7f);
    const std::int64_t file_cap_bytes = (file_limit_mib + 8) * 1024 * 1024;
    std::int64_t file_written_bytes = 0;
    bool file_enforced = false;
    while (file_written_bytes < file_cap_bytes) {
      const ssize_t count =
          write(fd, chunk.data(), static_cast<size_t>(chunk_bytes));
      if (count < 0) {
        if (errno == EFBIG) {
          file_enforced = true;
          break;
        }
        std::fprintf(stderr,
                     "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                     "\"error\":\"file_write_failed\",\"errno\":%d}\n",
                     errno);
        close(fd);
        unlink(file_path.c_str());
        return 2;
      }
      if (count == 0) {
        break;
      }
      file_written_bytes += count;
    }
    close(fd);
    unlink(file_path.c_str());
    written = std::snprintf(
        line, sizeof(line),
        "{\"event\":\"resource_probe_file\",\"limitMiB\":%lld,"
        "\"writtenMiB\":%lld,\"enforced\":%s}\n",
        static_cast<long long>(file_limit_mib),
        static_cast<long long>(file_written_bytes / (1024 * 1024)),
        file_enforced ? "true" : "false");
    WriteProbeFd(line, static_cast<size_t>(written));
  }

  if (probe_memory) {
    struct rlimit memory_bounds {};
    if (getrlimit(RLIMIT_AS, &memory_bounds) != 0) {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                   "\"error\":\"memory_read_failed\",\"errno\":%d}\n",
                   errno);
      return 2;
    }
    const std::int64_t memory_limit_mib =
        memory_bounds.rlim_cur == RLIM_INFINITY
            ? -1
            : static_cast<std::int64_t>(memory_bounds.rlim_cur / (1024 * 1024));
    const std::int64_t memory_cap_mib =
        memory_limit_mib > 0 ? memory_limit_mib + 96 : 160;
    std::int64_t allocated_mib = 0;
    bool memory_enforced = false;
    bool memory_capped = false;
    std::vector<void*> chunks;
    while (allocated_mib < memory_cap_mib) {
      void* chunk = std::malloc(1024 * 1024);
      if (chunk == nullptr) {
        memory_enforced = true;
        break;
      }
      // Resident, not only reserved: the footprint must grow with the job.
      std::memset(chunk, 0x7f, 1024 * 1024);
      chunks.push_back(chunk);
      ++allocated_mib;
      if (allocated_mib % 16 == 0) {
        written = std::snprintf(line, sizeof(line),
                                "{\"event\":\"resource_probe_memory_burn\","
                                "\"allocatedMiB\":%lld}\n",
                                static_cast<long long>(allocated_mib));
        WriteProbeFd(line, static_cast<size_t>(written));
      }
    }
    if (memory_enforced) {
      for (void* chunk : chunks) {
        std::free(chunk);
      }
    } else {
      memory_capped = true;
    }
    written = std::snprintf(
        line, sizeof(line),
        "{\"event\":\"resource_probe_memory\",\"limitMiB\":%lld,"
        "\"allocatedMiB\":%lld,\"enforced\":%s,\"capped\":%s}\n",
        static_cast<long long>(memory_limit_mib),
        static_cast<long long>(allocated_mib),
        memory_enforced ? "true" : "false",
        memory_capped ? "true" : "false");
    WriteProbeFd(line, static_cast<size_t>(written));
    if (memory_capped) {
      // Hold the resident pages: the supervisor footprint ceiling must kill
      // the tree between two polls, which is the per-job boundary.
      sleep(30);
      return 7;
    }
  }

  if (probe_cpu) {
    struct rlimit cpu_bounds {};
    if (getrlimit(RLIMIT_CPU, &cpu_bounds) != 0) {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                   "\"error\":\"cpu_read_failed\",\"errno\":%d}\n",
                   errno);
      return 2;
    }
    const std::int64_t cpu_limit_seconds =
        cpu_bounds.rlim_cur == RLIM_INFINITY
            ? -1
            : static_cast<std::int64_t>(cpu_bounds.rlim_cur);
    if (cpu_limit_seconds <= 0) {
      written = std::snprintf(
          line, sizeof(line),
          "{\"event\":\"resource_probe_cpu\",\"limitSeconds\":%lld,"
          "\"enforced\":false,\"reason\":\"unlimited\"}\n",
          static_cast<long long>(cpu_limit_seconds));
      WriteProbeFd(line, static_cast<size_t>(written));
      return 6;
    }
    g_cpu_event_len = static_cast<size_t>(std::snprintf(
        g_cpu_event, sizeof(g_cpu_event),
        "{\"event\":\"resource_probe_cpu\",\"limitSeconds\":%lld,"
        "\"enforced\":true}\n",
        static_cast<long long>(cpu_limit_seconds)));
    struct sigaction cpu_action {};
    cpu_action.sa_handler = HandleCpuLimit;
    sigemptyset(&cpu_action.sa_mask);
    cpu_action.sa_flags = 0;
    if (sigaction(SIGXCPU, &cpu_action, nullptr) != 0) {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                   "\"error\":\"cpu_handler_failed\",\"errno\":%d}\n",
                   errno);
      return 2;
    }
    written = std::snprintf(
        line, sizeof(line),
        "{\"event\":\"resource_probe_cpu_burn\",\"limitSeconds\":%lld}\n",
        static_cast<long long>(cpu_limit_seconds));
    WriteProbeFd(line, static_cast<size_t>(written));
    volatile unsigned long long sink = 0;
    for (;;) {
      for (int i = 0; i < 100000; ++i) {
        sink += static_cast<unsigned long long>(i) * 3ULL;
      }
      if (sink == 1ULL) {
        break;
      }
    }
    // The kernel delivers SIGXCPU at the soft bound; landing here means the
    // burn ended without the signal, so the measurement fails closed.
    std::fprintf(stderr,
                 "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                 "\"error\":\"cpu_not_enforced\"}\n");
    return 5;
  }
  return 0;
}

int RunXPCSelfTest() {
  std::fprintf(stderr,
               "{\"event\":\"xpc_self_test\",\"ok\":true}\n");
  return 0;
}


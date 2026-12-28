// Fragment of native/worker/main.cpp: request parsing, job dispatch, and result emission statements.
//
// Textually included inside main(), after the self-test statement block; not a standalone translation unit.
// Keep the original statement order when editing this fragment.

  JobRequest request;
  std::string result_json_path;
  bool have_role = false;

  // Lot 605: a refusal of the argument walk answers through the
  // structured result file as soon as --result-json is known, so the
  // service reports the honest refusal instead of a bare result_missing.
  // A refusal that fires before the option is parsed keeps the empty
  // default and writes nothing.
  for (int i = 1; i < argc; ++i) {
    const std::string argument = argv[i];
    if (argument == "--help" || argument == "-h") {
      PrintUsage();
      return 0;
    }

    const auto next_value = [&]() -> const char* {
      if (i + 1 >= argc) return nullptr;
      return argv[++i];
    };
    const char* value = next_value();
    if (value == nullptr) {
      const JobResult result{
          lestang::worker::kExitInvalidRequest,
          "invalid_request",
          "missing value for command-line option"};
      return EmitRefusal(request, result, result_json_path);
    }

    if (argument == "--job-id") {
      request.job_id = value;
    } else if (argument == "--role") {
      if (!lestang::worker::ParseJobRole(value, &request.role)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "role must be render, read, ocr, image or network"};
        return EmitRefusal(request, result, result_json_path);
      }
      have_role = true;
    } else if (argument == "--build-mode") {
      if (!lestang::worker::ParseBuildMode(
              value, &request.build_mode)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "build_mode must be debug, profile or release"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--total-ram-mib") {
      if (!ParseNonNegative(value, &request.total_ram_mib)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "total_ram_mib must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--result-json") {
      result_json_path = value;
    } else if (argument == "--input") {
      request.input_path = value;
    } else if (argument == "--output") {
      request.output_path = value;
    } else if (argument == "--memory-mib") {
      if (!ParseNonNegative(value, &request.limits.memory_mib)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "memory_mib must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--cpu-seconds") {
      if (!ParseNonNegative(value, &request.limits.cpu_seconds)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "cpu_seconds must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--max-input-bytes") {
      if (!ParseNonNegative(value, &request.limits.max_input_bytes)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "max_input_bytes must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--max-output-bytes") {
      if (!ParseNonNegative(value, &request.limits.max_output_bytes)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "max_output_bytes must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--max-processes") {
      if (!ParseNonNegative(value, &request.limits.max_processes)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "max_processes must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--wall-clock-seconds") {
      if (!ParseNonNegative(value, &request.limits.wall_clock_seconds)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "wall_clock_seconds must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--password-file") {
      // Lot 599: the opening secret of the document never rides the
      // command line, the service writes it into the per-job password
      // file and the worker reads it here. A missing file, a failed
      // read or an oversized secret is a refusal; the file leaves with
      // the job directory of the service.
      std::ifstream secret(value, std::ios::binary);
      if (!secret) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "the password file cannot be read"};
        return EmitRefusal(request, result, result_json_path);
      }
      secret.seekg(0, std::ios::end);
      const std::streamoff secret_size = secret.tellg();
      if (secret_size < 0 || secret_size > 1024) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "the password file exceeds the accepted size"};
        return EmitRefusal(request, result, result_json_path);
      }
      secret.seekg(0, std::ios::beg);
      std::string secret_text(static_cast<size_t>(secret_size), '\0');
      secret.read(&secret_text[0], secret_size);
      if (!secret) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "the password file cannot be read"};
        return EmitRefusal(request, result, result_json_path);
      }
      request.password = secret_text;
    } else if (argument == "--role-params") {
      // Lot 597: the validated role params of the channel route ride the
      // command line as a strict JSON object string; the handler refuses
      // anything the portable parser does not accept. Lot 600: the read
      // role carries its kind, the strict parser of the role walks here,
      // so the render parser keeps refusing a kind key. Lot 601: the
      // text kind names its page and the read parser accepts a page for
      // the text kind alone. Lot 602: the search kind names its query
      // and the read parser accepts a query for the search kind alone.
      if (request.role == lestang::sandbox::WorkerRole::kRead) {
        ReadJobParams parsed_read_params;
        if (value[0] != '\0' &&
            !ParseReadJobParams(value, &parsed_read_params)) {
          const JobResult result{
              lestang::worker::kExitInvalidRequest,
              "invalid_request",
              "role params must be a compact JSON object of kind"};
          return EmitRefusal(request, result, result_json_path);
        }
      } else if (request.role == lestang::sandbox::WorkerRole::kImage) {
        // Lot 606: the image role names its format, its quality and
        // its maxSide, the strict parser of the image role walks here,
        // so the render parser keeps refusing a format key.
        ImageJobParams parsed_image_params;
        if (value[0] != '\0' &&
            !ParseImageJobParams(value, &parsed_image_params)) {
          const JobResult result{
              lestang::worker::kExitInvalidRequest,
              "invalid_request",
              "role params must be a compact JSON object of format, "
              "quality and maxSide"};
          return EmitRefusal(request, result, result_json_path);
        }
      } else {
        RenderJobParams parsed_params;
        if (value[0] != '\0' &&
            !ParseRenderJobParams(value, &parsed_params)) {
          const JobResult result{
              lestang::worker::kExitInvalidRequest,
              "invalid_request",
              "role params must be a compact JSON object of page, dpi "
              "and crop"};
          return EmitRefusal(request, result, result_json_path);
        }
      }
      request.role_params = value;
    } else {
      const JobResult result{
          lestang::worker::kExitInvalidRequest,
          "invalid_request",
          "unknown command-line option"};
      return EmitRefusal(request, result, result_json_path);
    }
  }

  if (!have_role) {
    const JobResult result{
        lestang::worker::kExitInvalidRequest,
        "invalid_request",
        "role is required"};
    return EmitRefusal(request, result, result_json_path);
  }

  const JobResult result = lestang::worker::RunJob(request);
  if (result.exit_code == 0) {
    if (!result_json_path.empty() &&
        !WriteResultJson(result_json_path, request, result)) {
      const JobResult write_failure{
          lestang::worker::kExitJobCallbackFailed, "result_write_failed",
          "cannot write the structured worker result"};
      return EmitRefusal(request, write_failure, result_json_path);
    }
    return 0;
  }
  return EmitRefusal(request, result, result_json_path);

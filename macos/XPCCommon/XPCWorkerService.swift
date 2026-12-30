import Foundation

final class XPCWorkerService: NSObject, XPCWorkerServiceProtocol {
    private let role: XPCServiceRole
    private let queue = DispatchQueue(label: "com.example.lestangOutils.xpc.service")
    private let stateLock = NSLock()
    private var supervisors: [ProcessTreeSupervisor] = []

    init(role: XPCServiceRole) {
        self.role = role
        super.init()
    }

    func ping(with reply: @escaping (NSDictionary) -> Void) {
        reply(["ok": true, "service": role.serviceName, "role": role.rawValue] as NSDictionary)
    }

    func runJob(_ request: NSDictionary, reply: @escaping (NSDictionary) -> Void) {
        let dictionary = request as? [String: Any] ?? [:]
        if let validationError = XPCRequest.validateJob(dictionary, serviceRole: role) {
            reply(validationError as NSDictionary)
            return
        }
        // The network production route keeps its own gate: its worker path
        // stays a separate lot with its own evidence (ADR 0013).
        guard role == .documents else {
            reply(XPCRequest.error("sandbox_backend_unavailable",
                "Production network jobs remain disabled pending their own validation lot.") as NSDictionary)
            return
        }
        guard let bookmark = dictionary["bookmark"] as? Data else {
            reply(XPCRequest.error("invalid_job",
                "bookmark data is required for a production job.") as NSDictionary)
            return
        }
        queue.async { [weak self] in
            guard let self = self else { return }
            self.runProductionJob(dictionary, bookmark: bookmark, reply: reply)
        }
    }

    // The production job route of the documents service (lot 595). The
    // transient PowerBox bookmark supplies the document, the copy into the
    // per-job directory happens before any supervised run, the trampoline
    // lowers the CPU and file bounds, and the supervisor owns the process
    // tree, the resident footprint ceiling and the wall clock. Since lot
    // 596 the render role handler is activated, so a render job renders
    // the document with the pinned pdfium and the response carries the
    // measured output evidence; the other roles still answer
    // role_handler_unavailable and the network route keeps its own gate.
    // Lot 597 adds the channel route inputs: the validated render params
    // (page and dpi) ride the command line, and a request that asks for
    // the output receives the rendered bitmap bytes themselves, capped by
    // the output bound of the job. Lot 598 adds the annotations boolean:
    // true draws the baked annotations of the page, false keeps the bare
    // page of the earlier lots. Lot 599 adds the opening secret of the
    // document: a strict string rides the request beside the params, the
    // service writes it into the per-job password file and the worker
    // reads it with --password-file; the secret never walks the command
    // line, the role params or any log. Lot 609 adds the crop of the
    // visible area: four display-point numbers ride the render params (
    // ADR 0017 ), the supervised job clips the raster to the window of
    // the stage, the strict parser of the worker accepts the decimals
    // for the crop and the exact scale.
    private func runProductionJob(_ dictionary: [String: Any], bookmark: Data,
                                  reply: @escaping (NSDictionary) -> Void) {
        let jobId = dictionary["jobId"] as? String ?? ""
        let roleName = dictionary["role"] as? String ?? "render"
        let requestParams = dictionary["params"] as? [String: Any]
        // Lot 645: every render crop now produces packed top-down BGRA.
        // Whole-page renders keep the established BMP road for JPEG/OCR.
        let expectsBgraCrop = roleName == "render" &&
            requestParams?["crop"] != nil
        let limits = dictionary["limits"] as? [String: Any] ?? [:]
        func limit(_ key: String) -> Int? {
            (limits[key] as? NSNumber)?.intValue
        }
        // Lot 597: the render params of the channel. Only page and dpi are
        // accepted, both as integers inside the ranges the worker parser
        // pins again; any other key or role is an invalid_job refusal.
        // Lot 598: the annotations boolean joins the accepted keys, the
        // strict true and false literals alone ride the command line and
        // the worker parser pins the same shapes again.
        // Lot 600: the read role joins the params protocol with its kind
        // string alone, the worker parser pins the same two structures.
        // Lot 606: the image role joins the params protocol with its
        // format, its quality and its maxSide ceiling, the comma rides
        // the joined parts alone ( the doubled comma of lot 605
        // taught the lesson ) and the worker parser pins the same
        // shapes again.
        var roleParamsJson: String? = nil
        if let rawParams = dictionary["params"] {
            guard roleName == "render" || roleName == "read" ||
                  roleName == "image",
                  let params = rawParams as? [String: Any] else {
                reply(XPCRequest.error("invalid_job",
                    "params are accepted for render, read and image jobs only.") as NSDictionary)
                return
            }
            if roleName == "read" {
                // Lot 600: the read kind names one structure, the strict
                // string alone rides the command line. Lot 601: the text
                // kind names its page too, the strict integer of the
                // render parser; a structure kind keeps refusing it.
                // Lot 602: the search kind names its query, one strict
                // string of the password bound without a quote, a
                // backslash or a control character; the page kinds keep
                // refusing it. Lot 603: the docinfo kind names the trust
                // scan, no page and no query rides it, the structure
                // kinds answer it the same refusal. Lot 605: the
                // signatures kind names the signature read, the trusted
                // fingerprints ride it alone: a strict list of at most
                // 64 lowercase hex strings of 64 characters, the other
                // kinds keep refusing the trusted key.
                // Lot 611: the pages kind names the open ask alone, the
                // page, the query and the trusted list keep refusing it,
                // so the kinds of the read stay isolated.
                for key in params.keys {
                    if key != "kind" && key != "page" && key != "query" &&
                        key != "trusted" {
                        reply(XPCRequest.error("invalid_job",
                            "params accept only kind, page, query and trusted.") as NSDictionary)
                        return
                    }
                }
                guard let kind = params["kind"] as? String,
                      kind == "outline" || kind == "links" || kind == "text" ||
                      kind == "search" || kind == "docinfo" ||
                      kind == "signatures" || kind == "pages" else {
                    reply(XPCRequest.error("invalid_job",
                        "kind must be outline, links, text, search, docinfo, signatures or pages.") as NSDictionary)
                    return
                }
                if kind == "text" {
                    guard let pageValue = params["page"] as? NSNumber,
                          pageValue.int64Value >= 1,
                          pageValue.int64Value <= 10000,
                          Double(pageValue.int64Value) == pageValue.doubleValue.rounded() else {
                        reply(XPCRequest.error("invalid_job",
                            "page must be an integer between 1 and 10000.") as NSDictionary)
                        return
                    }
                    if params["query"] != nil {
                        reply(XPCRequest.error("invalid_job",
                            "the text kind refuses a query.") as NSDictionary)
                        return
                    }
                    if params["trusted"] != nil {
                        reply(XPCRequest.error("invalid_job",
                            "the text kind refuses a trusted list.") as NSDictionary)
                        return
                    }
                    roleParamsJson = "{\"kind\":\"text\",\"page\":\(pageValue.intValue)}"
                } else if kind == "search" {
                    guard let query = params["query"] as? String,
                          query.count >= 1,
                          query.count <= 1024,
                          !query.contains("\""),
                          !query.contains("\\"),
                          query.unicodeScalars.allSatisfy({ $0.value >= 0x20 }) else {
                        reply(XPCRequest.error("invalid_job",
                            "the search kind requires a query between 1 and 1024.") as NSDictionary)
                        return
                    }
                    if params["page"] != nil {
                        reply(XPCRequest.error("invalid_job",
                            "the search kind refuses a page.") as NSDictionary)
                        return
                    }
                    if params["trusted"] != nil {
                        reply(XPCRequest.error("invalid_job",
                            "the search kind refuses a trusted list.") as NSDictionary)
                        return
                    }
                    roleParamsJson = "{\"kind\":\"search\",\"query\":\"\(query)\"}"
                } else if kind == "signatures" {
                    // Lot 605: the signatures kind refuses the keys of
                    // the other reads, the trusted list stays the strict
                    // hex of the signatures kind alone. Lot 605: the comma
                    // after the kind rides the template alone, the trusted
                    // string never starts with its own comma: a doubled
                    // comma walks the worker into an invalid params
                    // refusal that writes no result file, and the service
                    // answers a bare result_missing.
                    if params["page"] != nil {
                        reply(XPCRequest.error("invalid_job",
                            "the signatures kind refuses a page.") as NSDictionary)
                        return
                    }
                    if params["query"] != nil {
                        reply(XPCRequest.error("invalid_job",
                            "the signatures kind refuses a query.") as NSDictionary)
                        return
                    }
                    var trustedJson = ""
                    if let trusted = params["trusted"] {
                        guard let trustedList = trusted as? [Any],
                              trustedList.count <= 64 else {
                            reply(XPCRequest.error("invalid_job",
                                "the trusted list stays inside 64 fingerprints.") as NSDictionary)
                            return
                        }
                        for entry in trustedList {
                            guard let fp = entry as? String,
                                  fp.count == 64,
                                  fp.unicodeScalars.allSatisfy({
                                      ($0.value >= 0x30 && $0.value <= 0x39) ||
                                      ($0.value >= 0x61 && $0.value <= 0x66)
                                  }) else {
                                reply(XPCRequest.error("invalid_job",
                                    "a trusted fingerprint is lowercase hex of 64 characters.") as NSDictionary)
                                return
                            }
                        }
                        let fps = trustedList.compactMap { $0 as? String }
                        trustedJson = "\"trusted\":[" +
                            fps.map({ "\"\($0)\"" }).joined(separator: ",") + "]"
                    }
                    if trustedJson.isEmpty {
                        roleParamsJson = "{\"kind\":\"signatures\"}"
                    } else {
                        roleParamsJson = "{\"kind\":\"signatures\"," + trustedJson + "}"
                    }
                } else {
                    if params["page"] != nil || params["query"] != nil ||
                        params["trusted"] != nil {
                        reply(XPCRequest.error("invalid_job",
                            "params accept only kind.") as NSDictionary)
                        return
                    }
                    roleParamsJson = "{\"kind\":\"\(kind)\"}"
                }
            } else if roleName == "image" {
                for key in params.keys {
                    if key != "format" && key != "quality" && key != "maxSide" {
                        reply(XPCRequest.error("invalid_job",
                            "params accept only format, quality and maxSide.") as NSDictionary)
                        return
                    }
                }
                var parts: [String] = []
                if let value = params["format"] {
                    guard let format = value as? String,
                          format == "jpeg" || format == "png" else {
                        reply(XPCRequest.error("invalid_job",
                            "the image role accepts only the jpeg or png format.") as NSDictionary)
                        return
                    }
                    parts.append("\"format\":\"\(format)\"")
                }
                for (key, range) in [("quality", 1...100), ("maxSide", 0...10000)] {
                    if let value = params[key] {
                        guard let number = value as? NSNumber,
                              number.int64Value >= Int64(range.lowerBound),
                              number.int64Value <= Int64(range.upperBound),
                              Double(number.int64Value) == number.doubleValue.rounded() else {
                            reply(XPCRequest.error("invalid_job",
                                "\(key) is outside the accepted range.") as NSDictionary)
                            return
                        }
                        parts.append("\"\(key)\":\(number.intValue)")
                    }
                }
                if !parts.isEmpty {
                    roleParamsJson = "{" + parts.joined(separator: ",") + "}"
                }
            } else {
                for key in params.keys {
                    if key != "page" && key != "dpi" && key != "scale" &&
                        key != "annotations" && key != "crop" {
                        reply(XPCRequest.error("invalid_job",
                            "params accept only page, dpi, scale, annotations and crop.") as NSDictionary)
                        return
                    }
                }
                var parts: [String] = []
                for (key, range) in [("page", 1...10000), ("dpi", 10...1200)] {
                    if let value = params[key] {
                        guard let number = value as? NSNumber,
                              number.int64Value >= Int64(range.lowerBound),
                              number.int64Value <= Int64(range.upperBound),
                              Double(number.int64Value) == number.doubleValue.rounded() else {
                            reply(XPCRequest.error("invalid_job",
                                "\(key) is outside the accepted range.") as NSDictionary)
                            return
                        }
                        parts.append("\"\(key)\":\(number.intValue)")
                    }
                }
                // A raw crop carries its exact physical scale. The old
                // integer dpi road remains the fallback of whole pages.
                if params["scale"] != nil && params["crop"] == nil {
                    reply(XPCRequest.error("invalid_job",
                        "scale requires a crop.") as NSDictionary)
                    return
                }
                if let value = params["scale"] {
                    guard let number = value as? NSNumber,
                          CFGetTypeID(number) != CFBooleanGetTypeID(),
                          number.doubleValue >= 0.01,
                          number.doubleValue <= 100.0 else {
                        reply(XPCRequest.error("invalid_job",
                            "scale is outside the accepted range.") as NSDictionary)
                        return
                    }
                    parts.append("\"scale\":\(number.doubleValue)")
                }
                if let value = params["annotations"] {
                    guard let number = value as? NSNumber,
                          CFGetTypeID(number) == CFBooleanGetTypeID() else {
                        reply(XPCRequest.error("invalid_job",
                            "annotations accepts only true or false.") as NSDictionary)
                        return
                    }
                    parts.append("\"annotations\":\(number.boolValue ? "true" : "false")")
                }
                // Lot 609: the crop of the visible area rides the render
                // params ( ADR 0017 ): four display-point numbers that clip
                // the raster to the window of the stage, decimals ride the
                // role params JSON in full, the strict parser of the
                // worker accepts them for the crop and the exact scale.
                if let value = params["crop"] {
                    guard let crop = value as? [Any],
                          crop.count == 4 else {
                        reply(XPCRequest.error("invalid_job",
                            "crop must be four numbers.") as NSDictionary)
                        return
                    }
                    var cropParts: [String] = []
                    for item in crop {
                        guard let number = item as? NSNumber,
                              number.doubleValue >= 0,
                              number.doubleValue <= 10000000 else {
                            reply(XPCRequest.error("invalid_job",
                                "crop must be four numbers.") as NSDictionary)
                            return
                        }
                        cropParts.append("\(number.doubleValue)")
                    }
                    parts.append("\"crop\":[" + cropParts.joined(separator: ",") + "]")
                }
                if !parts.isEmpty {
                    roleParamsJson = "{" + parts.joined(separator: ",") + "}"
                }
            }
        }
        // Lot 599: the opening secret of the document rides the request
        // beside the params, never inside them. A missing value keeps the
        // passwordless open of the earlier lots, anything but a string
        // or an oversized secret is an invalid_job refusal.
        var jobPassword: String? = nil
        if let rawPassword = dictionary["password"] {
            guard let passwordValue = rawPassword as? String else {
                reply(XPCRequest.error("invalid_job",
                    "password must be a string.") as NSDictionary)
                return
            }
            if passwordValue.count > 1024 {
                reply(XPCRequest.error("invalid_job",
                    "the password exceeds the accepted size.") as NSDictionary)
                return
            }
            jobPassword = passwordValue
        }
        // Lot 597: the channel asks for the rendered bitmap bytes. The
        // worker output bound already caps the file, the response carries
        // at most the same bytes.
        let includeOutput = dictionary["includeOutput"] as? Bool ?? false
        let buildMode = (dictionary["buildMode"] as? String) ?? "debug"
        // OCR in Release and Profile uses the fixed 2734 MiB budget when
        // the caller does not provide an explicit memory limit. Debug is
        // unchanged.
        let ocrNonDebug = roleName == "ocr" &&
            (buildMode == "release" || buildMode == "profile")
        let memoryMiB = limit("memoryMiB") ??
            (ocrNonDebug ? 2734 : 1024)
        let cpuSeconds = limit("cpuSeconds") ?? 120
        let wallClockSeconds = limit("wallClockSeconds") ?? 90
        let maxProcesses = limit("maxProcesses") ?? 1
        let maxInputBytes = limit("maxInputBytes") ?? 0
        let maxOutputBytes = limit("maxOutputBytes") ?? 0
        let totalRAMMiB = limit("totalRAMMiB") ?? 0
        // The file bound of the trampoline caps the writes of the job: the
        // requested output bound when present, otherwise the 128 MiB the
        // lot 594 render probe already measured.
        var fsizeMiB = 128
        if maxOutputBytes > 0 {
            fsizeMiB = max(1, (maxOutputBytes + 1024 * 1024 - 1) / (1024 * 1024))
        }
        let jobDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("xpc-job-\(UUID().uuidString)")
        do {
            let document = try PowerBoxBookmark.withResolvedURL(bookmark) { url in
                try Data(contentsOf: url)
            }
            if maxInputBytes > 0 && document.count > maxInputBytes {
                reply(XPCRequest.error("input_too_large",
                    "the document exceeds maxInputBytes of the job request.") as NSDictionary)
                return
            }
            try FileManager.default.createDirectory(at: jobDirectory,
                                                    withIntermediateDirectories: true)
            let inputURL = jobDirectory.appendingPathComponent("input.bin")
            let outputURL = jobDirectory.appendingPathComponent("output.bin")
            let resultURL = jobDirectory.appendingPathComponent("result.json")
            try document.write(to: inputURL, options: .atomic)
            var arguments = ["--apply-limits", "--cpu-seconds", String(cpuSeconds),
                             "--memory-mib", String(memoryMiB),
                             "--fsize-mib", String(fsizeMiB), "--",
                             "--job-id", jobId,
                             "--role", roleName,
                             "--input", inputURL.path,
                             "--output", outputURL.path,
                             "--result-json", resultURL.path,
                             "--build-mode", buildMode]
            if totalRAMMiB > 0 {
                arguments += ["--total-ram-mib", String(totalRAMMiB)]
            }
            if maxInputBytes > 0 {
                arguments += ["--max-input-bytes", String(maxInputBytes)]
            }
            if maxOutputBytes > 0 {
                arguments += ["--max-output-bytes", String(maxOutputBytes)]
            }
            if let roleParamsJson = roleParamsJson {
                arguments += ["--role-params", roleParamsJson]
            }
            // Lot 599: the secret of a password-open document never rides
            // the command line: the per-job file carries it to the worker
            // with the container permissions of the job directory and
            // leaves with it.
            if let jobPassword = jobPassword, !jobPassword.isEmpty {
                let passwordURL = jobDirectory.appendingPathComponent("password.bin")
                guard let passwordData = jobPassword.data(using: .utf8) else {
                    reply(XPCRequest.error("invalid_job",
                        "the password cannot be encoded.") as NSDictionary)
                    return
                }
                try passwordData.write(to: passwordURL, options: .atomic)
                try FileManager.default.setAttributes(
                    [.posixPermissions: 0o600], ofItemAtPath: passwordURL.path)
                arguments += ["--password-file", passwordURL.path]
            }
            arguments += ["--max-processes", String(maxProcesses),
                          "--wall-clock-seconds", String(wallClockSeconds)]
            runHelper(arguments: arguments, maxProcesses: maxProcesses,
                      timeout: TimeInterval(wallClockSeconds),
                      memoryMiB: memoryMiB) { result, _ in
                var response: [String: Any] = ["jobId": jobId,
                                               "role": roleName,
                                               "backend": "macos_app_sandbox",
                                               "result": result.dictionary,
                                               "inputBytes": document.count]
                var ok = result.errorCode == nil && result.exitCode == 0
                if let text = try? String(contentsOf: resultURL, encoding: .utf8),
                   let data = text.data(using: .utf8),
                   let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
                    let workerExit = object["exit_code"] as? Int ?? -1
                    response["workerExitCode"] = workerExit
                    response["errorCode"] = object["error_code"] ?? NSNull()
                    if let message = object["message"] as? String {
                        response["message"] = message
                    }
                    ok = ok && workerExit == 0
                } else {
                    response["errorCode"] = result.errorCode ?? "result_missing"
                    ok = false
                }
                // Lot 596: a successful render job produces a real bitmap;
                // the measured output evidence rides the response before
                // the per-job directory is deleted. Lot 597: a channel
                // request that asks for the output receives the bitmap
                // bytes themselves, capped at the same bound. Lot 645: a
                // raw crop must carry its portable BGRA sidecar and an
                // exact payload; no mismatch reaches the channel.
                var bgraMetadataOk = !expectsBgraCrop
                if ok, let outputData = try? Data(contentsOf: outputURL) {
                    response["outputBytes"] = outputData.count
                    if expectsBgraCrop {
                        let sidecarURL = URL(
                            fileURLWithPath: outputURL.path + ".json")
                        var metadata: [String: Any]? = nil
                        if let sidecarData = try? Data(contentsOf: sidecarURL) {
                            metadata = (try? JSONSerialization.jsonObject(
                                with: sidecarData)) as? [String: Any]
                        }
                        if let metadata = metadata,
                           let format = metadata["format"] as? String,
                           let orientation = metadata["orientation"] as? String,
                           let width = metadata["width"] as? Int,
                           let height = metadata["height"] as? Int,
                           let stride = metadata["stride"] as? Int,
                           let bytes = metadata["bytes"] as? Int,
                           width >= 1, width <= 4096,
                           height >= 1, height <= 4096,
                           width * height <= 5000000 {
                            let expectedStride = width * 4
                            let expectedBytes = expectedStride * height
                            bgraMetadataOk = format == "bgra8888" &&
                                orientation == "top-down" &&
                                stride == expectedStride &&
                                bytes == expectedBytes &&
                                expectedBytes <= 32 * 1024 * 1024 &&
                                outputData.count == expectedBytes
                            if bgraMetadataOk {
                                response["outputPixelFormat"] = format
                                response["outputOrientation"] = orientation
                                response["outputStrideBytes"] = stride
                                response["outputWidthPx"] = width
                                response["outputHeightPx"] = height
                            }
                        }
                        response["outputBitmapHeader"] = false
                    // Lot 606: a successful image job answers the bytes of
                    // the re-encoded picture. The JPEG SOI marker is the
                    // measured evidence of the format, the bitmap header
                    // walk of the whole-page render role stays untouched.
                    } else if roleName == "image" {
                        response["outputImageHeader"] =
                            outputData.count >= 3 &&
                            outputData[0] == 0xFF &&
                            outputData[1] == 0xD8 &&
                            outputData[2] == 0xFF
                    } else if outputData.count >= 54,
                       outputData[0] == 0x42, outputData[1] == 0x4D {
                        let headerWord = { (offset: Int) -> Int in
                            Int(outputData[offset])
                                | Int(outputData[offset + 1]) << 8
                                | Int(outputData[offset + 2]) << 16
                                | Int(outputData[offset + 3]) << 24
                        }
                        response["outputBitmapHeader"] = true
                        response["outputWidthPx"] = headerWord(18)
                        response["outputHeightPx"] = headerWord(22)
                    } else {
                        response["outputBitmapHeader"] = false
                    }
                    if includeOutput && bgraMetadataOk &&
                        outputData.count <= 64 * 1024 * 1024 {
                        response["outputData"] = outputData
                    }
                }
                if ok && expectsBgraCrop && !bgraMetadataOk {
                    ok = false
                    response["errorCode"] = "invalid_bgra_metadata"
                    response["message"] =
                        "The raw crop does not match the packed BGRA contract."
                    response.removeValue(forKey: "outputData")
                }
                response["ok"] = ok
                try? FileManager.default.removeItem(at: jobDirectory)
                reply(response as NSDictionary)
            }
        } catch {
            reply(XPCRequest.error("powerbox_failed",
                "job: \(String(describing: error))") as NSDictionary)
        }
    }

    func probe(_ request: NSDictionary, reply: @escaping (NSDictionary) -> Void) {
        let dictionary = request as? [String: Any] ?? [:]
        guard let command = dictionary["command"] as? String else {
            reply(XPCRequest.error("invalid_request", "command is required.") as NSDictionary)
            return
        }
        if command == "powerbox" || command == "powerbox-persistent" {
            guard role == .documents else {
                reply(XPCRequest.error("invalid_role", "PowerBox is only available on DocumentsXPC.") as NSDictionary)
                return
            }
            guard let bookmark = dictionary["bookmark"] as? Data else {
                reply(XPCRequest.error("invalid_request", "bookmark data is required.") as NSDictionary)
                return
            }
            do {
                let metadata = command == "powerbox-persistent"
                    ? try PowerBoxBookmark.inspectPersistent(bookmark)
                    : try PowerBoxBookmark.inspect(bookmark)
                reply(["ok": true, "probe": command, "bookmark": metadata] as NSDictionary)
            } catch {
                reply(XPCRequest.error("powerbox_failed", "inspect: \(String(describing: error))") as NSDictionary)
            }
            return
        }
        if command == "pdf-render" {
            guard role == .documents else {
                reply(XPCRequest.error("invalid_role", "PDF rendering is only available on DocumentsXPC.") as NSDictionary)
                return
            }
            guard let bookmark = dictionary["bookmark"] as? Data else {
                reply(XPCRequest.error("invalid_request", "bookmark data is required.") as NSDictionary)
                return
            }
            queue.async { [weak self] in
                guard let self = self else { return }
                self.runPdfRenderProbe(bookmark, reply: reply)
            }
            return
        }
        queue.async { [weak self] in
            guard let self = self else { return }
            self.handleHelperProbe(command, reply: reply)
        }
    }

    private func handleHelperProbe(_ command: String, reply: @escaping (NSDictionary) -> Void) {
        switch command {
        case "self-test":
            runHelper(arguments: ["--xpc-self-test"], maxProcesses: 1, timeout: 30) { result, extra in
                let ok = result.errorCode == nil && result.exitCode == 0
                reply(self.probeResponse(ok: ok, command: command, result: result,
                                         extra: extra, errorCode: ok ? nil : "self_test_failed"))
            }
        case "process-limit":
            runHelper(arguments: ["--xpc-process-probe"], maxProcesses: 1, timeout: 10) { result, extra in
                let ok = result.processLimitExceeded && result.errorCode == "process_limit_exceeded"
                reply(self.probeResponse(ok: ok, command: command, result: result,
                                         extra: extra, errorCode: ok ? nil : "process_limit_not_enforced"))
            }
        case "network":
            runHelper(arguments: ["--xpc-network-probe"], maxProcesses: 1, timeout: 10) { result, extra in
                let allowed = result.exitCode == 0
                let expected = self.role == .network
                let ok = result.errorCode == nil && allowed == expected
                var extra = extra
                extra["networkClient"] = allowed ? "allowed" : "refused"
                let errorCode = ok ? nil : (expected ? "network_client_unavailable" : "network_isolation_failed")
                reply(self.probeResponse(ok: ok, command: command, result: result,
                                         extra: extra, errorCode: errorCode))
            }
        case "network-external":
            guard self.role == .network else {
                reply(XPCRequest.error("invalid_role", "External network probes are only available on NetworkXPC.") as NSDictionary)
                return
            }
            runHelper(arguments: ["--xpc-network-external-probe"], maxProcesses: 1, timeout: 30) { result, extra in
                let ok = result.errorCode == nil && result.exitCode == 0
                var extra = extra
                extra["externalNetwork"] = ok ? "allowed" : "refused"
                let errorCode = ok ? nil : "external_network_unavailable"
                reply(self.probeResponse(ok: ok, command: command, result: result,
                                         extra: extra, errorCode: errorCode))
            }
        case "resource-limits":
            runResourceLimitsProbe(reply)
        default:
            reply(XPCRequest.error("invalid_request", "Unknown probe command.") as NSDictionary)
        }
    }

    // ADR 0013 remaining gate: a real PDF through the production render
    // path. The pinned precompiled pdfium rides in Contents/Frameworks of
    // this service bundle, the supervised helper loads it at run time and
    // renders page one beneath the per-job limits of lot 593.
    private func runPdfRenderProbe(_ bookmark: Data, reply: @escaping (NSDictionary) -> Void) {
        let command = "pdf-render"
        let jobDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("xpc-pdf-render-\(UUID().uuidString)")
        do {
            let document = try PowerBoxBookmark.withResolvedURL(bookmark) { url in
                try Data(contentsOf: url)
            }
            try FileManager.default.createDirectory(at: jobDirectory,
                                                    withIntermediateDirectories: true)
            let inputURL = jobDirectory.appendingPathComponent("input.pdf")
            let outputURL = jobDirectory.appendingPathComponent("page-0.bmp")
            let probeLogURL = jobDirectory.appendingPathComponent("render-probe.json")
            try document.write(to: inputURL, options: .atomic)
            let arguments = ["--apply-limits", "--cpu-seconds", "120",
                             "--memory-mib", "1024", "--fsize-mib", "128", "--",
                             "--xpc-pdf-render",
                             "--input", inputURL.path,
                             "--output", outputURL.path,
                             "--probe-json", probeLogURL.path]
            runHelper(arguments: arguments, maxProcesses: 1, timeout: 90,
                      memoryMiB: 1024) { result, _ in
                let events = self.readProbeEvents(at: probeLogURL)
                var response: [String: Any] = ["probe": command,
                                              "result": result.dictionary,
                                              "events": events,
                                              "inputBytes": document.count]
                var ok = result.errorCode == nil && result.exitCode == 0
                var bitmap: [String: Any] = [:]
                if let output = try? Data(contentsOf: outputURL), output.count >= 54 {
                    let header = [UInt8](output.prefix(54))
                    let width = Int(header[18]) | Int(header[19]) << 8
                        | Int(header[20]) << 16 | Int(header[21]) << 24
                    let height = Int(header[22]) | Int(header[23]) << 8
                        | Int(header[24]) << 16 | Int(header[25]) << 24
                    let declared = Int(header[2]) | Int(header[3]) << 8
                        | Int(header[4]) << 16 | Int(header[5]) << 24
                    bitmap = ["magic": String(bytes: output.prefix(2), encoding: .ascii) ?? "",
                              "width": width, "height": height,
                              "bytes": output.count,
                              "matchesHeader": declared == output.count]
                    ok = ok && output.prefix(2) == Data("BM".utf8) && width > 0
                        && height > 0 && declared == output.count
                } else {
                    ok = false
                }
                let nonWhite = self.probeEventInteger(events, "pdfium_render",
                                                       "non_white_pixels")
                response["bitmap"] = bitmap
                response["nonWhitePixels"] = nonWhite
                // The committed fixture draws a filled rectangle, so a real
                // render must produce real non-white pixels.
                ok = ok && nonWhite > 0
                response["ok"] = ok
                if !ok {
                    response["errorCode"] = "pdf_render_failed"
                    response["message"] = "The supervised pdfium render did not produce a valid page bitmap."
                }
                try? FileManager.default.removeItem(at: jobDirectory)
                reply(response as NSDictionary)
            }
        } catch {
            reply(XPCRequest.error("pdf_render_failed",
                "render: \(String(describing: error))") as NSDictionary)
        }
    }

    private func probeEventInteger(_ events: [String], _ name: String, _ key: String) -> Int {
        for line in events.reversed() {
            guard let data = line.data(using: .utf8),
                  let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
                  object["event"] as? String == name,
                  let value = object[key] as? Int else { continue }
            return value
        }
        return -1
    }

    // ADR 0013 item 4: the supervisor applies and measures the per-job
    // resource limits beneath App Sandbox. One supervised run proves one
    // boundary: the rlimits of the trampoline for the file size and the
    // CPU, the supervisor footprint ceiling for the memory, the wall clock
    // of the supervisor for the sleep.
    private func runResourceLimitsProbe(_ reply: @escaping (NSDictionary) -> Void) {
        let command = "resource-limits"
        let probeLogURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("xpc-resource-probe.json")
        try? FileManager.default.removeItem(at: probeLogURL)
        let measureArguments = ["--apply-limits", "--cpu-seconds", "1",
                                "--cpu-hard-seconds", "4",
                                "--memory-mib", "64",
                                "--fsize-mib", "1", "--",
                                "--xpc-resource-probe",
                                "--probe-json", probeLogURL.path,
                                "--probe-file", "--probe-cpu"]
        runHelper(arguments: measureArguments, maxProcesses: 1, timeout: 120) { resultA, _ in
            let measureEvents = self.readProbeEvents(at: probeLogURL)
            try? FileManager.default.removeItem(at: probeLogURL)
            let memoryArguments = ["--apply-limits", "--cpu-seconds", "600",
                                    "--memory-mib", "64", "--fsize-mib", "64", "--",
                                    "--xpc-resource-probe",
                                    "--probe-json", probeLogURL.path,
                                    "--probe-memory"]
            self.runHelper(arguments: memoryArguments, maxProcesses: 1, timeout: 45,
                           memoryMiB: 64) { resultB, _ in
                let memoryEvents = self.readProbeEvents(at: probeLogURL)
                try? FileManager.default.removeItem(at: probeLogURL)
                let idleArguments = ["--apply-limits", "--cpu-seconds", "600",
                                     "--memory-mib", "512", "--fsize-mib", "64", "--",
                                     "--xpc-resource-probe",
                                     "--probe-json", probeLogURL.path,
                                     "--sleep-seconds", "600"]
                self.runHelper(arguments: idleArguments, maxProcesses: 1, timeout: 6) { resultC, _ in
                    let idleEvents = self.readProbeEvents(at: probeLogURL)
                    try? FileManager.default.removeItem(at: probeLogURL)
                    let fileSize = self.probeEventFlag(measureEvents, "resource_probe_file")
                    let cpu = self.probeEventFlag(measureEvents, "resource_probe_cpu")
                    let cpuExit = resultA.exitCode == 0 && resultA.errorCode == nil
                    let memoryRlimit = self.probeEventFlag(memoryEvents, "resource_probe_memory") == "enforced"
                    let memorySupervisor = resultB.errorCode == "memory_limit_exceeded" &&
                                           resultB.memoryLimitExceeded
                    let wallClock = resultC.timedOut && resultC.errorCode == "wall_clock_exceeded"
                    let memoryEnforced = memoryRlimit || memorySupervisor
                    let ok = fileSize == "enforced" && cpu == "enforced" && cpuExit &&
                             memoryEnforced && wallClock
                    var response: [String: Any] = ["ok": ok,
                                                    "probe": command,
                                                    "fileSize": fileSize,
                                                    "cpu": cpu,
                                                    "memory": memoryEnforced ? "enforced" : "not_enforced",
                                                    "memoryMechanism": memoryRlimit ? "rlimit-as" :
                                                        (memorySupervisor ? "supervisor-footprint" : "none"),
                                                    "wallClock": wallClock ? "enforced" : "not_enforced",
                                                    "resultA": resultA.dictionary,
                                                    "resultB": resultB.dictionary,
                                                    "resultC": resultC.dictionary,
                                                    "events": measureEvents + memoryEvents + idleEvents]
                    if !ok {
                        response["errorCode"] = "resource_limits_not_enforced"
                        response["message"] = "A resource limit was not enforced beneath App Sandbox."
                    }
                    reply(response as NSDictionary)
                }
            }
        }
    }

    private func readProbeEvents(at url: URL) -> [String] {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            return ["{\"event\":\"resource_probe_missing\"}"]
        }
        return text.split(separator: "\n").map(String.init).filter { !$0.isEmpty }
    }

    private func probeEventFlag(_ events: [String], _ name: String) -> String {
        for line in events.reversed() {
            guard let data = line.data(using: .utf8),
                  let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
                  object["event"] as? String == name else { continue }
            return (object["enforced"] as? Bool) == true ? "enforced" : "not_enforced"
        }
        return "not_measured"
    }

        private func runHelper(arguments: [String], maxProcesses: Int, timeout: TimeInterval,
                           memoryMiB: Int = 0,
                           completion: @escaping (ProcessTreeSupervisor.Result, [String: Any]) -> Void) {
        do {
            let helper = try helperURL()
            let supervisor = ProcessTreeSupervisor(executable: helper.path,
                                                    arguments: arguments,
                                                    workingDirectory: FileManager.default.temporaryDirectory.path,
                                                    maxProcesses: maxProcesses,
                                                    timeoutSeconds: timeout,
                                                    memoryMiB: memoryMiB)
            stateLock.lock()
            supervisors.append(supervisor)
            stateLock.unlock()
            supervisor.start { [weak self] result in
                guard let self = self else { return }
                self.stateLock.lock()
                self.supervisors.removeAll { $0 === supervisor }
                self.stateLock.unlock()
                completion(result, [:])
            }
        } catch {
            let helperError = "\(Bundle.main.bundleURL.path): \((error as NSError).localizedDescription)"
            completion(ProcessTreeSupervisor.Result(exitCode: -1, termSignal: 0,
                                                     errorCode: "helper_unavailable",
                                                     launchError: nil,
                                                     processLimitExceeded: false, timedOut: false),
                       ["helperError": helperError])
        }
    }

    private func helperURL() throws -> URL {
        let bundle = Bundle.main.bundleURL
        let helperName = "LestangPdfEditorHelper"
        // A sandboxed XPC service can access its own embedded helper, but
        // not a sibling helper in the parent app bundle. The app target also
        // keeps its original copy for package validation and app-launched use.
        if bundle.pathExtension == "xpc" {
            return bundle.appendingPathComponent("Contents")
                .appendingPathComponent("MacOS").appendingPathComponent(helperName)
        }
        if bundle.lastPathComponent == "Contents" {
            return bundle.appendingPathComponent("MacOS").appendingPathComponent(helperName)
        }
        if bundle.lastPathComponent == "MacOS" &&
           bundle.deletingLastPathComponent().deletingLastPathComponent().pathExtension == "xpc" {
            return bundle.appendingPathComponent(helperName)
        }
        if bundle.pathExtension == "app" {
            return bundle.appendingPathComponent("Contents")
                .appendingPathComponent("MacOS").appendingPathComponent(helperName)
        }
        // Hosted XCTest bundles do not have their own helper copy. Keep the
        // test-host fallback pointed at the enclosing application.
        var cursor = bundle
        for _ in 0..<8 {
            if cursor.pathExtension == "app" {
                return cursor.appendingPathComponent("Contents")
                    .appendingPathComponent("MacOS").appendingPathComponent(helperName)
            }
            let parent = cursor.deletingLastPathComponent()
            if parent.path == cursor.path { break }
            cursor = parent
        }
        throw NSError(domain: "com.example.lestangOutils.xpc", code: 1,
                      userInfo: [NSLocalizedDescriptionKey: "Helper is not embedded in the application or XPC service bundle"])
    }

    private func probeResponse(ok: Bool, command: String, result: ProcessTreeSupervisor.Result,
                               extra: [String: Any], errorCode: String?) -> NSDictionary {
        var response: [String: Any] = ["ok": ok, "probe": command, "result": result.dictionary]
        for (key, value) in extra { response[key] = value }
        if let errorCode = errorCode {
            response["errorCode"] = errorCode
            response["message"] = "The XPC probe did not meet its expected result."
        }
        return response as NSDictionary
    }
}


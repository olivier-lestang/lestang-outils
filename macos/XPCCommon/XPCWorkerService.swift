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
        // Production jobs stay disabled until process supervision, network
        // entitlements, a real document and PowerBox are validated on macOS.
        reply(XPCRequest.error("sandbox_backend_unavailable",
            "Production worker jobs remain disabled pending macOS XPC validation.") as NSDictionary)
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


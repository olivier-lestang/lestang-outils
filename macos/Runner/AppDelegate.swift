import Cocoa
import FlutterMacOS
import Darwin

@main
class AppDelegate: FlutterAppDelegate {
  private var probeDocumentURL: URL?
  private var probeDidFinishLaunching = false
  private var probeExitScheduled = false

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    // The CI probe owns the process lifetime and exits with its result.
    if isProbeMode {
      return false
    }
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  override func applicationDidFinishLaunching(_ aNotification: Notification) {
    guard isProbeMode else {
      return
    }
    probeDidFinishLaunching = true
    scheduleProbeIfPossible()
    // LaunchServices delivers openFiles asynchronously. If no document is
    // supplied, run the other probes and fail the PowerBox step explicitly.
    DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self] in
      guard let self = self, !self.probeExitScheduled else {
        return
      }
      self.probeExitScheduled = true
      self.runProbe(documentURL: self.requestedProbeDocumentURL)
    }
  }

  /* the Finder opens a PDF: the system asks the running app,
     the path walks to the Dart door of the lot 179 */
  override func application(_ application: NSApplication, openFiles filenames: [String]) {
    if isProbeMode {
      if let filename = filenames.first {
        probeDocumentURL = URL(fileURLWithPath: filename)
      }
      scheduleProbeIfPossible()
      return
    }
    for filename in filenames {
      if let channel = MainFlutterWindow.pdfChannel {
        channel.invokeMethod("open", arguments: filename)
      } else {
        MainFlutterWindow.pendingFiles.append(filename)
      }
    }
  }

  private var isProbeMode: Bool {
    return CommandLine.arguments.contains("--xpc-integration-probe")
  }

  private var requestedProbeDocumentURL: URL? {
    if let index = CommandLine.arguments.firstIndex(of: "--xpc-document"),
       index + 1 < CommandLine.arguments.count {
      return URL(fileURLWithPath: CommandLine.arguments[index + 1])
    }
    return probeDocumentURL
  }

  private func scheduleProbeIfPossible() {
    guard probeDidFinishLaunching, !probeExitScheduled, let documentURL = requestedProbeDocumentURL else {
      return
    }
    probeExitScheduled = true
    runProbe(documentURL: documentURL)
  }

  private func runProbe(documentURL: URL?) {
    DispatchQueue.global().async {
      // LaunchServices does not forward a GUI app's stdout to the open
      // command. Keep a private probe log in the app container so the CI
      // runner can retrieve the exact physical result.
      let logURL = FileManager.default.temporaryDirectory
        .appendingPathComponent("lestang-xpc-probe.log")
      try? FileManager.default.removeItem(at: logURL)
      FileManager.default.createFile(atPath: logURL.path, contents: nil)
      if let handle = FileHandle(forWritingAtPath: logURL.path) {
        dup2(handle.fileDescriptor, STDOUT_FILENO)
        dup2(handle.fileDescriptor, STDERR_FILENO)
        try? handle.close()
      }
      let result = XPCIntegrationProbe.run(documentURL: documentURL)
      let resultURL = FileManager.default.temporaryDirectory
        .appendingPathComponent("lestang-xpc-probe.result")
      try? FileManager.default.removeItem(at: resultURL)
      try? "\(result)\n".write(to: resultURL, atomically: true, encoding: .utf8)
      exit(result)
    }
  }
}

private enum XPCIntegrationProbeError: Error {
  case failed(String)
}

private final class XPCIntegrationProbe {
  private var clients: [String: XPCWorkerClient] = [:]
  private let documentURL: URL?

  init(documentURL: URL?) {
    self.documentURL = documentURL
  }

  static func run(documentURL: URL?) -> Int32 {
    return XPCIntegrationProbe(documentURL: documentURL).execute()
  }

  private func execute() -> Int32 {
    do {
      for role in [XPCServiceRole.documents, .network] {
        let response = try call(role) { client, completion in
          client.ping(completion: completion)
        }
        try require(response["ok"] as? Bool == true &&
                    response["service"] as? String == role.serviceName,
                    "ping-\(role.rawValue)", response)
      }

      let jobCases: [(XPCServiceRole, String)] = [
        (.documents, "render"), (.network, "network")
      ]
      for (role, jobRole) in jobCases {
        let response = try call(role) { client, completion in
          client.runJob(["jobId": "lot-591-native-probe", "role": jobRole], completion: completion)
        }
        try require(response["ok"] as? Bool == false &&
                    response["errorCode"] as? String == "sandbox_backend_unavailable",
                    "fail-closed-\(role.rawValue)", response)
      }

      let invalidRole = try call(.network) { client, completion in
        client.runJob(["jobId": "lot-591-native-probe", "role": "render"], completion: completion)
      }
      try require(invalidRole["errorCode"] as? String == "invalid_role",
                  "invalid-role", invalidRole)

      let selfTest = try call(.documents) { client, completion in
        client.probe(["command": "self-test"], completion: completion)
      }
      try require(selfTest["ok"] as? Bool == true, "helper-self-test", selfTest)

      let processLimit = try call(.documents) { client, completion in
        client.probe(["command": "process-limit"], completion: completion)
      }
      let processResult = processLimit["result"] as? [String: Any]
      try require(processLimit["ok"] as? Bool == true &&
                  processResult?["processLimitExceeded"] as? Bool == true &&
                  processResult?["errorCode"] as? String == "process_limit_exceeded",
                  "process-limit", processLimit)

      let network = try call(.network) { client, completion in
        client.probe(["command": "network"], completion: completion)
      }
      try require(network["ok"] as? Bool == true &&
                  network["networkClient"] as? String == "allowed",
                  "network-allowed", network)

      let documentsNetwork = try call(.documents) { client, completion in
        client.probe(["command": "network"], completion: completion)
      }
      try require(documentsNetwork["ok"] as? Bool == true &&
                  documentsNetwork["networkClient"] as? String == "refused",
                  "network-isolation", documentsNetwork)

      guard let documentURL = documentURL else {
        throw XPCIntegrationProbeError.failed("powerbox-fixture: no document supplied")
      }
      guard documentURL.startAccessingSecurityScopedResource() else {
        throw XPCIntegrationProbeError.failed("powerbox-fixture: security scope denied")
      }
      defer { documentURL.stopAccessingSecurityScopedResource() }
      let bookmark: Data
      do {
        bookmark = try PowerBoxBookmark.createBookmarkData(for: documentURL, readOnly: true)
      } catch {
        throw XPCIntegrationProbeError.failed("powerbox-create: \(error.localizedDescription)")
      }
      let powerbox = try call(.documents) { client, completion in
        client.probe(["command": "powerbox", "bookmark": bookmark], completion: completion)
      }
      let metadata = powerbox["bookmark"] as? [String: Any]
      try require(powerbox["ok"] as? Bool == true &&
                  metadata?["size"] as? Int == 8 &&
                  metadata?["readable"] as? Bool == true,
                  "powerbox-transient", powerbox)

      print("XPC_INTEGRATION_PROBE_OK")
      return 0
    } catch let error as XPCIntegrationProbeError {
      print("XPC_INTEGRATION_PROBE_FAILED: \(error)")
      return 1
    } catch {
      print("XPC_INTEGRATION_PROBE_FAILED: \(error.localizedDescription)")
      return 1
    }
  }

  private func call(_ role: XPCServiceRole,
                    _ body: (XPCWorkerClient, @escaping (NSDictionary?, Error?) -> Void) -> Void) throws -> NSDictionary {
    let client: XPCWorkerClient
    if let existing = clients[role.rawValue] {
      client = existing
    } else {
      client = XPCWorkerClient(role: role)
      clients[role.rawValue] = client
    }
    let semaphore = DispatchSemaphore(value: 0)
    var response: NSDictionary?
    var receivedError: Error?
    body(client) { value, error in
      response = value
      receivedError = error
      semaphore.signal()
    }
    if semaphore.wait(timeout: .now() + 40) == .timedOut {
      throw XPCIntegrationProbeError.failed("\(role.rawValue) transport timeout")
    }
    if let receivedError = receivedError {
      throw XPCIntegrationProbeError.failed("\(role.rawValue): \(receivedError.localizedDescription)")
    }
    guard let response = response else {
      throw XPCIntegrationProbeError.failed("\(role.rawValue) returned no response")
    }
    return response
  }

  private func require(_ condition: Bool, _ label: String, _ response: NSDictionary? = nil) throws {
    guard condition else {
      print("XPC_PROBE_FAIL \(label) \(describe(response))")
      throw XPCIntegrationProbeError.failed(label)
    }
    print("XPC_PROBE_PASS \(label)")
  }

  private func describe(_ response: NSDictionary?) -> String {
    guard let response = response else {
      return "no-response"
    }
    let ok = response["ok"] as? Bool ?? false
    let errorCode = response["errorCode"] as? String ?? "none"
    let result = response["result"] as? [String: Any]
    let helperError = response["helperError"] as? String ?? "none"
    let message = response["message"] as? String ?? "none"
    return "ok=\(ok) errorCode=\(errorCode) result=\(result ?? [:]) helperError=\(helperError) message=\(message)"
  }
}

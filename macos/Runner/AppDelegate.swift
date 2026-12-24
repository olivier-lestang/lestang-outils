import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationDidFinishLaunching(_ notification: Notification) {
    super.applicationDidFinishLaunching(notification)
    if ProcessInfo.processInfo.arguments.contains("--macos-app-sandbox-probe") {
      runMacOSAppSandboxProbe()
    }
  }

  private func runMacOSAppSandboxProbe() {
    let helperURL = Bundle.main.bundleURL.appendingPathComponent("Contents/MacOS/LestangPdfEditorHelper")
    let temporaryDirectory = FileManager.default.temporaryDirectory
    let resultURL = temporaryDirectory.appendingPathComponent("lestang-macos-app-sandbox-probe.json")
    let logURL = temporaryDirectory.appendingPathComponent("lestang-macos-app-sandbox-probe.log")

    func writeProbeError(_ code: String) {
      let json = "{\"event\":\"macos_app_sandbox_probe\",\"ok\":false,\"error_code\":\"\(code)\"}"
      try? json.write(to: resultURL, atomically: true, encoding: .utf8)
    }

    func finishProbe() {
      if !FileManager.default.fileExists(atPath: resultURL.path) {
        writeProbeError("probe_result_missing")
      }
      NSLog("macOS App Sandbox probe result: \(resultURL.path)")
      DispatchQueue.main.async { NSApplication.shared.terminate(nil) }
    }

    try? FileManager.default.removeItem(at: resultURL)
    try? FileManager.default.removeItem(at: logURL)
    guard FileManager.default.isExecutableFile(atPath: helperURL.path) else {
      writeProbeError("helper_unavailable")
      NSLog("macOS App Sandbox probe could not find the embedded helper")
      finishProbe()
      return
    }
    guard FileManager.default.createFile(atPath: logURL.path, contents: nil),
          let logHandle = FileHandle(forWritingAtPath: logURL.path) else {
      writeProbeError("log_unavailable")
      NSLog("macOS App Sandbox probe could not create its log")
      finishProbe()
      return
    }

    let process = Process()
    process.executableURL = helperURL
    process.arguments = ["--app-sandbox-probe", "--result-json", resultURL.path]
    process.currentDirectoryURL = temporaryDirectory
    var environment = ProcessInfo.processInfo.environment
    environment["TMPDIR"] = temporaryDirectory.path
    process.environment = environment
    process.standardOutput = logHandle
    process.standardError = logHandle

    do {
      try process.run()
      let deadline = Date().addingTimeInterval(30)
      while process.isRunning && Date() < deadline {
        Thread.sleep(forTimeInterval: 0.1)
      }
      if process.isRunning {
        process.terminate()
      }
      process.waitUntilExit()
    } catch {
      writeProbeError("helper_launch_failed")
      NSLog("macOS App Sandbox probe launch failed: \(error.localizedDescription)")
    }
    try? logHandle.close()
    NSLog("macOS App Sandbox probe finished with status \(process.terminationStatus)")
    finishProbe()
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
  /* the Finder opens a PDF: the system asks the running app,
     the path walks to the Dart door of the lot 179 */
  override func application(_ application: NSApplication, openFiles filenames: [String]) {
    for filename in filenames {
      if let channel = MainFlutterWindow.pdfChannel {
        channel.invokeMethod("open", arguments: filename)
      } else {
        MainFlutterWindow.pendingFiles.append(filename)
      }
    }
  }
}

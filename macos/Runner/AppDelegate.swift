import Cocoa
import FlutterMacOS
import Darwin

private enum XPCProbeMode {
  case integration
  case pdfRender
  case imageConvert
  case powerBoxPersist
  case powerBoxPersistent
}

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
      guard let self = self, !self.probeExitScheduled, let mode = self.probeMode else {
        return
      }
      self.probeExitScheduled = true
      let documentURL = mode == .powerBoxPersist
        ? self.probeDocumentURL
        : self.requestedProbeDocumentURL
      self.runProbe(mode: mode, documentURL: documentURL)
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

  private var probeMode: XPCProbeMode? {
    let arguments = CommandLine.arguments
    if arguments.contains("--xpc-integration-probe") {
      return .integration
    }
    if arguments.contains("--xpc-pdf-render") {
      return .pdfRender
    }
    if arguments.contains("--xpc-image-convert") {
      return .imageConvert
    }
    if arguments.contains("--xpc-powerbox-persist") {
      return .powerBoxPersist
    }
    if arguments.contains("--xpc-powerbox-persistent") {
      return .powerBoxPersistent
    }
    return nil
  }

  private var isProbeMode: Bool {
    return probeMode != nil
  }

  private var requestedProbeDocumentURL: URL? {
    if let index = CommandLine.arguments.firstIndex(of: "--xpc-document"),
       index + 1 < CommandLine.arguments.count {
      return URL(fileURLWithPath: CommandLine.arguments[index + 1])
    }
    return probeDocumentURL
  }

  private func scheduleProbeIfPossible() {
    guard probeDidFinishLaunching, !probeExitScheduled, let mode = probeMode else {
      return
    }
    if mode == .powerBoxPersistent {
      probeExitScheduled = true
      runProbe(mode: mode, documentURL: nil)
      return
    }
    if mode == .powerBoxPersist {
      // Do not create a persistent bookmark from a command-line path: the
      // LaunchServices openFiles URL carries the document security scope.
      guard let documentURL = probeDocumentURL else {
        return
      }
      probeExitScheduled = true
      runProbe(mode: mode, documentURL: documentURL)
      return
    }
    guard let documentURL = requestedProbeDocumentURL else {
      return
    }
    probeExitScheduled = true
    runProbe(mode: mode, documentURL: documentURL)
  }

  private func runProbe(mode: XPCProbeMode, documentURL: URL?) {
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
      let result: Int32
      switch mode {
      case .powerBoxPersist:
        result = XPCIntegrationProbe.runPowerBoxPersist(documentURL: documentURL)
      case .powerBoxPersistent:
        result = XPCIntegrationProbe.runPowerBoxPersistent()
      case .pdfRender:
        result = XPCIntegrationProbe.runPdfRender(documentURL: documentURL)
      case .imageConvert:
        result = XPCIntegrationProbe.runImageConvert(documentURL: documentURL)
      case .integration:
        result = XPCIntegrationProbe.run(documentURL: documentURL)
      }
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

  static func runPowerBoxPersist(documentURL: URL?) -> Int32 {
    guard let documentURL = documentURL else {
      print("XPC_POWERBOX_PERSIST_FAILED: no document supplied")
      return 1
    }
    guard documentURL.startAccessingSecurityScopedResource() else {
      print("XPC_POWERBOX_PERSIST_FAILED: security scope denied")
      return 1
    }
    defer { documentURL.stopAccessingSecurityScopedResource() }
    do {
      let data = try PowerBoxBookmark.createPersistentBookmarkData(for: documentURL, readOnly: true)
      let bookmarkURL = FileManager.default.temporaryDirectory
        .appendingPathComponent("lestang-xpc-persistent.bookmark")
      try data.write(to: bookmarkURL, options: .atomic)
      guard let written = try? Data(contentsOf: bookmarkURL), written == data else {
        print("XPC_POWERBOX_PERSIST_FAILED: bookmark could not be read back")
        return 1
      }
      print("XPC_POWERBOX_PERSIST_OK \(data.count)")
      return 0
    } catch {
      print("XPC_POWERBOX_PERSIST_FAILED: \(error.localizedDescription)")
      return 1
    }
  }

  static func runPowerBoxPersistent() -> Int32 {
    return XPCIntegrationProbe(documentURL: nil).executePersistent()
  }

  static func runPdfRender(documentURL: URL?) -> Int32 {
    return XPCIntegrationProbe(documentURL: documentURL).executePdfRender()
  }

  static func runImageConvert(documentURL: URL?) -> Int32 {
    return XPCIntegrationProbe(documentURL: documentURL).executeImageConvert()
  }

  private func executeImageConvert() -> Int32 {
    do {
      guard let documentURL = documentURL else {
        throw XPCIntegrationProbeError.failed("image-convert: no document supplied")
      }
      guard documentURL.startAccessingSecurityScopedResource() else {
        throw XPCIntegrationProbeError.failed("image-convert: security scope denied")
      }
      defer { documentURL.stopAccessingSecurityScopedResource() }
      let bookmark = try PowerBoxBookmark.createBookmarkData(for: documentURL, readOnly: true)
      // Lot 606: the image role handler is activated, so the production
      // runJob protocol converts the fixture image for real: the
      // supervised helper decodes the PNG and answers the JPEG of the
      // ask beneath the job limits, the response carries the measured
      // output evidence of the run.
      let productionJob = try call(.documents) { client, completion in
        client.runJob(["jobId": "lot-606-native-probe", "role": "image",
                       "params": ["format": "jpeg"],
                       "bookmark": bookmark], completion: completion)
      }
      print("XPC_IMAGE_CONVERT_DETAIL \(String(describing: productionJob))")
      try require(productionJob["ok"] as? Bool == true &&
                  (productionJob["backend"] as? String) == "macos_app_sandbox" &&
                  (productionJob["outputBytes"] as? Int ?? 0) > 0 &&
                  (productionJob["outputImageHeader"] as? Bool == true),
                  "production-image", productionJob)
      print("XPC_IMAGE_CONVERT_OK")
      return 0
    } catch let error as XPCIntegrationProbeError {
      print("XPC_IMAGE_CONVERT_FAILED: \(error)")
      return 1
    } catch {
      print("XPC_IMAGE_CONVERT_FAILED: \(String(describing: error))")
      return 1
    }
  }

  private func executePdfRender() -> Int32 {
    do {
      guard let documentURL = documentURL else {
        throw XPCIntegrationProbeError.failed("pdf-render: no document supplied")
      }
      guard documentURL.startAccessingSecurityScopedResource() else {
        throw XPCIntegrationProbeError.failed("pdf-render: security scope denied")
      }
      defer { documentURL.stopAccessingSecurityScopedResource() }
      let bookmark = try PowerBoxBookmark.createBookmarkData(for: documentURL, readOnly: true)
      let response = try call(.documents) { client, completion in
        client.probe(["command": "pdf-render", "bookmark": bookmark], completion: completion)
      }
      // The full response rides the probe log so the measured evidence
      // (page count, pixels, bitmap header) lands in the ci-log tail.
      print("XPC_PDF_RENDER_DETAIL \(String(describing: response))")
      try require(response["ok"] as? Bool == true, "pdf-render", response)
      print("XPC_PDF_RENDER_PROBE_OK")
      // Lot 596: the render role handler is activated, so the production
      // runJob protocol renders the same document for real. The response
      // carries the measured output evidence of the supervised run.
      let productionJob = try call(.documents) { client, completion in
        client.runJob(["jobId": "lot-596-native-probe", "role": "render",
                       "bookmark": bookmark], completion: completion)
      }
      print("XPC_PRODUCTION_RENDER_DETAIL \(String(describing: productionJob))")
      try require(productionJob["ok"] as? Bool == true &&
                  (productionJob["backend"] as? String) == "macos_app_sandbox" &&
                  (productionJob["outputBytes"] as? Int ?? 0) > 0 &&
                  (productionJob["outputBitmapHeader"] as? Bool == true) &&
                  (productionJob["outputWidthPx"] as? Int ?? 0) > 0 &&
                  (productionJob["outputHeightPx"] as? Int ?? 0) > 0,
                  "production-render", productionJob)
      print("XPC_PRODUCTION_RENDER_OK")
      // Lot 597: the native channel route. The same document walks the
      // XPCWorkerChannel entry the Flutter engine registers for the Dart
      // door: the transient bookmark, the production runJob and the bitmap
      // bytes of the supervised render all answer through the channel
      // path, so the probe proves the exact route of the application.
      // Lot 598: the probe asks the bare page ( annotations false ), the
      // shape the stage tiles of the editor ask through the same door.
      // Lot 599: the probe document carries no password, the ask keeps
      // the passwordless shape of the earlier lots.
      var channelError: NSString?
      let channelResponse = XPCWorkerChannel.renderDocument(
        atPath: documentURL.path, page: 1, dpi: 150, scale: 0,
        annotations: false, crop: nil, password: nil, error: &channelError)
      print("XPC_CHANNEL_RENDER_DETAIL \(String(describing: channelResponse))")
      if channelResponse == nil {
        print("XPC_CHANNEL_RENDER_FAILED: \(channelError ?? "unknown error" as NSString)")
      }
      let channelBitmap = channelResponse?["bitmapBytes"] as? Data
      try require(channelResponse?["ok"] as? Bool == true &&
                  (channelResponse?["backend"] as? String) == "macos_app_sandbox" &&
                  (channelResponse?["outputWidthPx"] as? Int ?? 0) > 0 &&
                  (channelResponse?["outputHeightPx"] as? Int ?? 0) > 0 &&
                  (channelBitmap?.count ?? 0) > 0 &&
                  (channelResponse?["outputBytes"] as? Int ?? 0) == (channelBitmap?.count ?? -1),
                  "channel-render", channelResponse as NSDictionary?)
      print("XPC_CHANNEL_RENDER_OK")
      // Lot 609: the crop of the visible area rides the same channel
      // door ( ADR 0017 ): the probe asks a small rect of the page
      // through the entry the Dart raw road uses, the supervised job
      // clips the raster to the rect and the measured answer must
      // name the pixel size of the crop alone: 72 points at 150 dpi
      // answer 150 by 150 pixels.
      var cropError: NSString?
      let cropResponse = XPCWorkerChannel.renderDocument(
        atPath: documentURL.path, page: 1, dpi: 150,
        scale: 150.0 / 72.0, annotations: false,
        crop: [0.0, 0.0, 72.0, 72.0], password: nil, error: &cropError)
      print("XPC_CHANNEL_CROP_RENDER_DETAIL \(String(describing: cropResponse))")
      let cropBitmap = cropResponse?["bitmapBytes"] as? Data
      var cropAlphaOk = cropBitmap?.count == 90000
      if let cropBitmap = cropBitmap {
        var index = cropBitmap.startIndex + 3
        while index < cropBitmap.endIndex {
          if cropBitmap[index] != 255 {
            cropAlphaOk = false
            break
          }
          index += 4
        }
      } else {
        cropAlphaOk = false
      }
      try require(cropResponse?["ok"] as? Bool == true &&
                  (cropResponse?["outputWidthPx"] as? Int ?? 0) == 150 &&
                  (cropResponse?["outputHeightPx"] as? Int ?? 0) == 150 &&
                  (cropResponse?["outputStrideBytes"] as? Int ?? 0) == 600 &&
                  (cropResponse?["outputPixelFormat"] as? String) == "bgra8888" &&
                  (cropResponse?["outputOrientation"] as? String) == "top-down" &&
                  (cropBitmap?.count ?? -1) == 90000 &&
                  (cropResponse?["outputBytes"] as? Int ?? -1) ==
                    (cropBitmap?.count ?? -2) &&
                  cropAlphaOk,
                  "channel-crop-render", cropResponse as NSDictionary?)
      print("XPC_CHANNEL_CROP_RENDER_OK")
      // Lot 600: the native channel read route. The outline and the links
      // of the same document walk the read entry the Flutter engine
      // registers for the Dart door. The fixture carries a real outline
      // and a real link annotation, so the probe proves the structure
      // reads of the supervised job, not an empty answer. Lot 601: the
      // page text walks the same door with its page, the fixture
      // carries a real text line. Lot 602: the search walks the same
      // door with its query, the fixture carries the word twice. Lot
      // 605: the signatures walk the same door with the trusted
      // fingerprints of the ask, the fixture carries a real /Sig
      // dictionary.
      var readError: NSString?
      let outlineResponse = XPCWorkerChannel.readDocument(
        atPath: documentURL.path, kind: "outline", page: nil, query: nil,
        trusted: nil, password: nil, error: &readError)
      print("XPC_CHANNEL_READ_DETAIL \(String(describing: outlineResponse))")
      let outlineNodes = outlineResponse?["outline"] as? [[String: Any]]
      let outlineTitle = outlineNodes?.first?["title"] as? String
      try require(outlineResponse?["ok"] as? Bool == true &&
                  (outlineResponse?["kind"] as? String) == "outline" &&
                  (outlineNodes?.isEmpty ?? true) == false &&
                  (outlineTitle?.contains("chapter") ?? false),
                  "channel-read-outline", outlineResponse as NSDictionary?)
      let linksResponse = XPCWorkerChannel.readDocument(
        atPath: documentURL.path, kind: "links", page: nil, query: nil,
        trusted: nil, password: nil, error: &readError)
      print("XPC_CHANNEL_READ_LINKS_DETAIL \(String(describing: linksResponse))")
      let linksList = linksResponse?["links"] as? [[String: Any]]
      let firstLinkUrl = linksList?.first?["url"] as? String
      try require(linksResponse?["ok"] as? Bool == true &&
                  (linksResponse?["kind"] as? String) == "links" &&
                  (linksList?.isEmpty ?? true) == false &&
                  (firstLinkUrl?.contains("example.com") ?? false),
                  "channel-read-links", linksResponse as NSDictionary?)
      // Lot 601: the page text read. The fixture carries a real text
      // line, the probe proves the text string and the character rects
      // of the supervised job, never an empty answer.
      let textResponse = XPCWorkerChannel.readDocument(
        atPath: documentURL.path, kind: "text", page: 1, query: nil,
        trusted: nil, password: nil, error: &readError)
      print("XPC_CHANNEL_TEXT_DETAIL \(String(describing: textResponse))")
      let textString = textResponse?["text"] as? String
      let textRects = textResponse?["rects"] as? [[Any]]
      try require(textResponse?["ok"] as? Bool == true &&
                  (textResponse?["kind"] as? String) == "text" &&
                  (textString?.contains("Lestang") ?? false) &&
                  (textRects?.isEmpty ?? true) == false,
                  "channel-read-text", textResponse as NSDictionary?)
      print("XPC_CHANNEL_TEXT_OK")
      // Lot 602: the search read. The fixture carries the probe word on
      // two text lines, the probe proves the hits, their code unit
      // ranges and their merged rects through the supervised job,
      // never an empty answer.
      let searchResponse = XPCWorkerChannel.readDocument(
        atPath: documentURL.path, kind: "search", page: nil, query: "Lestang",
        trusted: nil, password: nil, error: &readError)
      print("XPC_CHANNEL_SEARCH_DETAIL \(String(describing: searchResponse))")
      let searchHits = searchResponse?["hits"] as? [[String: Any]]
      let searchHitOk = searchHits?.count == 2 &&
        (searchHits?.allSatisfy { hit in
          (hit["len"] as? Int) == 7 &&
          ((hit["rects"] as? [[Any]])?.isEmpty ?? true) == false
        } ?? false)
      try require(searchResponse?["ok"] as? Bool == true &&
                  (searchResponse?["kind"] as? String) == "search" &&
                  searchHitOk,
                  "channel-read-search", searchResponse as NSDictionary?)
      print("XPC_CHANNEL_SEARCH_OK")
      // Lot 603: the trust scan read. The fixture carries its Info
      // dictionary, the probe proves the title and the producer of
      // the metadata and the honest flags of the scan through the
      // supervised job, never an empty answer.
      let docinfoResponse = XPCWorkerChannel.readDocument(
        atPath: documentURL.path, kind: "docinfo", page: nil, query: nil,
        trusted: nil, password: nil, error: &readError)
      print("XPC_CHANNEL_DOCINFO_DETAIL \(String(describing: docinfoResponse))")
      let docinfoInfo = docinfoResponse?["info"] as? [String: Any]
      try require(docinfoResponse?["ok"] as? Bool == true &&
                  (docinfoResponse?["kind"] as? String) == "docinfo" &&
                  (docinfoInfo?["title"] as? String)?.contains("Lestang") == true &&
                  (docinfoInfo?["producer"] as? String) == "Lestang worker" &&
                  (docinfoInfo?["encrypted"] as? Bool) == false &&
                  (docinfoInfo?["pageCount"] as? Int) == 1,
                  "channel-read-docinfo", docinfoResponse as NSDictionary?)
      print("XPC_CHANNEL_DOCINFO_OK")
      // Lot 605: the signatures read. The fixture carries a real /Sig
      // dictionary with its CMS, the probe proves the verdict walk of
      // the supervised job with the trusted fingerprint of the ask,
      // never an empty answer.
      let signaturesResponse = XPCWorkerChannel.readDocument(
        atPath: documentURL.path, kind: "signatures", page: nil, query: nil,
        trusted: ["1db92f840b03dfe9c609a8cdbe61faa0c85731f8a27efd0670db83b383bfcbad"],
        password: nil, error: &readError)
      print("XPC_CHANNEL_SIGNATURES_DETAIL \(String(describing: signaturesResponse))")
      let signaturesList = signaturesResponse?["signatures"] as? [[String: Any]]
      let firstSignature = signaturesList?.first
      try require(signaturesResponse?["ok"] as? Bool == true &&
                  (signaturesResponse?["kind"] as? String) == "signatures" &&
                  (signaturesList?.isEmpty ?? true) == false &&
                  (firstSignature?["valid"] as? Bool) == true &&
                  (firstSignature?["reason"] as? String) == "ok" &&
                  (firstSignature?["trusted"] as? Bool) == true &&
                  ((firstSignature?["signer"] as? String)?.contains("Lestang") ?? false),
                  "channel-read-signatures", signaturesResponse as NSDictionary?)
      print("XPC_CHANNEL_SIGNATURES_OK")
      // Lot 611: the pages read. The fixture is the one page of the
      // MediaBox [0 0 612 792], the probe proves the open ask of the
      // facade through the supervised job: the page count, the size
      // of the page and the honest null crypt of the clear file,
      // never an empty answer.
      let pagesResponse = XPCWorkerChannel.readDocument(
        atPath: documentURL.path, kind: "pages", page: nil, query: nil,
        trusted: nil, password: nil, error: &readError)
      print("XPC_CHANNEL_PAGES_DETAIL \(String(describing: pagesResponse))")
      let pagesSizes = pagesResponse?["sizes"] as? [[Any]]
      let firstPageSize = pagesSizes?.first
      try require(pagesResponse?["ok"] as? Bool == true &&
                  (pagesResponse?["kind"] as? String) == "pages" &&
                  (pagesResponse?["pages"] as? Int) == 1 &&
                  pagesSizes?.count == 1 &&
                  firstPageSize?.count == 2 &&
                  (firstPageSize?[0] as? Double) == 612.0 &&
                  (firstPageSize?[1] as? Double) == 792.0 &&
                  (pagesResponse?["crypt"] as? [String: Any]) == nil,
                  "channel-read-pages", pagesResponse as NSDictionary?)
      print("XPC_CHANNEL_PAGES_OK")
      print("XPC_CHANNEL_READ_OK")
      return 0
    } catch let error as XPCIntegrationProbeError {
      print("XPC_PDF_RENDER_PROBE_FAILED: \(error)")
      return 1
    } catch {
      print("XPC_PDF_RENDER_PROBE_FAILED: \(String(describing: error))")
      return 1
    }
  }

  private func executePersistent() -> Int32 {
    do {
      let bookmarkURL = FileManager.default.temporaryDirectory
        .appendingPathComponent("lestang-xpc-persistent.bookmark")
      let bookmark = try Data(contentsOf: bookmarkURL)
      // The measured refusal: after the relaunch the app resolves the stored
      // security-scoped bookmark in-process, but DocumentsXPC cannot decode
      // the same data and answers invalidBookmark. macOS binds the embedded
      // document-scope extension to the process holding the durable claim.
      // The relaunch proof therefore resolves the persistent bookmark under
      // its explicit scope bracket, then hands DocumentsXPC a fresh transient
      // bookmark for the same document: the cross-process route the
      // integration probe already proved.
      let transient = try PowerBoxBookmark.withResolvedPersistentURL(bookmark) { url in
        try PowerBoxBookmark.createBookmarkData(for: url, readOnly: true)
      }
      let response = try call(.documents) { client, completion in
        client.probe(["command": "powerbox", "bookmark": transient], completion: completion)
      }
      let metadata = response["bookmark"] as? [String: Any]
      // The persist fixture is the 19-byte text "persistent-powerbox".
      try require(response["ok"] as? Bool == true &&
                  metadata?["readable"] as? Bool == true &&
                  metadata?["size"] as? Int == 19,
                  "powerbox-persistent", response)
      print("XPC_POWERBOX_PERSISTENT_PROBE_OK")
      return 0
    } catch let error as XPCIntegrationProbeError {
      print("XPC_POWERBOX_PERSISTENT_PROBE_FAILED: \(error)")
      return 1
    } catch {
      print("XPC_POWERBOX_PERSISTENT_PROBE_FAILED: \(String(describing: error))")
      return 1
    }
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

      // The production backend is registered (lot 595) and the render role
      // handler is activated (lot 596). The text fixture of this probe is
      // not a PDF, so the render job answers the honest render refusal of
      // the activated handler, never the empty-registry refusal. OCR keeps
      // the role_handler_unavailable refusal. The network production route
      // keeps its own gate.
      guard let documentURL = documentURL else {
        throw XPCIntegrationProbeError.failed("job-fixture: no document supplied")
      }
      guard documentURL.startAccessingSecurityScopedResource() else {
        throw XPCIntegrationProbeError.failed("job-fixture: security scope denied")
      }
      defer { documentURL.stopAccessingSecurityScopedResource() }
      let bookmark: Data
      do {
        bookmark = try PowerBoxBookmark.createBookmarkData(for: documentURL, readOnly: true)
      } catch {
        throw XPCIntegrationProbeError.failed("powerbox-create: \(error.localizedDescription)")
      }

      let documentsJob = try call(.documents) { client, completion in
        client.runJob(["jobId": "lot-596-native-probe", "role": "render",
                       "bookmark": bookmark], completion: completion)
      }
      print("XPC_PRODUCTION_JOB_DETAIL \(String(describing: documentsJob))")
      let documentsError = documentsJob["errorCode"] as? String
      try require(documentsJob["ok"] as? Bool == false &&
                  (documentsJob["backend"] as? String) == "macos_app_sandbox" &&
                  documentsError != "role_handler_unavailable" &&
                  (documentsError == "render_failed" ||
                   documentsError == "pdfium_unavailable"),
                  "production-documents-refusal", documentsJob)

      // Lot 596: only the render handler is activated; OCR keeps the
      // empty-registry refusal of the callback registry.
      let ocrJob = try call(.documents) { client, completion in
        client.runJob(["jobId": "lot-596-native-probe", "role": "ocr",
                       "bookmark": bookmark], completion: completion)
      }
      print("XPC_PRODUCTION_OCR_DETAIL \(String(describing: ocrJob))")
      try require(ocrJob["ok"] as? Bool == false &&
                  (ocrJob["errorCode"] as? String) == "role_handler_unavailable",
                  "production-ocr-refusal", ocrJob)

      let networkJob = try call(.network) { client, completion in
        client.runJob(["jobId": "lot-595-native-probe", "role": "network"], completion: completion)
      }
      try require(networkJob["ok"] as? Bool == false &&
                  networkJob["errorCode"] as? String == "sandbox_backend_unavailable",
                  "fail-closed-network", networkJob)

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

      let resourceLimits = try call(.documents) { client, completion in
        client.probe(["command": "resource-limits"], completion: completion)
      }
      // The full response rides the probe log so a refusal on the physical
      // runner leaves the measured numbers in the ci-log tail.
      print("XPC_RESOURCE_LIMITS_DETAIL \(String(describing: resourceLimits))")
      try require(resourceLimits["ok"] as? Bool == true &&
                  resourceLimits["memory"] as? String == "enforced" &&
                  resourceLimits["fileSize"] as? String == "enforced" &&
                  resourceLimits["cpu"] as? String == "enforced" &&
                  resourceLimits["wallClock"] as? String == "enforced",
                  "resource-limits", resourceLimits)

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

      if CommandLine.arguments.contains("--xpc-external-network") {
        let externalNetwork = try call(.network) { client, completion in
          client.probe(["command": "network-external"], completion: completion)
        }
        try require(externalNetwork["ok"] as? Bool == true &&
                    externalNetwork["externalNetwork"] as? String == "allowed",
                    "network-external", externalNetwork)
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
    let bookmark = response["bookmark"] as? [String: Any]
    return "ok=\(ok) errorCode=\(errorCode) result=\(result ?? [:]) helperError=\(helperError) message=\(message) bookmark=\(bookmark ?? [:])"
  }
}

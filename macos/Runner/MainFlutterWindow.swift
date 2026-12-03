import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  static var pdfChannel: FlutterMethodChannel?
  static var pendingFiles: [String] = []
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    /* the channel of the lot 179: the Apple events walk the PDF
       paths to the Dart door, the files that land before the
       engine answers wait in the list */
    MainFlutterWindow.pdfChannel = FlutterMethodChannel(
        name: "lestang/pdf", binaryMessenger: flutterViewController.engine.binaryMessenger)
    MainFlutterWindow.pdfChannel?.setMethodCallHandler { call, result in
      if call.method == "ready" {
        let files = MainFlutterWindow.pendingFiles
        MainFlutterWindow.pendingFiles = []
        result(files)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }

    super.awakeFromNib()
  }
}

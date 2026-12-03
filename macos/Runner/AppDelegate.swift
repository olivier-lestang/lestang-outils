import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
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

import Foundation

let delegate = XPCServiceDelegate(role: .network)
let listener = NSXPCListener.service()
listener.delegate = delegate
listener.resume()

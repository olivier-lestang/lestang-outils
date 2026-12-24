import Foundation

let delegate = XPCServiceDelegate(role: .documents)
let listener = NSXPCListener.service()
listener.delegate = delegate
listener.resume()

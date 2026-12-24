import Foundation

final class XPCServiceDelegate: NSObject, NSXPCListenerDelegate {
    private let role: XPCServiceRole

    init(role: XPCServiceRole) {
        self.role = role
        super.init()
    }

    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection newConnection: NSXPCConnection) -> Bool {
        newConnection.exportedInterface = NSXPCInterface(with: XPCWorkerServiceProtocol.self)
        newConnection.exportedObject = XPCWorkerService(role: role)
        newConnection.resume()
        return true
    }
}

import Foundation

enum XPCWorkerClientError: Error {
    case unavailable
    case timeout
}

private final class XPCResponseBox {
    private let lock = NSLock()
    private var finished = false

    func finish() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if finished { return false }
        finished = true
        return true
    }
}

final class XPCWorkerClient {
    private let role: XPCServiceRole
    private let connection: NSXPCConnection

    init(role: XPCServiceRole) {
        self.role = role
        connection = NSXPCConnection(serviceName: role.serviceName)
        connection.remoteObjectInterface = NSXPCInterface(with: XPCWorkerServiceProtocol.self)
        connection.resume()
    }

    deinit {
        connection.invalidate()
    }

    func ping(completion: @escaping (NSDictionary?, Error?) -> Void) {
        perform({ remote, reply in remote.ping(with: reply) }, completion: completion)
    }

    func probe(_ request: [String: Any], completion: @escaping (NSDictionary?, Error?) -> Void) {
        perform({ remote, reply in remote.probe(request as NSDictionary, reply: reply) }, completion: completion)
    }

    func runJob(_ request: [String: Any], completion: @escaping (NSDictionary?, Error?) -> Void) {
        perform({ remote, reply in remote.runJob(request as NSDictionary, reply: reply) }, completion: completion)
    }

    private func perform(_ body: (XPCWorkerServiceProtocol, @escaping (NSDictionary) -> Void) -> Void,
                         completion: @escaping (NSDictionary?, Error?) -> Void) {
        let box = XPCResponseBox()
        let proxy = connection.remoteObjectProxyWithErrorHandler { error in
            if box.finish() {
                completion(nil, error)
            }
        } as? XPCWorkerServiceProtocol
        guard let remote = proxy else {
            completion(nil, XPCWorkerClientError.unavailable)
            return
        }
        let timeout = DispatchWorkItem {
            if box.finish() {
                completion(nil, XPCWorkerClientError.timeout)
            }
        }
        body(remote) { response in
            if box.finish() {
                completion(response, nil)
            }
            // Keep the connection alive until the reply actually arrives;
            // a client released after starting the call must not cancel it.
            _ = self
        }
        DispatchQueue.global().asyncAfter(deadline: .now() + 35, execute: timeout)
    }
}

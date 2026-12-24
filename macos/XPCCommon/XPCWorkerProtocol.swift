import Foundation

@objc protocol XPCWorkerServiceProtocol: NSObjectProtocol {
    func ping(with reply: @escaping (NSDictionary) -> Void)
    func probe(_ request: NSDictionary, reply: @escaping (NSDictionary) -> Void)
    func runJob(_ request: NSDictionary, reply: @escaping (NSDictionary) -> Void)
}

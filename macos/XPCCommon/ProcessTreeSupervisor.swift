import Foundation
import Dispatch
import Darwin

final class ProcessTreeSupervisor {
    struct Result {
        let exitCode: Int
        let termSignal: Int
        let errorCode: String?
        let processLimitExceeded: Bool
        let timedOut: Bool

        var dictionary: [String: Any] {
            ["exitCode": exitCode,
             "termSignal": termSignal,
             "errorCode": errorCode.map { $0 as Any } ?? NSNull(),
             "processLimitExceeded": processLimitExceeded,
             "timedOut": timedOut]
        }
    }

    private struct Identity: Equatable {
        let pid: Int32
        let seconds: UInt64
        let microseconds: UInt64

        static func capture(_ pid: Int32) -> Identity? {
            var seconds: UInt64 = 0
            var microseconds: UInt64 = 0
            let status = withUnsafeMutablePointer(to: &seconds) { secondsPointer in
                withUnsafeMutablePointer(to: &microseconds) { microsecondsPointer in
                    LestangProcessStartTime(pid, secondsPointer, microsecondsPointer)
                }
            }
            guard status == 0 else { return nil }
            return Identity(pid: pid, seconds: seconds, microseconds: microseconds)
        }
    }

    private let executable: String
    private let arguments: [String]
    private let workingDirectory: String
    private let maxProcesses: Int
    private let timeoutSeconds: TimeInterval
    private let queue = DispatchQueue(label: "com.example.lestangOutils.xpc.supervisor")
    private var process: Process?
    private var rootPID: Int32?
    private var sources: [Int32: DispatchSourceProcess] = [:]
    private var identities: [Int32: Identity] = [:]
    private var active: Set<Int32> = []
    private var timeoutWork: DispatchWorkItem?
    private var pollWork: DispatchWorkItem?
    private var completion: ((Result) -> Void)?
    private var finished = false
    private var finishing = false
    private var failure: String?
    private var processLimitExceeded = false
    private var timedOut = false
    private var rootExitCode = -1
    private var rootSignal = 0

    init(executable: String, arguments: [String], workingDirectory: String,
         maxProcesses: Int, timeoutSeconds: TimeInterval) {
        precondition(maxProcesses >= 1)
        self.executable = executable
        self.arguments = arguments
        self.workingDirectory = workingDirectory
        self.maxProcesses = maxProcesses
        self.timeoutSeconds = timeoutSeconds
    }

    func start(completion: @escaping (Result) -> Void) {
        self.completion = completion
        queue.async { [weak self] in self?.launch() }
    }

    private func launch() {
        guard !finished else { return }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.currentDirectoryURL = URL(fileURLWithPath: workingDirectory)
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        process.terminationHandler = { [weak self] completed in
            self?.queue.async { self?.handleRootTermination(completed) }
        }
        do {
            try process.run()
        } catch {
            failure = "helper_launch_failed"
            finish()
            return
        }
        self.process = process
        let pid = process.processIdentifier
        rootPID = pid
        track(pid, isRoot: true)
        discoverChildren()
        schedulePoll()
        let timeout = DispatchWorkItem { [weak self] in
            guard let self = self, !self.finished, !self.finishing else { return }
            self.timedOut = true
            self.fail("wall_clock_exceeded")
        }
        timeoutWork = timeout
        queue.asyncAfter(deadline: .now() + timeoutSeconds, execute: timeout)
    }

    // NOTE_FORK is not guaranteed to be delivered for every child on macOS.
    // A short polling walk complements the kqueue sources so the per-job
    // process ceiling is enforced even when a fork event is missed.
    private func schedulePoll() {
        guard !finished, !finishing else { return }
        let work = DispatchWorkItem { [weak self] in
            guard let self = self, !self.finished, !self.finishing else { return }
            self.discoverChildren()
            self.schedulePoll()
        }
        pollWork = work
        queue.asyncAfter(deadline: .now() + 0.05, execute: work)
    }

    private func track(_ pid: Int32, isRoot: Bool = false) {
        guard !finished, !finishing else { return }
        if let existing = identities[pid] {
            guard let current = Identity.capture(pid) else {
                active.remove(pid)
                sources[pid]?.cancel()
                sources.removeValue(forKey: pid)
                return
            }
            if current != existing {
                fail("process_identity_changed")
            }
            return
        }
        if active.count >= maxProcesses {
            processLimitExceeded = true
            fail("process_limit_exceeded")
            return
        }
        guard let identity = Identity.capture(pid) else {
            // A root without identity is an unavailable boundary. A child
            // that already disappeared is simply not tracked anymore.
            if isRoot { fail("process_identity_unavailable") }
            return
        }
        identities[pid] = identity
        active.insert(pid)
        let source = DispatchSource.makeProcessSource(identifier: pid,
                                                       eventMask: [.fork, .exit],
                                                       queue: queue)
        sources[pid] = source
        source.setEventHandler { [weak self] in
            self?.handleProcessEvent(pid)
        }
        source.resume()
    }

    private func handleProcessEvent(_ pid: Int32) {
        guard !finished, !finishing else { return }
        if identities[pid] != nil, Identity.capture(pid) == nil {
            active.remove(pid)
            sources[pid]?.cancel()
            sources.removeValue(forKey: pid)
        } else if let identity = identities[pid], Identity.capture(pid) != identity {
            fail("process_identity_changed")
            return
        }
        discoverChildren()
    }

    private func discoverChildren() {
        guard !finished, !finishing else { return }
        for pid in Array(active) {
            if Identity.capture(pid) == nil {
                active.remove(pid)
                sources[pid]?.cancel()
                sources.removeValue(forKey: pid)
                continue
            }
            guard let children = childPIDs(of: pid) else {
                fail("process_enumeration_failed")
                return
            }
            for child in children where child != pid {
                track(child)
                if finishing { return }
            }
        }
    }

    private func childPIDs(of pid: Int32) -> [Int32]? {
        var count = 128
        for _ in 0..<5 {
            var buffer = [pid_t](repeating: 0, count: count)
            let found = buffer.withUnsafeMutableBufferPointer { pointer in
                LestangListChildPIDs(pid, pointer.baseAddress, Int32(pointer.count))
            }
            if found >= 0 {
                return Array(buffer.prefix(Int(found))).map { Int32($0) }
            }
            count *= 4
        }
        return nil
    }

    private func handleRootTermination(_ completed: Process) {
        guard !finished else { return }
        rootExitCode = Int(completed.terminationStatus)
        rootSignal = completed.terminationReason == .uncaughtSignal ? Int(completed.terminationStatus) : 0
        queue.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            self?.finishRoot()
        }
    }

    private func finishRoot() {
        guard !finished, !finishing else { return }
        discoverChildren()
        for pid in Array(active) where Identity.capture(pid) == nil {
            active.remove(pid)
            sources[pid]?.cancel()
            sources.removeValue(forKey: pid)
        }
        if !active.isEmpty {
            if failure == nil { failure = "process_tree_not_empty" }
            killTree()
            finishing = true
            queue.asyncAfter(deadline: .now() + 0.1) { [weak self] in self?.finish() }
            return
        }
        finish()
    }

    private func fail(_ code: String) {
        guard !finished, !finishing else { return }
        if failure == nil { failure = code }
        finishing = true
        killTree()
        queue.asyncAfter(deadline: .now() + 0.1) { [weak self] in self?.finish() }
    }

    private func killTree() {
        if let root = rootPID, let identity = identities[root],
           Identity.capture(root) == identity, getpgid(root) == root {
            kill(-root, SIGKILL)
        }
        for pid in active {
            if let identity = identities[pid], Identity.capture(pid) == identity {
                kill(pid, SIGKILL)
            }
        }
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        timeoutWork?.cancel()
        pollWork?.cancel()
        for source in sources.values { source.cancel() }
        sources.removeAll()
        active.removeAll()
        let result = Result(exitCode: rootExitCode,
                            termSignal: rootSignal,
                            errorCode: failure,
                            processLimitExceeded: processLimitExceeded,
                            timedOut: timedOut)
        let callback = completion
        completion = nil
        process = nil
        callback?(result)
    }
}

import Foundation
import Dispatch
import Darwin

final class ProcessTreeSupervisor {
    struct Result {
        let exitCode: Int
        let termSignal: Int
        let errorCode: String?
        let launchError: String?
        let processLimitExceeded: Bool
        let timedOut: Bool
        var memoryLimitExceeded = false

        var dictionary: [String: Any] {
            ["exitCode": exitCode,
             "termSignal": termSignal,
             "errorCode": errorCode.map { $0 as Any } ?? NSNull(),
             "launchError": launchError.map { $0 as Any } ?? NSNull(),
             "processLimitExceeded": processLimitExceeded,
             "timedOut": timedOut,
             "memoryLimitExceeded": memoryLimitExceeded]
        }
    }

    private struct Identity: Equatable {
        let pid: Int32
        let seconds: UInt64
        let microseconds: UInt64

        static func capture(_ pid: Int32) -> IdentityCapture {
            var seconds: UInt64 = 0
            var microseconds: UInt64 = 0
            errno = 0
            let status = withUnsafeMutablePointer(to: &seconds) { secondsPointer in
                withUnsafeMutablePointer(to: &microseconds) { microsecondsPointer in
                    LestangProcessStartTime(pid, secondsPointer, microsecondsPointer)
                }
            }
            if status == 0 {
                return .captured(Identity(pid: pid, seconds: seconds, microseconds: microseconds))
            }
            // ESRCH is the normal exit path. Any other error means that the
            // process boundary cannot be verified and must fail closed.
            let error = errno == 0 ? EIO : errno
            if error == ESRCH {
                return .disappeared
            }
            return .failed(error)
        }
    }

    private enum IdentityCapture {
        case captured(Identity)
        case disappeared
        case failed(Int32)
    }

    private let executable: String
    private let arguments: [String]
    private let workingDirectory: String
    private let maxProcesses: Int
    private let timeoutSeconds: TimeInterval
    private let memoryMiB: Int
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
    private var launchError: String?
    private var processLimitExceeded = false
    private var timedOut = false
    private var memoryLimitExceeded = false
    private var rootExitCode = -1
    private var rootSignal = 0

    init(executable: String, arguments: [String], workingDirectory: String,
         maxProcesses: Int, timeoutSeconds: TimeInterval, memoryMiB: Int = 0) {
        precondition(maxProcesses >= 1)
        precondition(memoryMiB >= 0)
        self.executable = executable
        self.arguments = arguments
        self.workingDirectory = workingDirectory
        self.maxProcesses = maxProcesses
        self.timeoutSeconds = timeoutSeconds
        self.memoryMiB = memoryMiB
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
            launchError = error.localizedDescription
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
            switch Identity.capture(pid) {
            case .captured(let current):
                if current != existing {
                    fail("process_identity_changed")
                }
            case .disappeared:
                removeInactive(pid)
            case .failed:
                fail("process_identity_unavailable")
            }
            return
        }
        switch Identity.capture(pid) {
        case .captured(let identity):
            if active.count >= maxProcesses {
                processLimitExceeded = true
                // The identity was just captured, so this PID is safe to
                // terminate even though it is not added to the active set.
                kill(pid, SIGKILL)
                fail("process_limit_exceeded")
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
        case .disappeared:
            // A child that already disappeared is not part of the active
            // tree. A root without an identity is an unavailable boundary.
            if isRoot {
                fail("process_identity_unavailable")
            }
        case .failed:
            // The PID came from the job's process tree, but its identity can
            // no longer be verified. Kill it before failing the job.
            kill(pid, SIGKILL)
            fail("process_identity_unavailable")
        }
    }

    private func removeInactive(_ pid: Int32) {
        active.remove(pid)
        sources[pid]?.cancel()
        sources.removeValue(forKey: pid)
    }

    private func handleProcessEvent(_ pid: Int32) {
        guard !finished, !finishing else { return }
        if let identity = identities[pid] {
            switch Identity.capture(pid) {
            case .captured(let current):
                if current != identity {
                    fail("process_identity_changed")
                    return
                }
            case .disappeared:
                removeInactive(pid)
            case .failed:
                fail("process_identity_unavailable")
                return
            }
        }
        discoverChildren()
    }

    private func discoverChildren() {
        guard !finished, !finishing else { return }
        for pid in Array(active) {
            switch Identity.capture(pid) {
            case .captured(_):
                break
            case .disappeared:
                removeInactive(pid)
                continue
            case .failed:
                fail("process_identity_unavailable")
                return
            }
            if memoryMiB > 0 {
                var footprint: UInt64 = 0
                if LestangProcessFootprint(pid, &footprint) != 0 {
                    // The pid may have exited between the identity capture
                    // and this read; only a live process fails the job here.
                    switch Identity.capture(pid) {
                    case .disappeared:
                        removeInactive(pid)
                        continue
                    default:
                        fail("process_footprint_unavailable")
                        return
                    }
                }
                if footprint > UInt64(memoryMiB) << 20 {
                    memoryLimitExceeded = true
                    fail("memory_limit_exceeded")
                    return
                }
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
            errno = 0
            let found = buffer.withUnsafeMutableBufferPointer { pointer in
                LestangListChildPIDs(pid, pointer.baseAddress, Int32(pointer.count))
            }
            if found >= 0 {
                let foundCount = Int(found)
                if foundCount > count {
                    return nil
                }
                if foundCount == count {
                    // The buffer was exactly full; retry with more room so
                    // a busy process tree cannot be silently truncated.
                    count *= 4
                    continue
                }
                return Array(buffer.prefix(foundCount)).map { Int32($0) }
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
        guard !finishing else { return }
        for pid in Array(active) {
            switch Identity.capture(pid) {
            case .captured(_):
                continue
            case .disappeared:
                removeInactive(pid)
            case .failed:
                fail("process_identity_unavailable")
                return
            }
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
        if let root = rootPID {
            if let identity = identities[root] {
                switch Identity.capture(root) {
                case .captured(let current):
                    if current == identity, getpgid(root) == root {
                        kill(-root, SIGKILL)
                    }
                case .disappeared:
                    break
                case .failed:
                    // The root was launched by this job. Do not leave an
                    // unverifiable process running when its identity cannot
                    // be checked anymore.
                    kill(root, SIGKILL)
                }
            } else {
                // Launch can fail before the root identity is stored. The
                // PID is still the process created by Process.run().
                kill(root, SIGKILL)
            }
        }
        for pid in active {
            guard let identity = identities[pid] else { continue }
            switch Identity.capture(pid) {
            case .captured(let current):
                if current == identity {
                    kill(pid, SIGKILL)
                }
            case .disappeared:
                break
            case .failed:
                // This PID was discovered as part of the job. Fail closed
                // instead of silently dropping it from the supervised tree.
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
                            launchError: launchError,
                            processLimitExceeded: processLimitExceeded,
                            timedOut: timedOut,
                            memoryLimitExceeded: memoryLimitExceeded)
        let callback = completion
        completion = nil
        process = nil
        callback?(result)
    }
}

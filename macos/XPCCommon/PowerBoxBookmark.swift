import Foundation

enum PowerBoxBookmarkError: Error {
    case invalidBookmark
    case staleBookmark
    case securityScopeDenied
    case notAReadableFile
}

enum PowerBoxBookmark {
    static func createBookmarkData(for url: URL, readOnly: Bool = true) throws -> Data {
        // A bookmark passed to another process (here: from the app to an XPC
        // service) must be created WITHOUT .withSecurityScope. The receiving
        // process extends its own sandbox when it resolves the URL.
        _ = readOnly
        return try url.bookmarkData(options: [],
                                    includingResourceValuesForKeys: nil,
                                    relativeTo: nil)
    }

    static func createPersistentBookmarkData(for url: URL,
                                              readOnly: Bool = true) throws -> Data {
        // Unlike the transient bookmark above, this form is intended to be
        // stored by the application and resolved after a relaunch. The explicit
        // security scope is required for that lifecycle. Read-only access is
        // requested when the caller does not need to write the document.
        var options: URL.BookmarkCreationOptions = [.withSecurityScope]
        if readOnly {
            options.insert(.securityScopeAllowOnlyReadAccess)
        }
        return try url.bookmarkData(options: options,
                                    includingResourceValuesForKeys: nil,
                                    relativeTo: nil)
    }

    static func withResolvedURL<T>(_ data: Data,
                                   body: (URL) throws -> T) throws -> T {
        // Defer the receiving process's sandbox extension until the explicit
        // startAccessingSecurityScopedResource call below.
        try withResolvedURL(data, options: [.withoutImplicitStartAccessing], body: body)
    }

    static func withResolvedPersistentURL<T>(_ data: Data,
                                              body: (URL) throws -> T) throws -> T {
        // A stored security-scoped bookmark is resolved with .withSecurityScope.
        // Disable implicit access so the explicit start/stop bracket below is
        // the only access claim held by this call.
        try withResolvedURL(data, options: [.withSecurityScope, .withoutImplicitStartAccessing], body: body)
    }

    private static func withResolvedURL<T>(_ data: Data,
                                            options: URL.BookmarkResolutionOptions,
                                            body: (URL) throws -> T) throws -> T {
        let url: URL
        var stale = false
        do {
            url = try URL(resolvingBookmarkData: data,
                          options: options,
                          relativeTo: nil,
                          bookmarkDataIsStale: &stale)
        } catch {
            throw PowerBoxBookmarkError.invalidBookmark
        }
        if stale {
            throw PowerBoxBookmarkError.staleBookmark
        }
        let needsExplicitAccess = options.contains(.withoutImplicitStartAccessing) ||
            options.contains(.withSecurityScope)
        var didStartAccessing = false
        if needsExplicitAccess {
            guard url.startAccessingSecurityScopedResource() else {
                throw PowerBoxBookmarkError.securityScopeDenied
            }
            didStartAccessing = true
        }
        // Balance only the explicit access bracket after the body finishes.
        defer {
            if didStartAccessing {
                url.stopAccessingSecurityScopedResource()
            }
        }
        return try body(url)
    }

    private static func inspect(url: URL) throws -> [String: Any] {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory),
              !isDirectory.boolValue else {
            throw PowerBoxBookmarkError.staleBookmark
        }
        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
        guard values.isRegularFile == true, let size = values.fileSize else {
            throw PowerBoxBookmarkError.notAReadableFile
        }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let firstByte = handle.readData(ofLength: 1)
        guard size == 0 || firstByte.count == 1 else {
            throw PowerBoxBookmarkError.notAReadableFile
        }
        return ["name": url.lastPathComponent, "size": size, "readable": true]
    }

    static func inspect(_ data: Data) throws -> [String: Any] {
        try withResolvedURL(data) { url in
            var metadata = try inspect(url: url)
            metadata["persistent"] = false
            return metadata
        }
    }

    static func inspectPersistent(_ data: Data) throws -> [String: Any] {
        try withResolvedPersistentURL(data) { url in
            var metadata = try inspect(url: url)
            metadata["persistent"] = true
            return metadata
        }
    }

}

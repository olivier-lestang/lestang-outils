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
        // service) must be created WITHOUT .withSecurityScope. A security-scoped
        // bookmark is bound to the creating process: resolving it in another
        // process fails with a invalid bookmark. Cross-process bookmarks are
        // created with empty options and the receiving process extends its own
        // sandbox when it resolves the URL. The readOnly flag only applies to
        // security-scoped bookmarks persisted across launches, so it does not
        // change the options used here.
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
        // A transient cross-process bookmark receives its security scope when
        // the receiving process resolves it. The balanced stop below releases
        // that implicit scope; persistent bookmarks use the explicit path.
        try withResolvedURL(data, options: [], body: body)
    }

    static func withResolvedPersistentURL<T>(_ data: Data,
                                              body: (URL) throws -> T) throws -> T {
        // A stored security-scoped bookmark is resolved with .withSecurityScope.
        // Keep the explicit access bracket even when the system has already
        // granted implicit access: callers must release it with stop below.
        try withResolvedURL(data, options: [.withSecurityScope], body: body)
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
        if needsExplicitAccess {
            guard url.startAccessingSecurityScopedResource() else {
                throw PowerBoxBookmarkError.securityScopeDenied
            }
            defer { url.stopAccessingSecurityScopedResource() }
        } else {
            // The default transient resolution already acquired the scope.
            defer { url.stopAccessingSecurityScopedResource() }
        }
        return try body(url)
    }

    static func inspect(_ data: Data) throws -> [String: Any] {
        try withResolvedURL(data) { url in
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
    }
}

import Foundation

enum PowerBoxBookmarkError: Error {
    case invalidBookmark
    case staleBookmark
    case securityScopeDenied
    case notAReadableFile
}

enum PowerBoxBookmark {
    static func createBookmarkData(for url: URL, readOnly: Bool = true) throws -> Data {
        let started = url.startAccessingSecurityScopedResource()
        defer {
            if started { url.stopAccessingSecurityScopedResource() }
        }
        var options: URL.BookmarkCreationOptions = [.withSecurityScope]
        if readOnly { options.insert(.securityScopeAllowOnlyReadAccess) }
        return try url.bookmarkData(options: options,
                                    includingResourceValuesForKeys: nil,
                                    relativeTo: nil)
    }

    static func withResolvedURL<T>(_ data: Data,
                                   body: (URL) throws -> T) throws -> T {
        let url: URL
        var stale = false
        do {
            url = try URL(resolvingBookmarkData: data,
                          options: [.withSecurityScope, .withoutImplicitStartAccessing],
                          relativeTo: nil,
                          bookmarkDataIsStale: &stale)
        } catch {
            throw PowerBoxBookmarkError.invalidBookmark
        }
        if stale {
            throw PowerBoxBookmarkError.staleBookmark
        }
        guard url.startAccessingSecurityScopedResource() else {
            throw PowerBoxBookmarkError.securityScopeDenied
        }
        defer { url.stopAccessingSecurityScopedResource() }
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

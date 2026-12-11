import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Shared read ownership of the ORIGINAL Otzaria installer locks.
///
/// This is not an installer or a second locking namespace. The names and order
/// match ITorahSharedContainer / OtzariaDatabaseInstaller / ZayitSearchDistribution.
/// All consumers may hold LOCK_SH together; an original LOCK_EX publisher waits.
///
/// The callback protected by this lease must use an already prepared read-only
/// database/index. Do not call an engine entry that reacquires these same locks
/// exclusively (for example the Otzaria Tantivy preparation path).
public struct TorahCorpusFileLeaseProvider: TorahCorpusLeaseProviding {
    private let waitTimeout: Duration
    private let includeLexical: Bool

    /// Waiting is cancellation-aware and bounded to ten seconds. A busy
    /// installer is reported as unavailable, never as a private-data fallback.
    public init(waitTimeout: Duration = .seconds(2), includeLexical: Bool = true) {
        self.waitTimeout = max(.zero, min(waitTimeout, .seconds(10)))
        self.includeLexical = includeLexical
    }

    public func acquireReadLease(paths: TorahCorpusPaths) async throws -> TorahCorpusReadLease {
        #if canImport(Darwin) || canImport(Glibc)
        let deadline = ContinuousClock.now.advanced(by: waitTimeout)
        while true {
            try Task.checkCancellation()
            if let state = try FileLeaseState.tryAcquire(paths: paths, includeLexical: includeLexical) {
                do {
                    try Task.checkCancellation()
                    try state.validate()
                    return TorahCorpusReadLease(paths: paths, validate: {
                        try state.validate()
                    }, release: {
                        state.release()
                    })
                } catch {
                    state.release()
                    throw error
                }
            }
            guard ContinuousClock.now < deadline else {
                throw TorahCorpusAccessError.leaseUnavailable
            }
            try await Task.sleep(for: min(.milliseconds(25), ContinuousClock.now.duration(to: deadline)))
        }
        #else
        throw TorahCorpusAccessError.leaseUnavailable
        #endif
    }
}

#if canImport(Darwin) || canImport(Glibc)
private final class FileLeaseState: @unchecked Sendable {
    private struct Identity {
        let device: dev_t
        let inode: ino_t
        init(_ value: stat) { device = value.st_dev; inode = value.st_ino }
        func matches(_ value: stat) -> Bool { device == value.st_dev && inode == value.st_ino }
    }

    private struct HeldFile {
        let name: String
        let descriptor: Int32
        let identity: Identity
    }

    private let mutex = NSLock()
    private let paths: TorahCorpusPaths
    private let rootDescriptor: Int32
    private let rootIdentity: Identity
    private let otzariaDescriptor: Int32
    private let otzariaIdentity: Identity
    private let directoryDescriptor: Int32
    private let directoryIdentity: Identity
    private var heldFiles: [HeldFile]
    private var active = true

    private init(paths: TorahCorpusPaths, rootDescriptor: Int32, rootIdentity: Identity,
                 otzariaDescriptor: Int32, otzariaIdentity: Identity,
                 directoryDescriptor: Int32, directoryIdentity: Identity, heldFiles: [HeldFile]) {
        self.paths = paths
        self.rootDescriptor = rootDescriptor
        self.rootIdentity = rootIdentity
        self.otzariaDescriptor = otzariaDescriptor
        self.otzariaIdentity = otzariaIdentity
        self.directoryDescriptor = directoryDescriptor
        self.directoryIdentity = directoryIdentity
        self.heldFiles = heldFiles
    }

    static func tryAcquire(paths: TorahCorpusPaths, includeLexical: Bool) throws -> FileLeaseState? {
        // Anchor each owned directory without following a replaceable child
        // symlink. Retain ancestor identities for the complete lease lifetime.
        guard paths.rootURL.resolvingSymlinksInPath().standardizedFileURL == paths.rootURL.standardizedFileURL else {
            throw TorahCorpusAccessError.invalidPath
        }
        let rootFD = open(paths.rootURL.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
        guard rootFD >= 0 else { throw TorahCorpusAccessError.appGroupUnavailable }
        var ownsRoot = true
        defer { if ownsRoot { close(rootFD) } }
        var rootStatus = stat()
        guard fstat(rootFD, &rootStatus) == 0 else { throw posixError() }

        let otzariaFD = openat(rootFD, paths.corpusDirectoryName, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
        guard otzariaFD >= 0 else { throw TorahCorpusAccessError.missing(paths.corpusDirectoryName) }
        var ownsOtzaria = true
        defer { if ownsOtzaria { close(otzariaFD) } }
        var otzariaStatus = stat()
        guard fstat(otzariaFD, &otzariaStatus) == 0 else { throw posixError() }

        // Creating only the original coordination namespace is allowed. No
        // database, index, profile or replacement corpus is ever created.
        if mkdirat(otzariaFD, ".locks", 0o700) != 0, errno != EEXIST {
            throw posixError()
        }
        let directory = openat(otzariaFD, ".locks", O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
        guard directory >= 0 else { throw TorahCorpusAccessError.invalidPath }
        var ownsDirectory = true
        defer { if ownsDirectory { close(directory) } }
        var directoryStatus = stat()
        guard fstat(directory, &directoryStatus) == 0 else { throw posixError() }
        let directoryIdentity = Identity(directoryStatus)

        // Migration owns the outer lock before its component locks. Sorting
        // these names alphabetically would invert the original order.
        var names = [
            "migration-\(paths.profileID)",
            "database-mutation-\(paths.profileID)",
            "zayit-search-mutation-\(paths.profileID)"
        ]
        if includeLexical { names.append("lexical-db-mutation") }

        var files: [HeldFile] = []
        var handedOff = false
        defer {
            if !handedOff {
                for file in files.reversed() {
                    _ = flock(file.descriptor, LOCK_UN)
                    close(file.descriptor)
                }
            }
        }

        for name in names {
            let descriptor = openat(directory, name + ".lock", O_CREAT | O_RDWR | O_NOFOLLOW | O_CLOEXEC, 0o600)
            guard descriptor >= 0 else { throw posixError() }
            var status = stat()
            guard fstat(descriptor, &status) == 0 else {
                let error = posixError()
                close(descriptor)
                throw error
            }
            guard status.st_mode & mode_t(S_IFMT) == mode_t(S_IFREG), status.st_nlink == 1 else {
                close(descriptor)
                throw TorahCorpusAccessError.invalidPath
            }
            guard flock(descriptor, LOCK_SH | LOCK_NB) == 0 else {
                let code = errno
                close(descriptor)
                if code == EWOULDBLOCK || code == EAGAIN { return nil }
                throw POSIXError(POSIXErrorCode(rawValue: code) ?? .EIO)
            }
            files.append(HeldFile(name: name + ".lock", descriptor: descriptor, identity: Identity(status)))
        }

        let result = FileLeaseState(paths: paths, rootDescriptor: rootFD, rootIdentity: Identity(rootStatus),
                                    otzariaDescriptor: otzariaFD, otzariaIdentity: Identity(otzariaStatus),
                                    directoryDescriptor: directory, directoryIdentity: directoryIdentity, heldFiles: files)
        handedOff = true
        ownsDirectory = false
        ownsOtzaria = false
        ownsRoot = false
        do {
            try result.validate()
            return result
        } catch {
            result.release()
            throw error
        }
    }

    func validate() throws {
        mutex.lock()
        defer { mutex.unlock() }
        guard active else { throw TorahCorpusAccessError.leaseUnavailable }

        let rootURL = paths.rootURL
        var openedRoot = stat()
        var namedRoot = stat()
        var openedOtzaria = stat()
        var namedOtzaria = stat()
        var openDirectory = stat()
        var namedDirectory = stat()
        guard rootURL.resolvingSymlinksInPath().standardizedFileURL == rootURL.standardizedFileURL,
              fstat(rootDescriptor, &openedRoot) == 0, lstat(rootURL.path, &namedRoot) == 0,
              rootIdentity.matches(openedRoot), rootIdentity.matches(namedRoot),
              namedRoot.st_mode & mode_t(S_IFMT) == mode_t(S_IFDIR),
              fstat(otzariaDescriptor, &openedOtzaria) == 0,
              fstatat(rootDescriptor, paths.corpusDirectoryName, &namedOtzaria, AT_SYMLINK_NOFOLLOW) == 0,
              otzariaIdentity.matches(openedOtzaria), otzariaIdentity.matches(namedOtzaria),
              namedOtzaria.st_mode & mode_t(S_IFMT) == mode_t(S_IFDIR),
              fstat(directoryDescriptor, &openDirectory) == 0,
              fstatat(otzariaDescriptor, ".locks", &namedDirectory, AT_SYMLINK_NOFOLLOW) == 0,
              directoryIdentity.matches(openDirectory), directoryIdentity.matches(namedDirectory),
              namedDirectory.st_mode & mode_t(S_IFMT) == mode_t(S_IFDIR) else {
            throw TorahCorpusAccessError.staleGeneration
        }
        for file in heldFiles {
            var opened = stat()
            var named = stat()
            guard fstat(file.descriptor, &opened) == 0,
                  fstatat(directoryDescriptor, file.name, &named, AT_SYMLINK_NOFOLLOW) == 0,
                  file.identity.matches(opened), file.identity.matches(named),
                  named.st_mode & mode_t(S_IFMT) == mode_t(S_IFREG),
                  named.st_nlink == 1 else {
                throw TorahCorpusAccessError.staleGeneration
            }
        }
    }

    func release() {
        mutex.lock()
        defer { mutex.unlock() }
        guard active else { return }
        active = false
        for file in heldFiles.reversed() {
            _ = flock(file.descriptor, LOCK_UN)
            close(file.descriptor)
        }
        heldFiles.removeAll()
        close(directoryDescriptor)
        close(otzariaDescriptor)
        close(rootDescriptor)
    }

    deinit { release() }

    private static func posixError() -> POSIXError {
        POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
    }
}
#endif

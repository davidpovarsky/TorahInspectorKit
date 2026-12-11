import Foundation

public enum TorahCorpusStatus: String, Codable, Sendable {
    case missing, installing, updating, incompatible, ready, corrupt
}

public enum TorahCorpusAccessError: Error, LocalizedError, Codable, Equatable, Sendable {
    case appGroupUnavailable
    case invalidPath
    case missing(String)
    case incompatible(String)
    case corrupt(String)
    case staleGeneration
    case leaseUnavailable
    case checksumUnavailable

    public var errorDescription: String? {
        switch self {
        case .appGroupUnavailable: "The shared Torah App Group is unavailable."
        case .invalidPath: "The shared corpus path or profile is invalid."
        case .missing(let item): "The shared corpus is missing \(item)."
        case .incompatible(let detail), .corrupt(let detail): detail
        case .staleGeneration: "The shared corpus changed during this read."
        case .leaseUnavailable: "The original installer could not provide a protected read lease."
        case .checksumUnavailable: "SHA-256 verification is unavailable on this platform."
        }
    }
}

/// Read-only extraction of the existing ITorahSharedContainer and
/// OtzariaProfileStorage path contract. Resolving paths never downloads,
/// creates an installation, mutates a manifest, or falls back to private data.
public struct TorahCorpusPaths: Hashable, Sendable {
    public static let appGroupIdentifier = "group.com.davidpovarsky.itorah"
    public let rootURL: URL
    public let corpusDirectoryName: String
    public let profileID: String
    public let profileVersion: Int

    public init(rootURL: URL, profileID: String = "production", profileVersion: Int = 1) throws {
        try self.init(rootURL: rootURL, corpusDirectoryName: "Otzaria", profileID: profileID, profileVersion: profileVersion)
    }

    /// Select the single directory used by the host's installer for both data and locks.
    /// The host must use the same layout and publication protocol as the original installer.
    public init(rootURL: URL, corpusDirectoryName: String, profileID: String = "production", profileVersion: Int = 1) throws {
        guard rootURL.isFileURL, rootURL.path.hasPrefix("/"), profileVersion > 0,
              Self.isValidComponent(corpusDirectoryName), Self.isValidComponent(profileID)
        else { throw TorahCorpusAccessError.invalidPath }
        self.rootURL = rootURL.resolvingSymlinksInPath().standardizedFileURL
        self.corpusDirectoryName = corpusDirectoryName
        self.profileID = profileID
        self.profileVersion = profileVersion
    }

    private static func isValidComponent(_ value: String) -> Bool {
        value != "." && value != ".." && !value.isEmpty && value.utf8.count <= 128
            && value.unicodeScalars.allSatisfy {
                (48...57).contains($0.value) || (65...90).contains($0.value)
                    || (97...122).contains($0.value) || [45, 46, 95].contains($0.value)
            }
    }

    public static func resolveAppGroup(profileID: String = "production", profileVersion: Int = 1) throws -> Self {
        #if os(iOS) || os(macOS) || os(tvOS) || os(watchOS) || os(visionOS)
        guard let root = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) else {
            throw TorahCorpusAccessError.appGroupUnavailable
        }
        return try .init(rootURL: root, profileID: profileID, profileVersion: profileVersion)
        #else
        throw TorahCorpusAccessError.appGroupUnavailable
        #endif
    }

    public var corpusRootURL: URL { rootURL.appendingPathComponent(corpusDirectoryName, isDirectory: true) }
    /// Compatibility spelling for the configured corpus root.
    public var otzariaRootURL: URL { corpusRootURL }
    public var locksURL: URL { corpusRootURL.appendingPathComponent(".locks", isDirectory: true) }
    /// Original producer's single grouped-publication fence. It lives above the
    /// profile roots because the original lexical resource is shared.
    public var corpusGenerationRecordURL: URL {
        corpusRootURL.appendingPathComponent("corpus-generation-pending.json")
    }
    public var databaseRootURL: URL {
        profileID == "production" ? corpusRootURL : profileRootURL.appendingPathComponent("database", isDirectory: true)
    }
    public var databaseURL: URL { databaseRootURL.appendingPathComponent("seforim.db") }
    public var databaseManifestURL: URL { databaseRootURL.appendingPathComponent("seforim-installation.json") }
    public var zayitRootURL: URL {
        profileID == "production" ? corpusRootURL.appendingPathComponent("Zayit", isDirectory: true)
            : profileRootURL.appendingPathComponent("zayitSearch", isDirectory: true)
    }
    public var zayitIndexURL: URL { zayitRootURL.appendingPathComponent("zayit-search-index", isDirectory: true) }
    public var zayitManifestURL: URL { zayitRootURL.appendingPathComponent("zayit-installation.json") }
    public var zayitMetadataURL: URL { zayitIndexURL.appendingPathComponent("zayit-index-metadata.json") }
    public var lexicalDatabaseURL: URL {
        corpusRootURL.appendingPathComponent("SearchResources", isDirectory: true).appendingPathComponent("lexical.db")
    }
    private var profileRootURL: URL {
        corpusRootURL.appendingPathComponent("Profiles", isDirectory: true).appendingPathComponent(profileID, isDirectory: true)
    }
}

/// Must coordinate with the ORIGINAL installer mutation locks. A consumer may
/// not provide an unrelated process-local lock and call it cross-app safety.
public protocol TorahCorpusLeaseProviding: Sendable {
    func acquireReadLease(paths: TorahCorpusPaths) async throws -> TorahCorpusReadLease
}

public final class TorahCorpusReadLease: @unchecked Sendable {
    public let paths: TorahCorpusPaths
    private let lock = NSLock()
    private var active = true
    private let validateBody: @Sendable () throws -> Void
    private let releaseBody: @Sendable () -> Void

    public init(paths: TorahCorpusPaths, validate: @escaping @Sendable () throws -> Void,
                release: @escaping @Sendable () -> Void) {
        self.paths = paths
        validateBody = validate
        releaseBody = release
    }

    public func validate() throws {
        lock.lock()
        defer { lock.unlock() }
        guard active else { throw TorahCorpusAccessError.leaseUnavailable }
        try validateBody()
    }

    public func release() {
        lock.lock()
        let shouldRelease = active
        active = false
        lock.unlock()
        if shouldRelease { releaseBody() }
    }

    deinit { release() }
}

public struct TorahCorpusGeneration: Hashable, Codable, Sendable {
    public let profileID: String
    public let profileVersion: Int
    public let databaseReleaseTag: String
    public let databaseSHA256: String
    public let databaseBytes: Int64
    public let compressedDatabaseSHA256: String
    public let indexArtifactIdentity: String
    public let indexSchemaVersion: Int
    public let indexDocuments: UInt64
    public let lexicalSHA256: String
    public let lexicalBytes: Int64

    /// A content identity, not an invented installer publication transaction.
    public var id: String {
        "\(profileID):\(profileVersion):\(databaseSHA256):\(indexArtifactIdentity)"
    }
}

public struct TorahCorpusSnapshot: Sendable {
    public let paths: TorahCorpusPaths
    public let generation: TorahCorpusGeneration
    public let attribution: [TorahSourceAttribution]
}

public struct TorahCorpusAvailability: Sendable {
    public let status: TorahCorpusStatus
    public let generation: TorahCorpusGeneration?
    public let error: TorahCorpusAccessError?

    public init(status: TorahCorpusStatus, generation: TorahCorpusGeneration?, error: TorahCorpusAccessError?) {
        self.status = status
        self.generation = generation
        self.error = error
    }
}

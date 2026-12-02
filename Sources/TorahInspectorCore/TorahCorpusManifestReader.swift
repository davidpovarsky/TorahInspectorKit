import Foundation
#if canImport(CryptoKit)
import CryptoKit
#endif

/// Validates the ORIGINAL installer manifests and opens protected read scopes.
/// The supplied index validator must use the existing Zayit engine/validator.
/// It must not reacquire the exclusive installer locks already held by the lease.
public actor TorahCorpusAccess {
    public typealias Checksum = @Sendable (URL) async throws -> String
    public typealias IndexValidator = @Sendable (TorahCorpusSnapshot) async throws -> Void

    public let paths: TorahCorpusPaths
    private let leaseProvider: any TorahCorpusLeaseProviding
    private let indexValidator: IndexValidator
    private let checksum: Checksum
    private let attribution: [TorahSourceAttribution]
    private var lastVerified: Observation?

    public init(paths: TorahCorpusPaths, leaseProvider: any TorahCorpusLeaseProviding,
                attribution: [TorahSourceAttribution], indexValidator: @escaping IndexValidator,
                checksum: @escaping Checksum = TorahCorpusAccess.sha256) {
        self.paths = paths
        self.leaseProvider = leaseProvider
        self.attribution = attribution
        self.indexValidator = indexValidator
        self.checksum = checksum
    }

    /// Keep all queries inside this scope. The snapshot is a description, not a
    /// transferable read grant. Do not retain a database/index handle afterward.
    public func withSnapshot<Value: Sendable>(
        _ operation: @Sendable (TorahCorpusSnapshot) async throws -> Value
    ) async throws -> Value {
        try Task.checkCancellation()
        let lease = try await leaseProvider.acquireReadLease(paths: paths)
        defer { lease.release() }
        guard lease.paths == paths else { throw TorahCorpusAccessError.invalidPath }
        try lease.validate()
        let observed = try observe()
        if lastVerified != observed {
            let databaseDigest = try await checksum(paths.databaseURL)
            try Task.checkCancellation()
            guard normalizedDigest(databaseDigest) == observed.generation.databaseSHA256 else {
                throw TorahCorpusAccessError.corrupt("The shared database checksum does not match its Zayit generation.")
            }
            let lexicalDigest = try await checksum(paths.lexicalDatabaseURL)
            try Task.checkCancellation()
            guard normalizedDigest(lexicalDigest) == observed.generation.lexicalSHA256 else {
                throw TorahCorpusAccessError.corrupt("The shared lexical database checksum does not match the index.")
            }
            try lease.validate()
            guard try observe() == observed else { throw TorahCorpusAccessError.staleGeneration }
            lastVerified = observed
        }
        let snapshot = TorahCorpusSnapshot(paths: paths, generation: observed.generation, attribution: attribution)
        try await indexValidator(snapshot)
        try lease.validate()
        guard try observe() == observed else { throw TorahCorpusAccessError.staleGeneration }
        try Task.checkCancellation()
        let result = try await operation(snapshot)
        try Task.checkCancellation()
        try lease.validate()
        guard try observe() == observed else { throw TorahCorpusAccessError.staleGeneration }
        return result
    }

    public func invalidateVerification() { lastVerified = nil }

    public func availability() async throws -> TorahCorpusAvailability {
        do {
            let generation = try await withSnapshot { $0.generation }
            return .init(status: hasStaging ? .updating : .ready, generation: generation, error: nil)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as TorahCorpusAccessError {
            let status: TorahCorpusStatus
            switch error {
            case .missing: status = hasStaging ? .installing : .missing
            case .appGroupUnavailable, .invalidPath, .incompatible, .leaseUnavailable, .checksumUnavailable:
                status = .incompatible
            case .staleGeneration: status = .updating
            case .corrupt: status = .corrupt
            }
            return .init(status: status, generation: nil, error: error)
        } catch {
            return .init(status: .corrupt, generation: nil, error: .corrupt("The shared corpus could not be validated."))
        }
    }

    /// Streaming verification has a fixed 1 MiB working buffer. Validated
    /// immutable files are reused only while all manifest bytes and file
    /// identities remain unchanged under the original writer locks.
    public static func sha256(_ url: URL) async throws -> String {
        #if canImport(CryptoKit)
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var hasher = SHA256()
        while true {
            try Task.checkCancellation()
            let data = try handle.read(upToCount: 1_048_576) ?? Data()
            if data.isEmpty { break }
            hasher.update(data: data)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
        #else
        throw TorahCorpusAccessError.checksumUnavailable
        #endif
    }

    private struct FileStamp: Equatable, Sendable {
        let bytes: UInt64
        let device: UInt64
        let inode: UInt64
        let modified: Date?
        let created: Date?
    }

    private struct Observation: Equatable, Sendable {
        let generation: TorahCorpusGeneration
        let metadata: [Data]
        let database: FileStamp
        let lexical: FileStamp
        let index: FileStamp
    }

    private struct DatabaseManifest: Decodable {
        let profileID: String?
        let profileVersion: Int?
        let releaseTag: String
        let databaseFileSize: Int64
        let digest: String?
    }

    private struct IndexManifest: Decodable {
        let manifestSchemaVersion: Int
        let profileID: String?
        let profileVersion: Int?
        let artifactIdentity: String
        let component: String
        let requiredDatabase: Database
        let engine: Engine
        let counts: Counts
        let stableBookIdentity: BookIdentity
        let sharedLexicalDatabase: Lexical

        struct Database: Decodable {
            let releaseTag: String
            let compressedAssetSHA256: String
            let canonicalSHA256: String
            let bytes: Int64
        }
        struct Engine: Decodable { let indexSchemaVersion: Int }
        struct Counts: Decodable { let documents: UInt64 }
        struct BookIdentity: Decodable { let field: String; let fallback: String }
        struct Lexical: Decodable { let sha256: String; let bytes: Int64 }
    }

    private struct IndexMetadata: Decodable {
        let schemaVersion: Int
        let databaseSHA256: String
        let indexDocuments: UInt64
        enum CodingKeys: String, CodingKey {
            case schemaVersion = "schema_version"
            case databaseSHA256 = "database_sha256"
            case indexDocuments = "index_documents"
        }
    }

    private func observe() throws -> Observation {
        let databaseStamp = try stamp(paths.databaseURL, directory: false)
        let lexicalStamp = try stamp(paths.lexicalDatabaseURL, directory: false)
        let indexStamp = try stamp(paths.zayitIndexURL, directory: true)
        let data = try [
            readMetadata(paths.databaseManifestURL),
            readMetadata(paths.zayitManifestURL),
            readMetadata(paths.zayitMetadataURL),
            readMetadata(paths.zayitIndexURL.appendingPathComponent("meta.json"))
        ]
        let decoder = JSONDecoder()
        let database: DatabaseManifest
        let index: IndexManifest
        let metadata: IndexMetadata
        do {
            database = try decoder.decode(DatabaseManifest.self, from: data[0])
            index = try decoder.decode(IndexManifest.self, from: data[1])
            metadata = try decoder.decode(IndexMetadata.self, from: data[2])
        } catch {
            throw TorahCorpusAccessError.corrupt("The shared corpus installation metadata is malformed.")
        }
        guard index.manifestSchemaVersion == 1, index.engine.indexSchemaVersion == 2,
              metadata.schemaVersion == 2, index.component == "zayitIndex" else {
            throw TorahCorpusAccessError.incompatible("Unsupported database/index schema.")
        }
        guard torahExact(database.profileID ?? "production", paths.profileID),
              torahExact(index.profileID ?? "production", paths.profileID),
              (database.profileVersion ?? 1) == paths.profileVersion,
              (index.profileVersion ?? 1) == paths.profileVersion else {
            throw TorahCorpusAccessError.incompatible("The database and index belong to different data profiles.")
        }
        guard database.databaseFileSize > 100, index.requiredDatabase.bytes == database.databaseFileSize,
              databaseStamp.bytes == UInt64(database.databaseFileSize),
              !database.releaseTag.isEmpty, torahExact(database.releaseTag, index.requiredDatabase.releaseTag),
              let compressed = database.digest.flatMap(normalizedDigest),
              compressed == normalizedDigest(index.requiredDatabase.compressedAssetSHA256),
              let canonical = normalizedDigest(index.requiredDatabase.canonicalSHA256),
              canonical == normalizedDigest(metadata.databaseSHA256) else {
            throw TorahCorpusAccessError.incompatible("The Zayit index was built for a different database.")
        }
        guard index.sharedLexicalDatabase.bytes > 100,
              lexicalStamp.bytes == UInt64(index.sharedLexicalDatabase.bytes),
              let lexicalDigest = normalizedDigest(index.sharedLexicalDatabase.sha256),
              index.counts.documents > 0, metadata.indexDocuments == index.counts.documents,
              !index.artifactIdentity.isEmpty, index.artifactIdentity.utf8.count <= 512,
              !index.artifactIdentity.contains("\0"),
              !index.stableBookIdentity.field.isEmpty, !index.stableBookIdentity.fallback.isEmpty else {
            throw TorahCorpusAccessError.incompatible("The index identity, lexical database or document count is incompatible.")
        }
        guard let tantivy = try? JSONSerialization.jsonObject(with: data[3]) as? [String: Any],
              let schema = tantivy["schema"] as? [Any], !schema.isEmpty,
              let segments = tantivy["segments"] as? [Any], !segments.isEmpty else {
            throw TorahCorpusAccessError.corrupt("The installed Tantivy metadata is incomplete.")
        }
        try verifySQLiteHeader(paths.databaseURL)
        try verifySQLiteHeader(paths.lexicalDatabaseURL)
        let generation = TorahCorpusGeneration(profileID: paths.profileID, profileVersion: paths.profileVersion,
            databaseReleaseTag: database.releaseTag, databaseSHA256: canonical,
            databaseBytes: database.databaseFileSize, compressedDatabaseSHA256: compressed,
            indexArtifactIdentity: index.artifactIdentity, indexSchemaVersion: index.engine.indexSchemaVersion,
            indexDocuments: metadata.indexDocuments, lexicalSHA256: lexicalDigest,
            lexicalBytes: index.sharedLexicalDatabase.bytes)
        return Observation(generation: generation, metadata: data, database: databaseStamp,
                           lexical: lexicalStamp, index: indexStamp)
    }

    private func stamp(_ url: URL, directory: Bool) throws -> FileStamp {
        let expected = url.standardizedFileURL
        guard expected.path.hasPrefix(paths.rootURL.path + "/"),
              expected == expected.resolvingSymlinksInPath().standardizedFileURL else {
            throw TorahCorpusAccessError.invalidPath
        }
        let attributes: [FileAttributeKey: Any]
        do { attributes = try FileManager.default.attributesOfItem(atPath: expected.path) }
        catch let error as NSError where error.domain == NSCocoaErrorDomain
            && [NSFileNoSuchFileError, NSFileReadNoSuchFileError].contains(error.code) {
            throw TorahCorpusAccessError.missing(url.lastPathComponent)
        }
        guard attributes[.type] as? FileAttributeType == (directory ? .typeDirectory : .typeRegular),
              let size = attributes[.size] as? NSNumber,
              let device = attributes[.systemNumber] as? NSNumber,
              let inode = attributes[.systemFileNumber] as? NSNumber else {
            throw TorahCorpusAccessError.corrupt("The shared corpus contains an invalid file.")
        }
        return .init(bytes: size.uint64Value, device: device.uint64Value, inode: inode.uint64Value,
                     modified: attributes[.modificationDate] as? Date, created: attributes[.creationDate] as? Date)
    }

    private func readMetadata(_ url: URL) throws -> Data {
        let before = try stamp(url, directory: false)
        guard before.bytes > 0, before.bytes <= 1_048_576 else {
            throw TorahCorpusAccessError.corrupt("The shared corpus metadata is empty or oversized.")
        }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        guard let data = try handle.read(upToCount: 1_048_577),
              data.count == Int(before.bytes), try stamp(url, directory: false) == before else {
            throw TorahCorpusAccessError.staleGeneration
        }
        return data
    }

    private func verifySQLiteHeader(_ url: URL) throws {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        guard try handle.read(upToCount: 16) == Data("SQLite format 3\0".utf8) else {
            throw TorahCorpusAccessError.corrupt("The shared database is not a SQLite database.")
        }
    }

    private func normalizedDigest(_ value: String) -> String? {
        let bare = value.hasPrefix("sha256:") ? String(value.dropFirst(7)) : value
        guard bare.utf8.count == 64, bare.utf8.allSatisfy({
            (48...57).contains($0) || (65...70).contains($0) || (97...102).contains($0)
        }) else { return nil }
        return bare.lowercased()
    }

    private var hasStaging: Bool {
        [paths.databaseRootURL.appendingPathComponent("seforim.db.installing"),
         paths.zayitRootURL.appendingPathComponent("zayit-search-index.installing")]
            .contains { FileManager.default.fileExists(atPath: $0.path) }
    }
}

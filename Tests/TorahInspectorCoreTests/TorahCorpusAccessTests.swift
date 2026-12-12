import Foundation
import Testing
@testable import TorahInspectorCore

@Suite("PRO02 shared corpus validation", .serialized)
struct TorahCorpusAccessTests {
    @Test func resolvesOriginalProfileLayoutWithoutCreatingPrivateCopies() throws {
        let root = URL(fileURLWithPath: "/tmp/pro02-layout-\(UUID().uuidString)", isDirectory: true)
        let canonicalRoot = root.resolvingSymlinksInPath().standardizedFileURL
        let production = try TorahCorpusPaths(rootURL: root)
        let sample = try TorahCorpusPaths(rootURL: root, profileID: "miniTest10", profileVersion: 1)
        #expect(production.databaseURL.path == canonicalRoot.path + "/Otzaria/seforim.db")
        #expect(production.zayitIndexURL.path == canonicalRoot.path + "/Otzaria/Zayit/zayit-search-index")
        #expect(sample.databaseURL.path == canonicalRoot.path + "/Otzaria/Profiles/miniTest10/database/seforim.db")
        #expect(sample.zayitIndexURL.path == canonicalRoot.path + "/Otzaria/Profiles/miniTest10/zayitSearch/zayit-search-index")
        #expect(!FileManager.default.fileExists(atPath: root.path))
        #expect(throws: TorahCorpusAccessError.invalidPath) { try TorahCorpusPaths(rootURL: root, profileID: "../other") }
        #expect(throws: TorahCorpusAccessError.invalidPath) { try TorahCorpusPaths(rootURL: URL(string: "https://example.org")!) }
    }

    @Test func hostDirectoryOwnsProductionAndProfileResources() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let production = try TorahCorpusPaths(rootURL: root, corpusDirectoryName: "Host.Library")
        let sample = try TorahCorpusPaths(rootURL: root, corpusDirectoryName: "Host.Library", profileID: "sample")
        let base = production.rootURL.path + "/Host.Library"
        #expect(production.databaseURL.path == base + "/seforim.db")
        #expect(sample.zayitIndexURL.path == base + "/Profiles/sample/zayitSearch/zayit-search-index")
        #expect(sample.lexicalDatabaseURL.path == base + "/SearchResources/lexical.db")
        #expect(sample.corpusGenerationRecordURL.path == base + "/corpus-generation-pending.json")
        #expect(sample.locksURL.path == base + "/.locks")
        #expect(sample.otzariaRootURL == sample.corpusRootURL)
        #expect(!FileManager.default.fileExists(atPath: root.path))
        for invalid in ["", ".", "..", "nested/path", "bad\0name", String(repeating: "x", count: 129)] {
            #expect(throws: TorahCorpusAccessError.invalidPath) {
                try TorahCorpusPaths(rootURL: root, corpusDirectoryName: invalid)
            }
        }
    }

    @Test func actualFileBytesAreCheckedAndLeaseIsHeldAcrossOperation() async throws {
        let fixture = try await CorpusFixture.make()
        defer { fixture.remove() }
        let leases = CorpusLeaseCounter()
        let validations = CorpusAtomicCount()
        let access = fixture.access(leases: leases, validator: { snapshot in
            #expect(leases.active == 1)
            #expect(snapshot.paths.databaseURL == fixture.paths.databaseURL)
            validations.increment()
        })
        let generation = try await access.withSnapshot { snapshot in
            #expect(leases.active == 1)
            #expect(snapshot.generation.databaseSHA256 == fixture.databaseSHA)
            #expect(snapshot.generation.lexicalSHA256 == fixture.lexicalSHA)
            return snapshot.generation
        }
        #expect(generation.profileID == "miniTest10")
        #expect(leases.active == 0)
        #expect(leases.releases == 1)
        #expect(validations.value == 1)
    }

    @Test func mismatchedProfileDigestAndIndexGenerationAreRejected() async throws {
        for mutation in [CorpusFixture.Mutation.profile, .compressedDigest, .metadataDigest, .indexSchema] {
            let fixture = try await CorpusFixture.make()
            defer { fixture.remove() }
            try fixture.mutate(mutation)
            let leases = CorpusLeaseCounter()
            let access = fixture.access(leases: leases)
            await #expect(throws: TorahCorpusAccessError.self) {
                try await access.withSnapshot { _ in true }
            }
            #expect(leases.active == 0)
            #expect(leases.releases == 1)
        }
    }

    @Test func checksumRejectsCorruptedDatabaseWithAValidSQLiteHeader() async throws {
        let fixture = try await CorpusFixture.make()
        defer { fixture.remove() }
        var data = try Data(contentsOf: fixture.paths.databaseURL)
        data[30] ^= 1
        try data.write(to: fixture.paths.databaseURL)
        let access = fixture.access()
        await #expect(throws: TorahCorpusAccessError.self) {
            try await access.withSnapshot { _ in true }
        }
    }

    @Test func missingAndOversizedManifestsFailClosed() async throws {
        let fixture = try await CorpusFixture.make()
        defer { fixture.remove() }
        let access = fixture.access()
        try FileManager.default.removeItem(at: fixture.paths.databaseManifestURL)
        let missing = try await access.availability()
        #expect(missing.status == .missing)
        try Data(repeating: 65, count: 1_048_577).write(to: fixture.paths.databaseManifestURL)
        let oversized = try await access.availability()
        #expect(oversized.status == .corrupt)
    }

    @Test func symlinkCannotRedirectCorpusReadOutsideSharedRoot() async throws {
        let fixture = try await CorpusFixture.make()
        defer { fixture.remove() }
        let other = fixture.root.appendingPathComponent("unrelated.db")
        try Data(contentsOf: fixture.paths.databaseURL).write(to: other)
        try FileManager.default.removeItem(at: fixture.paths.databaseURL)
        try FileManager.default.createSymbolicLink(at: fixture.paths.databaseURL, withDestinationURL: other)
        let access = fixture.access()
        await #expect(throws: TorahCorpusAccessError.invalidPath) {
            try await access.withSnapshot { _ in true }
        }
    }

    @Test func lateManifestChangeNeverPublishesTheOldResult() async throws {
        let fixture = try await CorpusFixture.make()
        defer { fixture.remove() }
        let leases = CorpusLeaseCounter()
        let access = fixture.access(leases: leases)
        await #expect(throws: TorahCorpusAccessError.self) {
            try await access.withSnapshot { _ in
                try fixture.mutate(.metadataDigest)
                return "must not publish"
            }
        }
        #expect(leases.active == 0)
        #expect(leases.releases == 1)
    }

    @Test func cancellationReleasesLeaseAndRejectsPublication() async throws {
        let fixture = try await CorpusFixture.make()
        defer { fixture.remove() }
        let leases = CorpusLeaseCounter()
        let access = fixture.access(leases: leases)
        let request = Task {
            try await access.withSnapshot { _ in
                withUnsafeCurrentTask { $0?.cancel() }
                return "must not publish"
            }
        }
        await #expect(throws: CancellationError.self) { try await request.value }
        #expect(leases.active == 0)
    }

    @Test func absentOriginalLeaseCannotBeSubstitutedWithPrivateFallback() async throws {
        let fixture = try await CorpusFixture.make()
        defer { fixture.remove() }
        let calls = CorpusAtomicCount()
        let access = TorahCorpusAccess(paths: fixture.paths, leaseProvider: MissingCorpusLease(),
            attribution: [], indexValidator: { _ in calls.increment() })
        await #expect(throws: TorahCorpusAccessError.leaseUnavailable) {
            try await access.withSnapshot { _ in true }
        }
        #expect(calls.value == 0)
    }
}

/// Synthetic manifest fixtures exercise validation boundaries only. They are not
/// real corpus, SQLite schema, Zayit engine, signed-app or iPad acceptance.
private struct CorpusFixture: Sendable {
    let root: URL
    let paths: TorahCorpusPaths
    let databaseSHA: String
    let lexicalSHA: String

    static func make() async throws -> Self {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("TorahCorpusTests-\(UUID().uuidString)", isDirectory: true)
        let paths = try TorahCorpusPaths(rootURL: root, profileID: "miniTest10")
        try FileManager.default.createDirectory(at: paths.databaseRootURL, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: paths.zayitIndexURL, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: paths.lexicalDatabaseURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        var database = Data("SQLite format 3\0".utf8)
        database.append(Data(repeating: 1, count: 240))
        var lexical = Data("SQLite format 3\0".utf8)
        lexical.append(Data(repeating: 2, count: 240))
        try database.write(to: paths.databaseURL)
        try lexical.write(to: paths.lexicalDatabaseURL)
        let databaseSHA = try await TorahCorpusAccess.sha256(paths.databaseURL)
        let lexicalSHA = try await TorahCorpusAccess.sha256(paths.lexicalDatabaseURL)
        let compressed = String(repeating: "a", count: 64)
        let db: [String: Any] = ["profileID": "miniTest10", "profileVersion": 1,
            "releaseTag": "fixture-release", "databaseFileSize": 256, "digest": "sha256:" + compressed]
        let index: [String: Any] = ["manifestSchemaVersion": 1, "profileID": "miniTest10", "profileVersion": 1,
            "artifactIdentity": "fixture-index-1", "component": "zayitIndex",
            "requiredDatabase": ["releaseTag": "fixture-release", "compressedAssetSHA256": compressed,
                                 "canonicalSHA256": databaseSHA, "bytes": 256],
            "engine": ["indexSchemaVersion": 2], "counts": ["documents": 3],
            "stableBookIdentity": ["field": "stable_book_key", "fallback": "book_id"],
            "sharedLexicalDatabase": ["sha256": lexicalSHA, "bytes": 256]]
        try JSONSerialization.data(withJSONObject: db, options: [.sortedKeys]).write(to: paths.databaseManifestURL)
        try JSONSerialization.data(withJSONObject: index, options: [.sortedKeys]).write(to: paths.zayitManifestURL)
        try JSONSerialization.data(withJSONObject: ["schema_version": 2, "database_sha256": databaseSHA,
                                                    "index_documents": 3]).write(to: paths.zayitMetadataURL)
        try JSONSerialization.data(withJSONObject: ["schema": [["name": "text"]], "segments": [["segment_id": "fixture"]]])
            .write(to: paths.zayitIndexURL.appendingPathComponent("meta.json"))
        return .init(root: root, paths: paths, databaseSHA: databaseSHA, lexicalSHA: lexicalSHA)
    }

    func access(leases: CorpusLeaseCounter = CorpusLeaseCounter(),
                validator: @escaping TorahCorpusAccess.IndexValidator = { _ in }) -> TorahCorpusAccess {
        .init(paths: paths, leaseProvider: leases, attribution: [.init(title: "Synthetic fixture")], indexValidator: validator)
    }

    enum Mutation: Equatable { case profile, compressedDigest, metadataDigest, indexSchema }

    func mutate(_ mutation: Mutation) throws {
        let url = mutation == .metadataDigest ? paths.zayitMetadataURL : paths.zayitManifestURL
        var object = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        switch mutation {
        case .profile: object["profileID"] = "another-profile"
        case .compressedDigest:
            var required = try #require(object["requiredDatabase"] as? [String: Any])
            required["compressedAssetSHA256"] = String(repeating: "b", count: 64)
            object["requiredDatabase"] = required
        case .metadataDigest: object["database_sha256"] = String(repeating: "c", count: 64)
        case .indexSchema: object["engine"] = ["indexSchemaVersion": 99]
        }
        try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]).write(to: url)
    }

    func remove() { try? FileManager.default.removeItem(at: root) }
}

private final class CorpusAtomicCount: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0
    var value: Int { lock.lock(); defer { lock.unlock() }; return count }
    func increment() { lock.lock(); count += 1; lock.unlock() }
}

private final class CorpusLeaseCounter: TorahCorpusLeaseProviding, @unchecked Sendable {
    private let lock = NSLock()
    private var activeCount = 0
    private var releaseCount = 0
    var active: Int { lock.lock(); defer { lock.unlock() }; return activeCount }
    var releases: Int { lock.lock(); defer { lock.unlock() }; return releaseCount }
    private func acquired() { lock.lock(); activeCount += 1; lock.unlock() }
    private func released() { lock.lock(); activeCount -= 1; releaseCount += 1; lock.unlock() }
    func acquireReadLease(paths: TorahCorpusPaths) async throws -> TorahCorpusReadLease {
        try Task.checkCancellation()
        acquired()
        return .init(paths: paths, validate: {}, release: { [self] in released() })
    }
}

@Suite("PRO02 grouped producer admission", .serialized)
struct TorahCorpusGroupedPublicationTests {
    @Test func publishingFencePrecedesPayloadOpenAndAlwaysReleasesLease() async throws {
        let fixture = try await CorpusFixture.make()
        defer { fixture.remove() }
        _ = try fixture.writePublication(phase: "publishing")
        try FileManager.default.removeItem(at: fixture.paths.databaseURL)
        let leases = CorpusLeaseCounter()
        let calls = CorpusAtomicCount()
        let access = fixture.access(leases: leases, validator: { _ in calls.increment() })
        await #expect(throws: TorahCorpusAccessError.staleGeneration) {
            try await access.withSnapshot { _ in true }
        }
        #expect(calls.value == 0)
        #expect(leases.active == 0 && leases.releases == 1)
        let availability = try await access.availability()
        #expect(availability.status == .updating)
        let contended = TorahCorpusAccess(paths: fixture.paths, leaseProvider: MissingCorpusLease(),
            attribution: [], indexValidator: { _ in calls.increment() })
        let pending = try await contended.availability()
        #expect(pending.status == .updating && pending.generation == nil)
        #expect(pending.error == .leaseUnavailable)
        await #expect(throws: TorahCorpusAccessError.leaseUnavailable) {
            try await contended.withSnapshot { _ in true }
        }
        #expect(calls.value == 0)
        try FileManager.default.removeItem(at: fixture.paths.corpusGenerationRecordURL)
        let unavailable = try await contended.availability()
        #expect(unavailable.status == .incompatible && unavailable.generation == nil)
    }

    @Test func committedGroupBindsSourceAssetArchiveAndCanonicalDigestsSeparately() async throws {
        let fixture = try await CorpusFixture.make()
        defer { fixture.remove() }
        var record = try fixture.writePublication(phase: "committed")
        let access = fixture.access()
        let generation = try await access.withSnapshot { $0.generation }
        #expect(generation.databaseSHA256 == fixture.databaseSHA)
        record["archiveSHA256"] = String(repeating: "a", count: 64) // source-asset digest is not archive digest
        try JSONSerialization.data(withJSONObject: record).write(to: fixture.paths.corpusGenerationRecordURL)
        await #expect(throws: TorahCorpusAccessError.self) {
            try await access.withSnapshot { _ in true }
        }
    }

    @Test func retainedManifestAndCanonicalReplacementCannotInheritCommit() async throws {
        for replacePayload in [false, true] {
            let fixture = try await CorpusFixture.make()
            defer { fixture.remove() }
            let record = try fixture.writePublication(phase: "committed")
            let access = fixture.access()
            _ = try await access.withSnapshot { $0.generation }
            if replacePayload {
                let data = try Data(contentsOf: fixture.paths.databaseURL)
                try data.write(to: fixture.paths.databaseURL, options: .atomic) // same bytes, different original object
            } else {
                let member = try #require(record["database"] as? [String: Any])
                let name = try #require(member["stagedMetadataName"] as? String)
                let retained = fixture.paths.databaseRootURL.appendingPathComponent(name)
                try Data("changed identity".utf8).write(to: retained)
            }
            await #expect(throws: TorahCorpusAccessError.self) {
                try await access.withSnapshot { _ in true }
            }
        }
    }

    @Test func unknownPhaseAndLatePublicationRejectResultWithoutRetainingRuntimeLease() async throws {
        let fixture = try await CorpusFixture.make()
        defer { fixture.remove() }
        _ = try fixture.writePublication(phase: "unknown")
        let leases = CorpusLeaseCounter()
        let access = fixture.access(leases: leases)
        await #expect(throws: TorahCorpusAccessError.self) {
            try await access.withSnapshot { _ in true }
        }
        try FileManager.default.removeItem(at: fixture.paths.corpusGenerationRecordURL)
        // A prepared owner caches only metadata; no lease is retained between operations.
        _ = try await access.withSnapshot { $0.generation }
        #expect(leases.active == 0)
        await #expect(throws: TorahCorpusAccessError.staleGeneration) {
            try await access.withSnapshot { _ in
                _ = try fixture.writePublication(phase: "publishing")
                return "stale payload"
            }
        }
        #expect(leases.active == 0)
    }
}

private extension CorpusFixture {
    /// Mirrors the original producer's wire record with actual local inode
    /// witnesses. This does not run a producer or prove process/device recovery.
    func writePublication(phase: String) throws -> [String: Any] {
        let transaction = UUID().uuidString
        var databaseManifest = try #require(
            JSONSerialization.jsonObject(with: Data(contentsOf: paths.databaseManifestURL)) as? [String: Any]
        )
        databaseManifest["multipart"] = ["digest": "sha256:" + String(repeating: "b", count: 64)]
        try JSONSerialization.data(withJSONObject: databaseManifest, options: [.sortedKeys])
            .write(to: paths.databaseManifestURL)
        func identity(_ url: URL) throws -> [String: Any] {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            let type = try #require(attributes[.type] as? FileAttributeType)
            return [
                "device": try #require(attributes[.systemNumber] as? NSNumber),
                "inode": try #require(attributes[.systemFileNumber] as? NSNumber),
                "size": try #require(attributes[.size] as? NSNumber),
                "type": type.rawValue
            ]
        }
        func member(_ payload: URL, _ manifest: URL, kind: String) throws -> [String: Any] {
            let suffix = "\(ProcessInfo.processInfo.processIdentifier)-\(UUID().uuidString)"
            let retained = manifest.appendingPathExtension("migrating.\(suffix)")
            try Data(contentsOf: manifest).write(to: retained)
            return [
                "version": 1, "kind": kind, "profileID": paths.profileID, "transactionID": transaction,
                "destinationPayloadName": payload.lastPathComponent,
                "destinationMetadataName": manifest.lastPathComponent,
                "stagedPayloadName": payload.lastPathComponent + ".migrating." + suffix,
                "stagedMetadataName": retained.lastPathComponent,
                "incomingPayload": try identity(payload), "incomingMetadata": try identity(retained)
            ]
        }
        let record: [String: Any] = [
            "schemaVersion": 1, "transactionID": transaction, "profileID": paths.profileID,
            "profileVersion": paths.profileVersion, "phase": phase,
            "sourceAssetSHA256": String(repeating: "a", count: 64),
            "archiveSHA256": String(repeating: "b", count: 64), "databaseSHA256": databaseSHA,
            "database": try member(paths.databaseURL, paths.databaseManifestURL, kind: "database"),
            "zayit": try member(paths.zayitIndexURL, paths.zayitManifestURL, kind: "zayitInstallation")
        ]
        try JSONSerialization.data(withJSONObject: record, options: [.sortedKeys])
            .write(to: paths.corpusGenerationRecordURL, options: .atomic)
        return record
    }
}

private struct MissingCorpusLease: TorahCorpusLeaseProviding {
    func acquireReadLease(paths: TorahCorpusPaths) async throws -> TorahCorpusReadLease {
        throw TorahCorpusAccessError.leaseUnavailable
    }
}

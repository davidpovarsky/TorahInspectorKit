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

private struct MissingCorpusLease: TorahCorpusLeaseProviding {
    func acquireReadLease(paths: TorahCorpusPaths) async throws -> TorahCorpusReadLease {
        throw TorahCorpusAccessError.leaseUnavailable
    }
}

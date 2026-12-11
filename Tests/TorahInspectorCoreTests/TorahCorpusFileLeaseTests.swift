import Foundation
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import TorahInspectorCore

#if os(macOS) || os(Linux)
final class TorahCorpusFileLeaseTests: XCTestCase, @unchecked Sendable {
    private func fixture() throws -> TorahCorpusPaths {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("torah-file-lease-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root.appendingPathComponent("Otzaria"), withIntermediateDirectories: true)
        return try TorahCorpusPaths(rootURL: root)
    }

    private func probe(_ paths: TorahCorpusPaths, mode: String, name: String = "database-mutation-production") throws -> (Int32, String) {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
        process.arguments = ["-c", """
        import fcntl, os, sys
        fd = os.open(sys.argv[1], os.O_RDWR | os.O_CREAT, 0o600)
        try:
            fcntl.flock(fd, (fcntl.LOCK_SH if sys.argv[2] == 'read' else fcntl.LOCK_EX) | fcntl.LOCK_NB)
            print('ACQUIRED')
        except BlockingIOError:
            print('BUSY')
            sys.exit(73)
        finally:
            os.close(fd)
        """, paths.locksURL.appendingPathComponent(name + ".lock").path, mode]
        process.standardOutput = output
        process.standardError = output
        try process.run()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines))
    }

    func testIndependentProcessReaderSharesLeaseButOriginalWriterCannotPublish() async throws {
        let paths = try fixture()
        defer { try? FileManager.default.removeItem(at: paths.rootURL) }
        let provider = TorahCorpusFileLeaseProvider(waitTimeout: .zero)
        let first = try await provider.acquireReadLease(paths: paths)
        defer { first.release() }
        let second = try await provider.acquireReadLease(paths: paths)
        defer { second.release() }
        XCTAssertEqual(try probe(paths, mode: "read").0, 0)
        XCTAssertEqual(try probe(paths, mode: "write").0, 73)
        first.release()
        XCTAssertEqual(try probe(paths, mode: "write").0, 73)
        try second.validate()
        second.release()
        XCTAssertEqual(try probe(paths, mode: "write").0, 0)
        // Releasing twice cannot close an unrelated subsequently reused fd.
        second.release()
        XCTAssertThrowsError(try second.validate()) { error in
            XCTAssertEqual(error as? TorahCorpusAccessError, .leaseUnavailable)
        }
    }

    func testHostDirectoryOwnsLeaseAndReplacementInvalidatesIt() async throws {
        let original = try fixture()
        defer { try? FileManager.default.removeItem(at: original.rootURL) }
        let paths = try TorahCorpusPaths(rootURL: original.rootURL, corpusDirectoryName: "HostLibrary")
        try FileManager.default.createDirectory(at: paths.corpusRootURL, withIntermediateDirectories: false)
        let lease = try await TorahCorpusFileLeaseProvider(waitTimeout: .zero).acquireReadLease(paths: paths)
        defer { lease.release() }
        XCTAssertEqual(try probe(paths, mode: "write").0, 73)
        XCTAssertFalse(FileManager.default.fileExists(atPath: original.locksURL.path))
        try lease.validate()

        let displaced = paths.rootURL.appendingPathComponent("PreviousLibrary")
        try FileManager.default.moveItem(at: paths.corpusRootURL, to: displaced)
        try FileManager.default.createDirectory(at: paths.corpusRootURL, withIntermediateDirectories: false)
        XCTAssertThrowsError(try lease.validate()) { error in
            XCTAssertEqual(error as? TorahCorpusAccessError, .staleGeneration)
        }
    }

    func testEveryOriginalMutationLockIsProtected() async throws {
        let paths = try fixture()
        defer { try? FileManager.default.removeItem(at: paths.rootURL) }
        let lease = try await TorahCorpusFileLeaseProvider(waitTimeout: .zero).acquireReadLease(paths: paths)
        defer { lease.release() }
        for name in ["migration-production", "database-mutation-production", "zayit-search-mutation-production", "lexical-db-mutation"] {
            XCTAssertEqual(try probe(paths, mode: "write", name: name).0, 73, name)
        }
    }

    func testReplacedLockInodeInvalidatesLease() async throws {
        let paths = try fixture()
        defer { try? FileManager.default.removeItem(at: paths.rootURL) }
        let lease = try await TorahCorpusFileLeaseProvider(waitTimeout: .zero).acquireReadLease(paths: paths)
        defer { lease.release() }
        let lock = paths.locksURL.appendingPathComponent("database-mutation-production.lock")
        try FileManager.default.removeItem(at: lock)
        try Data().write(to: lock)
        XCTAssertThrowsError(try lease.validate()) { error in
            XCTAssertEqual(error as? TorahCorpusAccessError, .staleGeneration)
        }
    }

    func testReplacedAncestorSymlinkInvalidatesOriginalLease() async throws {
        let paths = try fixture()
        defer { try? FileManager.default.removeItem(at: paths.rootURL) }
        let lease = try await TorahCorpusFileLeaseProvider(waitTimeout: .zero).acquireReadLease(paths: paths)
        defer { lease.release() }
        let displaced = paths.rootURL.appendingPathComponent("OldOtzaria")
        try FileManager.default.moveItem(at: paths.otzariaRootURL, to: displaced)
        try FileManager.default.createSymbolicLink(at: paths.otzariaRootURL, withDestinationURL: displaced)
        XCTAssertThrowsError(try lease.validate()) { error in
            XCTAssertEqual(error as? TorahCorpusAccessError, .staleGeneration)
        }
    }

    func testSymlinkedLockDirectoryIsRejectedWithoutFollowingIt() async throws {
        let paths = try fixture()
        defer { try? FileManager.default.removeItem(at: paths.rootURL) }
        let outside = paths.rootURL.appendingPathComponent("outside")
        try FileManager.default.createDirectory(at: outside, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: paths.locksURL, withDestinationURL: outside)
        do {
            _ = try await TorahCorpusFileLeaseProvider(waitTimeout: .zero).acquireReadLease(paths: paths)
            XCTFail("An aliased lock namespace must never establish ownership.")
        } catch {}
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: outside.path), [])
    }

    func testMissingCorpusDoesNotCreateAReplacement() async throws {
        let paths = try fixture()
        defer { try? FileManager.default.removeItem(at: paths.rootURL) }
        try FileManager.default.removeItem(at: paths.otzariaRootURL)
        do {
            _ = try await TorahCorpusFileLeaseProvider(waitTimeout: .zero).acquireReadLease(paths: paths)
            XCTFail("No shared installation must remain unavailable.")
        } catch {
            XCTAssertEqual(error as? TorahCorpusAccessError, .missing("Otzaria"))
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: paths.otzariaRootURL.path))
    }


    func testBusyWriterTimesOutAndCancelledWaitReleasesPartialLocks() async throws {
        let paths = try fixture()
        defer { try? FileManager.default.removeItem(at: paths.rootURL) }
        let setup = try await TorahCorpusFileLeaseProvider(waitTimeout: .zero).acquireReadLease(paths: paths)
        setup.release()
        let writer = open(paths.locksURL.appendingPathComponent("database-mutation-production.lock").path, O_RDWR)
        XCTAssertGreaterThanOrEqual(writer, 0)
        guard writer >= 0 else { return }
        defer { _ = flock(writer, LOCK_UN); close(writer) }
        XCTAssertEqual(flock(writer, LOCK_EX | LOCK_NB), 0)
        do {
            _ = try await TorahCorpusFileLeaseProvider(waitTimeout: .milliseconds(60)).acquireReadLease(paths: paths)
            XCTFail("Read acquired while original writer owns the database.")
        } catch {
            XCTAssertEqual(error as? TorahCorpusAccessError, .leaseUnavailable)
        }
        XCTAssertEqual(try probe(paths, mode: "write", name: "migration-production").0, 0,
                       "An unsuccessful multi-lock acquisition leaked the outer migration lock.")
        let waiting = Task {
            try await TorahCorpusFileLeaseProvider(waitTimeout: .seconds(2)).acquireReadLease(paths: paths)
        }
        try await Task.sleep(for: .milliseconds(40))
        waiting.cancel()
        do {
            let lease = try await waiting.value
            lease.release()
            XCTFail("Cancelled waiter acquired a lease.")
        } catch is CancellationError {}
        catch { XCTFail("Unexpected error: \(error)") }
        XCTAssertEqual(try probe(paths, mode: "write", name: "migration-production").0, 0)
    }

    func testCancelledRequestNeverAcquiresOwnership() async throws {
        let paths = try fixture()
        defer { try? FileManager.default.removeItem(at: paths.rootURL) }
        let task = Task {
            // An explicitly cancelled task must be rejected even when no writer
            // currently blocks it, rather than returning a new live lease.
            withUnsafeCurrentTask { $0?.cancel() }
            return try await TorahCorpusFileLeaseProvider().acquireReadLease(paths: paths)
        }
        do {
            let lease = try await task.value
            lease.release()
            XCTFail("Cancelled request acquired ownership.")
        } catch is CancellationError {}
        catch { XCTFail("Unexpected error: \(error)") }
    }
}
#endif

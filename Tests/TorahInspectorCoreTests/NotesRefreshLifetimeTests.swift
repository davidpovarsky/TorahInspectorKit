import Foundation
import Testing
@testable import TorahInspectorCore

private enum NotesRefreshFixtureError: Error {
    case readFailed
}

@MainActor
private final class NotesRefreshArrival {
    private var opened = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func wait() async {
        if opened { return }
        await withCheckedContinuation { waiters.append($0) }
    }

    func open() {
        opened = true
        let pending = waiters
        waiters.removeAll()
        pending.forEach { $0.resume() }
    }
}

/// Deliberately ignores task cancellation to model a host read that already
/// crossed its native/provider boundary. Each retained read is released once.
@MainActor
private final class NotesRefreshGate {
    private let heldRequests: Int
    private let subsequentRows: [TorahInspectorNote]
    private var pending: [Int: CheckedContinuation<[TorahInspectorNote], Error>] = [:]
    private var arrivals: [(count: Int, continuation: CheckedContinuation<Void, Never>)] = []
    private(set) var calls = 0

    init(heldRequests: Int, subsequentRows: [TorahInspectorNote]) {
        self.heldRequests = heldRequests
        self.subsequentRows = subsequentRows
    }

    func fetch(_ selection: TorahInspectorSelection) async throws -> [TorahInspectorNote] {
        calls += 1
        let number = calls
        if number <= heldRequests {
            return try await withCheckedThrowingContinuation { continuation in
                pending[number] = continuation
                publishArrival()
            }
        }
        publishArrival()
        return subsequentRows
    }

    func waitForRequest(_ count: Int) async {
        if calls >= count { return }
        await withCheckedContinuation { arrivals.append((count, $0)) }
    }

    func complete(_ number: Int, with result: Result<[TorahInspectorNote], Error>) {
        guard let continuation = pending.removeValue(forKey: number) else {
            Issue.record("Missing retained notes request \(number)")
            return
        }
        continuation.resume(with: result)
    }

    func finishPending() {
        let remaining = pending.values
        pending.removeAll()
        remaining.forEach { $0.resume(throwing: CancellationError()) }
        let waiting = arrivals
        arrivals.removeAll()
        waiting.forEach { $0.continuation.resume() }
    }

    private func publishArrival() {
        let ready = arrivals.filter { $0.count <= calls }
        arrivals.removeAll { $0.count <= calls }
        ready.forEach { $0.continuation.resume() }
    }
}

@MainActor
private func notesRefreshTask(
    _ repository: TorahInspectorRepository,
    selection: TorahInspectorSelection,
    entered: NotesRefreshArrival? = nil,
    cancelBeforeRead: Bool = false
) -> Task<[TorahInspectorNote], Error> {
    Task { @MainActor in
        if cancelBeforeRead { withUnsafeCurrentTask { $0?.cancel() } }
        entered?.open()
        return try await repository.notes(for: selection)
    }
}

@MainActor
private func expectNotesCancellation(_ task: Task<[TorahInspectorNote], Error>) async {
    switch await task.result {
    case .success:
        Issue.record("A cancelled or invalidated notes waiter returned rows")
    case .failure(let error):
        #expect(error is CancellationError)
    }
}

@MainActor
private func expectNotesRows(
    _ task: Task<[TorahInspectorNote], Error>,
    _ expected: [TorahInspectorNote]
) async {
    switch await task.result {
    case .success(let rows):
        #expect(rows == expected)
    case .failure(let error):
        Issue.record("A current notes waiter failed: \(error)")
    }
}

@Suite("Notes request invalidation and caller lifetime", .serialized)
@MainActor
struct NotesRefreshLifetimeTests {
    private let selection = TorahInspectorSelection(
        providerID: "sefaria", canonicalRef: "Genesis 1:1"
    )
    private let oldRows = [TorahInspectorNote(
        id: "note", selectedText: "בְּרֵאשִׁית", note: "הערה קודמת", canDelete: true
    )]
    private let currentRows = [TorahInspectorNote(
        id: "note", selectedText: "בְּרֵאשִׁית", note: "הערה מעודכנת", canDelete: false
    )]

    private func repository(_ gate: NotesRefreshGate) -> TorahInspectorRepository {
        TorahInspectorRepository(
            textFetcher: { _, _ in throw TorahError.noText },
            notesFetcher: { try await gate.fetch($0) }
        )
    }

    private func retiredResult(fails: Bool) -> Result<[TorahInspectorNote], Error> {
        fails ? .failure(NotesRefreshFixtureError.readFailed) : .success(oldRows)
    }

    @Test(arguments: [false, true])
    func invalidationRejectsEveryWaiterEvenWhenHostIgnoresCancellation(readFails: Bool) async {
        let gate = NotesRefreshGate(heldRequests: 1, subsequentRows: currentRows)
        defer { gate.finishPending() }
        let repository = repository(gate)
        let creator = notesRefreshTask(repository, selection: selection)
        await gate.waitForRequest(1)
        let entered = NotesRefreshArrival()
        let joined = notesRefreshTask(repository, selection: selection, entered: entered)
        await entered.wait()

        repository.invalidateNotes(for: selection)
        gate.complete(1, with: retiredResult(fails: readFails))
        await expectNotesCancellation(creator)
        await expectNotesCancellation(joined)
        #expect(repository.cachedNotes(for: selection) == nil)
        #expect(gate.calls == 1)
    }

    @Test(arguments: [false, true])
    func retiredCompletionCannotRemoveOrReplaceNewPendingRefresh(readFails: Bool) async {
        let unexpected = [TorahInspectorNote(id: "unexpected-third-read", selectedText: "", note: "")]
        let gate = NotesRefreshGate(heldRequests: 2, subsequentRows: unexpected)
        defer { gate.finishPending() }
        let repository = repository(gate)
        let old = notesRefreshTask(repository, selection: selection)
        await gate.waitForRequest(1)
        repository.invalidateAllNotes()

        let current = notesRefreshTask(repository, selection: selection)
        await gate.waitForRequest(2)
        let joinedEntry = NotesRefreshArrival()
        let joined = notesRefreshTask(repository, selection: selection, entered: joinedEntry)
        await joinedEntry.wait()
        gate.complete(1, with: retiredResult(fails: readFails))
        await expectNotesCancellation(old)
        #expect(repository.cachedNotes(for: selection) == nil)

        let finalEntry = NotesRefreshArrival()
        let finalWaiter = notesRefreshTask(repository, selection: selection, entered: finalEntry)
        await finalEntry.wait()
        gate.complete(2, with: .success(currentRows))
        await expectNotesRows(current, currentRows)
        await expectNotesRows(joined, currentRows)
        await expectNotesRows(finalWaiter, currentRows)
        #expect(gate.calls == 2)
        #expect(repository.cachedNotes(for: selection) == currentRows)
    }

    @Test(arguments: [false, true])
    func retiredCompletionCannotOverwriteCompletedRefresh(readFails: Bool) async throws {
        let gate = NotesRefreshGate(heldRequests: 2, subsequentRows: currentRows)
        defer { gate.finishPending() }
        let repository = repository(gate)
        let old = notesRefreshTask(repository, selection: selection)
        await gate.waitForRequest(1)
        repository.invalidateNotes()

        let current = notesRefreshTask(repository, selection: selection)
        await gate.waitForRequest(2)
        gate.complete(2, with: .success(currentRows))
        await expectNotesRows(current, currentRows)
        #expect(repository.cachedNotes(for: selection) == currentRows)

        gate.complete(1, with: retiredResult(fails: readFails))
        await expectNotesCancellation(old)
        #expect(repository.cachedNotes(for: selection) == currentRows)
        #expect(try await repository.notes(for: selection) == currentRows)
        #expect(gate.calls == 2)
    }

    @Test(arguments: [false, true], [false, true])
    func cancellingOneWaiterPreservesOtherWaiterAndOrdinaryCache(
        cancelCreator: Bool, readFails: Bool
    ) async throws {
        let gate = NotesRefreshGate(heldRequests: 1, subsequentRows: currentRows)
        defer { gate.finishPending() }
        let repository = repository(gate)
        let creator = notesRefreshTask(repository, selection: selection)
        await gate.waitForRequest(1)
        let entered = NotesRefreshArrival()
        let joined = notesRefreshTask(repository, selection: selection, entered: entered)
        await entered.wait()
        let cancelled = cancelCreator ? creator : joined
        let live = cancelCreator ? joined : creator
        cancelled.cancel()
        gate.complete(1, with: readFails
            ? .failure(NotesRefreshFixtureError.readFailed)
            : .success(currentRows))

        await expectNotesCancellation(cancelled)
        if readFails {
            switch await live.result {
            case .success:
                Issue.record("The live waiter lost its original provider failure")
            case .failure(let error):
                #expect(error is NotesRefreshFixtureError)
            }
            #expect(repository.cachedNotes(for: selection) == nil)
            #expect(try await repository.notes(for: selection) == currentRows)
        } else {
            await expectNotesRows(live, currentRows)
        }
        #expect(repository.cachedNotes(for: selection) == currentRows)
        #expect(try await repository.notes(for: selection) == currentRows)
        #expect(gate.calls == (readFails ? 2 : 1))
    }

    @Test(arguments: [false, true])
    func preCancelledReadDoesNotFetchOrReturnCachedRows(hasCache: Bool) async throws {
        let gate = NotesRefreshGate(heldRequests: 0, subsequentRows: currentRows)
        defer { gate.finishPending() }
        let repository = repository(gate)
        if hasCache { _ = try await repository.notes(for: selection) }

        let cancelled = notesRefreshTask(
            repository, selection: selection, cancelBeforeRead: true
        )
        await expectNotesCancellation(cancelled)
        #expect(gate.calls == (hasCache ? 1 : 0))
        #expect(repository.cachedNotes(for: selection) == (hasCache ? currentRows : nil))
    }
}

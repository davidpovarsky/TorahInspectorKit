#if os(macOS)
import AppKit
import Foundation
import Observation
import SwiftUI
import Testing
import TorahInspectorCore
@testable import TorahInspectorUI

@MainActor
@Observable
private final class NotesPanelFixture {
    let lifetime = TorahInspectorNavigationLifetime()
    @ObservationIgnored var mountedNotes: [String: UUID] = [:]
    var reference = "Genesis 1:1"
    private(set) var reads: [String: Int] = [:]
    private(set) var openActions = 0
    private(set) var openedNoteID: String?
    private(set) var openedSource: String?
    private(set) var didChange: TorahInspectorHostActions.NotesDidChange?
    @ObservationIgnored private var nextHeldReference: String?
    @ObservationIgnored private var heldReads: [String: (
        continuation: CheckedContinuation<[TorahInspectorNote], Error>,
        rows: [TorahInspectorNote]
    )] = [:]

    @ObservationIgnored
    lazy var repository = TorahInspectorRepository(
        textFetcher: { _, _ in throw TorahError.noText },
        notesFetcher: { [weak self] selection in
            guard let self else { throw CancellationError() }
            return try await self.fetchNotes(selection)
        }
    )

    private func fetchNotes(_ selection: TorahInspectorSelection) async throws -> [TorahInspectorNote] {
        let reference = selection.canonicalRef
        reads[reference, default: 0] += 1
        let rows = [TorahInspectorNote(
            id: reference, selectedText: reference,
            note: "Original note \(reference) read \(reads[reference, default: 0])"
        )]
        guard nextHeldReference == reference else { return rows }
        nextHeldReference = nil
        // Model a host read which already crossed its native boundary and
        // does not cooperate with caller cancellation.
        return try await withCheckedThrowingContinuation {
            heldReads[reference] = ($0, rows)
        }
    }

    func holdNextRead(_ reference: String) { nextHeldReference = reference }
    func isReadHeld(_ reference: String) -> Bool { heldReads[reference] != nil }

    func finishHeldRead(_ reference: String, fails: Bool) {
        guard let pending = heldReads.removeValue(forKey: reference) else {
            Issue.record("Expected original Notes provider to be suspended")
            return
        }
        if fails { pending.continuation.resume(throwing: NotesPanelTestFailure.providerRead) }
        else { pending.continuation.resume(returning: pending.rows) }
    }

    func cancelHeldReads() {
        let pending = Array(heldReads.values)
        heldReads.removeAll()
        pending.forEach { $0.continuation.resume(throwing: CancellationError()) }
    }

    var focus: TorahInspectorFocus {
        TorahInspectorFocus(
            selection: TorahInspectorSelection(providerID: "sefaria", canonicalRef: reference),
            displayRef: reference
        )
    }

    var actions: TorahInspectorHostActions {
        TorahInspectorHostActions(onOpenNote: { [weak self] note, selection, didChange in
            self?.openActions += 1
            self?.openedNoteID = note.id
            self?.openedSource = selection.canonicalRef
            self?.didChange = didChange
        })
    }
}

/// A scroll document exists while the provider is still loading. Observe the
/// production row's actual navigation anchor before sending a mouse event.
private struct MountedNoteWitness: View {
    let fixture: NotesPanelFixture
    let reference: String
    @State private var token = UUID()

    var body: some View {
        Color.clear.allowsHitTesting(false)
            .onAppear { fixture.mountedNotes[reference] = token }
            .onDisappear {
                if fixture.mountedNotes[reference] == token {
                    fixture.mountedNotes.removeValue(forKey: reference)
                }
            }
    }
}

/// The wrapper changes only the original public focus input. The rendered
/// detail, note row, action and repository are the actual production types.
private struct OriginalNotesPanelFixtureView: View {
    let fixture: NotesPanelFixture

    var body: some View {
        TorahSegmentDetailView(
            focus: fixture.focus,
            repository: fixture.repository,
            selectedTool: .constant(TorahStudyTool.notes),
            chrome: .embeddedSheet,
            actions: fixture.actions
        )
        .environment(\.torahInspectorNavigationScope, TorahInspectorNavigationScope(
            lifetime: fixture.lifetime, isCurrent: { $0 == fixture.focus }
        ))
        .torahInspectorNavigation(.init(panel: { _ in AnyView(EmptyView()) }, witness: { _, anchor in
            guard case .note(let id) = anchor else { return AnyView(EmptyView()) }
            return AnyView(MountedNoteWitness(fixture: fixture, reference: id).id(id))
        }))
        .frame(width: 680, height: 760)
    }
}

@MainActor
private final class NativeNotesPanelHost {
    let fixture = NotesPanelFixture()
    let view: NSHostingView<OriginalNotesPanelFixtureView>
    let window: NSWindow

    init() {
        _ = NSApplication.shared
        view = NSHostingView(rootView: OriginalNotesPanelFixtureView(fixture: fixture))
        window = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 680, height: 760),
            styleMask: [.titled, .nonactivatingPanel], backing: .buffered, defer: false
        )
        window.isReleasedWhenClosed = false
        window.contentView = view
        window.orderBack(nil)
        view.layoutSubtreeIfNeeded()
    }

    func close() {
        fixture.cancelHeldReads()
        window.orderOut(nil)
        window.contentView = nil
        // The native test process owns this panel. Detaching content retires
        // the actual original view without activating another application.
    }

    func noteButton(_ reference: String) -> (any NSAccessibilityProtocol)? {
        let identifier = "torah-inspector-note-\(reference)"
        if let exposed = descendants(view).first(where: { $0.accessibilityIdentifier() == identifier }) {
            return exposed
        }
        return nativeViews(view).compactMap { $0 as? NSButton }.first {
            $0.accessibilityIdentifier() == identifier
        }
    }

    private func nativeViews(_ parent: NSView) -> [NSView] {
        [parent] + parent.subviews.flatMap { nativeViews($0) }
    }

    private func descendants(_ candidate: Any, depth: Int = 0) -> [any NSAccessibilityProtocol] {
        guard depth < 24, let element = candidate as? any NSAccessibilityProtocol else { return [] }
        return [element] + (element.accessibilityChildren() ?? []).flatMap {
            descendants($0, depth: depth + 1)
        }
    }

    private var notesDocumentView: NSView? {
        nativeViews(view).compactMap { $0 as? NSScrollView }.first?.documentView
    }

    func waitForNote(_ reference: String) async throws {
        try await waitUntil("original native note content \(reference)") {
            self.fixture.reads[reference, default: 0] > 0 &&
            (self.noteButton(reference) != nil ||
             (self.fixture.mountedNotes[reference] != nil && self.notesDocumentView != nil))
        }
        serviceNativeEvents()
    }

    func pressOriginalNote(_ reference: String) async throws {
        let previousActions = fixture.openActions
        if let button = noteButton(reference) {
            #expect(button.accessibilityPerformPress())
        } else {
            // The Swift Testing host does not expose SwiftUI's virtual AX
            // children. Deliver ordinary AppKit mouse events to the actual
            // singleton row through the original scroll document's hit test.
            // No system event, focus activation or accessibility setting changes.
            let document = try #require(notesDocumentView)
            let point = NSPoint(x: document.bounds.midX, y: document.bounds.midY)
            let inParent = document.convert(point, to: document.superview)
            let target = try #require(document.hitTest(inParent))
            let location = document.convert(point, to: nil)
            let down = try #require(NSEvent.mouseEvent(
                with: .leftMouseDown, location: location, modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, eventNumber: 1,
                clickCount: 1, pressure: 1
            ))
            let up = try #require(NSEvent.mouseEvent(
                with: .leftMouseUp, location: location, modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime + 0.01,
                windowNumber: window.windowNumber, context: nil, eventNumber: 2,
                clickCount: 1, pressure: 0
            ))
            window.sendEvent(down)
            window.sendEvent(up)
            print("NOTES_NATIVE_PRESS", reference, String(reflecting: type(of: target)),
                  "document", document.bounds, "windowPoint", location,
                  "openActions", fixture.openActions, "openedSource", fixture.openedSource ?? "nil")
        }
        try await waitUntil("original note action \(reference)") {
            self.fixture.openActions == previousActions + 1
        }
        #expect(fixture.openedNoteID == reference)
        #expect(fixture.openedSource == reference)
    }

    private func serviceNativeEvents() {
        // Swift Testing supplies the actor executor, while AppKit rendering
        // also needs its actual run loop to commit the hosted view update.
        _ = RunLoop.current.run(mode: .default, before: Date(timeIntervalSinceNow: 0.01))
        view.layoutSubtreeIfNeeded()
        view.displayIfNeeded()
    }

    func waitUntil(_ label: String, _ ready: @MainActor () -> Bool) async throws {
        let deadline = ContinuousClock.now.advanced(by: .seconds(6))
        while !ready() {
            guard ContinuousClock.now < deadline else {
                print("NOTES_HOST_TIMEOUT", label, "reads", fixture.reads,
                      "visible", window.isVisible, "frame", view.frame)
                print("NOTES_HOST_CHILDREN", (view.accessibilityChildren() ?? []).map {
                    String(reflecting: type(of: $0))
                })
                print("NOTES_NATIVE_VIEWS", nativeViews(view).prefix(45).map {
                    [String(reflecting: type(of: $0)), String(describing: $0.frame),
                     String(describing: $0.accessibilityIdentifier()),
                     String(describing: $0.accessibilityLabel())]
                })
                print("NOTES_HOST_ELEMENTS", descendants(view).map {
                    [String(describing: $0.accessibilityRole()),
                     String(describing: $0.accessibilityIdentifier())]
                })
                throw NotesPanelTestFailure.timedOut(label)
            }
            serviceNativeEvents()
            try await Task.sleep(for: .milliseconds(10))
        }
    }
}

private enum NotesPanelTestFailure: Error { case timedOut(String), providerRead }

@Suite("Original native Notes panel refresh ownership", .serialized, .timeLimit(.minutes(1)))
@MainActor
struct NotesPanelHostTests {
    @Test
    func currentNativeNoteActionRefreshesTheOriginalPanel() async throws {
        let host = NativeNotesPanelHost()
        defer { host.close() }
        try await host.waitForNote("Genesis 1:1")
        try await host.pressOriginalNote("Genesis 1:1")
        let didChange = try #require(host.fixture.didChange)
        #expect(host.fixture.openActions == 1)

        didChange()
        try await host.waitUntil("current notes provider refresh") {
            host.fixture.reads["Genesis 1:1", default: 0] == 2
        }
        try await host.waitForNote("Genesis 1:1")
        #expect(host.fixture.reads.count == 1)
        #expect(host.fixture.openActions == 1)
        print("NOTES_NATIVE_ASSERTIONS_COMPLETE current", host.fixture.reads, host.fixture.openActions)
    }

    @Test
    func retiredNativeNoteCallbackRefreshesCurrentFocusWithoutReadingOldFocus() async throws {
        let host = NativeNotesPanelHost()
        defer { host.close() }
        try await host.waitForNote("Genesis 1:1")
        try await host.pressOriginalNote("Genesis 1:1")
        let oldDidChange = try #require(host.fixture.didChange)
        #expect(host.fixture.reads["Genesis 1:1"] == 1)

        host.fixture.reference = "Exodus 1:1"
        try await host.waitForNote("Exodus 1:1")
        #expect(host.fixture.reads["Exodus 1:1"] == 1)
        oldDidChange()
        try await host.waitUntil("current focus refresh after old native action") {
            host.fixture.reads["Exodus 1:1", default: 0] >= 2
        }
        try await host.waitForNote("Exodus 1:1")

        #expect(host.fixture.reads["Genesis 1:1"] == 1,
                "A retired detail callback must not start a new old-focus read")
        #expect(host.fixture.reads["Exodus 1:1"] == 2,
                "Original global invalidation must refresh the mounted focus")
        #expect(host.fixture.openActions == 1)
    }
    @Test(arguments: [false, true])
    func retiredCallbackKeepsTheCurrentProviderRefreshOwnedUntilItCompletes(providerFails: Bool) async throws {
        let host = NativeNotesPanelHost()
        defer { host.close() }
        try await host.waitForNote("Genesis 1:1")
        try await host.pressOriginalNote("Genesis 1:1")
        let oldDidChange = try #require(host.fixture.didChange)

        host.fixture.reference = "Exodus 1:1"
        try await host.waitForNote("Exodus 1:1")
        host.fixture.holdNextRead("Exodus 1:1")
        oldDidChange()
        try await host.waitUntil("original current-focus provider is suspended") {
            host.fixture.isReadHeld("Exodus 1:1")
        }
        #expect(host.fixture.reads["Genesis 1:1"] == 1)
        #expect(host.fixture.reads["Exodus 1:1"] == 2)

        // Resume the actual fetcher, then join its existing repository flight
        // before yielding the actor. This also proves no third read is needed.
        host.fixture.finishHeldRead("Exodus 1:1", fails: providerFails)
        do {
            let rows = try await host.fixture.repository.notes(for: TorahInspectorSelection(
                providerID: "sefaria", canonicalRef: "Exodus 1:1"
            ))
            #expect(!providerFails)
            #expect(rows.map(\.id) == ["Exodus 1:1"])
        } catch NotesPanelTestFailure.providerRead {
            #expect(providerFails)
        } catch {
            Issue.record("The current original provider result was replaced: \(error)")
        }
        #expect(host.fixture.reads["Genesis 1:1"] == 1)
        #expect(host.fixture.reads["Exodus 1:1"] == 2)
        #expect(host.fixture.openedSource == "Genesis 1:1")
        print("NOTES_NATIVE_HELD_COMPLETE", providerFails, host.fixture.reads)
    }

}
#endif

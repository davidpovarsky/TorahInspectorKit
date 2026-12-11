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
private final class RelatedPanelFixture {
    var reference = "Genesis 1:1"
    private(set) var reads: [String: Int] = [:]
    private(set) var addActions = 0
    private(set) var addedSource: String?
    private(set) var openActions = 0
    private(set) var openedDocument: TorahRelatedDocument?
    private(set) var didChange: TorahInspectorHostActions.NotesDidChange?
    @ObservationIgnored private var nextHeldReference: String?
    @ObservationIgnored private var nextFailedReference: String?
    @ObservationIgnored private var heldReads: [String: (
        continuation: CheckedContinuation<TorahRelatedDocumentsSnapshot, Error>,
        result: TorahRelatedDocumentsSnapshot
    )] = [:]

    @ObservationIgnored
    lazy var repository = TorahInspectorRepository(
        textFetcher: { _, _ in throw TorahError.noText },
        relatedDocumentsFetcher: { [weak self] selection in
            guard let self else { throw CancellationError() }
            return try await self.fetchRelatedDocuments(selection)
        }
    )

    private func fetchRelatedDocuments(_ selection: TorahInspectorSelection) async throws -> TorahRelatedDocumentsSnapshot {
        let reference = selection.canonicalRef
        reads[reference, default: 0] += 1
        if nextFailedReference == reference {
            nextFailedReference = nil
            throw RelatedPanelTestFailure.providerRead
        }
        let result = TorahRelatedDocumentsSnapshot(documents: [TorahRelatedDocument(
            id: "\(reference)-read-\(reads[reference, default: 0])",
            spaceID: "disposable-component-space", objectID: reference,
            title: "Original related document \(reference)",
            sourceReference: reference
        )], coverage: .spaceWide)
        guard nextHeldReference == reference else { return result }
        nextHeldReference = nil
        // The original host has already begun this native read and need not
        // cooperate with the caller's cancellation.
        return try await withCheckedThrowingContinuation {
            heldReads[reference] = ($0, result)
        }
    }

    func holdNextRead(_ reference: String) { nextHeldReference = reference }
    func failNextRead(_ reference: String) { nextFailedReference = reference }
    func isReadHeld(_ reference: String) -> Bool { heldReads[reference] != nil }

    func finishHeldRead(_ reference: String, fails: Bool) {
        guard let pending = heldReads.removeValue(forKey: reference) else {
            Issue.record("Expected original related-documents provider to be suspended")
            return
        }
        if fails { pending.continuation.resume(throwing: RelatedPanelTestFailure.providerRead) }
        else { pending.continuation.resume(returning: pending.result) }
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
        TorahInspectorHostActions(
            onAddNote: { [weak self] selection, didChange in
                self?.addActions += 1
                self?.addedSource = selection.canonicalRef
                self?.didChange = didChange
            },
            onOpenRelatedDocument: { [weak self] document in
                self?.openActions += 1
                self?.openedDocument = document
            }
        )
    }
}

/// Only the public focus input changes. The panel, rows, actions and
/// repository are the original production types.
private struct OriginalRelatedPanelFixtureView: View {
    let fixture: RelatedPanelFixture

    var body: some View {
        TorahSegmentDetailView(
            focus: fixture.focus,
            repository: fixture.repository,
            selectedTool: .constant(TorahStudyToolID.relatedDocuments),
            chrome: .embeddedSheet,
            configuration: TorahInspectorConfiguration(availableTools: [.relatedDocuments]),
            actions: fixture.actions
        )
        .environment(\.locale, Locale(identifier: "en"))
        .frame(width: 680, height: 760)
    }
}

@MainActor
private final class NativeRelatedPanelHost {
    let fixture = RelatedPanelFixture()
    let view: NSHostingView<OriginalRelatedPanelFixtureView>
    let window: NSWindow

    init() {
        _ = NSApplication.shared
        view = NSHostingView(rootView: OriginalRelatedPanelFixtureView(fixture: fixture))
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
    }

    private func nativeViews(_ parent: NSView) -> [NSView] {
        [parent] + parent.subviews.flatMap { nativeViews($0) }
    }

    private var documentView: NSView? {
        nativeViews(view).compactMap { $0 as? NSScrollView }.first?.documentView
    }

    func waitForRead(_ reference: String, count: Int = 1) async throws {
        try await waitUntil("original provider \(reference) read \(count)") {
            self.fixture.reads[reference, default: 0] == count && self.documentView != nil
        }
        await settle()
    }

    func pressAddNote(_ reference: String) async throws {
        let count = fixture.addActions
        try pressOriginalControl(x: 85, distanceFromTop: 24, label: "add-note")
        try await waitUntil("original related add-note action") { self.fixture.addActions == count + 1 }
        #expect(fixture.addedSource == reference)
    }

    func pressRelatedRow(_ reference: String, read: Int) async throws {
        let count = fixture.openActions
        let document = try #require(documentView)
        try pressOriginalControl(x: document.bounds.midX,
                                 distanceFromTop: document.bounds.height - 35, label: "related-row")
        try await waitUntil("original related-document row action") { self.fixture.openActions == count + 1 }
        #expect(fixture.openedDocument?.sourceReference == reference)
        #expect(fixture.openedDocument?.id == "\(reference)-read-\(read)")
    }

    func pressRetry(_ reference: String, nextRead: Int) async throws {
        let document = try #require(documentView)
        let additions = fixture.addActions
        try pressOriginalControl(x: document.bounds.midX, distanceFromTop: 94, label: "retry")
        try await waitForRead(reference, count: nextRead)
        #expect(fixture.addActions == additions, "Retry must invoke the original retry control, not Add note")
    }

    private func pressOriginalControl(x: CGFloat, distanceFromTop: CGFloat, label: String) throws {
        // Reuse the original Notes suite's qualified native window-event
        // route. This host does not expose SwiftUI's virtual AX children.
        // Coordinates address actual controls inside this isolated original
        // scroll document; no system event or application activation.
        let document = try #require(documentView)
        let point = NSPoint(x: x, y: document.isFlipped
                            ? document.bounds.minY + distanceFromTop
                            : document.bounds.maxY - distanceFromTop)
        let target = try #require(document.hitTest(document.convert(point, to: document.superview)))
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
        print("RELATED_NATIVE_PRESS", label, String(reflecting: type(of: target)),
              "bounds", document.bounds, "flipped", document.isFlipped, "point", point,
              "adds", fixture.addActions, "opens", fixture.openActions)
    }

    private func serviceNativeEvents() {
        _ = RunLoop.current.run(mode: .default, before: Date(timeIntervalSinceNow: 0.01))
        view.layoutSubtreeIfNeeded()
        view.displayIfNeeded()
    }

    func settle() async {
        for _ in 0..<4 {
            serviceNativeEvents()
            await Task.yield()
        }
    }

    func waitUntil(_ label: String, _ ready: @MainActor () -> Bool) async throws {
        let deadline = ContinuousClock.now.advanced(by: .seconds(6))
        while !ready() {
            guard ContinuousClock.now < deadline else {
                print("RELATED_HOST_TIMEOUT", label, "reads", fixture.reads,
                      "adds", fixture.addActions, "opens", fixture.openActions)
                print("RELATED_NATIVE_VIEWS", nativeViews(view).prefix(45).map {
                    [String(reflecting: type(of: $0)), String(describing: $0.frame),
                     String(describing: $0.accessibilityIdentifier()),
                     String(describing: $0.accessibilityLabel())]
                })
                throw RelatedPanelTestFailure.timedOut(label)
            }
            serviceNativeEvents()
            try await Task.sleep(for: .milliseconds(10))
        }
    }
}

private enum RelatedPanelTestFailure: Error { case timedOut(String), providerRead }

@Suite("Original native related-documents panel ownership", .serialized, .timeLimit(.minutes(1)))
@MainActor
struct RelatedDocumentsPanelHostTests {
    @Test
    func currentOriginalActionRefreshesAndOpensCurrentResult() async throws {
        let host = NativeRelatedPanelHost()
        defer { host.close() }
        try await host.waitForRead("Genesis 1:1")
        try await host.pressAddNote("Genesis 1:1")
        let didChange = try #require(host.fixture.didChange)
        didChange()
        try await host.waitForRead("Genesis 1:1", count: 2)
        try await host.pressRelatedRow("Genesis 1:1", read: 2)
        #expect(host.fixture.reads.count == 1)
    }

    @Test
    func retiredOriginalCallbackInvalidatesWithoutLoadingOrReplacingTheCurrentPanel() async throws {
        let host = NativeRelatedPanelHost()
        defer { host.close() }
        try await host.waitForRead("Genesis 1:1")
        try await host.pressAddNote("Genesis 1:1")
        let retiredCallback = try #require(host.fixture.didChange)
        host.fixture.reference = "Exodus 1:1"
        try await host.waitForRead("Exodus 1:1")

        retiredCallback()
        await host.settle()
        #expect(host.fixture.reads["Genesis 1:1"] == 1,
                "The retired callback must not begin a new old-focus read")
        #expect(host.fixture.reads["Exodus 1:1"] == 1,
                "Related documents has no global ordinary mutation notification")
        try await host.pressRelatedRow("Exodus 1:1", read: 1)

        // A current original control must remain functional after retirement.
        try await host.pressAddNote("Exodus 1:1")
        let currentCallback = try #require(host.fixture.didChange)
        currentCallback()
        try await host.waitForRead("Exodus 1:1", count: 2)
        try await host.pressRelatedRow("Exodus 1:1", read: 2)

        // Retirement must not suppress invalidation of the mutated selection.
        let snapshot = try await host.fixture.repository.relatedDocuments(for: TorahInspectorSelection(
            providerID: "sefaria", canonicalRef: "Genesis 1:1"
        ))
        #expect(host.fixture.reads["Genesis 1:1"] == 2)
        #expect(snapshot.documents.first?.id == "Genesis 1:1-read-2")
    }

    @Test(arguments: [false, true])
    func aHeldOriginalRefreshCannotPublishAfterFocusRetires(providerFails: Bool) async throws {
        let host = NativeRelatedPanelHost()
        defer { host.close() }
        try await host.waitForRead("Genesis 1:1")
        try await host.pressAddNote("Genesis 1:1")
        let didChange = try #require(host.fixture.didChange)
        host.fixture.holdNextRead("Genesis 1:1")
        didChange()
        try await host.waitUntil("old original provider held") { host.fixture.isReadHeld("Genesis 1:1") }

        host.fixture.reference = "Exodus 1:1"
        try await host.waitForRead("Exodus 1:1")
        host.fixture.finishHeldRead("Genesis 1:1", fails: providerFails)
        do {
            _ = try await host.fixture.repository.relatedDocuments(for: TorahInspectorSelection(
                providerID: "sefaria", canonicalRef: "Genesis 1:1"
            ))
            #expect(!providerFails)
        } catch RelatedPanelTestFailure.providerRead {
            #expect(providerFails)
        }
        await host.settle()
        try await host.pressRelatedRow("Exodus 1:1", read: 1)
        #expect(host.fixture.reads["Genesis 1:1"] == 2)
        #expect(host.fixture.reads["Exodus 1:1"] == 1)
    }

    @Test
    func originalRetryReloadsTheCurrentPanelAfterProviderFailure() async throws {
        let host = NativeRelatedPanelHost()
        defer { host.close() }
        try await host.waitForRead("Genesis 1:1")
        try await host.pressAddNote("Genesis 1:1")
        let didChange = try #require(host.fixture.didChange)
        host.fixture.failNextRead("Genesis 1:1")
        didChange()
        try await host.waitForRead("Genesis 1:1", count: 2)
        try await host.pressRetry("Genesis 1:1", nextRead: 3)
        try await host.pressRelatedRow("Genesis 1:1", read: 3)
    }
}
#endif

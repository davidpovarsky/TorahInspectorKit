#if os(macOS)
import AppKit
import Foundation
import SwiftUI
import Testing
import TorahInspectorCore
@testable import TorahInspectorUI

enum ReaderIdentityFixtureKind: String, CaseIterable, Sendable {
    case ordinary
    case equivalentLatin

    var references: (earlier: String, requested: String) {
        switch self {
        case .ordinary:
            return ("Native Reader 1:5", "Native Reader 1:81")
        case .equivalentLatin:
            return ("Caf\u{00E9} 1:1", "Cafe\u{0301} 1:1")
        }
    }
}

private actor ReaderIdentityReadCounter {
    private(set) var count = 0
    func didRead() { count += 1 }
}

@MainActor
private struct OriginalReaderIdentityFixture {
    let source: TorahSourceReference
    let selection: TorahInspectorSelection
    let repository: TorahInspectorRepository
    let session: TorahReaderSessionState
    let counter: ReaderIdentityReadCounter

    static func make(
        _ kind: ReaderIdentityFixtureKind,
        unboundNormalizedReference: Bool = false
    ) async throws -> Self {
        let source = TorahSourceReference(
            providerID: "native-reader-fixture", stableBookID: "fixture/reader",
            editionID: "original-edition", profileID: "native-component-fixture",
            generationID: "generation-1", canonicalRef: "Native Reader 1"
        )
        let references = unboundNormalizedReference
            ? (earlier: "Native Reader 1:5", requested: "Cafe\u{0301} 1:1")
            : kind.references
        let lateReference = unboundNormalizedReference ? "Caf\u{00E9} 1:1" : references.requested
        let segments = (0..<100).map { index -> TorahTextSegment in
            let reference = index == 4 ? references.earlier
                : index == 80 ? lateReference : "Native Reader 1:\(index + 1)"
            return TorahTextSegment(
                canonicalRef: reference,
                text: "Original row \(index + 1) — מקור עברי לבדיקה",
                ordinal: index
            )
        }
        let document = TorahTextDocument(
            providerID: source.providerID, requestedRef: source.canonicalRef,
            canonicalRef: source.canonicalRef, sectionRef: source.canonicalRef,
            segments: segments,
            version: .init(language: "he", versionTitle: "Native fixture edition",
                           license: "fixture-license", direction: "rtl")
        )
        let registry = TorahProviderRegistry()
        let counter = ReaderIdentityReadCounter()
        try await registry.register(.init(
            descriptor: .init(
                id: source.providerID, displayName: "Original reader fixture",
                connectivity: .local, capabilities: [.text],
                attribution: .init(title: "Fixture")
            ),
            read: { _ in
                await counter.didRead()
                return .init(source: source, document: document)
            }
        ))
        let selection = TorahInspectorSelection(
            providerID: source.providerID, canonicalRef: source.canonicalRef,
            preferredSegmentRef: references.requested,
            expectedSource: unboundNormalizedReference ? nil : source
        )
        return Self(
            source: source, selection: selection,
            repository: TorahInspectorRepository(
                textFetcher: { _, _ in
                    guard unboundNormalizedReference else { throw TorahError.noText }
                    await counter.didRead()
                    return document
                },
                sourceRegistry: registry
            ),
            session: TorahReaderSessionState(), counter: counter
        )
    }
}

/// The wrapper only provides the normal navigation container. Rows, geometry,
/// source reads, preferred-address restoration and session saves are production.
private struct OriginalReaderIdentityFixtureView: View {
    let fixture: OriginalReaderIdentityFixture

    var body: some View {
        NavigationStack {
            TorahSourceReaderView(
                selection: fixture.selection, repository: fixture.repository,
                session: fixture.session
            )
        }
        .environment(\.locale, Locale(identifier: "en"))
        .frame(width: 680, height: 760)
    }
}

@MainActor
private final class NativeReaderIdentityHost {
    let fixture: OriginalReaderIdentityFixture
    let view: NSHostingView<OriginalReaderIdentityFixtureView>
    let window: NSWindow

    init(fixture: OriginalReaderIdentityFixture) {
        self.fixture = fixture
        _ = NSApplication.shared
        view = NSHostingView(rootView: OriginalReaderIdentityFixtureView(fixture: fixture))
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
        window.orderOut(nil)
        window.contentView = nil
    }

    private func nativeViews(_ parent: NSView) -> [NSView] {
        [parent] + parent.subviews.flatMap { nativeViews($0) }
    }

    private var scrollView: NSScrollView? {
        nativeViews(view).compactMap { $0 as? NSScrollView }.first
    }

    private func serviceNativeEvents() {
        _ = RunLoop.current.run(mode: .default, before: Date(timeIntervalSinceNow: 0.01))
        view.layoutSubtreeIfNeeded()
        view.displayIfNeeded()
    }


    func manuallyScrollToLateRows() async throws -> (offset: CGFloat, contentHeight: CGFloat, viewportHeight: CGFloat) {
        _ = try await observedScrollGeometry()
        let scroll = try #require(scrollView)
        let document = try #require(scroll.documentView)
        let clip = scroll.contentView
        let topOffset = document.bounds.height * 0.72
        let y = document.isFlipped
            ? document.bounds.minY + topOffset
            : document.bounds.maxY - clip.bounds.height - topOffset
        clip.scroll(to: NSPoint(x: clip.bounds.minX, y: y))
        scroll.reflectScrolledClipView(clip)
        return try await observedScrollGeometry()
    }

    func observedScrollGeometry() async throws -> (offset: CGFloat, contentHeight: CGFloat, viewportHeight: CGFloat) {
        let deadline = ContinuousClock.now.advanced(by: .seconds(6))
        while scrollView?.documentView?.bounds.height ?? 0 < 1500 {
            guard ContinuousClock.now < deadline else {
                print("READER_NATIVE_TIMEOUT", nativeViews(view).prefix(30).map {
                    [String(reflecting: type(of: $0)), String(describing: $0.frame)]
                })
                throw ReaderIdentityHostFailure.mountedScrollUnavailable
            }
            serviceNativeEvents()
            try await Task.sleep(for: .milliseconds(10))
        }
        for _ in 0..<12 {
            serviceNativeEvents()
            await Task.yield()
        }
        let scroll = try #require(scrollView)
        let document = try #require(scroll.documentView)
        let clip = scroll.contentView.bounds
        let offset = document.isFlipped
            ? clip.minY - document.bounds.minY
            : document.bounds.maxY - clip.maxY
        return (offset, document.bounds.height, clip.height)
    }
}

private enum ReaderIdentityHostFailure: Error { case mountedScrollUnavailable }

@Suite("Original native reader identity baseline", .serialized, .timeLimit(.minutes(1)))
@MainActor
struct BoundReaderIdentityHostTests {
    @Test(arguments: ReaderIdentityFixtureKind.allCases)
    func actualOriginalReaderRestoresTheRequestedLateRow(kind: ReaderIdentityFixtureKind) async throws {
        let fixture = try await OriginalReaderIdentityFixture.make(kind)
        let pair = kind.references
        if kind == .equivalentLatin {
            try #require(pair.earlier == pair.requested)
            try #require(!pair.earlier.utf8.elementsEqual(pair.requested.utf8))
        }
        let host = NativeReaderIdentityHost(fixture: fixture)
        defer { host.close() }
        let geometry = try await host.observedScrollGeometry()
        let reads = await fixture.counter.count
        let snapshot = fixture.session.snapshot(for: fixture.selection, validatedSource: fixture.source)
        print("READER_NATIVE_GEOMETRY", kind.rawValue,
              "offset", geometry.offset, "content", geometry.contentHeight,
              "viewport", geometry.viewportHeight, "reads", reads,
              "saved", snapshot?.viewport.segmentReference ?? "<none>")
        #expect(reads == 1, "The actual mounted reader must enter the original registry")
        #expect(snapshot?.sections.first?.segments.count == 100)
        #expect(geometry.contentHeight > geometry.viewportHeight * 2)
        #expect(geometry.offset > geometry.contentHeight * 0.55,
                "The requested row 81 must be visible in the late part of the actual native scroll document")
    }
    @Test
    func unboundOriginalReaderPreservesNormalizedReferenceMatching() async throws {
        let fixture = try await OriginalReaderIdentityFixture.make(
            .ordinary, unboundNormalizedReference: true)
        let host = NativeReaderIdentityHost(fixture: fixture)
        defer { host.close() }
        let geometry = try await host.observedScrollGeometry()
        let snapshot = try #require(fixture.session.snapshot(
            for: fixture.selection, validatedSource: nil))
        let document = try #require(snapshot.sections.first)
        let requested = try #require(fixture.selection.preferredSegmentRef)
        let target = try #require(document.segments.first {
            $0.canonicalRef == requested
        })
        let reads = await fixture.counter.count
        print("READER_NATIVE_UNBOUND_NORMALIZATION", "offset", geometry.offset,
              "content", geometry.contentHeight, "viewport", geometry.viewportHeight,
              "reads", reads, "source_bound", document.resolvedSource != nil)
        #expect(!fixture.selection.requiresExactSource)
        #expect(document.resolvedSource == nil)
        #expect(requested == target.canonicalRef)
        #expect(!requested.utf8.elementsEqual(target.canonicalRef.utf8))
        #expect(reads == 1)
        #expect(geometry.contentHeight > geometry.viewportHeight * 2)
        #expect(geometry.offset > geometry.contentHeight * 0.55,
                "An unbound legacy reference must retain its original normalized matching")
    }

    @Test
    func nativeScrollAndOriginalSessionRestoreAreObservable() async throws {
        let fixture = try await OriginalReaderIdentityFixture.make(.ordinary)
        let firstHost = NativeReaderIdentityHost(fixture: fixture)
        let scrolled = try await firstHost.manuallyScrollToLateRows()
        let snapshot = try #require(fixture.session.snapshot(
            for: fixture.selection, validatedSource: fixture.source))
        print("READER_NATIVE_MANUAL_SCROLL", "offset", scrolled.offset,
              "content", scrolled.contentHeight, "viewport", scrolled.viewportHeight,
              "saved", snapshot.viewport.segmentReference)
        #expect(scrolled.offset > scrolled.contentHeight * 0.55)
        let savedOrdinal = Int(snapshot.viewport.segmentReference.split(separator: ":").last ?? "")
        #expect((savedOrdinal ?? 0) > 50,
                "Original reader geometry must save the actually scrolled late row")
        firstHost.close()

        let secondHost = NativeReaderIdentityHost(fixture: fixture)
        defer { secondHost.close() }
        let reopened = try await secondHost.observedScrollGeometry()
        let reads = await fixture.counter.count
        print("READER_NATIVE_REOPEN", "offset", reopened.offset,
              "content", reopened.contentHeight, "viewport", reopened.viewportHeight,
              "reads", reads, "original_saved", snapshot.viewport.segmentReference,
              "now_saved", fixture.session.snapshot(
                for: fixture.selection, validatedSource: fixture.source)?.viewport.segmentReference ?? "<none>")
        #expect(reads == 2, "Reopening must revalidate the source through its original registry")
        #expect(reopened.offset > reopened.contentHeight * 0.55,
                "The original mounted reader must restore its own captured late viewport")
    }

}
#endif

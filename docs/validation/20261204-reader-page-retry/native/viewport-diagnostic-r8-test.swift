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

enum ReaderSectionIdentityFixtureKind: String, CaseIterable, Sendable {
    case ordinaryBound
    case equivalentBound
    case equivalentUnbound

    var isBound: Bool { self != .equivalentUnbound }

    var references: (initial: String, next: String) {
        switch self {
        case .ordinaryBound:
            return ("Native Page 1", "Native Page 2")
        case .equivalentBound, .equivalentUnbound:
            return ("Caf\u{00E9} Page", "Cafe\u{0301} Page")
        }
    }
}

private actor ReaderIdentityReadCounter {
    private(set) var count = 0
    private(set) var references: [String] = []

    func didRead(reference: String? = nil) {
        count += 1
        if let reference { references.append(reference) }
    }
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

    static func makePaginated(_ kind: ReaderSectionIdentityFixtureKind, loadingPrevious: Bool = false) async throws -> Self {
        let pair = kind.references
        let sources = [pair.initial, pair.next].map { reference in
            TorahSourceReference(
                providerID: "native-reader-pages", stableBookID: "fixture/pages",
                editionID: "original-edition", profileID: "native-component-fixture",
                generationID: "generation-1", canonicalRef: reference
            )
        }
        let documents = sources.enumerated().map { page, source in
            TorahTextDocument(
                providerID: source.providerID, requestedRef: source.canonicalRef,
                canonicalRef: source.canonicalRef, sectionRef: source.canonicalRef,
                segments: (0..<(page == 0 && !loadingPrevious ? 1 : 100)).map { row in
                    TorahTextSegment(
                        canonicalRef: "\(source.canonicalRef):\(row + 1)",
                        text: "Original page \(page + 1), row \(row + 1) — מקור עברי",
                        ordinal: row
                    )
                },
                previousSectionRef: loadingPrevious && page == 1 ? pair.initial : nil,
                nextSectionRef: !loadingPrevious && page == 0 ? pair.next : nil,
                version: .init(language: "he", versionTitle: "Native fixture edition",
                               license: "fixture-license", direction: "rtl")
            )
        }
        let counter = ReaderIdentityReadCounter()
        let registry = TorahProviderRegistry()
        try await registry.register(.init(
            descriptor: .init(
                id: sources[0].providerID, displayName: "Original adjacent-page fixture",
                connectivity: .local, capabilities: [.text],
                attribution: .init(title: "Fixture")
            ),
            read: { request in
                await counter.didRead(reference: request.reference)
                // A String-keyed dictionary would collapse the very addresses
                // whose original consumer behavior this fixture observes.
                guard let index = sources.firstIndex(where: {
                    $0.canonicalRef.utf8.elementsEqual(request.reference.utf8)
                }) else { throw TorahError.noText }
                return .init(source: sources[index], document: documents[index])
            }
        ))
        let currentSource = sources[loadingPrevious ? 1 : 0]
        let selection = TorahInspectorSelection(
            providerID: currentSource.providerID, canonicalRef: currentSource.canonicalRef,
            expectedSource: kind.isBound ? currentSource : nil
        )
        return Self(
            source: currentSource, selection: selection,
            repository: TorahInspectorRepository(
                textFetcher: { reference, _ in
                    guard !kind.isBound else { throw TorahError.noText }
                    await counter.didRead(reference: reference)
                    guard let document = documents.first(where: {
                        $0.canonicalRef.utf8.elementsEqual(reference.utf8)
                    }) else { throw TorahError.noText }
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


    func manuallyScrollToStart() async throws {
        let scroll = try #require(scrollView)
        let document = try #require(scroll.documentView)
        let clip = scroll.contentView
        let y = document.isFlipped ? document.bounds.minY : document.bounds.maxY - clip.bounds.height
        clip.scroll(to: NSPoint(x: clip.bounds.minX, y: y))
        scroll.reflectScrolledClipView(clip)
        for _ in 0..<12 {
            serviceNativeEvents()
            await Task.yield()
        }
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

    func waitForReadCount(_ minimumReads: Int) async throws {
        let deadline = ContinuousClock.now.advanced(by: .seconds(6))
        while await fixture.counter.count < minimumReads {
            guard ContinuousClock.now < deadline else {
                throw ReaderIdentityHostFailure.providerReadUnavailable
            }
            serviceNativeEvents()
            try await Task.sleep(for: .milliseconds(10))
        }
    }

    func observedScrollGeometry(minimumContentHeight: CGFloat = 1500) async throws -> (offset: CGFloat, contentHeight: CGFloat, viewportHeight: CGFloat) {
        let deadline = ContinuousClock.now.advanced(by: .seconds(6))
        while scrollView?.documentView?.bounds.height ?? 0 < minimumContentHeight {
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

private enum ReaderIdentityHostFailure: Error { case mountedScrollUnavailable, providerReadUnavailable }

@Suite("Original native reader identity baseline", .serialized, .timeLimit(.minutes(1)))
@MainActor
struct BoundReaderIdentityHostTests {
    @Test(arguments: ReaderSectionIdentityFixtureKind.allCases)
    func originalMountedReaderRetainsDistinctBoundAdjacentSections(
        kind: ReaderSectionIdentityFixtureKind
    ) async throws {
        let fixture = try await OriginalReaderIdentityFixture.makePaginated(kind)
        let pair = kind.references
        if kind != .ordinaryBound {
            try #require(pair.initial == pair.next)
            try #require(!pair.initial.utf8.elementsEqual(pair.next.utf8))
        }
        let host = NativeReaderIdentityHost(fixture: fixture)
        defer { host.close() }
        try await host.waitForReadCount(kind.isBound ? 2 : 1)
        let geometry = try await host.observedScrollGeometry(minimumContentHeight: 1)
        let snapshot = try #require(fixture.session.snapshot(
            for: fixture.selection, validatedSource: kind.isBound ? fixture.source : nil))
        let references = await fixture.counter.references
        print("READER_NATIVE_ADJACENT_SECTION", kind.rawValue,
              "request_utf8", references.map { Array($0.utf8) },
              "section_utf8", snapshot.sections.map { Array($0.sectionRef.utf8) },
              "rows", snapshot.sections.map { $0.segments.count },
              "content", geometry.contentHeight, "viewport", geometry.viewportHeight)
        if kind.isBound {
            #expect(references.count == 2)
            #expect(references.first?.utf8.elementsEqual(pair.initial.utf8) == true)
            #expect(references.last?.utf8.elementsEqual(pair.next.utf8) == true)
            #expect(snapshot.sections.count == 2,
                    "An actually read distinct bound adjacent section must remain in the original reader")
            #expect(snapshot.sections.last?.sectionRef.utf8.elementsEqual(pair.next.utf8) == true)
            #expect(snapshot.sections.last?.resolvedSource?.canonicalRef.utf8.elementsEqual(pair.next.utf8) == true)
            #expect(geometry.contentHeight > geometry.viewportHeight * 2,
                    "The original native scroll document must render the appended hundred-row section")
            if snapshot.sections.count == 2 && geometry.contentHeight > geometry.viewportHeight * 2 {
                let scrolled = try await host.manuallyScrollToLateRows()
                let late = try #require(fixture.session.snapshot(
                    for: fixture.selection, validatedSource: fixture.source))
                print("READER_NATIVE_ADJACENT_VISIBLE", kind.rawValue,
                      "offset", scrolled.offset,
                      "visible_section_utf8", Array(late.viewport.sectionReference.utf8))
                #expect(late.viewport.sectionReference.utf8.elementsEqual(pair.next.utf8),
                        "Actual native scrolling must publish the distinct next section's original identity")
            }
        } else {
            #expect(!fixture.selection.requiresExactSource)
            #expect(snapshot.sections.count == 1,
                    "Legacy unbound normalized aliases retain their original duplicate behavior")
            #expect(snapshot.sections.first?.resolvedSource == nil)
            #expect(references.count == 1,
                    "The existing legacy normalized document cache remains in use")
        }
    }

    @Test(arguments: ReaderSectionIdentityFixtureKind.allCases)
    func originalMountedReaderPrependsDistinctBoundAdjacentSections(
        kind: ReaderSectionIdentityFixtureKind
    ) async throws {
        let fixture = try await OriginalReaderIdentityFixture.makePaginated(kind, loadingPrevious: true)
        let pair = kind.references
        let host = NativeReaderIdentityHost(fixture: fixture)
        defer { host.close() }
        let initialGeometry = try await host.observedScrollGeometry()
        _ = try await host.manuallyScrollToLateRows()
        try await host.manuallyScrollToStart()
        try await host.waitForReadCount(kind.isBound ? 2 : 1)
        let geometry = try await host.observedScrollGeometry(minimumContentHeight: 1)
        let snapshot = try #require(fixture.session.snapshot(
            for: fixture.selection, validatedSource: kind.isBound ? fixture.source : nil))
        let references = await fixture.counter.references
        print("READER_NATIVE_PREVIOUS_SECTION", kind.rawValue,
              "request_utf8", references.map { Array($0.utf8) },
              "section_utf8", snapshot.sections.map { Array($0.sectionRef.utf8) },
              "rows", snapshot.sections.map { $0.segments.count },
              "before_content", initialGeometry.contentHeight, "content", geometry.contentHeight,
              "offset", geometry.offset, "visible_section_utf8", Array(snapshot.viewport.sectionReference.utf8))
        if kind.isBound {
            #expect(references.count == 2)
            #expect(references.first?.utf8.elementsEqual(pair.next.utf8) == true)
            #expect(references.last?.utf8.elementsEqual(pair.initial.utf8) == true)
            #expect(snapshot.sections.count == 2,
                    "A distinct bound previous section must survive its actual native scroll-triggered read")
            #expect(snapshot.sections.first?.sectionRef.utf8.elementsEqual(pair.initial.utf8) == true)
            #expect(snapshot.sections.first?.resolvedSource?.canonicalRef.utf8.elementsEqual(pair.initial.utf8) == true)
            #expect(geometry.contentHeight > initialGeometry.contentHeight * 1.6,
                    "The original native document must include both hundred-row sections")
            #expect(snapshot.viewport.sectionReference.utf8.elementsEqual(pair.next.utf8),
                    "Prepending preserves the original currently read section's viewport")
        } else {
            #expect(snapshot.sections.count == 1)
            #expect(snapshot.sections.first?.resolvedSource == nil)
            #expect(references.count == 1,
                    "The existing legacy normalized document cache remains in use")
        }
    }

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

enum ReaderPageFailureDirection: String, CaseIterable, Sendable {
    case previous, next
}

private extension ReaderIdentityReadCounter {
    func recordPageAttempt(_ reference: String) -> Int {
        didRead(reference: reference)
        return references.filter { $0.utf8.elementsEqual(reference.utf8) }.count
    }
}

@MainActor
private extension OriginalReaderIdentityFixture {
    static func makeFailingPage(
        _ direction: ReaderPageFailureDirection, cancellation: Bool = false
    ) async throws -> Self {
        let references = ["Recovery Page 1", "Recovery Page 2"]
        let sources = references.map { reference in
            TorahSourceReference(
                providerID: "native-reader-recovery", stableBookID: "fixture/recovery",
                editionID: "original-edition", profileID: "native-component-fixture",
                generationID: "generation-1", canonicalRef: reference
            )
        }
        let documents = sources.enumerated().map { page, source in
            TorahTextDocument(
                providerID: source.providerID, requestedRef: source.canonicalRef,
                canonicalRef: source.canonicalRef, sectionRef: source.canonicalRef,
                segments: (0..<(direction == .next && page == 0 ? 1 : 100)).map { row in
                    TorahTextSegment(
                        canonicalRef: "\(source.canonicalRef):\(row + 1)",
                        text: "Original retained page \(page + 1), row \(row + 1) — מקור עברי",
                        ordinal: row
                    )
                },
                previousSectionRef: direction == .previous && page == 1 ? references[0] : nil,
                nextSectionRef: direction == .next && page == 0 ? references[1] : nil,
                version: .init(language: "he", versionTitle: "Original recovery edition",
                               license: "fixture-license", direction: "rtl")
            )
        }
        let initialIndex = direction == .previous ? 1 : 0
        let adjacentIndex = 1 - initialIndex
        let counter = ReaderIdentityReadCounter()
        let registry = TorahProviderRegistry()
        try await registry.register(.init(
            descriptor: .init(
                id: sources[0].providerID, displayName: "Original reader recovery fixture",
                connectivity: .local, capabilities: [.text], attribution: .init(title: "Fixture")
            ),
            read: { request in
                let attempt = await counter.recordPageAttempt(request.reference)
                guard let index = sources.firstIndex(where: {
                    $0.canonicalRef.utf8.elementsEqual(request.reference.utf8)
                }) else { throw TorahError.noText }
                if index == adjacentIndex && attempt == 1 {
                    if cancellation { throw CancellationError() }
                    throw TorahError.network("Original adjacent-page fixture failure")
                }
                return .init(source: sources[index], document: documents[index])
            }
        ))
        let source = sources[initialIndex]
        return Self(
            source: source,
            selection: TorahInspectorSelection(
                providerID: source.providerID, canonicalRef: source.canonicalRef,
                expectedSource: source
            ),
            repository: TorahInspectorRepository(
                textFetcher: { _, _ in throw TorahError.noText },
                sourceRegistry: registry
            ), session: TorahReaderSessionState(), counter: counter
        )
    }
}

@MainActor
private extension NativeReaderIdentityHost {
    func originalRetryButtons() -> [NSButton] {
        let buttons: [NSButton] = nativeViews(view).compactMap { $0 as? NSButton }
        return buttons.filter { button in
            let identifier = button.accessibilityIdentifier()
            return button.title == "Retry" || identifier.hasPrefix("torah-reader-retry-")
        }
    }

    func describeOriginalControls() -> [[String]] {
        nativeViews(view).compactMap { $0 as? NSButton }.map {
            [String(reflecting: type(of: $0)), $0.title,
             $0.accessibilityIdentifier(), String(describing: $0.frame)]
        }
    }



    // This fixed English native host renders its compact Retry action as a
    // SwiftUI NSView rather than NSButton. Retained host PNGs and native frames
    // bind these bounds to the visible action; no private SwiftUI class or
    // implementation callback is used. Provider output proves the click route.
    func originalRenderedPageRetryTargets() -> [NSView] {
        nativeViews(view).filter { child in
            guard !child.isHiddenOrHasHiddenAncestor else { return false }
            let rect = child.convert(child.bounds, to: view)
            return rect.width > 32 && rect.width < 100
                && rect.height >= 20 && rect.height < 32
                && rect.minX >= 0 && rect.maxX < 120
                && rect.intersects(view.bounds)
        }
    }


    func recordRetryViewportTransition(_ direction: ReaderPageFailureDirection) async throws {
        for sample in 0..<4 {
            for _ in 0..<12 {
                serviceNativeEvents()
                await Task.yield()
            }
            let geometry = try await observedScrollGeometry()
            let snapshot = fixture.session.snapshot(
                for: fixture.selection, validatedSource: fixture.source)
            print("READER_NATIVE_RETRY_TRANSITION", direction.rawValue, sample,
                  "offset", geometry.offset, "content", geometry.contentHeight,
                  "saved_section", snapshot?.viewport.sectionReference ?? "<none>",
                  "saved_segment", snapshot?.viewport.segmentReference ?? "<none>",
                  "saved_relative", snapshot?.viewport.relativePosition ?? -1)
            try await Task.sleep(for: .milliseconds(100))
        }
    }

    func pressOriginalPageRetry(_ target: NSView) throws {
        let point = target.convert(
            NSPoint(x: target.bounds.midX, y: target.bounds.midY), to: view)
        let hit = try #require(view.hitTest(view.convert(point, to: view.superview)))
        try #require(hit.window === window)
        let location = view.convert(point, to: nil)
        let timestamp = ProcessInfo.processInfo.systemUptime
        let down = try #require(NSEvent.mouseEvent(
            with: .leftMouseDown, location: location, modifierFlags: [],
            timestamp: timestamp, windowNumber: window.windowNumber,
            context: nil, eventNumber: 1, clickCount: 1, pressure: 1
        ))
        let up = try #require(NSEvent.mouseEvent(
            with: .leftMouseUp, location: location, modifierFlags: [],
            timestamp: timestamp + 0.01, windowNumber: window.windowNumber,
            context: nil, eventNumber: 2, clickCount: 1, pressure: 0
        ))
        print("READER_NATIVE_PAGE_ACTION_EVENT",
              "target", String(reflecting: type(of: target)),
              "target_rect", target.convert(target.bounds, to: view),
              "host_point", point, "window_point", location,
              "hit", String(reflecting: type(of: hit)))
        window.sendEvent(down)
        window.sendEvent(up)
    }

    func capturePageFailurePresentation(_ direction: ReaderPageFailureDirection, stage: String = "before") throws {
        guard let evidencePath = ProcessInfo.processInfo.environment["PINKHA_READER_EVIDENCE_ROOT"] else { return }
        let root = URL(fileURLWithPath: evidencePath, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        view.layoutSubtreeIfNeeded()
        view.displayIfNeeded()
        let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        view.cacheDisplay(in: view.bounds, to: bitmap)
        let png = try #require(bitmap.representation(using: .png, properties: [:]))
        try png.write(to: root.appendingPathComponent("page-failure-\(direction.rawValue)-\(stage).png"))
        let hierarchy = nativeViews(view).map { child in
            [String(reflecting: type(of: child)),
             String(describing: child.frame),
             String(describing: child.convert(child.bounds, to: view)),
             "flipped=\(child.isFlipped)",
             "hidden=\(child.isHidden)"].joined(separator: " | ")
        }.joined(separator: "\n")
        try hierarchy.write(to: root.appendingPathComponent("page-failure-\(direction.rawValue)-\(stage)-views.txt"), atomically: true, encoding: .utf8)
        print("READER_NATIVE_PAGE_PRESENTATION", direction.rawValue,
              "bitmap", bitmap.pixelsWide, bitmap.pixelsHigh,
              "host_bounds", view.bounds, "host_flipped", view.isFlipped)
    }

    func reachFailedPage(_ direction: ReaderPageFailureDirection) async throws {
        if direction == .previous {
            _ = try await manuallyScrollToLateRows()
            try await manuallyScrollToStart()
        }
        try await waitForReadCount(2)
        _ = try await observedScrollGeometry(minimumContentHeight: 1)
    }
}

extension BoundReaderIdentityHostTests {
    @Test(arguments: [ReaderPageFailureDirection.previous])
    func originalMountedReaderExposesAndRetriesFailedAdjacentPage(
        direction: ReaderPageFailureDirection
    ) async throws {
        let fixture = try await OriginalReaderIdentityFixture.makeFailingPage(direction)
        let host = NativeReaderIdentityHost(fixture: fixture)
        defer { host.close() }
        try await host.reachFailedPage(direction)

        let before = try #require(fixture.session.snapshot(
            for: fixture.selection, validatedSource: fixture.source))
        let readsBefore = await fixture.counter.references
        try host.capturePageFailurePresentation(direction)
        let retryTargets = host.originalRenderedPageRetryTargets()
        print("READER_NATIVE_PAGE_FAILURE", direction.rawValue,
              "reads", readsBefore, "retained", before.sections.map(\.sectionRef),
              "rows", before.sections.map { $0.segments.count },
              "before_viewport", String(describing: before.viewport),
              "controls", host.describeOriginalControls())
        #expect(readsBefore.count == 2)
        #expect(before.sections.count == 1, "The already read source must survive the failed adjacent read")
        #expect(before.sections[0].sectionRef.utf8.elementsEqual(fixture.source.canonicalRef.utf8))
        #expect(retryTargets.count == 1,
                "A real adjacent-page failure must expose an original native Retry action")
        guard let retry = retryTargets.first else { return }

        try host.pressOriginalPageRetry(retry)
        try await host.waitForReadCount(3)
        let afterGeometry = try await host.observedScrollGeometry()
        let after = try #require(fixture.session.snapshot(
            for: fixture.selection, validatedSource: fixture.source))
        let readsAfter = await fixture.counter.references
        try host.capturePageFailurePresentation(direction, stage: "after")
        try await host.recordRetryViewportTransition(direction)
        print("READER_NATIVE_PAGE_RETRY", direction.rawValue,
              "reads", readsAfter, "retained", after.sections.map(\.sectionRef),
              "rows", after.sections.map { $0.segments.count },
              "content", afterGeometry.contentHeight, "offset", afterGeometry.offset,
              "visible", after.viewport.sectionReference,
              "remaining_controls", host.describeOriginalControls())
        #expect(readsAfter.count == 3)
        #expect(readsAfter[1].utf8.elementsEqual(readsAfter[2].utf8),
                "Retry must re-enter the same original adjacent source")
        #expect(after.sections.map(\.sectionRef) == ["Recovery Page 1", "Recovery Page 2"])
        #expect(after.sections.allSatisfy { $0.resolvedSource?.editionID == fixture.source.editionID })
        #expect(afterGeometry.contentHeight > afterGeometry.viewportHeight * 2)
        #expect(host.originalRenderedPageRetryTargets().isEmpty, "A successful retry clears its failed-page action")
        if direction == .previous {
            #expect(after.viewport.sectionReference.utf8.elementsEqual(fixture.source.canonicalRef.utf8),
                    "Prepending after Retry preserves the current source viewport")
        }
    }

    @Test(arguments: ReaderPageFailureDirection.allCases)
    func originalMountedReaderKeepsCancelledAdjacentReadSilent(
        direction: ReaderPageFailureDirection
    ) async throws {
        let fixture = try await OriginalReaderIdentityFixture.makeFailingPage(direction, cancellation: true)
        let host = NativeReaderIdentityHost(fixture: fixture)
        defer { host.close() }
        try await host.reachFailedPage(direction)
        let retained = try #require(fixture.session.snapshot(
            for: fixture.selection, validatedSource: fixture.source))
        let reads = await fixture.counter.references
        print("READER_NATIVE_PAGE_CANCELLATION", direction.rawValue,
              "reads", reads, "retained", retained.sections.map(\.sectionRef),
              "controls", host.describeOriginalControls())
        #expect(reads.count == 2)
        #expect(retained.sections.count == 1)
        #expect(retained.sections[0].sectionRef.utf8.elementsEqual(fixture.source.canonicalRef.utf8))
        #expect(host.originalRetryButtons().isEmpty,
                "Cancellation keeps the original silent behavior and is not presented as provider failure")
    }
}

#endif

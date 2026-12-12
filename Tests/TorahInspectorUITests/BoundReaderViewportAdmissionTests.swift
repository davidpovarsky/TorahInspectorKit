import Foundation
import Testing
import TorahInspectorCore
@testable import TorahInspectorUI

@Suite("Original bound reader viewport admission") @MainActor
struct BoundReaderViewportAdmissionTests {
    @Test(arguments: ExactMatchingReferences.allCases, ViewportReferenceMismatch.allCases)
    func boundPaginationDropsAnAnchorWhoseExactAddressIsAbsent(
        references: ExactMatchingReferences, mismatch: ViewportReferenceMismatch
    ) async throws {
        let pair = references.pair
        try #require(pair.other == pair.requested)
        try #require(!pair.other.utf8.elementsEqual(pair.requested.utf8))
        let originalSource = viewportSource("Original read")
        let currentSource = viewportSource("Current read")
        let oldSection = mismatch == .section ? pair.requested : "Shared section"
        let newSection = mismatch == .section ? pair.other : "Shared section"
        let oldSegment = mismatch == .segment ? pair.requested : "Anchor segment"
        let newSegment = mismatch == .segment ? pair.other : "Anchor segment"
        let preferred = "Current preferred"
        let originalRead = ViewportFixtureRead(source: originalSource,
            document: viewportDocument(source: originalSource, section: oldSection,
                references: [oldSegment, preferred]))
        let currentRead = ViewportFixtureRead(source: currentSource,
            document: viewportDocument(source: currentSource, section: newSection,
                references: [newSegment, preferred]))
        let repository = try await viewportRepository([originalRead, currentRead])
        let selection = TorahInspectorSelection(providerID: originalSource.providerID,
            canonicalRef: originalSource.canonicalRef, preferredSegmentRef: preferred,
            expectedSource: originalSource)
        let original = try await repository.document(for: selection)
        let mounted = try await repository.document(for: currentSource.canonicalRef, continuing: selection)
        #expect(original.resolvedSource == originalSource)
        #expect(mounted.resolvedSource == currentSource)
        let saved = TorahReaderViewport(providerID: originalSource.providerID,
            sectionReference: oldSection, segmentReference: oldSegment,
            relativePosition: 0.42, loadedSectionReferences: [oldSection])
        #expect(saved.isLoaded(in: [original]))
        let session = TorahReaderSessionState()
        session.save(selection: selection, sections: [original], viewport: saved)

        // These are the actual admission methods called before the original
        // reader preserves/restores its pagination anchor.
        #expect(!saved.isLoaded(in: [mounted]))
        let fallback = try #require(session.viewportForPagination(
            for: selection, mountedSections: [mounted]))
        #expect(fallback.segmentReference.utf8.elementsEqual(preferred.utf8))
        #expect(fallback.sectionReference.utf8.elementsEqual(newSection.utf8))
        #expect(fallback.relativePosition == 0.18)
        #expect(fallback.isLoaded(in: [mounted]))
    }

    @Test(arguments: ExactMatchingReferences.allCases)
    func boundFallbackDoesNotInventAnEquivalentSegment(
        references: ExactMatchingReferences
    ) async throws {
        let pair = references.pair
        let source = viewportSource("Current section")
        let repository = try await viewportRepository([
            .init(source: source, document: viewportDocument(
                source: source, section: "Current section", references: [pair.other]))
        ])
        let selection = TorahInspectorSelection(providerID: source.providerID,
            canonicalRef: source.canonicalRef, preferredSegmentRef: pair.requested,
            expectedSource: source)
        let mounted = try await repository.document(for: selection)
        #expect(mounted.resolvedSource == source)
        #expect(!selection.prefers(mounted.segments[0]))
        let session = TorahReaderSessionState()
        #expect(session.viewportForPagination(for: selection, mountedSections: [mounted]) == nil)
    }

    @Test(arguments: ExactMatchingReferences.allCases)
    func legacyViewportAndFallbackKeepExistingEquivalentMatching(
        references: ExactMatchingReferences
    ) async throws {
        let pair = references.pair
        let source = viewportSource("Legacy read")
        let document = viewportDocument(source: source, section: pair.other, references: [pair.other])
        let repository = TorahInspectorRepository(textFetcher: { _, _ in document })
        let selection = TorahInspectorSelection(providerID: source.providerID,
            canonicalRef: source.canonicalRef, preferredSegmentRef: pair.requested)
        let mounted = try await repository.document(for: selection)
        #expect(mounted.resolvedSource == nil)
        let saved = TorahReaderViewport(providerID: source.providerID,
            sectionReference: pair.requested, segmentReference: pair.requested,
            relativePosition: 0.42, loadedSectionReferences: [pair.requested])
        #expect(saved.isLoaded(in: [mounted]))
        let session = TorahReaderSessionState()
        session.save(selection: selection, sections: [mounted], viewport: saved)
        #expect(session.viewportForPagination(for: selection, mountedSections: [mounted]) == saved)
        let fresh = TorahReaderSessionState()
        let fallback = try #require(fresh.viewportForPagination(for: selection, mountedSections: [mounted]))
        #expect(fallback.segmentReference.utf8.elementsEqual(pair.requested.utf8))
        #expect(fallback.relativePosition == 0.18)
    }

    @Test(arguments: ExactMatchingReferences.allCases)
    func exactBoundAnchorRetainsPositionAndOriginalEditionAdmission(
        references: ExactMatchingReferences
    ) async throws {
        let exact = references.pair.requested
        let source = viewportSource("Exact read")
        let repository = try await viewportRepository([
            .init(source: source, document: viewportDocument(
                source: source, section: exact, references: [exact]))
        ])
        let selection = TorahInspectorSelection(providerID: source.providerID,
            canonicalRef: source.canonicalRef, preferredSegmentRef: exact,
            expectedSource: source)
        let mounted = try await repository.document(for: selection)
        let saved = TorahReaderViewport(providerID: source.providerID,
            sectionReference: exact, segmentReference: exact,
            relativePosition: 0.42, loadedSectionReferences: [exact])
        let session = TorahReaderSessionState()
        session.save(selection: selection, sections: [mounted], viewport: saved)
        #expect(saved.isLoaded(in: [mounted]))
        #expect(session.viewportForPagination(for: selection, mountedSections: [mounted]) == saved)
        #expect(session.snapshot(for: selection) == nil)
        #expect(session.snapshot(for: selection, validatedSource: source) != nil)
        #expect(session.snapshot(for: selection, validatedSource:
            viewportSource(source.canonicalRef, edition: "different-edition")) == nil)
        #expect(session.snapshot(for: selection, validatedSource:
            viewportSource(source.canonicalRef, generation: "different-generation")) == nil)
    }
}

enum ViewportReferenceMismatch: String, CaseIterable, Sendable {
    case section
    case segment
}

private struct ViewportFixtureRead: Sendable {
    let source: TorahSourceReference
    let document: TorahTextDocument
}

private func viewportSource(
    _ reference: String, edition: String = "original-edition", generation: String = "generation-1"
) -> TorahSourceReference {
    .init(providerID: "viewport-fixture", stableBookID: "original-book", editionID: edition,
        profileID: "native-component-fixture", generationID: generation, canonicalRef: reference)
}

private func viewportDocument(
    source: TorahSourceReference, section: String, references: [String]
) -> TorahTextDocument {
    .init(providerID: source.providerID, requestedRef: source.canonicalRef,
        canonicalRef: source.canonicalRef, sectionRef: section,
        segments: references.enumerated().map {
            .init(canonicalRef: $0.element, text: "מקור \($0.offset)", ordinal: $0.offset)
        }, version: .init(language: "he", versionTitle: "Original fixture edition", direction: "rtl"))
}

@MainActor
private func viewportRepository(_ reads: [ViewportFixtureRead]) async throws -> TorahInspectorRepository {
    let registry = TorahProviderRegistry()
    try await registry.register(.init(
        descriptor: .init(id: "viewport-fixture", displayName: "Original viewport fixture",
            connectivity: .local, capabilities: [.text], attribution: .init(title: "Fixture")),
        read: { request in
            guard let read = reads.first(where: {
                $0.source.canonicalRef.utf8.elementsEqual(request.reference.utf8)
            }) else { throw TorahError.noText }
            return .init(source: read.source, document: read.document)
        }))
    return TorahInspectorRepository(textFetcher: { _, _ in throw TorahError.noText }, sourceRegistry: registry)
}

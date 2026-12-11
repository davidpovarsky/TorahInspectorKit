import Foundation
import Testing
import TorahInspectorCore
@testable import TorahInspectorUI

@Suite("Original exact source segment matching") @MainActor
struct ExactSourceSegmentMatchingTests {
    @Test(arguments: ExactMatchingReferences.allCases, ExactMatchingBinding.allCases)
    func boundRegistryReadSelectsTheExactSegment(
        references: ExactMatchingReferences, binding: ExactMatchingBinding
    ) async throws {
        let pair = references.pair
        try requireEquivalentButDistinct(pair)
        let source = exactMatchingSource(pair.requested)
        let document = exactMatchingDocument(source: source, section: "Original section", segments: [
            .init(canonicalRef: pair.other, text: "טקסט ממקור אחר", ordinal: 0),
            .init(canonicalRef: pair.requested, text: "הטקסט המדויק", ordinal: 1)
        ])
        let registry = try await exactMatchingRegistry(source: source, document: document)
        let repository = TorahInspectorRepository(
            textFetcher: { _, _ in throw TorahError.noText }, sourceRegistry: registry)
        let selection = binding.selection(source)
        let resolved = try await repository.document(for: selection)
        #expect(resolved.resolvedSource == source)
        #expect(resolved.segments.count == 2)
        #expect(!selection.prefers(resolved.segments[0]))
        #expect(selection.prefers(resolved.segments[1]))

        let selected = try #require(TorahInspectorSegmentResolver.segment(
            in: resolved, preferredReference: pair.requested))
        #expect(selected.canonicalRef.utf8.elementsEqual(pair.requested.utf8))
        #expect(selected.text == "הטקסט המדויק")

        // This is the existing transfer constructor used by original actions.
        let transfer = TorahSourceTransfer(segment: selected, document: resolved)
        let decoded = try JSONDecoder().decode(TorahSourceTransfer.self,
            from: JSONEncoder().encode(transfer))
        #expect(decoded.canonicalRef.utf8.elementsEqual(pair.requested.utf8))
        #expect(decoded.sourceContext == source)
        #expect(decoded.text == "הטקסט המדויק")
        #expect(decoded.license == "fixture-license")
        let citation = try await registry.citation(for: source)
        #expect(citation.text == "הטקסט המדויק")
        #expect(citation.source == source)
    }

    @Test(arguments: ExactMatchingReferences.allCases)
    func boundSectionDoesNotSubstituteAnEquivalentReference(
        references: ExactMatchingReferences
    ) async throws {
        let pair = references.pair
        try requireEquivalentButDistinct(pair)
        let source = exactMatchingSource(pair.other)
        let document = exactMatchingDocument(source: source, section: pair.other, segments: [
            .init(canonicalRef: pair.other, text: "טקסט ממקור אחר", ordinal: 0)
        ])
        let registry = try await exactMatchingRegistry(source: source, document: document)
        let repository = TorahInspectorRepository(
            textFetcher: { _, _ in throw TorahError.noText }, sourceRegistry: registry)
        // A bound section may prefer a segment; an absent exact segment must
        // not become a different segment or a canonically equivalent section.
        let selection = TorahInspectorSelection(providerID: source.providerID,
            canonicalRef: source.canonicalRef, preferredSegmentRef: pair.requested,
            sourceContext: source)
        let resolved = try await repository.document(for: selection)
        #expect(resolved.resolvedSource == source)
        #expect(!selection.prefers(resolved.segments[0]))
        #expect(TorahInspectorSegmentResolver.segment(
            in: resolved, preferredReference: pair.requested) == nil)
    }

    @Test(arguments: ExactMatchingReferences.allCases)
    func legacyUnboundReadKeepsExistingEquivalentReferenceMatching(
        references: ExactMatchingReferences
    ) async throws {
        let pair = references.pair
        try requireEquivalentButDistinct(pair)
        let source = exactMatchingSource(pair.other)
        let document = exactMatchingDocument(source: source, section: pair.other, segments: [
            .init(canonicalRef: pair.other, text: "טקסט ישן", ordinal: 0)
        ])
        let repository = TorahInspectorRepository(textFetcher: { _, _ in document })
        let selection = TorahInspectorSelection(providerID: source.providerID,
            canonicalRef: source.canonicalRef, preferredSegmentRef: pair.requested)
        let resolved = try await repository.document(for: selection)
        #expect(resolved.resolvedSource == nil)
        #expect(!selection.requiresExactSource)
        #expect(selection.prefers(resolved.segments[0]))
        #expect(TorahInspectorSegmentResolver.segment(
            in: resolved, preferredReference: pair.requested)?.text == "טקסט ישן")
    }

    @Test func ordinaryBoundReferenceRemainsAvailable() async throws {
        let source = exactMatchingSource("Book 1")
        let document = exactMatchingDocument(source: source, section: "Book 1", segments: [
            .init(canonicalRef: "Book 1:1", text: "א", ordinal: 0),
            .init(canonicalRef: "Book 1:2", text: "ב", ordinal: 1)
        ])
        let registry = try await exactMatchingRegistry(source: source, document: document)
        let repository = TorahInspectorRepository(
            textFetcher: { _, _ in throw TorahError.noText }, sourceRegistry: registry)
        let selection = TorahInspectorSelection(providerID: source.providerID,
            canonicalRef: source.canonicalRef, preferredSegmentRef: "Book 1:2",
            expectedSource: source)
        let resolved = try await repository.document(for: selection)
        #expect(!selection.prefers(resolved.segments[0]))
        #expect(selection.prefers(resolved.segments[1]))
        #expect(TorahInspectorSegmentResolver.segment(
            in: resolved, preferredReference: "Book 1:2")?.text == "ב")
        let sectionOnly = TorahInspectorSelection(source: source)
        #expect(!sectionOnly.prefers(resolved.segments[0]))
    }
}

enum ExactMatchingReferences: String, CaseIterable, Sendable {
    case composedLatin
    case reorderedHebrewMarks

    var pair: (other: String, requested: String) {
        switch self {
        case .composedLatin:
            return ("Caf\u{00E9} 1:1", "Cafe\u{0301} 1:1")
        case .reorderedHebrewMarks:
            return ("\u{05E9}\u{05C1}\u{05B8} 1:1", "\u{05E9}\u{05B8}\u{05C1} 1:1")
        }
    }
}

enum ExactMatchingBinding: String, CaseIterable, Sendable {
    case expectedSource
    case sourceContext

    func selection(_ source: TorahSourceReference) -> TorahInspectorSelection {
        switch self {
        case .expectedSource:
            return .init(source: source)
        case .sourceContext:
            return .init(providerID: source.providerID, canonicalRef: source.canonicalRef,
                preferredSegmentRef: source.canonicalRef, sourceContext: source)
        }
    }
}

private func requireEquivalentButDistinct(_ pair: (other: String, requested: String)) throws {
    try #require(pair.other == pair.requested)
    try #require(!pair.other.utf8.elementsEqual(pair.requested.utf8))
}

private func exactMatchingSource(_ reference: String) -> TorahSourceReference {
    .init(providerID: "original-fixture", stableBookID: "fixture/book", editionID: "original-edition",
        profileID: "native-component-fixture", generationID: "generation-1", canonicalRef: reference)
}

private func exactMatchingDocument(
    source: TorahSourceReference, section: String, segments: [TorahTextSegment]
) -> TorahTextDocument {
    .init(providerID: source.providerID, requestedRef: source.canonicalRef,
        canonicalRef: section, sectionRef: section, segments: segments,
        version: .init(language: "he", versionTitle: "Original fixture edition",
            license: "fixture-license", direction: "rtl"))
}

private func exactMatchingRegistry(
    source: TorahSourceReference, document: TorahTextDocument
) async throws -> TorahProviderRegistry {
    let registry = TorahProviderRegistry()
    try await registry.register(.init(
        descriptor: .init(id: source.providerID, displayName: "Original registry fixture",
            connectivity: .local, capabilities: [.text], attribution: .init(title: "Fixture")),
        read: { _ in .init(source: source, document: document) }))
    return registry
}

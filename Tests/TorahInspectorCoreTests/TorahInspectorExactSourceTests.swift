import Foundation
import Testing
@testable import TorahInspectorCore

@Suite("Inspector exact source reads and transfers") @MainActor
struct TorahInspectorExactSourceTests {
    @Test func searchSelectionAndActualTransferKeepEditionBytesAndLegacyDecode() async throws {
        let source = exactSource(edition: "מהדורה א")
        let registry = TorahProviderRegistry()
        let original = ExactSourceFixture(source)
        try await registry.register(original.registration())
        let hit = TorahSearchHit(searchProviderID: "zayit", source: source,
            title: "ספר", snippet: "A preview is not quote text")
        let selection = TorahInspectorSelection(source: hit.source)
        let other = TorahInspectorSelection(source: exactSource(edition: "מהדורה ב"))
        #expect(selection != other && selection.id != other.id)
        let composed = TorahInspectorSelection(providerID: "otzaria", canonicalRef: "é", sourceContext: source)
        let decomposed = TorahInspectorSelection(providerID: "otzaria", canonicalRef: "e\u{301}", sourceContext: source)
        #expect(composed != decomposed && composed.id != decomposed.id)
        let repository = TorahInspectorRepository(textFetcher: { _, _ in throw TorahError.noText },
            sourceRegistry: registry)
        let document = try await repository.document(for: selection)
        let segment = try #require(document.segments.first)
        let transfer = TorahSourceTransfer(segment: segment, document: document)
        let decoded = try JSONDecoder().decode(TorahSourceTransfer.self, from: JSONEncoder().encode(transfer))
        #expect(decoded.sourceContext == source)
        #expect(decoded.text == "בְּרֵאשִׁית" && decoded.text != hit.snippet)
        #expect(decoded.versionTitle == "Original edition label")
        let citation = try await registry.citation(for: source)
        #expect(citation.source == decoded.sourceContext && citation.text == decoded.text)
        var legacy = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(transfer)) as? [String: Any])
        legacy.removeValue(forKey: "sourceContext")
        let old = try JSONDecoder().decode(TorahSourceTransfer.self,
            from: JSONSerialization.data(withJSONObject: legacy))
        #expect(old.sourceContext == nil && old.text == transfer.text)
        #expect(TorahInspectorSelection(providerID: "otzaria", canonicalRef: "Book 1").id == "otzaria:section:Book 1:")
    }

    @Test func strictRepositoryRefusesUnversionedCacheAndMissingBridge() async throws {
        let source = exactSource()
        let original = ExactSourceFixture(source)
        let legacy = ExactLegacyFixture()
        let registry = TorahProviderRegistry()
        try await registry.register(original.registration())
        let repository = TorahInspectorRepository(
            textFetcher: { reference, _ in await legacy.fetch(reference) },
            linksFetcher: { _, _ in await legacy.links() }, sourceRegistry: registry)
        _ = try await repository.document(for: source.canonicalRef, providerID: source.providerID)
        let selection = TorahInspectorSelection(source: source)
        for changed in [exactSource(edition: "wrong"), exactSource(profile: "other"),
                        exactSource(generation: "generation-2"), exactSource(book: "other-book")] {
            await original.set(changed)
            await #expect(throws: TorahProviderError.staleSource) { try await repository.document(for: selection) }
        }
        #expect(await legacy.reads == 1)
        await original.set(source)
        _ = try await repository.links(for: selection)
        #expect(await original.linkSources == [source])
        #expect(await legacy.linkCalls == 0)
        let unsupported = TorahInspectorRepository(textFetcher: { reference, _ in await legacy.fetch(reference) })
        await #expect(throws: TorahProviderError.capabilityUnavailable("otzaria")) {
            try await unsupported.document(for: selection)
        }
        #expect(await legacy.reads == 1)
    }

    @Test func adjacentOriginalReferenceKeepsResolvedEditionAndGeneration() async throws {
        let source = exactSource(generation: nil)
        let original = ExactSourceFixture(exactSource())
        let registry = TorahProviderRegistry()
        try await registry.register(original.registration())
        let repository = TorahInspectorRepository(textFetcher: { _, _ in throw TorahError.noText },
            sourceRegistry: registry)
        let first = try await repository.document(for: TorahInspectorSelection(source: source))
        let actual = try #require(first.resolvedSource)
        #expect(actual.generationID == "generation-1")
        let continuing = TorahInspectorSelection(source: actual)
        let next = exactSource(reference: "Book 2")
        await original.set(next)
        let second = try await repository.document(for: "Book 2", continuing: continuing)
        #expect(second.resolvedSource == next)
        #expect(await original.lastExpected == nil)
        #expect(await original.lastContext == actual)
        for wrong in [exactSource(reference: "Book 2", edition: "fallback"),
                      exactSource(reference: "Book 2", generation: "generation-2"),
                      exactSource(reference: "Book 2", book: "foreign"),
                      exactSource(reference: "Book 2", profile: "other"),
                      exactSource(reference: "An unrequested neighbor")] {
            await original.set(wrong)
            await #expect(throws: TorahProviderError.staleSource) {
                try await repository.document(for: "Book 2", continuing: continuing)
            }
        }
    }

    @Test func missingNotesCapabilityIsNotAnEmptyOriginalNotesResult() async throws {
        let selection = TorahInspectorSelection(source: exactSource())
        let absent = TorahInspectorRepository(textFetcher: { _, _ in throw TorahError.noText })
        await #expect(throws: TorahProviderError.capabilityUnavailable("otzaria")) {
            try await absent.notes(for: selection)
        }
        #expect(absent.cachedNotes(for: selection) == nil)

        let providerOnly = TorahInspectorRepository(provider: ExactReferenceProvider())
        await #expect(throws: TorahProviderError.capabilityUnavailable("otzaria")) {
            try await providerOnly.notes(for: selection)
        }

        let original = ExactLegacyFixture()
        let supported = TorahInspectorRepository(textFetcher: { _, _ in throw TorahError.noText },
            notesFetcher: { _ in await original.notes() })
        let notes = try await supported.notes(for: selection)
        #expect(notes.isEmpty)
        #expect(supported.cachedNotes(for: selection)?.isEmpty == true)
        #expect(await original.noteCalls == 1)
        let related = try await absent.relatedDocuments(for: selection)
        #expect(related == .unavailable)
    }
}

private func exactSource(reference: String = "Book 1", edition: String = "base",
                         generation: String? = "generation-1", book: String = "original/path",
                         profile: String = "fixture") -> TorahSourceReference {
    .init(providerID: "otzaria", stableBookID: book, editionID: edition,
          profileID: profile, generationID: generation, canonicalRef: reference)
}

private func exactDocument(_ source: TorahSourceReference) -> TorahTextDocument {
    .init(providerID: source.providerID, requestedRef: source.canonicalRef,
          canonicalRef: source.canonicalRef, sectionRef: source.canonicalRef,
          segments: [.init(canonicalRef: source.canonicalRef, text: "בְּרֵאשִׁית", ordinal: 0)],
          version: .init(language: "he", versionTitle: "Original edition label", license: "fixture", direction: "rtl"))
}

private actor ExactSourceFixture {
    var source: TorahSourceReference
    var linkSources: [TorahSourceReference] = []
    var lastExpected: TorahSourceReference?
    var lastContext: TorahSourceReference?
    init(_ source: TorahSourceReference) { self.source = source }
    func set(_ value: TorahSourceReference) { source = value }
    func read(_ request: TorahReadRequest) -> TorahResolvedText {
        lastExpected = request.expectedSource; lastContext = request.sourceContext
        return .init(source: source, document: exactDocument(source))
    }
    func links(_ source: TorahSourceReference) -> [TorahLinkedSource] { linkSources.append(source); return [] }
    nonisolated func registration() -> TorahProviderRegistration {
        .init(descriptor: .init(id: "otzaria", displayName: "Otzaria", connectivity: .local,
            capabilities: [.text, .links], attribution: .init(title: "Fixture")),
            read: { request in await self.read(request) }, links: { source in await self.links(source) })
    }
}

private actor ExactLegacyFixture {
    var reads = 0
    var linkCalls = 0
    var noteCalls = 0
    func fetch(_ reference: String) -> TorahTextDocument { reads += 1; return exactDocument(exactSource(reference: reference, edition: "legacy")) }
    func links() -> [TorahLinkedSource] { linkCalls += 1; return [] }
    func notes() -> [TorahInspectorNote] { noteCalls += 1; return [] }
}

private struct ExactReferenceProvider: TorahInspectorProvider {
    let providerID = "otzaria"
    func fetchText(reference: String, request: TorahTextRequest) async throws -> TorahTextDocument {
        exactDocument(exactSource(reference: reference))
    }
    func links(for reference: String) async throws -> [TorahLinkedSource] { [] }
    func topics(for reference: String) async throws -> [TorahLinkedTopic] { [] }
}

import Foundation
import Testing
@testable import TorahInspectorCore

@Suite("PRO02 provider registry")
struct TorahProviderRegistryTests {
    private static let source = TorahSourceReference(providerID: "otzaria", stableBookID: "sha-book-1",
        editionID: "מקרא", profileID: "miniTest10", generationID: "generation-1",
        canonicalRef: "otzaria:v1:1:0", sectionRef: "otzaria:v1:1:0", startLine: 0)

    private static func resolved(source: TorahSourceReference = source, text: String = "בְּרֵאשִׁית בָּרָא") -> TorahResolvedText {
        .init(source: source, document: .init(providerID: source.providerID, requestedRef: source.canonicalRef,
            canonicalRef: source.canonicalRef, sectionRef: source.sectionRef ?? source.canonicalRef,
            segments: [.init(canonicalRef: source.canonicalRef, text: text, ordinal: 0)],
            version: .init(language: "he", versionTitle: source.editionID, license: "Fixture", direction: "rtl")))
    }

    private static func descriptor(_ id: String, capabilities: TorahProviderCapabilities,
                                   online: Bool = false) -> TorahProviderDescriptor {
        .init(id: id, displayName: id, connectivity: online ? .online : .local, capabilities: capabilities,
              attribution: .init(title: "Original source"), corpusID: online ? nil : "otzaria")
    }

    private static func textProvider(_ read: TorahProviderRegistration.Read? = nil) -> TorahProviderRegistration {
        .init(descriptor: descriptor("otzaria", capabilities: [.text]), read: read ?? { _ in resolved() })
    }

    @Test func rejectsInventedCapabilitiesAndDuplicateProviders() async throws {
        let registry = TorahProviderRegistry()
        await #expect(throws: TorahProviderError.self) {
            try await registry.register(.init(descriptor: Self.descriptor("empty", capabilities: [.topics])))
        }
        try await registry.register(Self.textProvider())
        await #expect(throws: TorahProviderError.duplicateProvider("otzaria")) {
            try await registry.register(Self.textProvider())
        }
    }

    @Test func offlineSearchNeverCallsOnlineProviderAndKeepsLocalProvenance() async throws {
        let registry = TorahProviderRegistry()
        let online = PRO02Count()
        try await registry.register(Self.textProvider())
        let hit = TorahSearchHit(searchProviderID: "zayit", source: Self.source,
                                  title: "בראשית", snippet: "בראשית mixed RTL 12")
        try await registry.register(.init(descriptor: Self.descriptor("zayit", capabilities: [.search]),
            search: { request in
                #expect(request.query == "בְּרֵאשִׁית mixed")
                return .init(hits: [hit])
            }))
        try await registry.register(.init(descriptor: Self.descriptor("sefaria", capabilities: [.search], online: true),
            search: { _ in await online.increment(); return .init(hits: []) }))
        let page = try await registry.search(.init(query: "בְּרֵאשִׁית mixed"))
        #expect(page.hits == [hit])
        #expect(page.hits.first?.source.providerID == "otzaria")
        #expect(page.searchedProviderIDs == ["zayit"])
        #expect(page.failures == [.init(providerID: "sefaria", error: .networkDisabled("sefaria"))])
        #expect(await online.value == 0)
    }

    @Test func unknownCapabilitiesAreUnavailableRatherThanFabricatedEmptyData() async throws {
        let registry = TorahProviderRegistry()
        try await registry.register(Self.textProvider())
        await #expect(throws: TorahProviderError.capabilityUnavailable("otzaria")) {
            try await registry.topics(for: Self.source)
        }
        await #expect(throws: TorahProviderError.capabilityUnavailable("otzaria")) {
            try await registry.links(for: Self.source)
        }
    }

    @Test func citationReadsExactHebrewTextInsteadOfTrustingSearchSnippet() async throws {
        let registry = TorahProviderRegistry()
        let reads = PRO02Count()
        try await registry.register(Self.textProvider { _ in await reads.increment(); return Self.resolved() })
        try await registry.register(.init(descriptor: Self.descriptor("zayit", capabilities: [.search]),
            search: { _ in .init(hits: [.init(searchProviderID: "zayit", source: Self.source,
                title: "בראשית", snippet: "This is deliberately not the source text")]) }))
        let hit = try #require(try await registry.search(.init(query: "בראשית")).hits.first)
        let citation = try await registry.citation(for: hit.source)
        #expect(citation.text == "בְּרֵאשִׁית בָּרָא")
        #expect(citation.segmentReferences == [Self.source.canonicalRef])
        #expect(citation.source == Self.source)
        #expect(citation.attribution.license == "Fixture")
        #expect(await reads.value == 1)
        await #expect(throws: TorahProviderError.self) {
            try await registry.citation(for: Self.source, segmentReferences: ["otzaria:v1:1:99"])
        }
    }

    @Test func exactSegmentCitationCannotBeRelabeledWithSiblingText() async throws {
        let registry = TorahProviderRegistry()
        let siblingRef = "otzaria:v1:1:1"
        try await registry.register(Self.textProvider { _ in
            .init(source: Self.source, document: .init(
                providerID: "otzaria", requestedRef: Self.source.canonicalRef,
                canonicalRef: "otzaria:v1:1", sectionRef: "otzaria:v1:1",
                segments: [
                    .init(canonicalRef: Self.source.canonicalRef, text: "Original source A", ordinal: 0),
                    .init(canonicalRef: siblingRef, text: "Sibling source B", ordinal: 1)
                ],
                version: .init(language: "he", versionTitle: Self.source.editionID)))
        })
        let citation = try await registry.citation(for: Self.source)
        #expect(citation.text == "Original source A")
        #expect(citation.source == Self.source)
        await #expect(throws: TorahProviderError.self) {
            try await registry.citation(for: Self.source, segmentReferences: [siblingRef])
        }
        await #expect(throws: TorahProviderError.self) {
            try await registry.citation(for: Self.source, segmentReferences: [Self.source.canonicalRef, siblingRef])
        }
    }

    @Test func searchCannotRouteDeclaredCorpusHitsIntoAnotherTextProvider() async throws {
        let registry = TorahProviderRegistry()
        try await registry.register(Self.textProvider())
        let foreign = TorahSourceReference(providerID: "sefaria", stableBookID: "Genesis",
            editionID: "Edition", canonicalRef: "Genesis 1:1")
        try await registry.register(.init(
            descriptor: Self.descriptor("sefaria", capabilities: [.text], online: true),
            read: { _ in Self.resolved(source: foreign) }))
        try await registry.register(.init(descriptor: Self.descriptor("zayit", capabilities: [.search]),
            search: { _ in .init(hits: [.init(searchProviderID: "zayit", source: foreign,
                title: "Foreign source", snippet: "Actual but wrong corpus")]) }))
        let page = try await registry.search(.init(query: "בראשית", providerIDs: ["zayit"]))
        #expect(page.hits.isEmpty)
        #expect(page.nextCursors.isEmpty)
        #expect(page.failures == [.init(providerID: "zayit",
            error: .invalidResponse("A search hit belongs to a different corpus."))])
    }

    @Test func malformedProviderFiltersAndIgnoredCursorKeysAreRejected() async throws {
        let registry = TorahProviderRegistry()
        try await registry.register(Self.textProvider())
        await #expect(throws: TorahProviderError.self) {
            try await registry.search(.init(query: "מקור", providerIDs: [String(repeating: "x", count: 4_097)]))
        }
        await #expect(throws: TorahProviderError.self) {
            try await registry.search(.init(query: "מקור", providerIDs: [], cursors: ["invalid/id": "next"]))
        }
        await #expect(throws: TorahProviderError.invalidRequest("Invalid provider identity.")) {
            try await registry.read(.init(reference: "A"), providerID: "invalid/id")
        }
    }

    @Test func mismatchedEditionAndGenerationAreRejected() async throws {
        let registry = TorahProviderRegistry()
        let changed = TorahSourceReference(providerID: "otzaria", stableBookID: Self.source.stableBookID,
            editionID: "Another edition", profileID: Self.source.profileID, generationID: "generation-2",
            canonicalRef: Self.source.canonicalRef, sectionRef: Self.source.sectionRef, startLine: 0)
        try await registry.register(Self.textProvider { _ in Self.resolved(source: changed) })
        await #expect(throws: TorahProviderError.staleSource) {
            try await registry.read(.init(source: Self.source), providerID: "otzaria")
        }
    }

    @Test func replacingProviderRejectsItsLateResponse() async throws {
        let registry = TorahProviderRegistry()
        let gate = PRO02Gate()
        try await registry.register(Self.textProvider { _ in await gate.enter(); return Self.resolved() })
        let request = Task { try await registry.read(.init(source: Self.source), providerID: "otzaria") }
        await gate.waitForEntry()
        await registry.unregister(providerID: "otzaria")
        try await registry.register(Self.textProvider())
        await gate.release()
        await #expect(throws: TorahProviderError.staleProvider("otzaria")) { try await request.value }
    }

    @Test func cancellationRejectsLateTextAndNeverStartsPreCancelledRequests() async throws {
        let registry = TorahProviderRegistry()
        let gate = PRO02Gate()
        let calls = PRO02Count()
        try await registry.register(Self.textProvider { _ in
            await calls.increment()
            await gate.enter()
            return Self.resolved()
        })
        let request = Task { try await registry.read(.init(source: Self.source), providerID: "otzaria") }
        await gate.waitForEntry()
        request.cancel()
        await gate.release()
        await #expect(throws: CancellationError.self) { try await request.value }
        let cancelled = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await registry.read(.init(source: Self.source), providerID: "otzaria")
        }
        await #expect(throws: CancellationError.self) { try await cancelled.value }
        #expect(await calls.value == 1)
    }

    @Test func continuationDoesNotRestartExhaustedProviders() async throws {
        let registry = TorahProviderRegistry()
        let completeCalls = PRO02Count()
        try await registry.register(Self.textProvider())
        try await registry.register(.init(descriptor: Self.descriptor("otzariaSearch", capabilities: [.search]),
            search: { _ in await completeCalls.increment(); return .init(hits: []) }))
        try await registry.register(.init(descriptor: Self.descriptor("zayit", capabilities: [.search]),
            search: { request in
                if request.cursor == nil { return .init(hits: [], nextCursor: "25") }
                #expect(request.cursor == "25")
                return .init(hits: [])
            }))
        let first = try await registry.search(.init(query: "שלום"))
        #expect(first.nextCursors == ["zayit": "25"])
        let second = try await registry.search(.init(query: "שלום", cursors: first.nextCursors))
        #expect(second.searchedProviderIDs == ["zayit"])
        #expect(await completeCalls.value == 1)
    }

    @Test func providerErrorDoesNotDiscardOtherResultsAndInvalidCursorIsRejected() async throws {
        let registry = TorahProviderRegistry()
        try await registry.register(Self.textProvider())
        let hit = TorahSearchHit(searchProviderID: "good", source: Self.source, title: "מקור", snippet: "טקסט")
        try await registry.register(.init(descriptor: Self.descriptor("good", capabilities: [.search]),
            search: { _ in .init(hits: [hit]) }))
        try await registry.register(.init(descriptor: Self.descriptor("broken", capabilities: [.search]),
            search: { request in .init(hits: [], nextCursor: request.cursor) }))
        let page = try await registry.search(.init(query: "טקסט", providerIDs: ["good", "broken"],
                                                  cursors: ["broken": "same"]))
        #expect(page.hits == [hit])
        #expect(page.failures.count == 1)
        #expect(page.failures.first?.providerID == "broken")
    }

    @Test func identityRoundTripPreservesNiqqudUnicodeBytesAndEditions() throws {
        let encoded = try JSONEncoder().encode(Self.source)
        #expect(try JSONDecoder().decode(TorahSourceReference.self, from: encoded) == Self.source)
        let composed = TorahSourceReference(providerID: "otzaria", stableBookID: "é", editionID: "E", canonicalRef: "A")
        let decomposed = TorahSourceReference(providerID: "otzaria", stableBookID: "e\u{301}", editionID: "E", canonicalRef: "A")
        #expect(composed != decomposed)
        #expect(Set([composed, decomposed]).count == 2)
        #expect(composed.stableAssociation != decomposed.stableAssociation)
        #expect(Set([composed.stableAssociation, decomposed.stableAssociation]).count == 2)
        let unpointed = TorahSourceReference(providerID: "otzaria", stableBookID: Self.source.stableBookID,
            editionID: "מקרא", canonicalRef: "בראשית")
        let pointed = TorahSourceReference(providerID: "otzaria", stableBookID: Self.source.stableBookID,
            editionID: "מקרא", canonicalRef: "בְּרֵאשִׁית")
        #expect(unpointed != pointed)
    }
}

private actor PRO02Count {
    private(set) var value = 0
    func increment() { value += 1 }
}

private actor PRO02Gate {
    private var entered = false
    private var released = false
    private var entryWaiters: [CheckedContinuation<Void, Never>] = []
    private var gateWaiters: [CheckedContinuation<Void, Never>] = []
    func enter() async {
        entered = true
        entryWaiters.forEach { $0.resume() }
        entryWaiters.removeAll()
        if !released { await withCheckedContinuation { gateWaiters.append($0) } }
    }
    func waitForEntry() async {
        if !entered { await withCheckedContinuation { entryWaiters.append($0) } }
    }
    func release() {
        released = true
        gateWaiters.forEach { $0.resume() }
        gateWaiters.removeAll()
    }
}

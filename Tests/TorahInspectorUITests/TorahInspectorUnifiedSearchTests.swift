import Foundation
import Testing
import TorahInspectorCore
@testable import TorahInspectorUI

@Suite("Original Inspector unified search presentation") @MainActor
struct TorahInspectorUnifiedSearchTests {
    @Test func allAndCorpusScopesUseRegistryAndPreserveOfflinePartialFailure() async throws {
        let fixture = InspectorSearchFixture()
        let registry = try await fixture.registry()
        let model = TorahInspectorSearchModel(registry: registry, allowNetwork: false, corpus: nil, validate: {})
        await model.activate()?.value
        await model.setQuery("תורה")?.value
        #expect(model.hits.count == 1 && model.hits[0].searchProviderID == "zayit")
        #expect(model.failures == [.init(providerID: "sefaria", error: .networkDisabled("sefaria"))])
        let selection = try model.selection(for: model.hits[0])
        #expect(selection.expectedSource == model.hits[0].source)
        #expect(await fixture.calls.map(\.provider) == ["zayit"])
        await model.setScope(.provider("otzaria"))?.value
        #expect(model.failures.isEmpty && model.hits.count == 1)
        #expect(await fixture.calls.map(\.provider) == ["zayit", "zayit"])
        await model.setScope(.provider("unregistered"))?.value
        #expect(model.hits.isEmpty)
        #expect(model.failures == [.init(providerID: "unregistered", error: .unavailable("unregistered"))])
        #expect(await fixture.calls.count == 2)
        model.retire()
    }

    @Test func localHitIsNamedByItsTitleAndNotByItsAddress() async throws {
        let registry = TorahProviderRegistry()
        try await registry.register(searchTextRegistration())
        let hit = searchHit(provider: "zayit", reference: "otzaria:v1:1:0")
        try await registry.register(.init(descriptor: .init(id: "zayit", displayName: "Zayit",
            connectivity: .local, capabilities: [.search], attribution: .init(title: "Fixture"), corpusID: "otzaria"),
            search: { _ in .init(hits: [hit]) }))
        let model = TorahInspectorSearchModel(registry: registry, allowNetwork: false, corpus: nil, validate: {})
        await model.activate()?.value
        await model.setQuery("Book")?.value
        #expect(TorahInspectorPresentation.reference(hit: hit) == nil)
        #expect(TorahInspectorPresentation.reference(hit: searchHit(provider: "sefaria", reference: "Genesis 1:1")) == "Genesis 1:1")
        let metadata = try model.selection(for: hit).displayMetadata
        #expect(metadata?.english == hit.title && metadata?.hebrew == hit.title)
        model.retire()
    }

    @Test func continuedPageUsesOnlyOriginalNonexhaustedCursor() async throws {
        let fixture = InspectorSearchFixture()
        let registry = try await fixture.registry()
        let model = TorahInspectorSearchModel(registry: registry, allowNetwork: true, corpus: nil, validate: {})
        await model.activate()?.value
        await model.setQuery("same query")?.value
        #expect(model.hits.count == 2)
        #expect(model.nextCursors == ["zayit": "original-next"])
        await model.loadMore()?.value
        #expect(model.hits.count == 3 && model.nextCursors.isEmpty)
        let calls = await fixture.calls
        #expect(calls.filter { $0.provider == "sefaria" }.count == 1)
        let local = calls.filter { $0.provider == "zayit" }
        #expect(local.count == 2 && local[0].cursor == nil && local[1].cursor == "original-next")
        #expect(local.allSatisfy { $0.query == "same query" && $0.limit == 25 })
        #expect(model.loadMore() == nil)
        model.retire()
    }

    @Test func continuedPageSuppressesOnlyByteIdenticalHits() async throws {
        let registry = TorahProviderRegistry()
        try await registry.register(searchTextRegistration())
        let repeated = searchHit(provider: "zayit", reference: "Book 1")
        let composed = TorahSearchHit(searchProviderID: "zayit", source: repeated.source,
            title: repeated.title, snippet: "Caf\u{00E9}")
        let decomposed = TorahSearchHit(searchProviderID: "zayit", source: repeated.source,
            title: repeated.title, snippet: "Cafe\u{0301}")
        try await registry.register(.init(descriptor: .init(id: "zayit", displayName: "Zayit",
            connectivity: .local, capabilities: [.search], attribution: .init(title: "Fixture"), corpusID: "otzaria"),
            search: { request in
                if request.cursor == nil {
                    return .init(hits: [repeated, composed], nextCursor: "overlap")
                }
                if request.cursor == "overlap" {
                    return .init(hits: [repeated, decomposed], nextCursor: "duplicates-only")
                }
                return .init(hits: [repeated, composed, decomposed])
            }))
        let model = TorahInspectorSearchModel(registry: registry, allowNetwork: false, corpus: nil, validate: {})
        await model.activate()?.value
        await model.setQuery("Book")?.value
        await model.loadMore()?.value
        #expect(model.hits.map { Data($0.snippet.utf8) } == [repeated, composed, decomposed].map { Data($0.snippet.utf8) })
        #expect(model.nextCursors == ["zayit": "duplicates-only"])
        await model.loadMore()?.value
        #expect(model.hits.count == 3 && model.nextCursors.isEmpty)
        model.retire()
    }

    @Test func cancelledHeldSearchCannotReplaceCurrentResultsOrOpenAfterRetirement() async throws {
        let gate = InspectorSearchGate()
        let registry = TorahProviderRegistry()
        try await registry.register(searchTextRegistration())
        try await registry.register(.init(descriptor: .init(id: "zayit", displayName: "Zayit",
            connectivity: .local, capabilities: [.search], attribution: .init(title: "Fixture"), corpusID: "otzaria"),
            search: { request in
                if request.query == "held" { await gate.hold() }
                return .init(hits: [searchHit(provider: "zayit", reference: request.query)])
            }))
        let model = TorahInspectorSearchModel(registry: registry, allowNetwork: false, corpus: nil, validate: {})
        await model.activate()?.value
        let stale = try #require(model.setQuery("held"))
        await gate.waitUntilEntered()
        await model.setQuery("current")?.value
        #expect(model.hits.map(\.source.canonicalRef) == ["current"])
        await gate.release()
        await stale.value
        #expect(model.hits.map(\.source.canonicalRef) == ["current"])
        let hit = try #require(model.hits.first)
        model.retire()
        #expect(throws: CancellationError.self) { try model.selection(for: hit) }
        #expect(model.loadMore() == nil)
    }

    @Test func originalValidatorWithdrawalBlocksPublicationAndLibraryAction() async throws {
        let probe = InspectorSearchOwnerProbe()
        let registry = TorahProviderRegistry()
        try await registry.register(searchTextRegistration())
        try await registry.register(.init(descriptor: .init(id: "zayit", displayName: "Zayit",
            connectivity: .local, capabilities: [.search], attribution: .init(title: "Fixture"), corpusID: "otzaria"),
            search: { _ in
                await MainActor.run { probe.withdraw = true }
                return .init(hits: [searchHit(provider: "zayit", reference: "returned")])
            }))
        let capability = TorahInspectorCorpusCapability(availability: {
            .init(status: .missing, generation: nil, error: .missing("Fixture"))
        }, onOpenLibrary: { probe.libraryOpens += 1 })
        let model = TorahInspectorSearchModel(registry: registry, allowNetwork: false,
            corpus: capability, validate: { probe.validate() })
        probe.model = model
        await model.activate()?.value
        #expect(model.corpusStatus == .missing)
        try model.openLibrary()
        #expect(probe.libraryOpens == 1)
        await model.setQuery("request")?.value
        #expect(model.hits.isEmpty && !model.isLoading)
        #expect(throws: TorahProviderError.capabilityUnavailable("otzaria")) { try model.openLibrary() }
        #expect(probe.libraryOpens == 1)
    }

    @Test func statusAndReaderRestorationRequireRealGenerationWitnesses() async throws {
        let registry = TorahProviderRegistry()
        let capability = TorahInspectorCorpusCapability(availability: {
            .init(status: .ready, generation: nil, error: nil)
        })
        let model = TorahInspectorSearchModel(registry: registry, allowNetwork: false, corpus: capability, validate: {})
        await model.activate()?.value
        #expect(model.corpusStatus == .incompatible && !model.canOpenLibrary)
        #expect(throws: TorahProviderError.capabilityUnavailable("otzaria")) { try model.openLibrary() }

        try await registry.register(searchTextRegistration())
        let source = searchSource("Book 1")
        let resolved = try await registry.read(.init(source: source), providerID: source.providerID)
        let selection = TorahInspectorSelection(source: source)
        let session = TorahReaderSessionState()
        session.save(selection: selection, sections: [resolved.document], viewport: .init(
            providerID: "otzaria", sectionReference: "Book 1", segmentReference: "Book 1",
            relativePosition: 0.2, loadedSectionReferences: ["Book 1"]))
        #expect(session.snapshot(for: selection) == nil)
        #expect(session.snapshot(for: selection, validatedSource: resolved.source) != nil)
        let changed = TorahSourceReference(providerID: source.providerID, stableBookID: source.stableBookID,
            editionID: source.editionID, profileID: source.profileID, generationID: "changed", canonicalRef: source.canonicalRef)
        #expect(session.snapshot(for: selection, validatedSource: changed) == nil)
        #expect(TorahStrings.corpusStatus(.missing, locale: Locale(identifier: "he")) == "הספרייה המקומית אינה מותקנת.")
        model.retire()
    }

    @Test func exactReaderPaginationUsesMountedViewportAndRefusesStaleAnchor() {
        let openingSource = searchSource("Book 1")
        let visibleSource = searchSource("Book 2")
        let selection = TorahInspectorSelection(source: openingSource)
        let session = TorahReaderSessionState()
        func document(_ source: TorahSourceReference) -> TorahTextDocument {
            .init(providerID: source.providerID, requestedRef: source.canonicalRef,
                canonicalRef: source.canonicalRef, sectionRef: source.canonicalRef,
                segments: [.init(canonicalRef: source.canonicalRef, text: "Actual text", ordinal: 0)],
                version: .init(language: "he", versionTitle: "Original edition"), resolvedSource: source)
        }
        let opening = document(openingSource)
        let visible = document(visibleSource)
        let viewport = TorahReaderViewport(providerID: openingSource.providerID,
            sectionReference: visible.sectionRef, segmentReference: visible.segments[0].id,
            relativePosition: 0.42, loadedSectionReferences: [opening.sectionRef, visible.sectionRef])
        session.save(selection: selection, sections: [opening, visible], viewport: viewport)

        #expect(session.snapshot(for: selection) == nil)
        #expect(session.viewportForPagination(for: selection, mountedSections: [visible]) == viewport)
        let fallback = session.viewportForPagination(for: selection, mountedSections: [opening])
        #expect(fallback?.segmentReference == opening.segments[0].id)
        #expect(!viewport.isLoaded(in: [opening]))
        #expect(session.viewportForPagination(for: selection, mountedSections: []) == nil)

        let changedGeneration = TorahSourceReference(providerID: visibleSource.providerID,
            stableBookID: visibleSource.stableBookID, editionID: visibleSource.editionID,
            profileID: visibleSource.profileID, generationID: "changed", canonicalRef: visibleSource.canonicalRef)
        let replaced = document(changedGeneration)
        #expect(viewport.isLoaded(in: [replaced]))
        #expect(session.viewportForPagination(for: selection, mountedSections: [replaced]) == nil)
    }
}

private func searchSource(_ reference: String, provider: String = "otzaria") -> TorahSourceReference {
    .init(providerID: provider, stableBookID: "original-book", editionID: "original-edition",
          profileID: provider == "otzaria" ? "fixture" : nil,
          generationID: provider == "otzaria" ? "generation-1" : nil, canonicalRef: reference)
}

private func searchHit(provider: String, reference: String) -> TorahSearchHit {
    .init(searchProviderID: provider, source: searchSource(reference, provider: provider == "zayit" ? "otzaria" : provider),
          title: "Original book", snippet: "Preview only", editionDisplayName: "Original edition")
}

private func searchTextRegistration() -> TorahProviderRegistration {
    .init(descriptor: .init(id: "otzaria", displayName: "Otzaria", connectivity: .local,
        capabilities: [.text], attribution: .init(title: "Fixture"), corpusID: "otzaria"), read: { request in
            let source = searchSource(request.reference)
            return .init(source: source, document: .init(providerID: "otzaria", requestedRef: request.reference,
                canonicalRef: request.reference, sectionRef: request.reference,
                segments: [.init(canonicalRef: request.reference, text: "Actual original text", ordinal: 0)],
                version: .init(language: "he", versionTitle: "Original edition")))
        })
}

private actor InspectorSearchFixture {
    struct Call: Sendable { let provider: String; let query: String; let cursor: String?; let limit: Int }
    var calls: [Call] = []
    func page(provider: String, request: TorahProviderSearchRequest) -> TorahProviderSearchPage {
        calls.append(.init(provider: provider, query: request.query, cursor: request.cursor, limit: request.limit))
        let next = provider == "zayit" && request.cursor == nil ? "original-next" : nil
        return .init(hits: [searchHit(provider: provider, reference: request.cursor == nil ? "Book 1" : "Book 2")], nextCursor: next)
    }
    func registry() async throws -> TorahProviderRegistry {
        let registry = TorahProviderRegistry()
        try await registry.register(searchTextRegistration())
        try await registry.register(.init(descriptor: .init(id: "zayit", displayName: "Zayit",
            connectivity: .local, capabilities: [.search], attribution: .init(title: "Fixture"), corpusID: "otzaria"),
            search: { request in await self.page(provider: "zayit", request: request) }))
        try await registry.register(.init(descriptor: .init(id: "sefaria", displayName: "Sefaria",
            connectivity: .online, capabilities: [.text, .search], attribution: .init(title: "Fixture")),
            read: { _ in throw TorahError.noText },
            search: { request in await self.page(provider: "sefaria", request: request) }))
        return registry
    }
}

private actor InspectorSearchGate {
    private var entered = false
    private var onEntry: CheckedContinuation<Void, Never>?
    private var pending: CheckedContinuation<Void, Never>?
    func hold() async {
        entered = true; onEntry?.resume(); onEntry = nil
        await withCheckedContinuation { pending = $0 }
    }
    func waitUntilEntered() async {
        if entered { return }
        await withCheckedContinuation { onEntry = $0 }
    }
    func release() { pending?.resume(); pending = nil }
}

@MainActor private final class InspectorSearchOwnerProbe {
    weak var model: TorahInspectorSearchModel?
    var withdraw = false
    var libraryOpens = 0
    func validate() { if withdraw { model?.retire() } }
}

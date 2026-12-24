import Foundation
import Testing
@testable import TorahInspectorCore

@Suite("Library services and whole commentaries")
struct TorahLibraryRegistryTests {
    private static let verse = TorahSourceReference(providerID: "otzaria", stableBookID: "genesis",
        editionID: "base", canonicalRef: "otzaria:v1:1:0")
    private static let work = TorahWorkReference(providerID: "otzaria", workID: "book:1")

    private static func descriptor(_ capabilities: TorahProviderCapabilities, id: String = "otzaria",
                                   online: Bool = false, corpusID: String? = nil) -> TorahProviderDescriptor {
        .init(id: id, displayName: id, connectivity: online ? .online : .local, capabilities: capabilities,
              attribution: .init(title: "Source"), corpusID: corpusID)
    }

    private static func link(_ reference: String, by name: String, text: String? = nil,
                             kind: TorahRelationshipKind = .commentary,
                             passageRefs: [String]? = nil) -> TorahLinkedSource {
        .init(sourceRef: reference, category: "Commentary", type: "commentary",
              hebrewCommentatorName: name, hebrewText: text, canonicalBookID: "book:\(name)",
              passageRefs: passageRefs, relationshipKind: kind)
    }

    /// Links carry no text, as in the local library; the texts are read by reference.
    private static func registry(links: [TorahLinkedSource], texts: [String: String]) async throws -> TorahProviderRegistry {
        let registry = TorahProviderRegistry()
        try await registry.register(.init(descriptor: descriptor([.text, .links, .commentaries]), read: { request in
            guard let text = texts[request.reference] else { throw TorahProviderError.staleSource }
            let source = TorahSourceReference(providerID: "otzaria", stableBookID: "book", editionID: "base",
                                              canonicalRef: request.reference)
            return .init(source: source, document: .init(providerID: "otzaria", requestedRef: request.reference,
                canonicalRef: "section", sectionRef: "section",
                segments: [.init(canonicalRef: request.reference, text: text, ordinal: 0),
                           .init(canonicalRef: "sibling", text: "שורה אחרת", ordinal: 1)],
                version: .init(language: "he", versionTitle: "base")))
        }, links: { _ in links }))
        return registry
    }

    @Test func aLongLocalCommentIsReadToItsEndAcrossPages() async throws {
        let long = String(repeating: "בְּרֵאשִׁית ", count: 300) + "סוף"
        let registry = try await Self.registry(links: [Self.link("rashi", by: "רש\"י")], texts: ["rashi": long])
        var collected = ""
        var cursor: String?
        var pages = 0
        repeat {
            let page = try await registry.relatedText(.init(source: Self.verse, maximumCharacters: 1_000, cursor: cursor))
            let entry = try #require(page.entries.first)
            #expect(page.entries.count == 1)
            #expect(entry.characterOffset == collected.count)
            #expect(entry.totalCharacters == long.count)
            #expect(entry.reachesEnd == (page.nextCursor == nil))
            collected += entry.text
            cursor = page.nextCursor
            pages += 1
        } while cursor != nil && pages < 10
        #expect(collected == long)
        #expect(pages == 3)
    }

    @Test func aCommentThatFitsOnItsOwnPageIsNeverCut() async throws {
        let registry = try await Self.registry(links: [
            Self.link("a", by: "רש\"י", text: String(repeating: "א", count: 400)),
            Self.link("b", by: "רמב\"ן", text: String(repeating: "ב", count: 400))
        ], texts: [:])
        let first = try await registry.relatedText(.init(source: Self.verse, maximumCharacters: 500))
        #expect(first.entries.map(\.reference) == ["a"])
        #expect(first.totalSources == 2)
        let second = try await registry.relatedText(.init(source: Self.verse, maximumCharacters: 500, cursor: first.nextCursor))
        #expect(second.entries.map(\.reference) == ["b"])
        #expect(second.entries.first?.isWhole == true)
        #expect(second.nextCursor == nil)
    }

    @Test func aCommentThatSpansSeveralLinesIsJoined() async throws {
        let registry = try await Self.registry(links: [Self.link("r:0", by: "רש\"י", passageRefs: ["r:0", "r:1"])],
                                               texts: ["r:0": "ראשונה", "r:1": "שנייה"])
        let page = try await registry.relatedText(.init(source: Self.verse))
        #expect(page.entries.map(\.text) == ["ראשונה\nשנייה"])
        #expect(page.entries.first?.source == nil)
    }

    @Test func unreadableCommentIsReportedAndDoesNotHideTheOthers() async throws {
        let registry = try await Self.registry(links: [Self.link("missing", by: "רש\"י"), Self.link("blank", by: "ספורנו"),
                                                       Self.link("ok", by: "רמב\"ן")],
                                               texts: ["ok": "טקסט", "blank": " "])
        let page = try await registry.relatedText(.init(source: Self.verse))
        #expect(page.entries.map { $0.failure == nil } == [false, false, true])
        #expect(page.entries.map(\.reachesEnd) == [false, false, true])
        #expect(page.entries.first?.failure == .staleSource)
        let source = try #require(page.entries.last?.source)
        #expect(try await registry.citation(for: source).text == "טקסט")
    }

    @Test func commentatorsAreChosenByNameAsTyped() async throws {
        let registry = try await Self.registry(links: [
            Self.link("a", by: "רש\"י", text: "א"), Self.link("b", by: "רשימות", text: "ב"),
            Self.link("c", by: "רש\"י", text: "ג", kind: .link)
        ], texts: [:])
        for name in ["רש״י", "רשי", "רַשִׁ\"י"] {
            let page = try await registry.relatedText(.init(source: Self.verse, commentators: [name]))
            #expect(page.entries.map(\.reference) == ["a"])
        }
        let groups = try await registry.relatedGroups(for: Self.verse)
        #expect(groups.map(\.hebrewTitle) == ["רש\"י", "רשימות", "רש\"י"])
        #expect(groups.map(\.kind) == [.commentary, .commentary, .link])
        let byID = try await registry.relatedText(.init(source: Self.verse, commentators: [groups[1].id]))
        #expect(byID.entries.map(\.reference) == ["b"])
    }

    @Test func aCursorCannotContinueAnotherRequest() async throws {
        let registry = try await Self.registry(links: [Self.link("a", by: "א", text: "1"), Self.link("b", by: "ב", text: "2")],
                                               texts: [:])
        let cursor = try #require(try await registry.relatedText(.init(source: Self.verse, limit: 1)).nextCursor)
        for request in [TorahRelatedTextRequest(source: Self.verse, commentators: ["א"], cursor: cursor),
                        .init(source: Self.verse, cursor: "x"), .init(source: Self.verse, cursor: cursor + "9")] {
            await #expect(throws: TorahProviderError.self) { try await registry.relatedText(request) }
        }
    }

    @Test func libraryServicesMustBeDeclaredAndSupplied() async throws {
        let registry = TorahProviderRegistry()
        await #expect(throws: TorahProviderError.self) {
            try await registry.register(.init(descriptor: Self.descriptor([.catalog])))
        }
        await #expect(throws: TorahProviderError.self) {
            try await registry.register(.init(descriptor: Self.descriptor([]), library: .init(authors: { [] })))
        }
        await #expect(throws: TorahProviderError.self) {
            try await registry.register(.init(descriptor: Self.descriptor([]), searchOptions: [.phrase]))
        }
        try await registry.register(.init(descriptor: Self.descriptor([.authors]), library: .init(authors: { [] })))
        await #expect(throws: TorahProviderError.capabilityUnavailable("otzaria")) {
            try await registry.catalog(providerID: "otzaria")
        }
    }

    @Test func worksAreFoundWithoutNiqqudOrQuotationMarks() async throws {
        @Sendable func node(_ title: String, _ id: String) -> TorahCatalogNode {
            .init(id: id, title: title, work: .init(providerID: "otzaria", workID: id))
        }
        let registry = TorahProviderRegistry()
        try await registry.register(.init(descriptor: Self.descriptor([.catalog]), library: .init(catalog: { _ in
            [.init(id: "s", title: "תנ\"ך", children: [node("רש\"י על בראשית", "1"), node("בראשית", "2"),
                                                       node("בראשית רבה", "3"), node("שמות", "4")])]
        })))
        let found = try await registry.works(matching: "בְּרֵאשִׁית", providerID: "otzaria", limit: 2)
        #expect(found.matches.map(\.work.workID) == ["2", "3"])
        #expect(found.totalCount == 3)
        #expect(found.matches.first?.shelves == ["תנ\"ך"])
        #expect(try await registry.works(matching: "רשי על", providerID: "otzaria").matches.map(\.work.workID) == ["1"])
    }

    @Test func navigationListsReadableUnitsInOrder() async throws {
        let structure = TorahNavigationStructure(id: "d", title: "פרקים", nodes: [
            .init(reference: "1", title: "א", children: [.init(reference: "1:1", title: "א"), .init(reference: "1:2", title: "ב")]),
            .init(reference: "2", title: "ב")
        ])
        #expect(structure.units.map(\.reference) == ["1:1", "1:2", "2"])
        let registry = TorahProviderRegistry()
        try await registry.register(.init(descriptor: Self.descriptor([.navigation]),
                                          library: .init(navigation: { _ in [structure] })))
        #expect(try await registry.navigation(for: Self.work) == [structure])
    }

    @Test func anotherProvidersWorkIsRejected() async throws {
        let foreign = TorahWorkReference(providerID: "sefaria", workID: "Genesis")
        let registry = TorahProviderRegistry()
        try await registry.register(.init(descriptor: Self.descriptor([.referenceResolution, .workMetadata]), library: .init(
            workMetadata: { _ in .init(work: foreign, title: "Genesis") },
            resolveReference: { .init(work: foreign, reference: $0) })))
        await #expect(throws: TorahProviderError.self) { try await registry.resolveReference("בראשית א", providerID: "otzaria") }
        await #expect(throws: TorahProviderError.self) { try await registry.workMetadata(for: Self.work) }
    }

    @Test func onlineLibraryServicesRespectTheNetworkChoice() async throws {
        let registry = TorahProviderRegistry()
        try await registry.register(.init(descriptor: Self.descriptor([.authors], id: "sefaria", online: true),
                                          library: .init(authors: { [.init(id: "1", name: "רש\"י")] })))
        await #expect(throws: TorahProviderError.networkDisabled("sefaria")) {
            try await registry.authors(providerID: "sefaria")
        }
        #expect(try await registry.authors(providerID: "sefaria", allowNetwork: true).count == 1)
    }

    @Test func searchRefusesOptionsTheEngineWouldIgnore() async throws {
        let registry = TorahProviderRegistry()
        try await registry.register(.init(descriptor: Self.descriptor([.search], corpusID: "otzaria"), search: { request in
            #expect(request.options.works == [Self.work])
            return .init(hits: [])
        }, searchOptions: [.phrase, .works]))
        try await registry.register(.init(descriptor: Self.descriptor([.search], id: "zayit", corpusID: "otzaria"),
                                          search: { request in
            #expect(request.options.works == [Self.work])
            return .init(hits: [])
        }, searchOptions: [.phrase, .works, .near]))
        try await registry.register(.init(descriptor: Self.descriptor([.search], id: "plain"),
                                          search: { _ in Issue.record("Options were dropped"); return .init(hits: []) }))
        let scoped = try await registry.search(.init(query: "אור", options: .init(mode: .phrase, works: [Self.work])))
        #expect(scoped.searchedProviderIDs == ["otzaria", "zayit"])
        #expect(scoped.failures == [.init(providerID: "plain", error: .capabilityUnavailable("plain"))])
        let near = try await registry.search(.init(query: "אור", options: .init(mode: .near, wordDistance: 5, works: [Self.work])))
        #expect(near.searchedProviderIDs == ["zayit"])
        await #expect(throws: TorahProviderError.self) {
            try await registry.search(.init(query: "אור", options: .init(wordDistance: 5)))
        }
        #expect(await registry.searchOptions(providerID: "zayit") == [.phrase, .works, .near])
    }

    @Test func linksSavedBeforePassageReferencesStillDecode() throws {
        let link = Self.link("a", by: "רש\"י")
        var object = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(link)) as? [String: Any])
        object.removeValue(forKey: "passageRefs")
        let decoded = try JSONDecoder().decode(TorahLinkedSource.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(decoded == link)
    }
}

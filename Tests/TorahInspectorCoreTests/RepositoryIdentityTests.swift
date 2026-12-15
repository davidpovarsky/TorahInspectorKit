import Testing
@testable import TorahInspectorCore

@MainActor
struct RepositoryIdentityTests {
    @Test func providerAndReferenceHaveSeparateCacheBoundaries() async throws {
        let repository = TorahInspectorRepository(
            textFetcher: { ref, provider in
                TorahTextDocument(providerID: provider ?? "default", requestedRef: ref, canonicalRef: ref,
                    hebrewRef: ref, sectionRef: ref, hebrewSectionRef: ref, segments: [],
                    previousSectionRef: nil, nextSectionRef: nil,
                    version: TorahTextVersionMetadata(language: "he", versionTitle: "Edition", direction: "rtl"))
            },
            linksFetcher: { ref, _ in [.init(sourceRef: ref, category: "Commentary", type: "commentary")] },
            topicsFetcher: { ref, _ in [.init(slug: ref)] }
        )
        let chapter = "Genesis 1:2"
        let namespace = "local:Genesis 1"
        _ = try await repository.document(for: chapter, providerID: "local")
        _ = try await repository.links(for: chapter, providerID: "local")
        _ = try await repository.topics(for: chapter, providerID: "local")
        #expect(repository.cachedDocument(for: "2", providerID: namespace) == nil)
        #expect(repository.cachedLinks(for: "2", providerID: namespace) == nil)
        #expect(repository.cachedTopics(for: "2", providerID: namespace) == nil)
        #expect(try await repository.document(for: "2", providerID: namespace).providerID == namespace)
        #expect(try await repository.links(for: "2", providerID: namespace).first?.sourceRef == "2")
        #expect(try await repository.topics(for: "2", providerID: namespace).first?.slug == "2")
    }

    @Test func notesAndDocumentsUseSelectionFieldsDespiteMatchingPublicIDs() async throws {
        let a = TorahInspectorSelection(providerID: "local", canonicalRef: "Book", preferredSegmentRef: "1:2")
        let b = TorahInspectorSelection(providerID: "local", canonicalRef: "Book:1", preferredSegmentRef: "2")
        #expect(a.id == b.id)
        #expect(a != b)
        let repository = TorahInspectorRepository(
            textFetcher: { _, _ in throw TorahError.noText },
            notesFetcher: { s in [.init(id: s.relationshipRef, selectedText: "", note: s.canonicalRef)] },
            relatedDocumentsFetcher: { s in
                .init(documents: [.init(id: "association", spaceID: "space", objectID: s.relationshipRef,
                    title: s.canonicalRef, sourceReference: s.relationshipRef, kind: .note)],
                    coverage: .currentDocumentOnly)
            }
        )
        _ = try await repository.notes(for: a)
        _ = try await repository.relatedDocuments(for: a)
        #expect(repository.cachedNotes(for: b) == nil)
        #expect(try await repository.notes(for: b).first?.id == "2")
        #expect(try await repository.relatedDocuments(for: b).documents.first?.objectID == "2")
        #expect(repository.cachedNotes(for: a)?.first?.id == "1:2")
        #expect(try await repository.relatedDocuments(for: a, forceRefresh: true).documents.first?.objectID == "1:2")
        #expect(try await repository.relatedDocuments(for: b).documents.first?.objectID == "2")
    }
}

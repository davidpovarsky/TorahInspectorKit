import Foundation
import Testing
@testable import TorahInspectorCore

/// A commentary link without inline text, as Sefaria's links give it.
private let rashi = TorahLinkedSource(sourceRef: "Rashi on Genesis 1:1:1", category: "Commentary", type: "commentary")

@Suite struct TorahStudyPreviewTests {
    /// The app's Sefaria adapter answers snippets only from inline link text,
    /// so a commentary gets no snippet: this is why the rows showed only names.
    @MainActor @Test func sefariaLikeProviderGivesNoSnippetForACommentary() async throws {
        let repository = TorahInspectorRepository(
            textFetcher: { reference, _ in
                TorahTextDocument(
                    providerID: "fake", requestedRef: reference, canonicalRef: reference,
                    hebrewRef: nil, sectionRef: reference, hebrewSectionRef: nil,
                    segments: [TorahTextSegment(canonicalRef: reference, hebrewRef: nil,
                                                text: "בראשית. אמר רבי יצחק\nלא היה צריך", ordinal: 1)],
                    previousSectionRef: nil, nextSectionRef: nil,
                    version: TorahTextVersionMetadata(language: "he", versionTitle: "Fake", direction: "rtl"))
            },
            snippetsFetcher: { sources in
                var snippets: [TorahLinkedSource.ID: String] = [:]
                for source in sources {
                    if let text = source.hebrewText ?? source.englishText, !text.isEmpty { snippets[source.id] = text }
                }
                return snippets
            })
        let snippets = try await repository.fetchSnippets(for: [rashi])
        #expect(snippets[rashi.id] == nil)
        #expect(TorahStudyPreview.needsText(snippet: snippets[rashi.id], loadedText: nil, isLoading: false))

        // The source's own text is there, and gives the first words.
        let document = try await repository.document(for: rashi.sourceRef)
        let loaded = document.segments.map(\.text).joined(separator: "\n")
        #expect(TorahStudyPreview.text(snippet: snippets[rashi.id], loadedText: loaded) == "בראשית. אמר רבי יצחק")
        #expect(!TorahStudyPreview.needsText(snippet: nil, loadedText: loaded, isLoading: false))
    }

    @Test func aSnippetIsPreferredAndBlankOnesAreIgnored() {
        #expect(TorahStudyPreview.text(snippet: "מאימתי", loadedText: "אחר") == "מאימתי")
        #expect(TorahStudyPreview.text(snippet: "  ", loadedText: "\n  שורה ראשונה\nשנייה") == "שורה ראשונה")
        #expect(TorahStudyPreview.text(snippet: nil, loadedText: nil) == nil)
        #expect(!TorahStudyPreview.needsText(snippet: nil, loadedText: nil, isLoading: true))
    }
}

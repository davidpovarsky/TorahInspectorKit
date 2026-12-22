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

    /// Baal HaTurim on Genesis 1:1: Sefaria's first comment has empty Hebrew and
    /// comes back as its English translation; the second has Hebrew.
    @Test func aHebrewInterfaceTakesTheFirstEntryWithHebrew() {
        let english = "There is a midrash (Bereishit Rabbah 1), that the reason why"
        let hebrew = "בראשית ברא. בגימטריא בראש השנה נברא"
        // The first entry is loaded and English: keep looking, load the second.
        #expect(TorahStudyPreview.groupText(snippet: nil, loadedTexts: [english, nil, nil], prefersHebrew: true) == nil)
        #expect(TorahStudyPreview.nextEntryToLoad(snippet: nil, loadedTexts: [english, nil, nil],
                                                  failed: [false, false, false], prefersHebrew: true) == 1)
        // The second has Hebrew: it is the preview and nothing more loads.
        #expect(TorahStudyPreview.groupText(snippet: nil, loadedTexts: [english, hebrew, nil], prefersHebrew: true) == hebrew)
        #expect(TorahStudyPreview.nextEntryToLoad(snippet: nil, loadedTexts: [english, hebrew, nil],
                                                  failed: [false, false, false], prefersHebrew: true) == nil)
        // No entry has Hebrew: the translation is shown after all were tried.
        #expect(TorahStudyPreview.groupText(snippet: nil, loadedTexts: [english, english], prefersHebrew: true) == english)
        // A failed entry is skipped.
        #expect(TorahStudyPreview.nextEntryToLoad(snippet: nil, loadedTexts: [english, nil, nil],
                                                  failed: [false, true, false], prefersHebrew: true) == 2)
        // An English interface takes the first entry as it is.
        #expect(TorahStudyPreview.groupText(snippet: nil, loadedTexts: [english, hebrew], prefersHebrew: false) == english)
        #expect(TorahStudyPreview.nextEntryToLoad(snippet: nil, loadedTexts: [english, nil],
                                                  failed: [false, false], prefersHebrew: false) == nil)
        // A text with both languages offers its Hebrew line.
        #expect(TorahStudyPreview.groupText(snippet: nil, loadedTexts: [english + "\n" + hebrew], prefersHebrew: true) == hebrew)
    }
}

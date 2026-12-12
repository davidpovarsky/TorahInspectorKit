import Foundation
import SwiftUI
import Testing
import TorahInspectorCore
@testable import TorahInspectorUI

struct SegmentPresentationTests {
    @Test func directionFollowsFirstStrongCharacter() {
        #expect(TorahInspectorPresentation.layoutDirection(for: "12 — שלום World") == .rightToLeft)
        #expect(TorahInspectorPresentation.layoutDirection(for: "12 — World שלום") == .leftToRight)
        #expect(TorahInspectorPresentation.layoutDirection(for: "…") == .leftToRight)
    }

    @Test func commentaryTitleUsesHostLocaleAndFallsBackToCanonicalTitle() {
        let hebrew = Locale(identifier: "he_IL")
        let group = TorahSourceGroup(id: "a", title: "Rashi", hebrewTitle: "רש״י", category: .commentary, entries: [])
        let fallback = TorahSourceGroup(id: "b", title: "Rashi", hebrewTitle: nil, category: .commentary, entries: [])
        #expect(TorahInspectorPresentation.commentaryGroupTitle(group, locale: hebrew) == "רש״י")
        #expect(TorahInspectorPresentation.commentaryGroupTitle(group, locale: Locale(identifier: "en")) == "Rashi")
        #expect(TorahInspectorPresentation.commentaryGroupTitle(fallback, locale: hebrew) == "Rashi")
    }

    @Test func coverageNoticesStayUniqueAndInDisplayOrder() {
        let keys = TorahInspectorPresentation.relatedLimitationKeys([
            .staleCandidates, .sourceQuotesNotIndexed, .resultLimitReached,
            .indexFreshnessUnverified, .blockAssociationsNotIndexed, .staleCandidates
        ])
        #expect(keys == [
            "Block links are not included", "Source quotes are not included",
            "Index freshness is unverified", "Some results were omitted due to the result limit",
            "Some indexed results could not be verified"
        ])
        #expect(TorahInspectorPresentation.relatedLimitationKeys([]).isEmpty)
    }
}

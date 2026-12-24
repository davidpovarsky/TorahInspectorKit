import Foundation
import SwiftUI
import TorahInspectorCore

enum TorahInspectorPresentation {
    static func prefersHebrew(_ locale: Locale) -> Bool {
        let identifier = locale.identifier.lowercased()
        return identifier.hasPrefix("he") || identifier.hasPrefix("iw")
    }

    static func reference(canonical: String, hebrew: String?, locale: Locale) -> String {
        if canonical.hasPrefix("otzaria:") {
            if let hebrew, !hebrew.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return hebrew
            }
            let parts = canonical.split(separator: ":")
            if parts.count >= 4, let line = Int(parts.last!) {
                return "שורה \(line)"
            }
            return ""
        }
        return prefersHebrew(locale) ? (hebrew ?? canonical) : canonical
    }

    /// The reference under a search hit's title; nil for the shared Otzaria library, whose references are internal
    /// addresses ("otzaria:v1:1:0") and whose titles already say the place.
    static func reference(hit: TorahSearchHit) -> String? {
        hit.source.canonicalRef.hasPrefix("otzaria:") ? nil : hit.source.canonicalRef
    }

    /// Resolves an immediately displayable route title without exposing the
    /// canonical English identifier while a Hebrew document is still loading.
    static func reference(
        selection: TorahInspectorSelection,
        loadedHebrewReference: String? = nil,
        locale: Locale
    ) -> String {
        if prefersHebrew(locale) {
            return firstNonempty(
                selection.displayMetadata?.hebrew,
                loadedHebrewReference,
                TorahStrings.text("Source", locale: locale)
            )
        }
        return firstNonempty(
            selection.displayMetadata?.english,
            selection.canonicalRef,
            TorahStrings.text("Source", locale: locale)
        )
    }

    static func linkedText(_ source: TorahLinkedSource, locale: Locale) -> String? {
        let preferred = prefersHebrew(locale) ? source.hebrewText : source.englishText
        let fallback = prefersHebrew(locale) ? source.englishText : source.hebrewText
        return preferred ?? fallback
    }

    static func topicTitle(_ topic: TorahLinkedTopic, locale: Locale) -> String {
        let preferred = prefersHebrew(locale) ? topic.titleHe : topic.titleEn
        let fallback = prefersHebrew(locale) ? topic.titleEn : topic.titleHe
        return preferred ?? fallback ?? topic.slug
    }

    static func workTitle(_ work: TorahWorkGroup, locale: Locale) -> String {
        let preferred = prefersHebrew(locale) ? work.hebrewTitle : work.title
        let fallback = prefersHebrew(locale) ? work.title : work.hebrewTitle
        return preferred ?? fallback ?? work.title
    }

    static func categoryTitle(_ category: TorahSourceCategory, locale: Locale) -> String {
        let key: String
        switch category {
        case .commentary: key = "Commentary"
        case .quotingCommentary: key = "Quoting Commentary"
        case .tanakh: key = "Tanakh"
        case .talmud: key = "Talmud"
        case .midrash: key = "Midrash"
        case .targum: key = "Targum"
        case .halakhah: key = "Halakhah"
        case .other: key = "Other"
        }
        return TorahStrings.text(key, locale: locale)
    }

    /// A provider may name a shelf the kit has no category for ("קבלה").
    static func shelfTitle(_ source: TorahLinkedSource, locale: Locale) -> String {
        if source.category == "Mishnah" { return TorahStrings.text("Mishnah", locale: locale) }
        if source.semanticCategory == .other, !source.category.isEmpty, source.category != "Other" {
            // Sefaria names its shelves in English only. A name without a translation is shown as it is.
            return TorahStrings.text(source.category, locale: locale)
        }
        return categoryTitle(source.semanticCategory, locale: locale)
    }

    /// The language most of the text is in. The first letter is not enough: an
    /// entry of an English dictionary such as Jastrow opens with a Hebrew word.
    static func layoutDirection(for text: String) -> LayoutDirection {
        var rightToLeft = 0, leftToRight = 0
        for scalar in text.unicodeScalars {
            switch scalar.value {
            case 0x05D0...0x05F2, 0x0620...0x064A, 0x0671...0x06D3, 0xFB1D...0xFDFF, 0xFE70...0xFEFC:
                rightToLeft += 1
            case 0x0590...0x08FF:
                continue // vowel points and accents
            default:
                if CharacterSet.letters.contains(scalar) { leftToRight += 1 }
            }
            if rightToLeft + leftToRight >= 400 { break }
        }
        return rightToLeft > leftToRight ? .rightToLeft : .leftToRight
    }

    /// The layout direction only aligns a text. The order of its words follows its
    /// first letter unless each paragraph starts with an invisible direction mark.
    static func directed(_ text: String) -> String {
        text.split(separator: "\n", omittingEmptySubsequences: false).map { paragraph in
            (layoutDirection(for: String(paragraph)) == .rightToLeft ? "\u{200F}" : "\u{200E}") + paragraph
        }.joined(separator: "\n")
    }

    /// Paragraphs of one direction stay together, so they can be selected as one.
    static func directionRuns(in text: String) -> [(text: String, direction: LayoutDirection)] {
        var runs: [(text: String, direction: LayoutDirection)] = []
        for part in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let paragraph = String(part)
            let isBlank = paragraph.allSatisfy(\.isWhitespace)
            let direction = isBlank ? runs.last?.direction ?? .leftToRight : layoutDirection(for: paragraph)
            if let last = runs.last, last.direction == direction {
                runs[runs.count - 1].text += "\n" + paragraph
            } else if !isBlank {
                runs.append((paragraph, direction))
            }
        }
        return runs
    }

    private static func firstNonempty(_ values: String?...) -> String {
        values.lazy
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty } ?? ""
    }
}

import Foundation

/// The first words shown under a folded study row.
///
/// A provider may answer a snippet request with nothing for a source whose
/// link carried no text of its own; Sefaria does so for commentaries. The row
/// then takes its first words from the source's own text once that is loaded.
public enum TorahStudyPreview {
    public static func text(snippet: String?, loadedText: String?) -> String? {
        if let snippet, !snippet.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return snippet }
        guard let loadedText else { return nil }
        return loadedText
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty }
    }

    /// The first words of a commentator, from its first entries in order (nil
    /// for one not loaded yet). In a Hebrew interface they come from the first
    /// entry that has Hebrew: Sefaria may give a translation for an entry whose
    /// Hebrew is empty, such as the first comment of Baal HaTurim on Genesis 1:1.
    /// The translation is shown only when none of them has Hebrew.
    public static func groupText(snippet: String?, loadedTexts: [String?], prefersHebrew: Bool) -> String? {
        if let snippet, !snippet.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return snippet }
        let lines = loadedTexts.map { $0.flatMap { text(snippet: nil, loadedText: hebrewFirst($0, prefersHebrew)) } }
        guard prefersHebrew else { return lines.compactMap { $0 }.first }
        if let hebrew = lines.compactMap({ $0 }).first(where: containsHebrew) { return hebrew }
        // Still looking while an entry is not loaded; otherwise the translation.
        return loadedTexts.contains { $0 == nil } ? nil : lines.compactMap { $0 }.first
    }

    /// The entry a commentator row should load next for its first words, if any.
    public static func nextEntryToLoad(snippet: String?, loadedTexts: [String?], failed: [Bool],
                                       prefersHebrew: Bool) -> Int? {
        guard groupText(snippet: snippet, loadedTexts: loadedTexts, prefersHebrew: prefersHebrew) == nil else { return nil }
        let candidates = loadedTexts.indices.filter { loadedTexts[$0] == nil && !(failed.indices.contains($0) && failed[$0]) }
        // Without a preference for Hebrew the first entry is enough.
        if !prefersHebrew, loadedTexts.contains(where: { $0 != nil }) { return nil }
        return candidates.first
    }

    public static func containsHebrew(_ text: String) -> Bool {
        text.unicodeScalars.contains { (0x05D0...0x05EA).contains($0.value) }
    }

    /// A text holding both languages offers its Hebrew lines first.
    private static func hebrewFirst(_ text: String, _ prefersHebrew: Bool) -> String {
        guard prefersHebrew else { return text }
        let lines = text.split(whereSeparator: \.isNewline)
        guard let hebrew = lines.first(where: { containsHebrew(String($0)) }) else { return text }
        return String(hebrew)
    }

    /// Whether the row must load the source's text to have a preview at all.
    public static func needsText(snippet: String?, loadedText: String?, isLoading: Bool) -> Bool {
        !isLoading && text(snippet: snippet, loadedText: loadedText) == nil
    }
}

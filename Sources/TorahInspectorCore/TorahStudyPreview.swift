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

    /// Whether the row must load the source's text to have a preview at all.
    public static func needsText(snippet: String?, loadedText: String?, isLoading: Bool) -> Bool {
        !isLoading && text(snippet: snippet, loadedText: loadedText) == nil
    }
}

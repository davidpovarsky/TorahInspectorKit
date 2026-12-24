import Foundation
import Testing
import TorahInspectorCore
@testable import TorahInspectorUI

/// A key written twice in a strings file shows only one of its values, and
/// which one is not something to rely on ("Commentary" once had two Hebrew words).
@Suite("Localized strings")
struct TorahStringsDuplicateKeyTests {
    @Test(arguments: ["en", "he"])
    func everyKeyAppearsOnce(language: String) throws {
        var seen = Set<String>()
        let repeated = try keys(language).filter { !seen.insert($0).inserted }
        #expect(repeated.isEmpty, "Repeated keys in \(language): \(repeated)")
    }

    @Test func bothLanguagesHaveTheSameKeys() throws {
        let missing = Set(try keys("en")).symmetricDifference(try keys("he"))
        #expect(missing.isEmpty, "Keys in only one language: \(missing.sorted())")
    }

    /// Sefaria sends the names of its shelves in English alone.
    @Test func shelvesAreNamedInHebrew() {
        func title(_ shelf: String) -> String {
            TorahInspectorPresentation.shelfTitle(TorahLinkedSource(sourceRef: "A 1", category: shelf, type: "",
                semanticCategory: .other), locale: Locale(identifier: "he_IL"))
        }
        #expect(title("Jewish Thought") == "מחשבת ישראל")
        #expect(title("Chasidut") == "חסידות")
        #expect(title("A shelf of a host") == "A shelf of a host")
    }

    private func keys(_ language: String) throws -> [String] {
        let file = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/TorahInspectorUI/Resources/\(language).lproj/Localizable.strings")
        return try String(contentsOf: file, encoding: .utf8).split(separator: "\n").compactMap { line in
            guard line.hasPrefix("\""), let end = line.dropFirst().firstIndex(of: "\"") else { return nil }
            return String(line[line.index(after: line.startIndex)..<end])
        }
    }
}

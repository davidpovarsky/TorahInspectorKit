import Foundation
import Testing

/// A key written twice in a strings file shows only one of its values, and
/// which one is not something to rely on ("Commentary" once had two Hebrew words).
@Suite("Localized strings")
struct TorahStringsDuplicateKeyTests {
    @Test(arguments: ["en", "he"])
    func everyKeyAppearsOnce(language: String) throws {
        let file = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/TorahInspectorUI/Resources/\(language).lproj/Localizable.strings")
        let text = try String(contentsOf: file, encoding: .utf8)
        var seen = Set<String>()
        var repeated: [String] = []
        for line in text.split(separator: "\n") where line.hasPrefix("\"") {
            guard let end = line.dropFirst().firstIndex(of: "\"") else { continue }
            let key = String(line[line.index(after: line.startIndex)..<end])
            if !seen.insert(key).inserted { repeated.append(key) }
        }
        #expect(repeated.isEmpty, "Repeated keys in \(language): \(repeated)")
    }
}

import Foundation

/// One commentator or linked book on a passage, before any text is read.
public struct TorahRelatedGroup: Codable, Hashable, Sendable, Identifiable {
    /// Pass it back in `TorahRelatedTextRequest.commentators`.
    public let id: String
    public let title: String
    public let hebrewTitle: String?
    public let kind: TorahRelationshipKind
    public let category: TorahSourceCategory
    public let count: Int
}

/// Reads commentaries and linked sources in full, page by page.
public struct TorahRelatedTextRequest: Sendable {
    public let source: TorahSourceReference
    public let kinds: Set<TorahRelationshipKind>
    /// Group identifiers, or names such as "רש״י". Empty reads all of them.
    public let commentators: [String]
    public let limit: Int
    /// A page never exceeds this. A longer comment continues on the next page.
    public let maximumCharacters: Int
    public let prefersTranslation: Bool
    public let cursor: String?
    public let allowNetwork: Bool

    public init(source: TorahSourceReference, kinds: Set<TorahRelationshipKind> = [.commentary],
                commentators: [String] = [], limit: Int = 10, maximumCharacters: Int = 12_000,
                prefersTranslation: Bool = false, cursor: String? = nil, allowNetwork: Bool = false) {
        self.source = source
        self.kinds = kinds
        self.commentators = commentators
        self.limit = limit
        self.maximumCharacters = maximumCharacters
        self.prefersTranslation = prefersTranslation
        self.cursor = cursor
        self.allowNetwork = allowNetwork
    }
}

public struct TorahRelatedTextEntry: Codable, Equatable, Sendable {
    public let reference: String
    public let hebrewReference: String?
    public let groupID: String
    public let title: String
    public let hebrewTitle: String?
    public let kind: TorahRelationshipKind
    public let text: String
    /// Where `text` begins inside the whole comment.
    public let characterOffset: Int
    public let totalCharacters: Int
    /// The exact source that was read, ready for `citation`. nil when the text
    /// came with the link, or when the comment spans several references.
    public let source: TorahSourceReference?
    /// Set when the provider lists this source but its text could not be read.
    /// It is never reported as an empty comment.
    public let failure: TorahProviderError?

    public var reachesEnd: Bool { failure == nil && characterOffset + text.count >= totalCharacters }
    public var isWhole: Bool { characterOffset == 0 && reachesEnd }
}

public struct TorahRelatedTextPage: Codable, Equatable, Sendable {
    public let entries: [TorahRelatedTextEntry]
    /// All sources that match the request, across every page.
    public let totalSources: Int
    /// nil only when every matching source was returned to its end.
    public let nextCursor: String?
}

extension TorahProviderRegistry {
    /// The commentators and linked books on a passage, in the provider's order.
    public func relatedGroups(for source: TorahSourceReference,
                              allowNetwork: Bool = false) async throws -> [TorahRelatedGroup] {
        struct Key: Hashable { let id: String; let kind: TorahRelationshipKind }
        var order: [Key] = []
        var members: [Key: [TorahLinkedSource]] = [:]
        for link in try await links(for: source, allowNetwork: allowNetwork) {
            let key = Key(id: link.canonicalCommentatorID, kind: link.relationshipKind)
            if members[key] == nil { order.append(key) }
            members[key, default: []].append(link)
        }
        return order.compactMap { key in
            guard let entries = members[key], let first = entries.first else { return nil }
            return .init(id: key.id, title: first.groupTitle, hebrewTitle: first.groupHebrewTitle,
                         kind: key.kind, category: first.semanticCategory, count: entries.count)
        }
    }

    /// The whole text of the matching commentaries. Nothing is shortened
    /// silently: what does not fit is reachable through `nextCursor`.
    public func relatedText(_ request: TorahRelatedTextRequest) async throws -> TorahRelatedTextPage {
        guard (1...50).contains(request.limit), (500...200_000).contains(request.maximumCharacters),
              !request.kinds.isEmpty, request.commentators.count <= 50,
              request.commentators.allSatisfy({ !TorahNameMatcher.key($0).isEmpty && $0.utf8.count <= 4_096 }) else {
            throw TorahProviderError.invalidRequest("Invalid related text request.")
        }
        let matches = try await links(for: request.source, allowNetwork: request.allowNetwork)
            .filter { request.kinds.contains($0.relationshipKind) && $0.belongs(to: request.commentators) }
        let fingerprint = Self.fingerprint(request, matches: matches)
        var position = try Position(cursor: request.cursor, fingerprint: fingerprint, count: matches.count)
        var entries: [TorahRelatedTextEntry] = []
        var remaining = request.maximumCharacters

        while position.index < matches.count, entries.count < request.limit, remaining > 0 {
            let link = matches[position.index]
            let (text, source): (String, TorahSourceReference?)
            do {
                (text, source) = try await wholeText(of: link, request: request)
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                entries.append(link.entry(text: "", offset: 0, total: 0, source: nil,
                    failure: error as? TorahProviderError ?? .providerFailure(request.source.providerID)))
                position = .init(index: position.index + 1, offset: 0)
                continue
            }
            // Whole characters: a letter is never parted from its niqqud.
            let total = text.count
            guard position.offset < total else { throw TorahProviderError.staleSource }
            let rest = total - position.offset
            // A comment that fits on a page of its own is not cut to fill this one.
            if rest > remaining, !entries.isEmpty { break }
            let part = String(text.dropFirst(position.offset).prefix(remaining))
            entries.append(link.entry(text: part, offset: position.offset, total: total,
                                      source: source, failure: nil))
            remaining -= part.count
            position = part.count == rest
                ? .init(index: position.index + 1, offset: 0)
                : .init(index: position.index, offset: position.offset + part.count)
        }
        return .init(entries: entries, totalSources: matches.count,
                     nextCursor: position.index < matches.count ? position.cursor(fingerprint: fingerprint) : nil)
    }

    private func wholeText(of link: TorahLinkedSource, request: TorahRelatedTextRequest)
        async throws -> (String, TorahSourceReference?) {
        let supplied = request.prefersTranslation
            ? [link.englishText, link.hebrewText] : [link.hebrewText, link.englishText]
        if let text = supplied.compactMap({ $0 }).first(where: \.hasVisibleText) { return (text, nil) }
        // Local libraries list links without their text.
        var parts: [String] = []
        var sources: [TorahSourceReference] = []
        for reference in link.passageRefs ?? [link.sourceRef] {
            let result = try await read(.init(reference: reference), providerID: request.source.providerID,
                                        allowNetwork: request.allowNetwork)
            let document = result.document
            sources.append(result.source)
            let exact = document.segments.filter { torahExact($0.canonicalRef, reference) }
            parts += (exact.isEmpty ? document.segments : exact).map(\.text)
        }
        let text = parts.filter(\.hasVisibleText).joined(separator: "\n")
        guard !text.isEmpty else {
            throw TorahProviderError.invalidResponse("No text is available for this source.")
        }
        return (text, sources.count == 1 ? sources.first : nil)
    }

    private struct Position {
        var index = 0
        var offset = 0

        init(index: Int, offset: Int) { self.index = index; self.offset = offset }

        init(cursor: String?, fingerprint: String, count: Int) throws {
            guard let cursor else { return }
            let fields = cursor.split(separator: ".", omittingEmptySubsequences: false)
            guard fields.count == 3, fields[0] == fingerprint, let index = Int(fields[1]),
                  let offset = Int(fields[2]), (0..<max(count, 1)).contains(index), offset >= 0 else {
                throw TorahProviderError.invalidRequest("The continuation belongs to another request.")
            }
            self.index = index
            self.offset = offset
        }

        func cursor(fingerprint: String) -> String { "\(fingerprint).\(index).\(offset)" }
    }

    /// Detects a cursor used with another passage, filter or changed library.
    /// It is a consistency check, not a security token.
    private static func fingerprint(_ request: TorahRelatedTextRequest, matches: [TorahLinkedSource]) -> String {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        let values = [request.source.identityKey, String(request.prefersTranslation)]
            + request.kinds.map(\.rawValue).sorted() + request.commentators + matches.map(\.id)
        for value in values {
            for byte in Array(value.utf8) + [0] { hash = (hash ^ UInt64(byte)) &* 0x0000_0100_0000_01b3 }
        }
        return String(hash, radix: 16)
    }
}

private extension String {
    var hasVisibleText: Bool { contains { !$0.isWhitespace } }
}

private extension TorahLinkedSource {
    var groupTitle: String { commentatorName ?? collectiveTitle ?? workTitle ?? sourceRef }
    var groupHebrewTitle: String? { hebrewCommentatorName ?? hebrewCollectiveTitle ?? hebrewWorkTitle }

    func belongs(to commentators: [String]) -> Bool {
        guard !commentators.isEmpty else { return true }
        let names = [commentatorName, hebrewCommentatorName, collectiveTitle, hebrewCollectiveTitle,
                     workTitle, hebrewWorkTitle]
        return commentators.contains { wanted in
            // Whole words, so that "רש״י" does not also select "רשימות".
            torahExact(wanted, canonicalCommentatorID)
                || (TorahNameMatcher.rank(of: TorahNameMatcher.key(wanted), in: names) ?? 3) < 3
        }
    }

    func entry(text: String, offset: Int, total: Int, source: TorahSourceReference?,
               failure: TorahProviderError?) -> TorahRelatedTextEntry {
        .init(reference: sourceRef, hebrewReference: sourceHebrewRef, groupID: canonicalCommentatorID,
              title: groupTitle, hebrewTitle: groupHebrewTitle, kind: relationshipKind,
              text: text, characterOffset: offset, totalCharacters: total, source: source, failure: failure)
    }
}

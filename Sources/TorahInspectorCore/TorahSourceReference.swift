import Foundation

/// Stable source identity is kept separately from an installation generation.
/// No normalization strips niqqud, folds case, or merges editions.
public struct TorahSourceReference: Hashable, Codable, Sendable {
    public let providerID: String
    public let stableBookID: String
    public let editionID: String
    public let profileID: String?
    public let generationID: String?
    public let canonicalRef: String
    public let sectionRef: String?
    public let startLine: Int?
    public let endLine: Int?

    public init(providerID: String, stableBookID: String, editionID: String,
                profileID: String? = nil, generationID: String? = nil,
                canonicalRef: String, sectionRef: String? = nil,
                startLine: Int? = nil, endLine: Int? = nil) {
        self.providerID = providerID
        self.stableBookID = stableBookID
        self.editionID = editionID
        self.profileID = profileID
        self.generationID = generationID
        self.canonicalRef = canonicalRef
        self.sectionRef = sectionRef
        self.startLine = startLine
        self.endLine = endLine
    }

    public func validate() throws {
        for value in [providerID, stableBookID, editionID, canonicalRef] {
            guard !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  value.utf8.count <= 4_096, !value.contains("\0") else {
                throw TorahProviderError.invalidRequest("Incomplete or oversized source identity.")
            }
        }
        for value in [profileID, generationID, sectionRef].compactMap({ $0 }) {
            guard !value.isEmpty, value.utf8.count <= 4_096, !value.contains("\0") else {
                throw TorahProviderError.invalidRequest("Invalid source metadata.")
            }
        }
        if let startLine { guard startLine >= 0 else { throw TorahProviderError.invalidRequest("Invalid line.") } }
        if let endLine {
            guard let startLine, endLine >= startLine else {
                throw TorahProviderError.invalidRequest("Invalid source range.")
            }
        }
    }

    /// Persist this identity with the document relation. A new installation must
    /// explicitly resolve it again; it is not authorization to reuse old text.
    public var stableAssociation: TorahSourceAssociation {
        .init(providerID: providerID, stableBookID: stableBookID, editionID: editionID,
              profileID: profileID, canonicalRef: canonicalRef, sectionRef: sectionRef,
              startLine: startLine, endLine: endLine)
    }

    /// Codable round trips retain the original UTF-8 identity. Swift String's
    /// canonical-equivalence equality is intentionally not used for authority.
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.identityBytes == rhs.identityBytes
    }

    public func hash(into hasher: inout Hasher) { hasher.combine(identityBytes) }

    /// A lossless key for navigation/cache identity, not a content permission.
    public var identityKey: String { identityBytes.base64EncodedString() }

    /// Address-independent equality for documents already read from one exact
    /// edition. A different installation generation is never equivalent here.
    public func hasSameEdition(as other: Self) -> Bool {
        let comparable = Self(providerID: other.providerID, stableBookID: other.stableBookID,
            editionID: other.editionID, profileID: other.profileID, generationID: other.generationID,
            canonicalRef: canonicalRef, sectionRef: sectionRef, startLine: startLine, endLine: endLine)
        return self == comparable
    }

    private var identityBytes: Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        // Synthesized encoding of these finite primitive fields cannot fail.
        return (try? encoder.encode(self)) ?? Data()
    }
}

public struct TorahSourceAssociation: Hashable, Codable, Sendable {
    public let providerID: String
    public let stableBookID: String
    public let editionID: String
    public let profileID: String?
    public let canonicalRef: String
    public let sectionRef: String?
    public let startLine: Int?
    public let endLine: Int?

    public init(providerID: String, stableBookID: String, editionID: String,
                profileID: String? = nil, canonicalRef: String, sectionRef: String? = nil,
                startLine: Int? = nil, endLine: Int? = nil) {
        self.providerID = providerID
        self.stableBookID = stableBookID
        self.editionID = editionID
        self.profileID = profileID
        self.canonicalRef = canonicalRef
        self.sectionRef = sectionRef
        self.startLine = startLine
        self.endLine = endLine
    }

    public static func == (lhs: Self, rhs: Self) -> Bool { lhs.reference == rhs.reference }
    public func hash(into hasher: inout Hasher) { hasher.combine(reference) }
    private var reference: TorahSourceReference {
        .init(providerID: providerID, stableBookID: stableBookID, editionID: editionID,
              profileID: profileID, canonicalRef: canonicalRef, sectionRef: sectionRef,
              startLine: startLine, endLine: endLine)
    }
}

public struct TorahSourceAttribution: Hashable, Codable, Sendable {
    public let title: String
    public let license: String?
    public let sourceURL: URL?

    public init(title: String, license: String? = nil, sourceURL: URL? = nil) {
        self.title = title
        self.license = license
        self.sourceURL = sourceURL
    }
}

public struct TorahReadRequest: Sendable {
    public let reference: String
    public let expectedSource: TorahSourceReference?
    /// An original returned adjacent/segment reference can be read within this
    /// book and edition without inventing its provider-specific range metadata.
    public let sourceContext: TorahSourceReference?
    public let textRequest: TorahTextRequest

    public init(reference: String, expectedSource: TorahSourceReference? = nil,
                textRequest: TorahTextRequest = .init(), sourceContext: TorahSourceReference? = nil) {
        self.reference = reference
        self.expectedSource = expectedSource
        self.textRequest = textRequest
        self.sourceContext = sourceContext
    }

    public init(source: TorahSourceReference, textRequest: TorahTextRequest = .init()) {
        self.init(reference: source.canonicalRef, expectedSource: source, textRequest: textRequest)
    }
}

public struct TorahResolvedText: Sendable {
    public let source: TorahSourceReference
    public let document: TorahTextDocument

    public init(source: TorahSourceReference, document: TorahTextDocument) {
        self.source = source
        self.document = document
    }
}

/// Produced by an actual read. A search snippet is never promoted to quote text.
public struct TorahCitation: Codable, Hashable, Sendable {
    public let source: TorahSourceReference
    public let originalReference: String
    public let segmentReferences: [String]
    public let text: String
    public let attribution: TorahSourceAttribution

    public init(source: TorahSourceReference, originalReference: String,
                segmentReferences: [String], text: String, attribution: TorahSourceAttribution) {
        self.source = source
        self.originalReference = originalReference
        self.segmentReferences = segmentReferences
        self.text = text
        self.attribution = attribution
    }
}

public enum TorahProviderError: Error, LocalizedError, Codable, Equatable, Sendable {
    case invalidRequest(String)
    case invalidRegistration(String)
    case duplicateProvider(String)
    case unavailable(String)
    case capabilityUnavailable(String)
    case networkDisabled(String)
    case staleProvider(String)
    case staleSource
    case invalidResponse(String)
    case providerFailure(String)

    public var errorDescription: String? {
        switch self {
        case .invalidRequest(let detail), .invalidRegistration(let detail), .invalidResponse(let detail): detail
        case .duplicateProvider(let id): "Provider \(id) is already registered."
        case .unavailable(let id): "Provider \(id) is unavailable."
        case .capabilityUnavailable(let id): "This capability is unavailable from \(id)."
        case .networkDisabled(let id): "Network access for \(id) is disabled."
        case .staleProvider(let id): "Provider \(id) changed while the request was running."
        case .staleSource: "The source edition or installation changed. Open the source again."
        case .providerFailure(let id): "Provider \(id) could not complete this request."
        }
    }
}

/// Explicit byte equality for provider/source identifiers. Text display and
/// linguistic search normalization remain the original engines' responsibility.
func torahExact(_ lhs: String, _ rhs: String) -> Bool {
    lhs.utf8.elementsEqual(rhs.utf8)
}

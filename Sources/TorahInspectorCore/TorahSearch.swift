import Foundation

public struct TorahProviderCapabilities: OptionSet, Hashable, Codable, Sendable {
    public let rawValue: UInt64
    public init(rawValue: UInt64) { self.rawValue = rawValue }
    public static let text = Self(rawValue: 1 << 0)
    public static let links = Self(rawValue: 1 << 1)
    public static let topics = Self(rawValue: 1 << 2)
    public static let search = Self(rawValue: 1 << 3)
    public static let commentaries = Self(rawValue: 1 << 4)
    public static let catalog = Self(rawValue: 1 << 5)
    public static let workMetadata = Self(rawValue: 1 << 6)
    public static let authors = Self(rawValue: 1 << 7)
    /// Recognizes a citation as a person types it.
    public static let referenceResolution = Self(rawValue: 1 << 8)
    public static let navigation = Self(rawValue: 1 << 9)
    public static let editions = Self(rawValue: 1 << 10)
    public static let relatedReferences = Self(rawValue: 1 << 11)
    public static let offlineLibrary = Self(rawValue: 1 << 12)

    static let library: Self = [.catalog, .workMetadata, .authors, .referenceResolution, .navigation,
                                .editions, .relatedReferences, .offlineLibrary]
    static let known: Self = [.text, .links, .topics, .search, .commentaries, .library]
}

public enum TorahProviderConnectivity: String, Codable, Sendable {
    case local
    case online
}

public struct TorahProviderDescriptor: Codable, Hashable, Sendable, Identifiable {
    public let id: String
    public let displayName: String
    public let connectivity: TorahProviderConnectivity
    public let capabilities: TorahProviderCapabilities
    public let attribution: TorahSourceAttribution
    /// Zayit uses the Otzaria corpus; it must not advertise a second text store.
    public let corpusID: String?

    public init(id: String, displayName: String, connectivity: TorahProviderConnectivity,
                capabilities: TorahProviderCapabilities, attribution: TorahSourceAttribution,
                corpusID: String? = nil) {
        self.id = id
        self.displayName = displayName
        self.connectivity = connectivity
        self.capabilities = capabilities
        self.attribution = attribution
        self.corpusID = corpusID
    }
}

/// nil keeps the provider's own default.
public struct TorahSearchOptions: Codable, Hashable, Sendable {
    public enum Mode: String, Codable, Sendable { case phrase, contains, anyWord, near }
    public enum Match: String, Codable, Sendable { case exact, lemmatized }
    public enum Order: String, Codable, Sendable { case relevance, canonical, chronological }

    public var mode: Mode?
    public var match: Match?
    public var order: Order?
    /// The most words between the searched words, with `mode` near.
    public var wordDistance: Int?
    /// Search only in these works. Empty searches the whole library.
    public var works: [TorahWorkReference]

    public init(mode: Mode? = nil, match: Match? = nil, order: Order? = nil,
                wordDistance: Int? = nil, works: [TorahWorkReference] = []) {
        self.mode = mode
        self.match = match
        self.order = order
        self.wordDistance = wordDistance
        self.works = works
    }

    var required: TorahSearchOptionSupport {
        var result: TorahSearchOptionSupport = works.isEmpty ? [] : .works
        switch mode {
        case .phrase: result.insert(.phrase)
        case .contains: result.insert(.contains)
        case .anyWord: result.insert(.anyWord)
        case .near: result.insert(.near)
        case nil: break
        }
        switch match {
        case .exact: result.insert(.exactMatch)
        case .lemmatized: result.insert(.lemmatizedMatch)
        case nil: break
        }
        switch order {
        case .relevance: result.insert(.relevanceOrder)
        case .canonical: result.insert(.canonicalOrder)
        case .chronological: result.insert(.chronologicalOrder)
        case nil: break
        }
        return result
    }
}

/// The options a search engine really honors. The registry refuses the others,
/// so that a person is never shown results that ignored their choice.
public struct TorahSearchOptionSupport: OptionSet, Hashable, Codable, Sendable {
    public let rawValue: UInt64
    public init(rawValue: UInt64) { self.rawValue = rawValue }
    public static let phrase = Self(rawValue: 1 << 0)
    public static let contains = Self(rawValue: 1 << 1)
    public static let anyWord = Self(rawValue: 1 << 2)
    public static let near = Self(rawValue: 1 << 3)
    public static let exactMatch = Self(rawValue: 1 << 4)
    public static let lemmatizedMatch = Self(rawValue: 1 << 5)
    public static let relevanceOrder = Self(rawValue: 1 << 6)
    public static let canonicalOrder = Self(rawValue: 1 << 7)
    public static let chronologicalOrder = Self(rawValue: 1 << 8)
    public static let works = Self(rawValue: 1 << 9)
}

public struct TorahSearchRequest: Sendable {
    public let query: String
    /// nil searches all registered search-capable providers.
    public let providerIDs: [String]?
    public let limitPerProvider: Int
    public let cursors: [String: String]
    public let allowNetwork: Bool
    public let options: TorahSearchOptions

    public init(query: String, providerIDs: [String]? = nil, limitPerProvider: Int = 25,
                cursors: [String: String] = [:], allowNetwork: Bool = false,
                options: TorahSearchOptions = .init()) {
        self.query = query
        self.providerIDs = providerIDs
        self.limitPerProvider = limitPerProvider
        self.cursors = cursors
        self.allowNetwork = allowNetwork
        self.options = options
    }
}

public struct TorahProviderSearchRequest: Sendable {
    public let query: String
    public let limit: Int
    public let cursor: String?
    /// A continuation is valid only with the options that produced it.
    public let options: TorahSearchOptions

    public init(query: String, limit: Int, cursor: String? = nil, options: TorahSearchOptions = .init()) {
        self.query = query
        self.limit = limit
        self.cursor = cursor
        self.options = options
    }
}

public struct TorahSearchHit: Codable, Hashable, Sendable {
    public let searchProviderID: String
    public let source: TorahSourceReference
    public let title: String
    public let snippet: String
    public let sourceURL: URL?
    /// A label from the actual provider response, never decoded from editionID.
    public let editionDisplayName: String?

    public init(searchProviderID: String, source: TorahSourceReference,
                 title: String, snippet: String, sourceURL: URL? = nil,
                 editionDisplayName: String? = nil) {
        self.searchProviderID = searchProviderID
        self.source = source
        self.title = title
        self.snippet = snippet
        self.sourceURL = sourceURL
        self.editionDisplayName = editionDisplayName
    }
}

public struct TorahProviderSearchPage: Sendable {
    public let hits: [TorahSearchHit]
    public let nextCursor: String?
    public init(hits: [TorahSearchHit], nextCursor: String? = nil) {
        self.hits = hits
        self.nextCursor = nextCursor
    }
}

public struct TorahProviderFailure: Codable, Equatable, Sendable {
    public let providerID: String
    public let error: TorahProviderError
    public init(providerID: String, error: TorahProviderError) {
        self.providerID = providerID
        self.error = error
    }
}

public struct TorahUnifiedSearchPage: Sendable {
    public let hits: [TorahSearchHit]
    public let nextCursors: [String: String]
    public let failures: [TorahProviderFailure]
    public let searchedProviderIDs: [String]
    public let exhaustedProviderIDs: [String]
}

/// Adapts the original engines; this package owns no downloader, SQLite search
/// engine, Sefaria endpoint, or second corpus. Capabilities are explicit.
public struct TorahProviderRegistration: Sendable {
    public typealias Read = @Sendable (TorahReadRequest) async throws -> TorahResolvedText
    public typealias Links = @Sendable (TorahSourceReference) async throws -> [TorahLinkedSource]
    public typealias Topics = @Sendable (TorahSourceReference) async throws -> [TorahLinkedTopic]
    public typealias Search = @Sendable (TorahProviderSearchRequest) async throws -> TorahProviderSearchPage

    public let descriptor: TorahProviderDescriptor
    public let read: Read?
    public let links: Links?
    public let topics: Topics?
    public let search: Search?
    public let searchOptions: TorahSearchOptionSupport
    public let library: TorahLibraryAdapters

    public init(descriptor: TorahProviderDescriptor, read: Read? = nil, links: Links? = nil,
                topics: Topics? = nil, search: Search? = nil,
                searchOptions: TorahSearchOptionSupport = [], library: TorahLibraryAdapters = .init()) {
        self.descriptor = descriptor
        self.read = read
        self.links = links
        self.topics = topics
        self.search = search
        self.searchOptions = searchOptions
        self.library = library
    }

    /// Existing text providers remain the owner of network requests and parsing.
    /// The host supplies exact edition/book/profile mapping from that real result.
    public init(descriptor: TorahProviderDescriptor, textProvider: any TextProvider,
                source: @escaping @Sendable (TorahTextDocument, TorahReadRequest) throws -> TorahSourceReference,
                links: Links? = nil, topics: Topics? = nil, search: Search? = nil,
                searchOptions: TorahSearchOptionSupport = [], library: TorahLibraryAdapters = .init()) {
        self.init(descriptor: descriptor, read: { request in
            guard torahExact(descriptor.id, textProvider.providerID) else {
                throw TorahProviderError.invalidRegistration("Text provider identity mismatch.")
            }
            let document = try await textProvider.fetchText(reference: request.reference, request: request.textRequest)
            return .init(source: try source(document, request), document: document)
        }, links: links, topics: topics, search: search, searchOptions: searchOptions, library: library)
    }
}

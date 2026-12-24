import Foundation

/// A work in one provider's catalog. `workID` is the provider's own stable key
/// and is opaque to every caller; it is never parsed or shown to a reader.
public struct TorahWorkReference: Codable, Hashable, Sendable {
    public let providerID: String
    public let workID: String

    public init(providerID: String, workID: String) {
        self.providerID = providerID
        self.workID = workID
    }
}

/// A shelf or a work, exactly as the provider's catalog orders them.
public struct TorahCatalogNode: Codable, Hashable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let hebrewTitle: String?
    /// nil for a shelf.
    public let work: TorahWorkReference?
    public let children: [TorahCatalogNode]

    public init(id: String, title: String, hebrewTitle: String? = nil,
                work: TorahWorkReference? = nil, children: [TorahCatalogNode] = []) {
        self.id = id
        self.title = title
        self.hebrewTitle = hebrewTitle
        self.work = work
        self.children = children
    }
}

/// One work found in the catalog, with the shelves that lead to it.
public struct TorahCatalogMatch: Codable, Hashable, Sendable {
    public let work: TorahWorkReference
    public let title: String
    public let hebrewTitle: String?
    public let shelves: [String]
}

public struct TorahCatalogMatches: Codable, Hashable, Sendable {
    public let matches: [TorahCatalogMatch]
    /// Every matching work, also when only the first ones are returned.
    public let totalCount: Int
}

public struct TorahWorkMetadata: Codable, Hashable, Sendable {
    public struct Field: Codable, Hashable, Sendable {
        public let key: String
        public let label: String
        public let value: String

        public init(key: String, label: String, value: String) {
            self.key = key
            self.label = label
            self.value = value
        }
    }

    public let work: TorahWorkReference
    public let title: String
    public let hebrewTitle: String?
    public let authors: [String]
    public let summary: String?
    public let categories: [String]
    public let fields: [Field]

    public init(work: TorahWorkReference, title: String, hebrewTitle: String? = nil,
                authors: [String] = [], summary: String? = nil, categories: [String] = [],
                fields: [Field] = []) {
        self.work = work
        self.title = title
        self.hebrewTitle = hebrewTitle
        self.authors = authors
        self.summary = summary
        self.categories = categories
        self.fields = fields
    }
}

public struct TorahAuthor: Codable, Hashable, Sendable, Identifiable {
    public let id: String
    public let name: String
    public let biography: String?

    public init(id: String, name: String, biography: String? = nil) {
        self.id = id
        self.name = name
        self.biography = biography
    }
}

/// A typed citation ("ברכות ב ע״א") that the provider recognized.
public struct TorahResolvedReference: Codable, Hashable, Sendable {
    public let work: TorahWorkReference
    /// Accepted by the same provider's text reader.
    public let reference: String

    public init(work: TorahWorkReference, reference: String) {
        self.work = work
        self.reference = reference
    }
}

public struct TorahTableNode: Codable, Hashable, Sendable {
    /// Accepted by the same provider's text reader.
    public let reference: String
    public let title: String
    public let children: [TorahTableNode]

    public init(reference: String, title: String, children: [TorahTableNode] = []) {
        self.reference = reference
        self.title = title
        self.children = children
    }
}

/// One way to divide a work. A work may have several, such as chapters and
/// weekly portions.
public struct TorahNavigationStructure: Codable, Hashable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let nodes: [TorahTableNode]

    public init(id: String, title: String, nodes: [TorahTableNode]) {
        self.id = id
        self.title = title
        self.nodes = nodes
    }

    /// The readable units in order, for a "next chapter" control or a picker.
    public var units: [TorahTableNode] {
        var result: [TorahTableNode] = []
        var pending = Array(nodes.reversed())
        while let node = pending.popLast() {
            if node.children.isEmpty { result.append(node) } else { pending.append(contentsOf: node.children.reversed()) }
        }
        return result
    }
}

public struct TorahEditionMetadata: Codable, Hashable, Sendable {
    public let title: String
    public let language: String
    public let actualLanguage: String?
    public let license: String?
    public let sourceURL: URL?
    public let notes: String?
    public let isPrimary: Bool
    /// The provider's `TorahSourceReference.editionID` for this edition. nil when
    /// the provider reads only its own current edition.
    public let editionID: String?

    public init(title: String, language: String, actualLanguage: String? = nil, license: String? = nil,
                sourceURL: URL? = nil, notes: String? = nil, isPrimary: Bool = false, editionID: String? = nil) {
        self.title = title
        self.language = language
        self.actualLanguage = actualLanguage
        self.license = license
        self.sourceURL = sourceURL
        self.notes = notes
        self.isPrimary = isPrimary
        self.editionID = editionID
    }
}

public struct TorahOfflinePackage: Codable, Hashable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let hebrewTitle: String?
    public let parentID: String?
    public let compressedSize: Int64
    public let isInstalled: Bool

    public init(id: String, title: String, hebrewTitle: String? = nil, parentID: String? = nil,
                compressedSize: Int64, isInstalled: Bool) {
        self.id = id
        self.title = title
        self.hebrewTitle = hebrewTitle
        self.parentID = parentID
        self.compressedSize = compressedSize
        self.isInstalled = isInstalled
    }
}

/// What can be read without a network. Downloading and removing stay in the
/// host's own screens, where the person confirms them.
public struct TorahOfflineStatus: Codable, Hashable, Sendable {
    public let packages: [TorahOfflinePackage]
    public let installedWorks: [TorahWorkReference]

    public init(packages: [TorahOfflinePackage], installedWorks: [TorahWorkReference]) {
        self.packages = packages
        self.installedWorks = installedWorks
    }
}

/// The host's original library services. Every closure that is supplied must be
/// declared in the descriptor's capabilities, and the reverse.
public struct TorahLibraryAdapters: Sendable {
    public typealias Catalog = @Sendable (_ forceRefresh: Bool) async throws -> [TorahCatalogNode]
    public typealias WorkMetadata = @Sendable (TorahWorkReference) async throws -> TorahWorkMetadata?
    public typealias Authors = @Sendable () async throws -> [TorahAuthor]
    public typealias ResolveReference = @Sendable (String) async throws -> TorahResolvedReference
    public typealias Navigation = @Sendable (TorahWorkReference) async throws -> [TorahNavigationStructure]
    public typealias Editions = @Sendable (TorahWorkReference) async throws -> [TorahEditionMetadata]
    public typealias RelatedReferences = @Sendable (TorahSourceReference) async throws -> [TorahResolvedReference]
    public typealias OfflineStatus = @Sendable () async throws -> TorahOfflineStatus

    public var catalog: Catalog?
    public var workMetadata: WorkMetadata?
    public var authors: Authors?
    public var resolveReference: ResolveReference?
    public var navigation: Navigation?
    public var editions: Editions?
    public var relatedReferences: RelatedReferences?
    public var offlineStatus: OfflineStatus?

    public init(catalog: Catalog? = nil, workMetadata: WorkMetadata? = nil, authors: Authors? = nil,
                resolveReference: ResolveReference? = nil, navigation: Navigation? = nil,
                editions: Editions? = nil, relatedReferences: RelatedReferences? = nil,
                offlineStatus: OfflineStatus? = nil) {
        self.catalog = catalog
        self.workMetadata = workMetadata
        self.authors = authors
        self.resolveReference = resolveReference
        self.navigation = navigation
        self.editions = editions
        self.relatedReferences = relatedReferences
        self.offlineStatus = offlineStatus
    }

    var capabilities: TorahProviderCapabilities {
        var result: TorahProviderCapabilities = []
        if catalog != nil { result.insert(.catalog) }
        if workMetadata != nil { result.insert(.workMetadata) }
        if authors != nil { result.insert(.authors) }
        if resolveReference != nil { result.insert(.referenceResolution) }
        if navigation != nil { result.insert(.navigation) }
        if editions != nil { result.insert(.editions) }
        if relatedReferences != nil { result.insert(.relatedReferences) }
        if offlineStatus != nil { result.insert(.offlineLibrary) }
        return result
    }
}

/// Finds names the way a person types them: without niqqud, cantillation,
/// quotation marks or maqaf. It is for looking up titles only, never identity.
enum TorahNameMatcher {
    static func key(_ value: String) -> String {
        var result = String.UnicodeScalarView()
        for scalar in value.lowercased().decomposedStringWithCanonicalMapping.unicodeScalars {
            switch scalar.value {
            case 0x05BE, 0x2D, 0x2013, 0x2014, 0x5F: result.append(" ")
            case 0x0591...0x05C7, 0x05F3, 0x05F4, 0x22, 0x27, 0x2018, 0x2019, 0x201C, 0x201D, 0x0300...0x036F: continue
            default: result.append(scalar)
            }
        }
        return String(result).split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// Lower is better; nil does not match.
    static func rank(of query: String, in names: [String?]) -> Int? {
        names.compactMap { $0 }.compactMap { name -> Int? in
            let name = key(name)
            if name == query { return 0 }
            if name.hasPrefix(query + " ") { return 1 }
            if (" " + name + " ").contains(" " + query + " ") { return 2 }
            return name.contains(query) ? 3 : nil
        }.min()
    }
}

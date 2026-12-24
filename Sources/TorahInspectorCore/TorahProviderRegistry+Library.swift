import Foundation

/// The library services beside reading, links and search. Each result is fenced
/// to the registration that started it, like every other registry operation.
extension TorahProviderRegistry {
    /// The provider's catalog tree.
    public func catalog(providerID: String, forceRefresh: Bool = false,
                        allowNetwork: Bool = false) async throws -> [TorahCatalogNode] {
        let nodes = try await library(providerID, .catalog, \.catalog, allowNetwork) { try await $0(forceRefresh) }
        var pending = nodes
        var visited = 0
        while let node = pending.popLast() {
            visited += 1
            guard visited <= 200_000, !node.id.isEmpty, node.work.map({ Self.isValid($0, for: providerID) }) ?? true else {
                throw TorahProviderError.invalidResponse("The catalog contains an invalid work.")
            }
            pending.append(contentsOf: node.children)
        }
        return nodes
    }

    /// Works whose title matches what a person typed, best match first.
    public func works(matching query: String, providerID: String, limit: Int = 25,
                      allowNetwork: Bool = false) async throws -> TorahCatalogMatches {
        let key = TorahNameMatcher.key(query)
        guard !key.isEmpty, query.utf8.count <= 4_096, (1...200).contains(limit) else {
            throw TorahProviderError.invalidRequest("Invalid catalog query.")
        }
        var found: [(rank: Int, match: TorahCatalogMatch)] = []
        var seen = Set<TorahWorkReference>()
        func visit(_ nodes: [TorahCatalogNode], shelves: [String]) {
            for node in nodes {
                if let work = node.work, let rank = TorahNameMatcher.rank(of: key, in: [node.title, node.hebrewTitle]),
                   seen.insert(work).inserted {
                    found.append((rank, .init(work: work, title: node.title, hebrewTitle: node.hebrewTitle,
                                              shelves: shelves)))
                }
                visit(node.children, shelves: node.work == nil ? shelves + [node.hebrewTitle ?? node.title] : shelves)
            }
        }
        visit(try await catalog(providerID: providerID, allowNetwork: allowNetwork), shelves: [])
        // Equal ranks keep the catalog's own order.
        let sorted = found.enumerated().sorted { ($0.element.rank, $0.offset) < ($1.element.rank, $1.offset) }
        return .init(matches: sorted.prefix(limit).map(\.element.match), totalCount: found.count)
    }

    public func workMetadata(for work: TorahWorkReference,
                             allowNetwork: Bool = false) async throws -> TorahWorkMetadata? {
        try Self.validate(work)
        let value = try await library(work.providerID, .workMetadata, \.workMetadata, allowNetwork) { try await $0(work) }
        guard value.map({ $0.work == work }) ?? true else {
            throw TorahProviderError.invalidResponse("The details belong to another work.")
        }
        return value
    }

    public func authors(providerID: String, allowNetwork: Bool = false) async throws -> [TorahAuthor] {
        try await library(providerID, .authors, \.authors, allowNetwork) { try await $0() }
    }

    /// Turns a citation as typed into a reference this provider can read.
    public func resolveReference(_ text: String, providerID: String,
                                 allowNetwork: Bool = false) async throws -> TorahResolvedReference {
        guard text.contains(where: { !$0.isWhitespace }), text.utf8.count <= 4_096, !text.contains("\0") else {
            throw TorahProviderError.invalidRequest("Invalid source reference.")
        }
        let value = try await library(providerID, .referenceResolution, \.resolveReference, allowNetwork) {
            try await $0(text)
        }
        try Self.validate([value], for: providerID)
        return value
    }

    /// The ways to move through a work, beginning with its standard contents.
    public func navigation(for work: TorahWorkReference,
                           allowNetwork: Bool = false) async throws -> [TorahNavigationStructure] {
        try Self.validate(work)
        let value = try await library(work.providerID, .navigation, \.navigation, allowNetwork) { try await $0(work) }
        guard value.allSatisfy({ $0.units.allSatisfy { !$0.reference.isEmpty } }) else {
            throw TorahProviderError.invalidResponse("The table of contents contains an empty reference.")
        }
        return value
    }

    public func editions(of work: TorahWorkReference,
                         allowNetwork: Bool = false) async throws -> [TorahEditionMetadata] {
        try Self.validate(work)
        return try await library(work.providerID, .editions, \.editions, allowNetwork) { try await $0(work) }
    }

    public func relatedReferences(to source: TorahSourceReference,
                                  allowNetwork: Bool = false) async throws -> [TorahResolvedReference] {
        try source.validate()
        let value = try await library(source.providerID, .relatedReferences, \.relatedReferences, allowNetwork) {
            try await $0(source)
        }
        try Self.validate(value, for: source.providerID)
        return value
    }

    public func offlineStatus(providerID: String, allowNetwork: Bool = false) async throws -> TorahOfflineStatus {
        try await library(providerID, .offlineLibrary, \.offlineStatus, allowNetwork) { try await $0() }
    }

    private func library<Adapter: Sendable, Value: Sendable>(
        _ providerID: String, _ capability: TorahProviderCapabilities,
        _ adapter: KeyPath<TorahLibraryAdapters, Adapter?>, _ allowNetwork: Bool,
        _ operation: (Adapter) async throws -> Value
    ) async throws -> Value {
        let entry = try admitted(providerID, capability: capability, allowNetwork: allowNetwork)
        guard let service = entry.registration.library[keyPath: adapter] else {
            throw TorahProviderError.capabilityUnavailable(providerID)
        }
        let value = try await operation(service)
        try requireCurrent(entry)
        return value
    }

    private static func isValid(_ work: TorahWorkReference, for providerID: String) -> Bool {
        torahExact(work.providerID, providerID) && !work.workID.isEmpty
            && work.workID.utf8.count <= 4_096 && !work.workID.contains("\0")
    }

    private static func validate(_ work: TorahWorkReference) throws {
        guard isValid(work, for: work.providerID) else {
            throw TorahProviderError.invalidRequest("Invalid work identity.")
        }
    }

    private static func validate(_ references: [TorahResolvedReference], for providerID: String) throws {
        guard references.allSatisfy({ isValid($0.work, for: providerID) && !$0.reference.isEmpty
            && $0.reference.utf8.count <= 4_096 }) else {
            throw TorahProviderError.invalidResponse("The provider returned an invalid reference.")
        }
    }
}

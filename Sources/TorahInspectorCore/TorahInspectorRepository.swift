import Foundation

@MainActor
public final class TorahInspectorRepository {
    public typealias TextFetcher = @Sendable (String, String?) async throws -> TorahTextDocument
    public typealias LinksFetcher = @Sendable (String, String?) async throws -> [TorahLinkedSource]
    public typealias TopicsFetcher = @Sendable (String, String?) async throws -> [TorahLinkedTopic]
    public typealias NotesFetcher = @Sendable (TorahInspectorSelection) async throws -> [TorahInspectorNote]
    public typealias SnippetsFetcher = @Sendable ([TorahLinkedSource]) async throws -> [TorahLinkedSource.ID: String]
    public typealias RelatedDocumentsFetcher = @Sendable (TorahInspectorSelection) async throws -> TorahRelatedDocumentsSnapshot

    private let textFetcher: TextFetcher
    private let linksFetcher: LinksFetcher
    private let topicsFetcher: TopicsFetcher
    private let notesFetcher: NotesFetcher
    private let snippetsFetcher: SnippetsFetcher
    private let relatedDocumentsFetcher: RelatedDocumentsFetcher
    /// The host's existing shared registry. A bound selection never falls back
    /// to the legacy reference-only fetcher or its unversioned aliases.
    public let sourceRegistry: TorahProviderRegistry?
    private let sourceAllowsNetwork: Bool
    public let documentCapacity: Int
    public let relationshipCapacity: Int
    public let snippetCapacity: Int

    // Both fields may contain colons. Keep them separate even for in-flight requests.
    private struct ReferenceKey: Hashable {
        let providerID: String?
        let reference: String
    }

    private var documentCache: [ReferenceKey: TorahTextDocument] = [:]
    private var documentLRU: [ReferenceKey] = []
    private var canonicalAliases: [ReferenceKey: Set<ReferenceKey>] = [:]
    private var inFlightDocuments: [ReferenceKey: Task<TorahTextDocument, Error>] = [:]
    private var linksCache: [ReferenceKey: [TorahLinkedSource]] = [:]
    private var linksLRU: [ReferenceKey] = []
    private var inFlightLinks: [ReferenceKey: Task<[TorahLinkedSource], Error>] = [:]
    private var topicsCache: [ReferenceKey: [TorahLinkedTopic]] = [:]
    private var topicsLRU: [ReferenceKey] = []
    private var inFlightTopics: [ReferenceKey: Task<[TorahLinkedTopic], Error>] = [:]
    // The legacy selection ID is a display-compatible string, not a unique tuple.
    private var notesCache: [TorahInspectorSelection: [TorahInspectorNote]] = [:]
    private var notesGeneration: [TorahInspectorSelection: UUID] = [:]
    private var inFlightNotes: [TorahInspectorSelection: (id: UUID, task: Task<[TorahInspectorNote], Error>)] = [:]
    private var snippetsCache: [TorahLinkedSource.ID: String] = [:]
    private var snippetsLRU: [TorahLinkedSource.ID] = []
    private var relatedDocumentsCache: [TorahInspectorSelection: TorahRelatedDocumentsSnapshot] = [:]
    private var relatedDocumentsOwnerIsActive = true
    private var relatedDocumentsGeneration: [TorahInspectorSelection: UUID] = [:]
    private var inFlightRelatedDocuments: [TorahInspectorSelection: (id: UUID, task: Task<TorahRelatedDocumentsSnapshot, Error>)] = [:]

    public init(
        documentCapacity: Int = 30,
        relationshipCapacity: Int = 50,
        snippetCapacity: Int = 200,
        textFetcher: @escaping TextFetcher,
        linksFetcher: @escaping LinksFetcher = { _, _ in [] },
        topicsFetcher: @escaping TopicsFetcher = { _, _ in [] },
        notesFetcher: @escaping NotesFetcher = { selection in
            throw TorahProviderError.capabilityUnavailable(selection.providerID)
        },
        snippetsFetcher: @escaping SnippetsFetcher = { _ in [:] },
        relatedDocumentsFetcher: @escaping RelatedDocumentsFetcher = { _ in .unavailable },
        sourceRegistry: TorahProviderRegistry? = nil,
        allowNetwork: Bool = false
    ) {
        self.textFetcher = textFetcher
        self.linksFetcher = linksFetcher
        self.topicsFetcher = topicsFetcher
        self.notesFetcher = notesFetcher
        self.snippetsFetcher = snippetsFetcher
        self.relatedDocumentsFetcher = relatedDocumentsFetcher
        self.sourceRegistry = sourceRegistry
        self.sourceAllowsNetwork = allowNetwork
        self.documentCapacity = max(0, documentCapacity)
        self.relationshipCapacity = max(0, relationshipCapacity)
        self.snippetCapacity = max(0, snippetCapacity)
    }

    public convenience init(
        provider: any TorahInspectorProvider,
        documentCapacity: Int = 30,
        relationshipCapacity: Int = 50
    ) {
        let providerID = provider.providerID
        self.init(
            documentCapacity: documentCapacity,
            relationshipCapacity: relationshipCapacity,
            textFetcher: { reference, requestedProviderID in
                guard requestedProviderID == nil || requestedProviderID == providerID else {
                    throw TorahError.missingProvider
                }
                return try await provider.fetchText(reference: reference, request: TorahTextRequest())
            },
            linksFetcher: { reference, requestedProviderID in
                guard requestedProviderID == nil || requestedProviderID == providerID else {
                    throw TorahError.missingProvider
                }
                return try await provider.links(for: reference)
            },
            topicsFetcher: { reference, requestedProviderID in
                guard requestedProviderID == nil || requestedProviderID == providerID else {
                    throw TorahError.missingProvider
                }
                return try await provider.topics(for: reference)
            }
        )
    }

    public func cachedDocument(for reference: String, providerID: String? = nil) -> TorahTextDocument? {
        let key = ReferenceKey(providerID: providerID, reference: reference)
        guard let document = documentCache[key] else { return nil }
        touchDocument(canonicalKey: ReferenceKey(providerID: document.providerID, reference: document.canonicalRef))
        return document
    }

    public func document(for reference: String, providerID: String? = nil) async throws -> TorahTextDocument {
        try Task.checkCancellation()
        if let cached = cachedDocument(for: reference, providerID: providerID) { return cached }
        let key = ReferenceKey(providerID: providerID, reference: reference)
        if let inFlight = inFlightDocuments[key] {
            let document = try await inFlight.value
            try Task.checkCancellation()
            return document
        }

        let fetcher = textFetcher
        let task = Task<TorahTextDocument, Error> { try await fetcher(reference, providerID) }
        inFlightDocuments[key] = task
        do {
            let document = try await task.value
            inFlightDocuments.removeValue(forKey: key)
            storeDocument(document, requestedRef: reference, providerID: providerID)
            // A shared fetch may still serve another reader after this consumer leaves.
            try Task.checkCancellation()
            return document
        } catch {
            inFlightDocuments.removeValue(forKey: key)
            throw error
        }
    }

    public func document(for selection: TorahInspectorSelection) async throws -> TorahTextDocument {
        guard selection.requiresExactSource else {
            return try await document(for: selection.canonicalRef, providerID: selection.providerID)
        }
        guard let sourceRegistry else { throw TorahProviderError.capabilityUnavailable(selection.providerID) }
        let result = try await sourceRegistry.read(.init(reference: selection.canonicalRef,
            expectedSource: selection.expectedSource,
            textRequest: .init(fillInMissingSegments: false), sourceContext: selection.sourceContext),
            providerID: selection.providerID, allowNetwork: sourceAllowsNetwork)
        try Task.checkCancellation()
        return result.document
    }

    /// `reference` must come from the original returned document (an adjacent
    /// section or an actual segment). No provider-specific address is invented.
    public func document(for reference: String, continuing selection: TorahInspectorSelection) async throws -> TorahTextDocument {
        if torahExact(reference, selection.canonicalRef) { return try await document(for: selection) }
        guard let context = selection.expectedSource ?? selection.sourceContext else {
            return try await document(for: reference, providerID: selection.providerID)
        }
        guard let sourceRegistry else { throw TorahProviderError.capabilityUnavailable(selection.providerID) }
        let result = try await sourceRegistry.read(.init(reference: reference,
            textRequest: .init(fillInMissingSegments: false), sourceContext: context),
            providerID: selection.providerID, allowNetwork: sourceAllowsNetwork)
        try Task.checkCancellation()
        return result.document
    }

    public func cachedLinks(for selection: TorahInspectorSelection) -> [TorahLinkedSource]? {
        selection.requiresExactSource ? nil : cachedLinks(for: selection.relationshipRef, providerID: selection.providerID)
    }

    public func links(for selection: TorahInspectorSelection) async throws -> [TorahLinkedSource] {
        guard selection.requiresExactSource else {
            return try await links(for: selection.relationshipRef, providerID: selection.providerID)
        }
        let document = try await document(for: selection.relationshipRef, continuing: selection)
        guard let sourceRegistry, let source = document.resolvedSource else {
            throw TorahProviderError.capabilityUnavailable(selection.providerID)
        }
        return try await sourceRegistry.links(for: source, allowNetwork: sourceAllowsNetwork)
    }

    public func cachedTopics(for selection: TorahInspectorSelection) -> [TorahLinkedTopic]? {
        selection.requiresExactSource ? nil : cachedTopics(for: selection.relationshipRef, providerID: selection.providerID)
    }

    public func topics(for selection: TorahInspectorSelection) async throws -> [TorahLinkedTopic] {
        guard selection.requiresExactSource else {
            return try await topics(for: selection.relationshipRef, providerID: selection.providerID)
        }
        let document = try await document(for: selection.relationshipRef, continuing: selection)
        guard let sourceRegistry, let source = document.resolvedSource else {
            throw TorahProviderError.capabilityUnavailable(selection.providerID)
        }
        return try await sourceRegistry.topics(for: source, allowNetwork: sourceAllowsNetwork)
    }

    private func storeDocument(_ document: TorahTextDocument, requestedRef: String, providerID: String?) {
        let effectiveProviderID = providerID ?? document.providerID
        let canonicalKey = ReferenceKey(providerID: effectiveProviderID, reference: document.canonicalRef)
        var aliases: Set<ReferenceKey> = [
            canonicalKey,
            ReferenceKey(providerID: effectiveProviderID, reference: requestedRef),
            ReferenceKey(providerID: effectiveProviderID, reference: document.sectionRef),
            ReferenceKey(providerID: effectiveProviderID, reference: document.requestedRef)
        ]
        if let existing = canonicalAliases[canonicalKey] { aliases.formUnion(existing) }
        canonicalAliases[canonicalKey] = aliases
        for alias in aliases { documentCache[alias] = document }
        touchDocument(canonicalKey: canonicalKey)
        while documentLRU.count > documentCapacity {
            let oldest = documentLRU.removeFirst()
            for alias in canonicalAliases.removeValue(forKey: oldest) ?? [] {
                documentCache.removeValue(forKey: alias)
            }
        }
    }

    private func touchDocument(canonicalKey: ReferenceKey) {
        documentLRU.removeAll { $0 == canonicalKey }
        documentLRU.append(canonicalKey)
    }

    public func cachedLinks(for reference: String, providerID: String? = nil) -> [TorahLinkedSource]? {
        linksCache[ReferenceKey(providerID: providerID, reference: reference)]
    }

    public func links(for reference: String, providerID: String? = nil) async throws -> [TorahLinkedSource] {
        let key = ReferenceKey(providerID: providerID, reference: reference)
        if let cached = linksCache[key] { Self.touchRelationship(key, lru: &linksLRU); return cached }
        if let inFlight = inFlightLinks[key] { return try await inFlight.value }
        let fetcher = linksFetcher
        let task = Task<[TorahLinkedSource], Error> { try await fetcher(reference, providerID) }
        inFlightLinks[key] = task
        do {
            let values = try await task.value
            inFlightLinks.removeValue(forKey: key)
            linksCache[key] = values
            Self.touchRelationship(key, lru: &linksLRU)
            Self.evictRelationships(cache: &linksCache, lru: &linksLRU, capacity: relationshipCapacity)
            return values
        } catch {
            inFlightLinks.removeValue(forKey: key)
            throw error
        }
    }

    public func cachedTopics(for reference: String, providerID: String? = nil) -> [TorahLinkedTopic]? {
        topicsCache[ReferenceKey(providerID: providerID, reference: reference)]
    }

    public func topics(for reference: String, providerID: String? = nil) async throws -> [TorahLinkedTopic] {
        let key = ReferenceKey(providerID: providerID, reference: reference)
        if let cached = topicsCache[key] { Self.touchRelationship(key, lru: &topicsLRU); return cached }
        if let inFlight = inFlightTopics[key] { return try await inFlight.value }
        let fetcher = topicsFetcher
        let task = Task<[TorahLinkedTopic], Error> { try await fetcher(reference, providerID) }
        inFlightTopics[key] = task
        do {
            let values = try await task.value
            inFlightTopics.removeValue(forKey: key)
            topicsCache[key] = values
            Self.touchRelationship(key, lru: &topicsLRU)
            Self.evictRelationships(cache: &topicsCache, lru: &topicsLRU, capacity: relationshipCapacity)
            return values
        } catch {
            inFlightTopics.removeValue(forKey: key)
            throw error
        }
    }

    public func cachedNotes(for selection: TorahInspectorSelection) -> [TorahInspectorNote]? {
        notesCache[selection]
    }

    public func notes(for selection: TorahInspectorSelection) async throws -> [TorahInspectorNote] {
        try Task.checkCancellation()
        let key = selection
        if let cached = notesCache[key] { return cached }
        let flight: (id: UUID, task: Task<[TorahInspectorNote], Error>)
        if let existing = inFlightNotes[key] {
            flight = existing
        } else {
            let fetcher = notesFetcher
            flight = (UUID(), Task { try await fetcher(selection) })
            inFlightNotes[key] = flight
            notesGeneration[key] = flight.id
        }
        do {
            let values = try await flight.task.value
            // Host cancellation is cooperative. All waiters must validate the
            // same flight before a retired read can return or repopulate cache.
            guard notesGeneration[key] == flight.id else { throw CancellationError() }
            if inFlightNotes[key]?.id == flight.id {
                inFlightNotes.removeValue(forKey: key)
                notesCache[key] = values
            }
            // A cancelled caller does not cancel another waiter's shared read.
            try Task.checkCancellation()
            return values
        } catch {
            guard notesGeneration[key] == flight.id else { throw CancellationError() }
            if inFlightNotes[key]?.id == flight.id {
                inFlightNotes.removeValue(forKey: key)
            }
            try Task.checkCancellation()
            throw error
        }
    }

    public func invalidateNotes(for selection: TorahInspectorSelection? = nil) {
        notesCache.removeAll()
        notesGeneration.removeAll()
        for flight in inFlightNotes.values { flight.task.cancel() }
        inFlightNotes.removeAll()
        NotificationCenter.default.post(
            name: .torahInspectorNotesDidChange,
            object: self
        )
    }

    public func invalidateAllNotes() {
        invalidateNotes()
    }

    public func cachedSnippet(for sourceID: TorahLinkedSource.ID) -> String? {
        snippetsCache[sourceID]
    }

    public func fetchSnippets(for sources: [TorahLinkedSource]) async throws -> [TorahLinkedSource.ID: String] {
        var needed: [TorahLinkedSource] = []
        var results: [TorahLinkedSource.ID: String] = [:]
        for source in sources {
            if let cached = snippetsCache[source.id] {
                Self.touchRelationship(source.id, lru: &snippetsLRU)
                results[source.id] = cached
            } else if let inline = source.hebrewText ?? source.englishText, !inline.isEmpty {
                snippetsCache[source.id] = inline
                Self.touchRelationship(source.id, lru: &snippetsLRU)
                results[source.id] = inline
            } else {
                needed.append(source)
            }
        }
        guard !needed.isEmpty else { return results }

        let fetched = try await snippetsFetcher(needed)
        for (id, text) in fetched {
            snippetsCache[id] = text
            Self.touchRelationship(id, lru: &snippetsLRU)
            results[id] = text
        }
        Self.evictRelationships(cache: &snippetsCache, lru: &snippetsLRU, capacity: snippetCapacity)
        return results
    }

    public func invalidateSnippets() {
        snippetsCache.removeAll()
        snippetsLRU.removeAll()
    }

    public func relatedDocuments(
        for selection: TorahInspectorSelection,
        forceRefresh: Bool = false
    ) async throws -> TorahRelatedDocumentsSnapshot {
        try Task.checkCancellation()
        guard relatedDocumentsOwnerIsActive else {
            throw TorahRelatedDocumentsAccessError.invalidated
        }
        let key = selection
        if forceRefresh { invalidateRelatedDocuments(for: selection) }
        if let cached = relatedDocumentsCache[key] { return cached }
        let flight: (id: UUID, task: Task<TorahRelatedDocumentsSnapshot, Error>)
        if let existing = inFlightRelatedDocuments[key] {
            flight = existing
        } else {
            let fetcher = relatedDocumentsFetcher
            flight = (UUID(), Task { try await fetcher(selection) })
            inFlightRelatedDocuments[key] = flight
            relatedDocumentsGeneration[key] = flight.id
        }
        do {
            let snapshot = try await flight.task.value
            guard relatedDocumentsOwnerIsActive else {
                throw TorahRelatedDocumentsAccessError.invalidated
            }
            guard relatedDocumentsGeneration[key] == flight.id else { throw CancellationError() }
            if inFlightRelatedDocuments[key]?.id == flight.id {
                inFlightRelatedDocuments.removeValue(forKey: key)
                relatedDocumentsCache[key] = snapshot
            }
            try Task.checkCancellation()
            return snapshot
        } catch {
            // A retired owner never returns its former cache. An old request
            // must not revoke a newer owner or a replacement request either.
            guard relatedDocumentsOwnerIsActive else {
                throw TorahRelatedDocumentsAccessError.invalidated
            }
            guard relatedDocumentsGeneration[key] == flight.id else {
                throw CancellationError()
            }
            if inFlightRelatedDocuments[key]?.id == flight.id {
                inFlightRelatedDocuments.removeValue(forKey: key)
            }
            if let accessFailure = error as? TorahRelatedDocumentsAccessError {
                discardRelatedDocuments(after: accessFailure)
            }
            throw error
        }
    }

    /// Synchronous lifetime barrier for this repository's account/Space owner.
    /// This is not a native ACL decision; the host must retire before changing
    /// or releasing that owner. Already-running work cannot republish afterward.
    public func retireRelatedDocuments() {
        guard relatedDocumentsOwnerIsActive else { return }
        relatedDocumentsOwnerIsActive = false
        discardRelatedDocuments(after: .invalidated)
    }

    /// Reactivating the same host starts without cached authority. Each result
    /// still has to pass the engine's current read and session fences.
    public func resumeRelatedDocuments() {
        guard !relatedDocumentsOwnerIsActive else { return }
        invalidateRelatedDocuments()
        relatedDocumentsOwnerIsActive = true
    }

    private func discardRelatedDocuments(after failure: TorahRelatedDocumentsAccessError) {
        invalidateRelatedDocuments()
        // Other selections mounted from this exact repository must drop their
        // previous rows even if they do not currently have a refresh in flight.
        NotificationCenter.default.post(
            name: .torahInspectorRelatedDocumentsAccessDidChange,
            object: self,
            userInfo: ["reason": failure.rawValue]
        )
    }

    public func invalidateRelatedDocuments(for selection: TorahInspectorSelection? = nil) {
        if let selection {
            relatedDocumentsCache.removeValue(forKey: selection)
            relatedDocumentsGeneration.removeValue(forKey: selection)
            inFlightRelatedDocuments.removeValue(forKey: selection)?.task.cancel()
        } else {
            relatedDocumentsCache.removeAll()
            relatedDocumentsGeneration.removeAll()
            for flight in inFlightRelatedDocuments.values { flight.task.cancel() }
            inFlightRelatedDocuments.removeAll()
        }
    }

    private static func touchRelationship<Key: Equatable>(_ key: Key, lru: inout [Key]) {
        lru.removeAll { $0 == key }
        lru.append(key)
    }

    private static func evictRelationships<Key: Hashable, Value>(cache: inout [Key: Value], lru: inout [Key], capacity: Int) {
        while lru.count > capacity {
            cache.removeValue(forKey: lru.removeFirst())
        }
    }
}

extension Notification.Name {
    public static let torahInspectorNotesDidChange = Notification.Name("TorahInspectorNotesDidChangeNotification")
    public static let torahInspectorRelatedDocumentsAccessDidChange = Notification.Name("TorahInspectorRelatedDocumentsAccessDidChangeNotification")
}

import Foundation
import Observation
import TorahInspectorCore

/// Reads the original corpus service's validated status. The optional action
/// must navigate the host's existing library/installer; this package owns none.
@MainActor
public struct TorahInspectorCorpusCapability {
    let availability: @MainActor @Sendable () async throws -> TorahCorpusAvailability
    let onOpenLibrary: (@MainActor @Sendable () -> Void)?

    public init(
        availability: @escaping @MainActor @Sendable () async throws -> TorahCorpusAvailability,
        onOpenLibrary: (@MainActor @Sendable () -> Void)? = nil
    ) {
        self.availability = availability
        self.onOpenLibrary = onOpenLibrary
    }
}

enum TorahInspectorSearchScope: Hashable {
    case all
    case provider(String)
}

/// Presentation state only. The shared registry owns provider routing, opaque
/// cursors, source validation, engine execution and per-provider failures.
@MainActor @Observable
final class TorahInspectorSearchModel {
    private(set) var query = ""
    private(set) var scope = TorahInspectorSearchScope.all
    private(set) var descriptors: [TorahProviderDescriptor] = []
    private(set) var hits: [TorahSearchHit] = []
    private(set) var failures: [TorahProviderFailure] = []
    private(set) var nextCursors: [String: String] = [:]
    private(set) var isLoading = false
    private(set) var hasSearched = false
    private(set) var error: (any Error)?
    private(set) var availability: TorahCorpusAvailability?
    private(set) var corpusError: (any Error)?
    let corpus: TorahInspectorCorpusCapability?
    let allowNetwork: Bool

    @ObservationIgnored private let registry: TorahProviderRegistry
    @ObservationIgnored private let validate: @MainActor @Sendable () throws -> Void
    @ObservationIgnored private var owner: UUID?
    @ObservationIgnored private var current: Request?
    @ObservationIgnored private var worker: Task<Void, Never>?

    private struct Request {
        let owner: UUID
        let id: UUID
        let query: String
        let scope: TorahInspectorSearchScope
        let cursors: [String: String]
        let append: Bool
    }

    init(registry: TorahProviderRegistry, allowNetwork: Bool,
         corpus: TorahInspectorCorpusCapability?,
         validate: @escaping @MainActor @Sendable () throws -> Void) {
        self.registry = registry
        self.allowNetwork = allowNetwork
        self.corpus = corpus
        self.validate = validate
    }

    @discardableResult
    func activate() -> Task<Void, Never>? {
        guard owner == nil else { return worker }
        owner = UUID()
        return reload()
    }

    func retire() {
        owner = nil
        current = nil
        worker?.cancel()
        worker = nil
        isLoading = false
    }

    @discardableResult
    func setQuery(_ value: String) -> Task<Void, Never>? {
        guard !query.utf8.elementsEqual(value.utf8) else { return worker }
        query = value
        return reload(debounce: .milliseconds(250))
    }

    @discardableResult
    func setScope(_ value: TorahInspectorSearchScope) -> Task<Void, Never>? {
        guard scope != value else { return worker }
        scope = value
        return reload()
    }

    @discardableResult
    func reload(debounce: Duration = .zero) -> Task<Void, Never>? {
        worker?.cancel()
        current = nil
        hits = []; failures = []; nextCursors = [:]
        hasSearched = false; error = nil
        return start(append: false, debounce: debounce)
    }

    @discardableResult
    func loadMore() -> Task<Void, Never>? {
        guard !isLoading, !nextCursors.isEmpty else { return nil }
        return start(append: true, debounce: .zero)
    }

    func selection(for hit: TorahSearchHit) throws -> TorahInspectorSelection {
        guard let request = current else { throw CancellationError() }
        try check(request)
        // Match the exact published row, using the same identity as pagination.
        // String equality alone also accepts a spelling from an unopened page.
        let encoder = Self.hitEncoder()
        let identity = try encoder.encode(hit)
        guard try hits.contains(where: { candidate in
            guard candidate.source == hit.source else { return false }
            return try encoder.encode(candidate) == identity
        }) else { throw CancellationError() }
        return TorahInspectorSelection(source: hit.source,
            displayMetadata: .init(english: hit.source.canonicalRef, hebrew: nil))
    }

    func openLibrary() throws {
        guard let request = current, let action = corpus?.onOpenLibrary else {
            throw TorahProviderError.capabilityUnavailable("otzaria")
        }
        try check(request)
        action()
    }

    var canOpenLibrary: Bool { corpus?.onOpenLibrary != nil }

    var corpusStatus: TorahCorpusStatus? {
        guard let availability else { return nil }
        if availability.status == .ready,
           availability.generation == nil || availability.error != nil { return .incompatible }
        return availability.status
    }

    private func start(append: Bool, debounce: Duration) -> Task<Void, Never>? {
        guard let owner else { return nil }
        worker?.cancel()
        let request = Request(owner: owner, id: UUID(), query: query, scope: scope,
            cursors: append ? nextCursors : [:], append: append)
        current = request
        isLoading = true
        error = nil
        let task = Task<Void, Never> { @MainActor [weak self] in
            guard let self else { return }
            await self.perform(request, debounce: debounce)
        }
        worker = task
        return task
    }

    private func perform(_ request: Request, debounce: Duration) async {
        defer {
            if isCurrent(request) { isLoading = false; worker = nil }
        }
        do {
            try check(request)
            if debounce > .zero { try await Task.sleep(for: debounce) }
            try check(request)
            if !request.append {
                if let corpus {
                    do {
                        let value = try await corpus.availability()
                        try check(request)
                        availability = value
                        corpusError = nil
                    } catch is CancellationError { throw CancellationError() }
                    catch {
                        try check(request)
                        availability = nil
                        corpusError = error
                    }
                }
                let providers = await registry.descriptors()
                try check(request)
                descriptors = providers
            }
            let trimmed = request.query.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }
            let providerIDs: [String]? = request.append ? request.cursors.keys.sorted()
                : Self.providerIDs(for: request.scope, descriptors: descriptors)
            let page = try await registry.search(.init(query: trimmed,
                providerIDs: providerIDs, cursors: request.cursors, allowNetwork: allowNetwork))
            try check(request)
            if request.append { try appendUniqueHits(page.hits) }
            else { hits = page.hits }
            let attempted = Set(page.searchedProviderIDs + page.failures.map(\.providerID))
            failures.removeAll { attempted.contains($0.providerID) }
            failures.append(contentsOf: page.failures)
            // Only reuse original cursors. A provider that failed a continued
            // page retains its last input cursor for an explicit retry.
            var remaining = request.append ? request.cursors : [:]
            let failed = Set(page.failures.map(\.providerID))
            for id in attempted where !failed.contains(id) { remaining.removeValue(forKey: id) }
            remaining.merge(page.nextCursors) { _, next in next }
            nextCursors = remaining
            hasSearched = true
        } catch is CancellationError {
        } catch {
            do { try check(request) } catch { return }
            self.error = error
        }
    }

    private static func hitEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return encoder
    }

    private func appendUniqueHits(_ newHits: [TorahSearchHit]) throws {
        guard !newHits.isEmpty else { return }
        let incomingSources = Set(newHits.map(\.source))
        // Use the registry's byte-exact Codable comparison across pages too.
        // Swift String equality can conflate distinct original Unicode bytes.
        let encoder = Self.hitEncoder()
        let previous = try Set(hits.lazy
            .filter { incomingSources.contains($0.source) }
            .map { try encoder.encode($0) })
        let additions = try newHits.filter { !previous.contains(try encoder.encode($0)) }
        hits.append(contentsOf: additions)
    }

    static func providerIDs(for scope: TorahInspectorSearchScope,
                            descriptors: [TorahProviderDescriptor]) -> [String]? {
        guard case .provider(let id) = scope else { return nil }
        guard let selected = descriptors.first(where: { $0.id == id }) else { return [id] }
        if selected.capabilities.contains(.search) { return [id] }
        // Otzaria owns text; its original Zayit registration declares the same
        // corpus explicitly. No title-based routing or replacement engine.
        if let corpusID = selected.corpusID {
            let ids = descriptors.filter {
                $0.capabilities.contains(.search)
                    && $0.corpusID?.utf8.elementsEqual(corpusID.utf8) == true
            }.map(\.id).sorted()
            if !ids.isEmpty { return ids }
        }
        return [id]
    }

    private func isCurrent(_ request: Request) -> Bool {
        owner == request.owner && current?.id == request.id
            && query.utf8.elementsEqual(request.query.utf8) && scope == request.scope
    }

    private func check(_ request: Request) throws {
        try Task.checkCancellation()
        guard isCurrent(request) else { throw CancellationError() }
        try validate()
        // The original host callback may synchronously withdraw this owner.
        try Task.checkCancellation()
        guard isCurrent(request) else { throw CancellationError() }
    }
}

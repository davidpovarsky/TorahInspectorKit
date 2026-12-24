import Foundation

/// One per host. Every asynchronous publication is fenced to the registration
/// that started it; replacing a provider cannot publish a stale result.
public actor TorahProviderRegistry {
    struct Entry: Sendable {
        let token: UUID
        let registration: TorahProviderRegistration
    }
    private var entries: [String: Entry] = [:]
    public init() {}

    public func register(_ registration: TorahProviderRegistration) throws {
        let descriptor = registration.descriptor
        guard Self.isValidProviderID(descriptor.id),
              !descriptor.displayName.isEmpty, descriptor.displayName.utf8.count <= 512,
              descriptor.capabilities.isSubset(of: .known) else {
            throw TorahProviderError.invalidRegistration("Invalid provider identity or capabilities.")
        }
        guard entries[descriptor.id] == nil else { throw TorahProviderError.duplicateProvider(descriptor.id) }
        guard entries.count < 16 else { throw TorahProviderError.invalidRegistration("Too many providers.") }
        let caps = descriptor.capabilities
        guard caps.contains(.text) == (registration.read != nil),
              caps.contains(.links) == (registration.links != nil),
              caps.contains(.topics) == (registration.topics != nil),
              caps.contains(.search) == (registration.search != nil),
              !caps.contains(.commentaries) || caps.contains(.links),
              caps.intersection(.library) == registration.library.capabilities,
              registration.searchOptions.isEmpty || caps.contains(.search) else {
            throw TorahProviderError.invalidRegistration("Capabilities must match the supplied original adapters.")
        }
        entries[descriptor.id] = Entry(token: UUID(), registration: registration)
    }

    public func unregister(providerID: String) { entries.removeValue(forKey: providerID) }

    public func descriptors() -> [TorahProviderDescriptor] {
        entries.values.map(\.registration.descriptor).sorted { $0.id < $1.id }
    }

    /// The search choices to offer for a provider; empty when it has none.
    public func searchOptions(providerID: String) -> TorahSearchOptionSupport {
        entries[providerID]?.registration.searchOptions ?? []
    }

    public func read(_ request: TorahReadRequest, providerID: String,
                     allowNetwork: Bool = false) async throws -> TorahResolvedText {
        try Task.checkCancellation()
        guard !request.reference.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              request.reference.utf8.count <= 4_096, !request.reference.contains("\0") else {
            throw TorahProviderError.invalidRequest("Invalid source reference.")
        }
        if let expected = request.expectedSource {
            try expected.validate()
            guard torahExact(expected.providerID, providerID),
                  torahExact(expected.canonicalRef, request.reference) else {
                throw TorahProviderError.invalidRequest("Source identity does not match the read request.")
            }
        }
        if let context = request.sourceContext {
            try context.validate()
            guard torahExact(context.providerID, providerID) else {
                throw TorahProviderError.invalidRequest("Source context belongs to another provider.")
            }
        }
        let entry = try admitted(providerID, capability: .text, allowNetwork: allowNetwork)
        guard let fetch = entry.registration.read else { throw TorahProviderError.capabilityUnavailable(providerID) }
        let result = try await fetch(request)
        try requireCurrent(entry)
        try result.source.validate()
        guard torahExact(result.source.providerID, providerID),
              torahExact(result.document.providerID, providerID),
              result.document.segments.count <= 10_000,
              result.document.segments.reduce(0, { $0 + $1.text.utf8.count }) <= 8 * 1_024 * 1_024 else {
            throw TorahProviderError.invalidResponse("Text provider returned an invalid identity or oversized document.")
        }
        let references = result.document.segments.map { Data($0.canonicalRef.utf8) }
        guard Set(references).count == references.count,
              torahExact(result.source.canonicalRef, result.document.canonicalRef)
                || result.document.segments.contains(where: { torahExact($0.canonicalRef, result.source.canonicalRef) }) else {
            throw TorahProviderError.invalidResponse("The exact source is not present in the returned text.")
        }
        if let expected = request.expectedSource {
            // An unspecified generation can be resolved once; every specified
            // edition/profile/address field remains exact.
            let actual = result.source
            let comparable = TorahSourceReference(providerID: actual.providerID,
                stableBookID: actual.stableBookID, editionID: actual.editionID,
                profileID: actual.profileID,
                generationID: expected.generationID == nil ? nil : actual.generationID,
                canonicalRef: actual.canonicalRef, sectionRef: actual.sectionRef,
                startLine: actual.startLine, endLine: actual.endLine)
            guard expected == comparable else { throw TorahProviderError.staleSource }
        }
        if let context = request.sourceContext {
            let actual = result.source
            let comparable = TorahSourceReference(providerID: actual.providerID,
                stableBookID: actual.stableBookID, editionID: actual.editionID,
                profileID: actual.profileID,
                generationID: context.generationID == nil ? nil : actual.generationID,
                canonicalRef: context.canonicalRef, sectionRef: context.sectionRef,
                startLine: context.startLine, endLine: context.endLine)
            guard context == comparable,
                  torahExact(actual.canonicalRef, request.reference) else {
                throw TorahProviderError.staleSource
            }
        }
        return .init(source: result.source, document: result.document.resolvingSource(result.source))
    }

    public func links(for source: TorahSourceReference,
                      allowNetwork: Bool = false) async throws -> [TorahLinkedSource] {
        try source.validate()
        let entry = try admitted(source.providerID, capability: .links, allowNetwork: allowNetwork)
        guard let fetch = entry.registration.links else { throw TorahProviderError.capabilityUnavailable(source.providerID) }
        let result = try await fetch(source)
        try requireCurrent(entry)
        guard result.count <= 5_000, result.allSatisfy({ !$0.sourceRef.isEmpty && $0.sourceRef.utf8.count <= 4_096 }) else {
            throw TorahProviderError.invalidResponse("Relationship provider returned invalid source references.")
        }
        return result
    }

    public func topics(for source: TorahSourceReference,
                       allowNetwork: Bool = false) async throws -> [TorahLinkedTopic] {
        try source.validate()
        let entry = try admitted(source.providerID, capability: .topics, allowNetwork: allowNetwork)
        guard let fetch = entry.registration.topics else { throw TorahProviderError.capabilityUnavailable(source.providerID) }
        let result = try await fetch(source)
        try requireCurrent(entry)
        guard result.count <= 5_000 else { throw TorahProviderError.invalidResponse("Too many topics.") }
        return result
    }

    public func citation(for source: TorahSourceReference, segmentReferences: [String] = [],
                         allowNetwork: Bool = false) async throws -> TorahCitation {
        let entry = try admitted(source.providerID, capability: .text, allowNetwork: allowNetwork)
        let result = try await read(.init(source: source), providerID: source.providerID, allowNetwork: allowNetwork)
        try requireCurrent(entry)
        let selection: [TorahTextSegment]
        let exactSegment = result.document.segments.first(where: { torahExact($0.canonicalRef, source.canonicalRef) })
        if segmentReferences.isEmpty {
            if let exactSegment {
                selection = [exactSegment]
            } else {
                selection = result.document.segments
            }
        } else {
            let requested = Set(segmentReferences.map { Data($0.utf8) })
            guard requested.count == segmentReferences.count else {
                throw TorahProviderError.invalidRequest("Duplicate citation segments.")
            }
            if exactSegment != nil, requested != Set([Data(source.canonicalRef.utf8)]) {
                throw TorahProviderError.invalidRequest("A segment citation cannot select sibling source references.")
            }
            selection = result.document.segments.filter { requested.contains(Data($0.canonicalRef.utf8)) }
            guard selection.count == requested.count else {
                throw TorahProviderError.invalidRequest("A requested citation segment was not returned by the provider.")
            }
        }
        guard !selection.isEmpty else { throw TorahProviderError.invalidResponse("No source text is available to quote.") }
        guard let descriptor = entries[source.providerID]?.registration.descriptor else {
            throw TorahProviderError.unavailable(source.providerID)
        }
        return .init(source: result.source, originalReference: source.canonicalRef,
                     segmentReferences: selection.map(\.canonicalRef), text: selection.map(\.text).joined(separator: "\n"),
                     attribution: .init(title: result.document.version.versionTitle,
                         license: result.document.version.license ?? descriptor.attribution.license,
                         sourceURL: descriptor.attribution.sourceURL))
    }

    public func search(_ request: TorahSearchRequest) async throws -> TorahUnifiedSearchPage {
        try Task.checkCancellation()
        guard !request.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              request.query.utf8.count <= 4_096, !request.query.contains("\0"),
              (1...100).contains(request.limitPerProvider),
              request.cursors.count <= 16,
              request.options.works.count <= 200,
              request.options.wordDistance.map({ request.options.mode == .near && (0...100).contains($0) }) ?? true,
              request.cursors.keys.allSatisfy(Self.isValidProviderID),
              request.cursors.values.allSatisfy({ !$0.isEmpty && $0.utf8.count <= 2_048 && !$0.contains("\0") }) else {
            throw TorahProviderError.invalidRequest("Invalid or oversized search request.")
        }
        // A continuation with no explicit filter visits only providers that
        // returned cursors; exhausted local providers are not restarted.
        let requestedIDs = request.providerIDs
            ?? (request.cursors.isEmpty
                ? entries.values.filter { $0.registration.descriptor.capabilities.contains(.search) }.map(\.registration.descriptor.id)
                : Array(request.cursors.keys))
        guard requestedIDs.count <= 16, Set(requestedIDs).count == requestedIDs.count,
              requestedIDs.allSatisfy(Self.isValidProviderID) else {
            throw TorahProviderError.invalidRequest("Invalid provider filter.")
        }
        var failures: [TorahProviderFailure] = []
        var admittedEntries: [Entry] = []
        for id in requestedIDs.sorted() {
            do {
                let entry = try admitted(id, capability: .search, allowNetwork: request.allowNetwork)
                guard entry.registration.searchOptions.isSuperset(of: request.options.required),
                      request.options.works.isEmpty || !scopedWorks(request, for: entry).isEmpty else {
                    throw TorahProviderError.capabilityUnavailable(id)
                }
                admittedEntries.append(entry)
            } catch let error as TorahProviderError { failures.append(.init(providerID: id, error: error)) }
        }
        struct Outcome: Sendable {
            let entry: Entry
            let page: TorahProviderSearchPage?
            let error: TorahProviderError?
        }
        let outcomes = try await withThrowingTaskGroup(of: Outcome.self) { group in
            for entry in admittedEntries {
                var options = request.options
                options.works = scopedWorks(request, for: entry)
                let scopedOptions = options
                group.addTask {
                    try Task.checkCancellation()
                    let id = entry.registration.descriptor.id
                    guard let search = entry.registration.search else {
                        return Outcome(entry: entry, page: nil, error: .capabilityUnavailable(id))
                    }
                    do {
                        let page = try await search(.init(query: request.query, limit: request.limitPerProvider,
                                                         cursor: request.cursors[id],
                                                         options: scopedOptions))
                        try Task.checkCancellation()
                        return Outcome(entry: entry, page: page, error: nil)
                    } catch is CancellationError {
                        throw CancellationError()
                    } catch let error as TorahProviderError {
                        return Outcome(entry: entry, page: nil, error: error)
                    } catch {
                        // Provider-private transport paths and payloads are not
                        // copied into cross-app/MCP-visible error messages.
                        return Outcome(entry: entry, page: nil, error: .providerFailure(id))
                    }
                }
            }
            var values: [Outcome] = []
            for try await outcome in group { values.append(outcome) }
            return values
        }
        try Task.checkCancellation()
        var hits: [TorahSearchHit] = []
        var cursors: [String: String] = [:]
        var exhausted: [String] = []
        var seen = Set<Data>()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        for outcome in outcomes.sorted(by: { $0.entry.registration.descriptor.id < $1.entry.registration.descriptor.id }) {
            let id = outcome.entry.registration.descriptor.id
            do {
                try requireCurrent(outcome.entry)
                if let error = outcome.error { throw error }
                guard let page = outcome.page, page.hits.count <= request.limitPerProvider else {
                    throw TorahProviderError.invalidResponse("Search provider exceeded the requested limit.")
                }
                if let next = page.nextCursor {
                    guard !next.isEmpty, next.utf8.count <= 2_048, !next.contains("\0"),
                          request.cursors[id].map({ !torahExact($0, next) }) ?? true else {
                        throw TorahProviderError.invalidResponse("Search provider returned an invalid continuation.")
                    }
                }
                for hit in page.hits {
                    try hit.source.validate()
                    guard torahExact(hit.searchProviderID, id),
                          hit.title.utf8.count <= 4_096, hit.snippet.utf8.count <= 65_536,
                          (hit.editionDisplayName?.utf8.count ?? 0) <= 4_096,
                          let sourceDescriptor = entries[hit.source.providerID]?.registration.descriptor,
                          sourceDescriptor.capabilities.contains(.text) else {
                        throw TorahProviderError.invalidResponse("A search hit has no exact registered text provider.")
                    }
                    if let corpusID = outcome.entry.registration.descriptor.corpusID {
                        guard let sourceCorpusID = sourceDescriptor.corpusID,
                              torahExact(corpusID, sourceCorpusID) else {
                            throw TorahProviderError.invalidResponse("A search hit belongs to a different corpus.")
                        }
                    }
                }
                // Only byte-identical hits are deduplicated. Different search
                // engines, editions, diacritics and installation generations retain provenance.
                for hit in page.hits {
                    if seen.insert(try encoder.encode(hit)).inserted { hits.append(hit) }
                }
                if let next = page.nextCursor { cursors[id] = next } else { exhausted.append(id) }
            } catch let error as TorahProviderError {
                failures.append(.init(providerID: id, error: error))
            }
        }
        return .init(hits: hits, nextCursors: cursors,
                     failures: failures.sorted { $0.providerID < $1.providerID },
                     searchedProviderIDs: admittedEntries.map(\.registration.descriptor.id).sorted(),
                     exhaustedProviderIDs: exhausted.sorted())
    }

    /// A search engine without its own texts, such as Zayit, takes the works of
    /// the provider that shares its corpus.
    private func scopedWorks(_ request: TorahSearchRequest, for entry: Entry) -> [TorahWorkReference] {
        let descriptor = entry.registration.descriptor
        return request.options.works.filter { work in
            if torahExact(work.providerID, descriptor.id) { return true }
            guard let corpusID = descriptor.corpusID,
                  let owner = entries[work.providerID]?.registration.descriptor.corpusID else { return false }
            return torahExact(corpusID, owner)
        }
    }

    func admitted(_ providerID: String, capability: TorahProviderCapabilities,
                          allowNetwork: Bool) throws -> Entry {
        try Task.checkCancellation()
        guard Self.isValidProviderID(providerID) else {
            throw TorahProviderError.invalidRequest("Invalid provider identity.")
        }
        guard let entry = entries[providerID] else { throw TorahProviderError.unavailable(providerID) }
        guard entry.registration.descriptor.capabilities.contains(capability) else {
            throw TorahProviderError.capabilityUnavailable(providerID)
        }
        if entry.registration.descriptor.connectivity == .online && !allowNetwork {
            throw TorahProviderError.networkDisabled(providerID)
        }
        return entry
    }

    private static func isValidProviderID(_ id: String) -> Bool {
        !id.isEmpty && id.utf8.count <= 80 && id.unicodeScalars.allSatisfy {
            (48...57).contains($0.value) || (65...90).contains($0.value)
                || (97...122).contains($0.value) || [45, 46, 95].contains($0.value)
        }
    }

    func requireCurrent(_ entry: Entry) throws {
        try Task.checkCancellation()
        let id = entry.registration.descriptor.id
        guard entries[id]?.token == entry.token else { throw TorahProviderError.staleProvider(id) }
    }
}

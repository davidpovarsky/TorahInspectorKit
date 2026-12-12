# Original Inspector search and exact source editions

This additive PRO-02 change connects the original Inspector search destination to the host's existing `TorahProviderRegistry`. The existing custom search-destination initializer remains available. No search engine, network endpoint, index, downloader, installer, editor, AI renderer or document store is introduced.

## Host adoption

The repository and search capability must receive the **same actual registry instance** already used by the host's prepared corpus and common tools:

```swift
let repository = TorahInspectorRepository(
    textFetcher: originalReferenceFetcher,
    linksFetcher: originalLinksFetcher,
    topicsFetcher: originalTopicsFetcher,
    notesFetcher: originalNotesFetcher,
    relatedDocumentsFetcher: originalRelatedDocumentsFetcher,
    sourceRegistry: sharedRegistry,
    allowNetwork: networkIsAllowed
)

actions.search = TorahInspectorSearchCapability(
    registry: sharedRegistry,
    ownerID: originalInspectorLifetimeID,
    allowNetwork: networkIsAllowed,
    corpus: TorahInspectorCorpusCapability(
        availability: originalValidatedCorpusAvailability,
        onOpenLibrary: originalLibraryNavigationIfAvailable
    ),
    theme: originalInspectorTheme,
    validate: validateOriginalInspectorOwner
)
```

The example names denote existing host callbacks and instances, not new SDK methods. `ownerID` is a stable UI lifetime key from the actual presentation/source/configuration. Keep it stable during ordinary body evaluation and change it for an actual replacement. It is not a minted logical document ID, conversation ID, consent grant or external session. The UI key also contains the registry's actual object identity and network policy. The source validator runs before and after asynchronous publications and is rechecked after the original callback in case it synchronously withdraws the owner.

`TorahInspectorCorpusCapability` accepts `@MainActor @Sendable () async throws -> TorahCorpusAvailability` and an optional `@MainActor @Sendable () -> Void` library action. Its status must come from the original runtime's actual preparation/validation. If preparation fails, throw or return its truthful unavailable status with no generation. A `.ready` DTO with no generation or a non-nil error is displayed as incompatible. The public availability initializer only makes the existing DTO constructible by an adapter; it does not grant a snapshot or change journal/lease behavior.

The library button exists only when an actual original host navigation callback is supplied. Do not provide a guessed URL or a substitute installer. App callsite adoption, native navigation and real installed-corpus evidence are separate from these package controls.

## Search behavior

The same original navigation stack opens each result through `.fullSource`; the outer Sheet selection and detents are not replaced. The new view uses the original theme and localized English/Hebrew strings. Results show the real provider, canonical reference and optional `editionDisplayName` supplied by the provider. Opaque `editionID` bytes are never parsed into a display label.

The provider menu uses actual registry descriptors. “All sources” uses the registry's original all-provider search. A text-only Otzaria descriptor resolves only to search descriptors with the same explicit `corpusID`, such as its original Zayit registration. Selecting an unavailable provider yields its typed failure and does not silently search another provider. Online providers are never invoked when the host passes `allowNetwork: false`.

The registry owns query execution, source validation, partial failures and opaque cursors. The presentation forwards returned cursors unchanged. Further pages visit only cursor-bearing providers; exhausted providers are not restarted. If a continued provider fails, its original input cursor remains available for an explicit retry while successful providers advance. Successful rows remain visible beside per-provider failures. The UI owns only cancellation and mounted/query/scope publication state. It cannot force an uncooperative engine to stop; late results are refused after retirement or replacement.

Search snippets are previews. Opening a hit creates `TorahInspectorSelection(source:)`; no preview string becomes a quote or source document.

## Exact reads, adjacent references and transfers

`TorahInspectorSelection.expectedSource` preserves an exact search result. Its identity includes the source's original UTF-8 provider, book, edition, profile, generation and address fields. Existing reference-only selections keep their previous IDs and default behavior. Bound selection IDs encode every identity field so different editions, generations or canonically equivalent but byte-distinct references do not share a navigation/cache entry.

`TorahInspectorRepository.document(for: selection)` routes a bound source through the same registry, with missing-segment fallback disabled. It never consults the legacy reference-only document cache and never falls back to the old fetcher if the registry or exact source is unavailable. Ordinary legacy requests retain their original path.

`TorahReadRequest.sourceContext` is a separate constraint for an **actual original returned** adjacent or segment reference. It does not invent a provider-specific range. The original provider chooses the same exact edition; the registry verifies the returned provider, stable book, edition, profile, specified generation and actual requested canonical reference. `expectedSource` still performs the stricter full-source equality check. For Sefaria, the original provider must use the agreed three-field `{language,title,family}` edition identity and its strict no-fallback version read. `actualLanguage` is not a new edition identity in this Kit.

After verification the registry attaches its actual source to `TorahTextDocument.resolvedSource`. The original reader retains that provenance in segment navigation and `TorahSourceTransfer.sourceContext`. Adjacent reads use the just-resolved generation rather than an earlier unspecified generation. Restoring a bound reader re-enters the original provider before displaying remembered rows; a snapshot from another edition/generation is refused. The original scroll state and legacy document cache remain in place.

A transfer's `canonicalRef` identifies the actual selected segment within its `sourceContext`. Both the raw original provider payload and the original version/license metadata remain intact. The optional field decodes as nil in older transfers. A transfer is data, not write authority: durable citation insertion still requires the host's original consent, current source/document validation and a real native write receipt. These controls do not close the separate atomic quote acceptance gate.

## Unavailable relationship and note capabilities

The original links/topics panels retain the typed provider error and its localized message. A missing capability has no Retry action and does not retain previous rows as current results. Temporary failures keep the original retry flow. Request/focus guards prevent a late failure from changing a replacement panel's state.

The repository's absent notes callback now throws the existing `TorahProviderError.capabilityUnavailable`; its provider-only convenience initializer inherits this default because `TorahInspectorProvider` has no notes capability. The original Notes panel shows a localized unavailable message without a misleading Retry button. An injected real notes provider can still return an empty list, which displays the original “No notes” state. Read capability is never inferred from the presence of add/edit actions. Hosts with their own explicit empty default must adopt the same unavailable contract; this package cannot infer whether an injected callback is genuine. The existing related-document `.unavailable` snapshot and its explicit coverage UI remain unchanged.

## Focused source controls

Nine new methods are authored and **NOT_RUN by this agent**. Root owns one exact-source native qualification; no existing cohort is re-run by this lane.

| Source | Method | Changed behavior covered |
| --- | --- | --- |
| Core / `TorahInspectorExactSourceTests` | `searchSelectionAndActualTransferKeepEditionBytesAndLegacyDecode` | Exact edition/UTF-8 identity, actual read text rather than snippet, original registry citation, transfer round trip and legacy decode. |
| Core | `strictRepositoryRefusesUnversionedCacheAndMissingBridge` | Refuses wrong book/edition/profile/generation despite a cached legacy reference; bound relationships use the registry and an absent bridge refuses fallback. |
| Core | `adjacentOriginalReferenceKeepsResolvedEditionAndGeneration` | Resolves an unspecified generation once, passes the original adjacent reference and rejects an edition/book/profile/generation/address mismatch. |
| Core | `missingNotesCapabilityIsNotAnEmptyOriginalNotesResult` | Both absent-note constructors refuse a false empty success; an actual injected empty notes provider remains supported and related-document unavailability stays explicit. |
| UI / `TorahInspectorUnifiedSearchTests` | `allAndCorpusScopesUseRegistryAndPreserveOfflinePartialFailure` | Actual registry routing, explicit corpus mapping, offline denial with local results and no provider fallback. |
| UI | `continuedPageUsesOnlyOriginalNonexhaustedCursor` | Original cursor passthrough, exact query/limit and no exhausted-provider restart. |
| UI | `cancelledHeldSearchCannotReplaceCurrentResultsOrOpenAfterRetirement` | A real held callback ignores cancellation; the original registry and UI refuse its late publication and a retired row cannot navigate. |
| UI | `originalValidatorWithdrawalBlocksPublicationAndLibraryAction` | Synchronous original owner withdrawal after the provider response prevents publication and another host action. |
| UI | `statusAndReaderRestorationRequireRealGenerationWitnesses` | Missing generation does not become ready, absent management stays non-actionable and stale snapshot provenance is refused. |

These are constructed provider and presentation boundary controls using the production registry/repository/state. They are not a downloaded corpus benchmark, an original Zayit engine test, a live Sefaria test, a native app build, a signed entitlement check or physical iPad/VoiceOver/keyboard/RTL/dark-mode acceptance. The A03 journal/lease sources are unchanged by this search feature apart from a public DTO initializer. Final coherent package pins, native app integration and release remain with PRO-03.

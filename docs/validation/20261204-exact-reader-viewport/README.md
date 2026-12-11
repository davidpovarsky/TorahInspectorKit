# Bound reader viewport admission — 2026-12-04

## Result

The original reader session now refuses a remembered or preferred anchor when its exact reference is absent from bound mounted documents. A valid byte-exact anchor retains its saved position. Unbound legacy comparison and the existing edition/generation checks remain unchanged.

Only `Sources/TorahInspectorUI/TorahReaderSessionState.swift` changes: the bound preferred-segment fallback uses UTF8 equality, and `TorahReaderViewport.isLoaded` checks exact section/segment bytes when the document has a resolved source. Public source, segment, row and scroll identifiers, model APIs, the reader view, snapshots and provider registry are unchanged.

Base: `95734d261b2501fdf696e85cc20dbd440a47d301`, tree `36879ed8a7238168d28234df7dc7706974aa3ad8`. Isolated branch `pinkha/completion-exact-reader-viewport-20261204`; scoped task [1221156416430170](https://app.asana.com/0/1219604672449660/1221156416430170).

## Original caller and contract

`TorahSourceReaderView.loadPrevious` and `loadNext` use the original session's `viewportForPagination`. `restorePendingViewport` checks `viewport.isLoaded` before restoring. The preceding registry-bound source contract distinguishes exact UTF8 references; Swift String equivalence could therefore treat an absent exact section/segment as loaded or manufacture a fallback anchor for an equivalent sibling.

[contract-and-callers.json](contract-and-callers.json) retains original source hashes and actual caller excerpts. The new tests pass local fixture records through the actual provider registry and repository, including the original continuation read. They call the same session methods used by the reader; they do not replace the reader, registry or viewport state machine.

## Native paired evidence

The original Package.swift was unchanged. Only the new `BoundReaderViewportAdmissionTests` filter ran on Mac2, Xcode 27.0 build 27A266a, Apple Swift 6.4, macOS 27.0. The earlier exact-reference variant data is reused from the prior test file; none of that file's test methods ran.

| Phase | Actual result | Identity |
| --- | --- | --- |
| red-r1, job_c5294253f72e | Four methods / ten invocations; 16 issues; child 1 | Original session f142c053; all 495 input files unchanged |
| green-r1, job_d0eb3f98d2ac | Four methods / ten invocations PASS; child 0, terminal-summary validator 0 | Only session e0aebd58 changed; identical fixture and all 495 input files unchanged |

The original baseline returned the old anchor/position when an exact section or segment was absent, and returned a fallback for a missing exact preferred segment. Legacy and valid bound/edition-generation controls passed on the original source. The changed original UI module built in 2.55 seconds; Swift Testing reported 0.003 seconds for the focused suite.

| New method | Invocations | Covered behavior |
| --- | ---: | --- |
| boundPaginationDropsAnAnchorWhoseExactAddressIsAbsent | 4 | Two equivalent-but-byte-distinct reference forms, separately varying section or segment; reject old anchor and retain an exact valid preferred fallback |
| boundFallbackDoesNotInventAnEquivalentSegment | 2 | Missing exact preferred segment produces no replacement anchor |
| legacyViewportAndFallbackKeepExistingEquivalentMatching | 2 | Legacy stored and preferred fallback behavior remains compatible |
| exactBoundAnchorRetainsPositionAndOriginalEditionAdmission | 2 | Exact bound anchor keeps relative position; original missing-witness, changed-edition and changed-generation rejection remains |

The already accepted original fc4 method `exactReaderPaginationUsesMountedViewportAndRefusesStaleAnchor` is retained as prior evidence and was not replayed. Its source SHA256 remains `52b3af9760ebca794c94876fdb7786dc31645bf610d00cc1dab7f58d6a709b5b`. Earlier permission, cache, Notes/Related lifetime and exact segment suites were not executed again.

## Exact input and output identity

| Item | SHA256 |
| --- | --- |
| TorahReaderSessionState.swift before | f142c053c864f14ae43a90c81be03a96e923f603b775ecce6976c396f3f68f85 |
| TorahReaderSessionState.swift after | e0aebd588cbdb89620eab3f8cf23ebe7f7a20734bb56c8d3b3092367d5dd23d0 |
| Unchanged focused test | 61bf171c4f22f5018e6355e07d579364a0d5706f99e1975ad815b1d9a5c3e6ea |
| Baseline source manifest | 0f6e9d018db7824a1080dacaac5e3204c27d6a746de9f39b2d7884643b54c930 |
| Green source manifest | 987023a4a5927c536fff8e1ec8268403d302809d755e9bcea9fc6491423ce1f3 |
| Baseline raw log | ac9b79f30244cadaddb18a8cf8fb3e5d410c7bb08aa4412285097b1b4d44a744 |
| Green raw log | 90f083e3c4366ec6fdaf73762e22ca899bed20410c6674c0e5e6937665e07c0f |
| Unchanged TorahSourceReaderView.swift | a29ee2072317435feb3b09e1a1a94e6ffe5eeb584a7b2676951ea266304a0dd8 |

Literal logs, receipts and full before/after manifests are included. The 495-file input manifest describes the actual native source snapshot; later publication documentation and board metadata are not falsely counted as compiled inputs.

## Ownership and limits

Fresh 05:43 UTC checks read the exact file's Git status/history in original fc4 and a8 worktrees, live process ownership, current refs, original handoffs, Asana and Development Heartbeat. No competing session-file edit was found. T7, SDK/producer, corpus and Notebook reservations were retained. The new native source and existing private Kit scratch are isolated from other active jobs.

This proves original session helper admission, not actual mounted scrolling, ForEach identity, a rendered Unicode viewport, live provider/corpus behavior, whole-App or physical-device acceptance. No public/scroll IDs or original reader view were changed to claim those gates.

The single coherent producer intake remains [1221155239678734](https://app.asana.com/0/1219604672449660/1221155239678734), coupled with unchanged Anytype consumer `a6d0a26a54269dc7667a4b7f7d6b8c54c5138abd`. This verified successor advances that existing task only after publication/readback. Original SDK timeout/recovery, full consumer compilation and release remain with their owners; no competing producer or old suite rerun is requested.

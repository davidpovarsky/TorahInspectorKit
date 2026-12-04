# Original Notes panel callback lifetime — native qualification

## Product correction

The original Notes mutation callback can return after the Inspector has moved to another internal source. The host's document/outer-Inspector authorization does not retire that internal detail. Previously, `notesDidChange` both invalidated the repository and directly reloaded its captured old view. The Notes notification also queued a reload without retaining the mounted lifetime at dispatch.

The original `TorahSegmentDetailView` now captures its existing `TorahDocumentLoadLifetime` before scheduling a Notes notification reload and passes that exact ticket into load entry. It checks the ticket before dispatch and after the original repository await, including success, cancellation and error publication. The mutation callback and Retry retain the existing repository invalidation; its existing global notification refreshes the currently mounted Notes panel. An old callback does not reactivate its captured old detail.

Production scope is one file, Notes paths only: `Sources/TorahInspectorUI/TorahSegmentDetailView.swift`. There is no new engine, view, repository, authority source, public API or package dependency. Other tools/tabs, navigation actions, source identities and native host authorization remain unchanged.

Base: `6316c2ddd89c98a363508df3c1723c93f9bea25f`, tree `68d67200e459ca28a455671fb02ef78ae730e6ab`.
Branch: `pinkha/completion-note-view-lifetime-20261204`.
Owned implementation: Asana `1221155286716449`, under `1221170360846664`.

## Actual original native interaction

The new macOS tests mount the actual original `TorahSegmentDetailView` in `NSHostingView`, inside a nonactivating AppKit panel. The thin fixture changes only the public focus input and supplies generated Notes through the original `TorahInspectorRepository.notesFetcher` seam.

The current Swift Testing host did not expose SwiftUI's virtual accessibility children. The qualified route uses ordinary `NSWindow.sendEvent` mouse events within that test process, through the original scroll document's hit test. Every action verifies the actual original callback count, original note ID and selected canonical source. No system mouse events, global accessibility permission changes, alternate detail or App/simulator harness were used.

The original control passed before the product change. The separate old-focus case then failed against unchanged production: after opening the actual source-A note and presenting source B, returning the retained callback made the source-A read count become two instead of one. The current-source read count remained two. Held-provider success and failure variants reproduced the same old-source dispatch both while the current fetch was suspended and after it completed.

Final candidate: **3 methods / 4 case invocations PASS**, zero issues, Swift child exit 0 and terminal-summary validator exit 0. Current refresh remains two reads of the current source, and returning the retired callback leaves the old source at one read. Both held current-provider outcomes and the shared repository flight retain their original behavior.

## Retained execution record

| Phase | Result and exact scope |
| --- | --- |
| hosting-r1 | Fixture compile failure: Observation/lazy isolation and AppKit protocol spelling. Child 1. |
| hosting-r2–r5 | Original view mounted and fetched once; in-process AX/native-button route could not locate the original action. Child 1. These are host-route observations, not product regression failures. |
| hosting-r6–r7 | Alternative handler routes exited 0 without the terminal Swift Testing summary. **Not counted as PASS.** R7 also recorded zero dispatched actions. |
| hosting-r8 | Actual nonactivating-panel/window-event route: one ordinary original-note action test PASS, original production, child 0. |
| red-r1 | Previously unrun retired-focus case: one method fails with one old-source-read expectation, original production, child 1. |
| red-held | Final fixture's one method / two held-provider cases fail with four old-source-read expectations, original production, child 1. |
| green-r1 | Actual final original Core/UI build and three methods / four cases PASS, child 0, explicit terminal summary present. |

All eleven raw logs and literal result JSON files are retained under `logs/` and `receipts/`; the earlier fixture source snapshots are under `diagnostics/`. `evidence-index.json` binds their hashes, jobs and interpretation. The unsuccessful source-copy preflight rejected the older post-test project-board metadata before creating the new native directory; the exact known metadata difference was reconciled during incremental source preparation. No production source was replaced to evade that check.

The raw successful logs also retain the macOS NSXPC listener interruption message. It did not prevent the recorded test assertions or terminal qualification; it is not removed or treated as proof of full App health.

## Identity and native environment

- Original production SHA-256: `eb10a84fa2fdb4f29527e86b69427cb8af2045623d0fe140833ec03415cd7d3b`.
- Final production SHA-256: `761a7a7e356df4b9c00cde9db5ced8bf208bb694e7400123250a339bc68989dd`.
- Final test SHA-256: `b36ccb700e4fd46755b6621301649996e46dd22ea19898c48504d8a4bb6f7266`.
- Final native manifest SHA-256: `a43ddfedd9545f5de3d129fa7e1fb048c21fd29e55e3915126e14847ed07af5d`.
- Final raw log SHA-256: `ec275ce8d5730c4a4c52c851977288996d6c65051b8777efd6d1b47723846c5b`.
- Native host: Mac2 `b9c3396a-d75c-4700-870e-9cb7387c97ae`, macOS 27.0, Xcode 27.0 / 27A266a, Apple Swift 6.4.
- Original whole `Package.swift` and graph unchanged. Final UI rebuild: 10.91 seconds; tests: 2.035 seconds.
- All **429 native input file hashes** were unchanged through each recorded phase. `source-manifest.json` is the actual final frozen native inventory. Publication-only evidence and this project-board update are subsequently added to Git; they were not compiler inputs.
- Frozen final native source: `/Users/m1/builds/TorahInspectorKit-completion-note-view-lifetime-20261204/source`. Retain it read-only for the original producer's intake; use a distinct downstream scratch/cache.

The final scoped command is `swift test --package-path <original-source> --scratch-path <owned-scratch> --jobs 2 --filter NotesPanelHostTests` on the native macOS host. The retained `native-runner.py` records the actual command, source inventory, child exit and required terminal summary. A complete original native Core/UI package is used; no sliced substitute package is admitted.

## Acceptance boundary and original producer intake

This qualifies the original mounted Notes row action, internal focus replacement, request admission and held-provider completion at component scope. The fetcher uses generated data through the original callback seam; it is not a real Anytype create/unlink transaction, external corpus access, physical device, visual/RTL/accessibility audit, full App or release qualification.

The inherited per-note permission proof (five methods / seven cases) and original Notes repository lifetime proof (five methods / twelve cases) were reused without replay. Their original receipts and limitations remain intact, including the earlier permission wrapper bookkeeping limitation.

Use the **single** coherent producer adoption task `1221155239678734` for the final published Kit successor and the unchanged original consumer cohort `a6d0a26a54269dc7667a4b7f7d6b8c54c5138abd` (actual projection source `354d66492c4c5503e3f2c92cc579b23630bc04ab`). The original SDK owner retains artifact generation, pin/default changes and dependent native App acceptance. No duplicate producer or build is requested by this leaf.

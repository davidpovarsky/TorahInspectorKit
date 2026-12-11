# Original reader adjacent-page failure recovery

## Result and scope

The original `TorahSourceReaderView` now presents a localized directional failure and an actual Retry action while keeping its already loaded source. Retry captures the current view lifetime before queueing work and re-enters the existing previous/next provider continuation. Provider-thrown `CancellationError` remains excluded from failure presentation.

The final native gate passed **2 methods / 4 parameter cases** on 2026-12-04 at **08:57:05 UTC**. The original Registry → Repository → Reader/Session → actual SwiftUI/AppKit view route was used. Both mouse actions caused exactly a third request to the same failed adjacent address; both source sections and edition survived. Previous-page retry also retained the exact pre-retry source segment. Cancellation cases retained the current source and exposed zero rendered retry targets. Actual before/after/cancellation PNGs and native hierarchy dumps are retained.

This leaf changes **one production file** and the existing focused native host test file. Base: `4414b6860c343cf9858a7b700de82dbabeb93f6f`; isolated branch: `pinkha/completion-reader-page-retry-20261204`. Asana execution child: [1221159724416035](https://app.asana.com/0/1219604672449660/1221159724416035).

Final source SHA-256: `bf3dfd99e9637edb06962d0a2d47d32e7908585dce7b05846091ace552866ddf` (blob `83ed95a92e7b49edbefb97c18922bcfaa84285f6`).
Final test SHA-256: `60cf405ba295a02577921a723cde1ef7dfdb0e68e621c0980293d891f24653d4`.

## Why the change is needed

The original nonempty reader swallowed a current adjacent-page failure after resetting its scroll state. Its initial-error Retry was only available when no sections were loaded. A failed adjacent read could therefore leave retained text without an explicit failure/recovery action.

The new retry uses the original directional loaders, source continuation, edition/generation validation, bounded section window and request lifetime. It does not restart the initial load, clear the existing source, introduce a provider, or create authority from the UI.

A real native intermediate run found an additional interaction within the new status UI: the previous-error row inflated the stored current segment's relative position. Removing that row during Retry could restore a five-pixel sliver of the prior section and save that boundary segment. Four subsequent native frame/session samples reproduced this stable result.

The final correction measures only the new failure row. At explicit previous Retry it derives an anchor from the already validated current session and subtracts the disappearing status height plus the unchanged stack spacing. A private per-failure UUID fences measurement callbacks and forces fresh measurement for a repeated same-message failure. Missing measurement retains that exact source row at the top; it does not invent a zero-height measurement or reuse an earlier failure's dimensions. This fallback is source-reviewed, not separately forced through the native fixture.

Automatic pagination keeps the existing default session-anchor path. The original `recordViewport`, `restorePendingViewport`, Session helpers and scroll state machine are unchanged. Public source/row/viewport identities, provider authority, navigation and all unrelated tabs are unchanged.

## Literal execution history

All phases used the original complete Package.swift graph, the lane's existing private SwiftPM cache, jobs2, and only the new failure-recovery methods. No accepted A–J method or original fc4 pagination method was selected.

| Phase | Frozen source / fixture | Actual result | Interpretation |
| --- | --- | --- | --- |
| R1 | Original882d / fixture0285 | Compilation failed before cases | New NSButton locator/type-check admission failure; not a product failure. |
| R2 | Original882d / fixture9c2c | Partial execution, 3 issues | Previous failure observed; next fixture incorrectly requested a nonexistent preferred segment. Retained in full. |
| R3 | Original882d / fixturec7da | 2 methods / 4 cases, 2 locator issues | Explicit full-section initializer corrected fixture admission. NSButton-only absence still had a host limitation; source inspection and later R6 establish original missing action. |
| R4 | Initial candidate6cb / unchangedc7da | 2 methods / 4 cases, 2 locator issues | Product compiled, but SwiftUI Retry was not an NSButton child. Cancellation PASS covered content/read counts only; its old absence observer was vacuous. |
| R5 | Candidate6cb / diagnostic71de | 1 method / 2 cases, 2 old locator issues | Actual PNGs show Retry; native hierarchy identifies the visible compact action view. This is diagnostic evidence, not recovery PASS. |
| R6 | Original882d / actionc6e9 | 1 method / 2 cases, 2 missing-action issues | Corrected original native target/event route has no action on the original source. |
| R7 | Candidate6cb / unchangedc6e9 | 1 method / 2 cases, 1 issue | Both real clicks reached the exact third adjacent request. Next succeeded; previous saved a prior boundary segment. No overall recovery PASS. |
| R8 | Candidate6cb / diagnostic6e03 | Previous-only case, 1 issue | Four later native samples confirmed stable Page1:100 at offset5256, not a premature session observation. |
| R9 | Finalbf3d / fixture60cf | **2 methods / 4 cases PASS** | Exact previous segment retained; next recovery succeeds; corrected rendered-action observer qualifies both provider-thrown cancellation cases. |

Untested source candidates0107 and3ca3 are retained separately as review iterations. Neither has a native execution claim. The proposed outer-stack status layout was never applied; the final correction keeps the demonstrated inline layout.

R9 command, child exit, required terminal summary and source freeze are in `native/page-failure-measured-candidate-r9-result.json`; the complete raw output is the neighboring `.log`.
Receipt SHA-256: `11c2c31623e99defc8355197dfcdd2d33e949842f3d3f1122027c91b77d8291e`.
Raw log SHA-256: `58832e3e85ea474c33f897b7b9a11ec0fd6142b96585ec4c6e960e821ac56ef6`.
Child/validator exit0; required summary present; all **611** frozen files unchanged.

Final observed previous content height10506, offset5336, current sectionPage2 and exact original segment retained. Next content height4932, offset0, current sectionPage1 retained. These values qualify the observed component; they do not establish pixel-identical scroll coordinates.

## Actual native control route

The host mounts the original reader in an ordinary navigation container and 680×760 English `NSHostingView`/nonactivating `NSPanel`. It uses the original provider registry, repository, session, scroll geometry and source rows.

SwiftUI exposes the current compact action as an NSView, not NSButton. Retained R5 images and hierarchy bind the only visible compact leading native target to the displayed Retry: previous rect(16,39,57,24), next rect(16,126,57,24). The test selects observed native bounds without private class names, converts the target center through actual hit testing to the owned window, and sends ordinary mouse down/up events. The same established route exists in `NotesPanelHostTests.swift`. No private retry function, replacement renderer, global input, accessibility permission or UI setting is used.

An initial-load shortcut cannot satisfy the combined retained section, exact third adjacent address, edition and previous exact-segment assertions. The corrected cancellation observer uses this positively demonstrated rendered-action selector. R4's old NSButton-only UI-absence inference is explicitly withdrawn.

## Source and evidence binding

`native/native-terminal-qualification.json` compares the final original source tree to its retained manifest. The 55 package inputs consist of **53 Swift files (including Package.swift) and 2 original localization resources**. Every one of the 611 frozen input files matched after execution; the current publication's source/test bytes match the final native inputs.

`source-invariants.json` records the unchanged ordinary reader tail, accepted test prefix, other package inputs and original helper hashes. `native/native-evidence-manifest.json` hashes the closed native receipts, raw logs, scripts, fixtures and actual images. The original source archive is retained privately; replay uses the exact public base plus the retained changed-source/test snapshots.

No build/test was repeated merely to obtain a wrapper receipt. R4's cancellation observer was rerun only after the concrete false-negative observer was established; R9 also exercised the corrected failing recovery path.

## Ownership and intake

Fresh actual source ownership was verified through Asana, Heartbeat, twelve GCP exact-file worktrees/processes, the original native publisher's completed turn and unchanged original Mac source/process/open-handle evidence. The missing old checkout was never treated as a release signal and was not recreated. Current exact-path/HB sweep08:49 found only this lane's source/test dirty and no competing GCP process. Native dispatch used the lane's own cache; unrelated Hanlin work was preserved.

Parent's blocked operation, shared integration/PDF, original App/editor, T7/UI2, corpus, SDK/CSQLite/Journal producers and default dependency pins remain outside this leaf.

The existing single coherent producer intake task is [1221155239678734](https://app.asana.com/0/1219604672449660/1221155239678734). Only after this successor's public tree/ref is verified should it replace Kit4414 in that task, with unchanged consumer `a6d0a26a54269dc7667a4b7f7d6b8c54c5138abd`. No producer, App build or pin change is dispatched here.

## Acceptance limits

- Original macOS component acceptance: Xcode27.0 / Swift6.4 / macOS27.0, fixed English host, controlled original registry provider.
- Provider-thrown CancellationError classification is covered; cancellation of an actual in-flight Task is not asserted by these cases.
- The normal measured Retry route retains the exact source row. Missing-measurement fallback is source-reviewed, not separately forced natively.
- No full Anytype App, iPad mounted UI, live corpus/network, signing, TestFlight or producer-generation acceptance is claimed.
- No pixel-identical scrolling or general cross-OS accessibility locator contract is claimed.

Independent source, control-route/pixel, final assertion-delta and literal receipt reviews are retained in `peer-reviews.md`. Earlier failed phases remain failed.

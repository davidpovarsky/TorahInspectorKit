# Project Board

This is a living working-memory document for this repository.
It is intentionally lightweight. Humans and coding agents should update it when useful discoveries, ideas, plans, optimizations, problems, or follow-up work arise during normal development.
Do not turn this into a duplicate issue tracker or a dump of temporary thoughts.

## Inbox

Quick captures that still need classification.

## Ideas & Opportunities

Potential improvements, features, optimizations, or architectural ideas.

## Discoveries & Tips

- A mounted AI surface can retain its old repository even while the source focus and host capability ID remain the same. Observe the original repository instance identity and use the existing activation/retirement path. Two real macOS SwiftUI methods reproduced the replacement failure (ten assertions) while the redraw control passed, then both passed on the one-line correction. See `docs/validation/20261210-ai-repository-lifetime` for unchanged-input red/green receipts and encrypted archive readback; coherent producer adoption and iPad/full-App acceptance remain separate.

- A registry-bound reader viewport must contain its exact section and segment bytes before pagination/restoration admission. Original session helpers could preserve an absent anchor or invent a fallback for an equivalent sibling; four new native methods/ten cases changed from 16 issues to PASS using the same fixture. Unbound comparison, saved relative position, edition/generation checks and all public/scroll identifiers are preserved. Existing fc4 and prior suites were not replayed. See `docs/validation/20261204-exact-reader-viewport`; actual mounted scrolling and ForEach identity acceptance remain separate.

- Bound source selection must retain the registry's exact reference bytes through original segment resolution and row preference. Swift String equivalence can select a different admitted segment and pass its wrong text into the existing transfer. Two original helpers now distinguish bound UTF8 equality from legacy comparison; four native methods/nine cases changed from24issues toPASS. The initially proposed expanded-source helper was excluded after its real caller proved legacy-only. See `docs/validation/20261204-exact-source-matching` for literal paired evidence, scope correction and unchanged Detail identity. Original producer/full App acceptance remains open.

- The original related-documents callback can return after internal focus navigation. Unlike Notes, its repository intentionally has no ordinary mutation notification. Capture the mounted lifetime before scheduling, retain invalidation of the original selection, and reload only an admitted current detail. Actual native Add note/row/Retry controls reproduced an unnecessary retired-source read, then passed four focused methods/five cases with the existing lifetime guard. See `docs/validation/20261204-related-view-lifetime` for unchanged-input red/green evidence and retained fixture failure; full App and original producer adoption remain open.

- A host Note mutation can return after internal Inspector navigation, even while the outer document authorization remains current. Notes reloads now retain the original mounted lifetime before scheduling and at every publication boundary; old callbacks still invalidate the repository and let the existing notification refresh the current focus. Actual original NSHostingView/AppKit row interaction reproduced old-source dispatch on the prior code, then passed three native methods/four cases after the correction. Prior host-route failures and full source/exit/terminal-summary receipts are retained in `docs/validation/20261204-notes-view-lifetime`; full App and coherent original producer adoption remain separate.

- Cancelling a Notes fetch does not by itself retire an uncooperative host completion. The original repository now validates a flight generation for every waiter before return/cache/cleanup and preserves newer in-flight refreshes. Deterministic original-package regression changed from five methods / twelve cases with 23 issues to the same tests passing; prior permission checks were not replayed. See `docs/validation/20261204-notes-refresh` for literal red/green evidence and the single coherent producer intake.

- Notes destructive actions require a per-row host capability as well as the global callback. `TorahInspectorNote.canDelete` is checked by the original menu and its callable dispatch; the host still validates current write authority. Legacy initializer behavior stays compatible, so consumers must propagate their original row permission to gain read-only behavior. Five native test methods / seven cases passed in the actual original Core/UI build; the post-test wrapper bookkeeping failure is recorded separately. See `docs/validation/20261204-note-permissions` for source, consumer and coherent producer adoption requirements.

- Search hits must retain exact source/edition identity through the original Sheet reader. The shared-registry search capability and selection-aware repository reads avoid legacy reference-only cache aliases; adjacent references use an explicit original source context. Missing notes capability is distinct from a genuine empty result. See `docs/INSPECTOR_UNIFIED_SEARCH.md`. App adoption and physical accessibility/corpus acceptance remain separate from the nine new source controls.

- Optional AI is composed through the original Inspector host actions, with a source-lifetime context and no Hanlin dependency. Use extensible TorahStudyToolID bindings; legacy enum bindings cannot represent the new tool. See docs/INSPECTOR_AI_HOSTING.md. Live model, native interaction and physical-device acceptance remain separate from the focused lifecycle tests.

- Reader document requests need an explicit mounted-owner lifetime in addition to provider cancellation. The November 27 G04 correction captures Retry/pagination ownership before scheduling, rejects late success and error at each publication boundary, invalidates expanded/snippet ownership on disappearance, and preserves the reader session/viewport state. Six new helper methods/nine cases are recorded separately from full SwiftUI/App/visual acceptance. See `docs/validation/20261127-reader-document-lifetime`.

- The native peek and configured reader/detail toolbars must expose Search and Close independently. A host with search capability still needs an explicit dismissal action; neither scrolling content nor the system grabber proved dismissal in the original Pinkha iPadOS 27 Archive acceptance. The shared close callbacks and host selection binding are unchanged. The 2026-11-25 candidate keeps both controls; actual host acceptance remains pending.

- Inspector outer material and redundant headings belong to the package, rather than the host's FloatingPanel. Opt-in `TorahInspectorPresentationOptions` keeps the same content/actions and default presentation for other hosts while allowing a host to trim that chrome. See `docs/FAITHFUL_HOST_CHROME.md`; visual acceptance is still required.

- Related-document access loss is distinct from a transient refresh error: exact typed current denial or owner retirement clears all related caches and mounted previous rows for that repository, while ordinary offline/provider errors retain their warning and prior rows. Generation checks fence late failures before they can affect a new owner. The 2026-11-21 focused selection is 15 methods / 17 cases; Windows compiled the component/test sources but execution remains pending at this checkpoint. See docs/validation/20261121-related-read-authority.

- Source reader rows and their existing Insert actions expose the canonical segment identity through accessibility identifiers. Real UI acceptance can target the same source independently of language and rendered text length; insertion and drag handlers are unchanged. Apple quote/drop acceptance is still pending.

- T5 coverage distinguishes indexed document-only results from indexed document-and-block targets. Both are incomplete until the host proves current-Space index freshness; a stored native row version cannot establish the running engine's capability. Exact block IDs and read-only quote actions survive repository refresh, and runtime fallback must replace expanded cached results. Implemented for the November wave on the isolated T5 UI branch; Apple UI acceptance remains separate.

Useful technical discoveries, undocumented behavior, shortcuts, implementation tricks, platform behavior, or reusable knowledge discovered while working.

## Experiments / Investigations

Things worth testing or researching before deciding whether to implement them.

## Open Questions

Important unresolved questions or uncertainties.

## Planned / Todo

Concrete work that is worth doing but is not part of the current task.

Use Markdown checkboxes where useful:

- [ ] Example item

## Done

Completed items that are still useful to retain because they document an important decision, discovery, or implementation.

Example:

- [x] Example improvement
  - Implemented: YYYY-MM-DD
  - Commit/PR: ...
  - Notes: ...

## Archive

Older completed/superseded items that still have historical value.


## 2026-12-04 — Original mounted reader restoration baseline (test only)

- PINKHA-COMPLETION-PRO / torah_integration, Asana1221156949056505; isolated branch pinkha/completion-reader-identity-baseline-20261204, base10cd5ed0.
- Actual original native reader100rows: R1 ordinary and equivalent-Latin initial late-row restoration both FAIL; R2 native scroll recordsrow72, reopen revalidates source then returnsrow1. Two new methods/three invocations executed, zero PASS claims; all506 inputs stable.
- No production source change, public identity change, producer/adoption pin move or old-suite replay. Originalfc4 missing-checkout custody is unresolved; no release inferred.
- Literal failures, exact manifests, native route, failed-guard history and an un-applied review candidate: [baseline evidence](docs/validation/20261204-reader-identity-baseline/README.md). Full App/device gates stay open.


## 2026-12-04 - Original reader pending viewport restoration

Task1221157481757458: the original recordViewport now leaves a pending restoration intact. Actual original NSHostingView/native scroll save/reopen passes1method1case (row72 retained; provider revalidated), with all532inputs stable. The directly affected requested-row method has ordinary casePASS and canonical-equivalent caseFAIL; the latter is now an observed separate bound row-identity defect. No complete reader/App/iPad acceptance or producer pin transition is claimed. Original private/public row IDs are unchanged. Direct original CODEX02 terminal handoff and retained Mac1 source resolved custody before this isolated edit. Literal baseline, current green/failure receipts and preparation diagnostics: docs/validation/20261204-reader-pending-restore/README.md. Existing producer adoption remains10cd5ed0+a6d0a26a pending separate source review.


## 2026-12-04 - Exact bound row identity in the original reader

Task1221157794893570: the actual mounted canonical-equivalent wrong-target failure on ec9 (offset131 instead of late row81) is corrected with a private bound UTF8 segment key shared by original ForEach, row ID, geometry preference and scroll target. Original public identifiers, source/request/edition guards, pagination and unbound String semantics are unchanged. Real original hosted3methods4cases PASS with548stableinputs; new unbound normalization control passed before and after, original save/reopen remains row72. Independent source and literal receipt review CLEAR, no rerun. FullApp/iPad/corpus/SDK acceptance remains separate; no producer or pin changes. Proof: docs/validation/20261204-reader-byte-identity/README.md. Reuse earlier25methods47cases; final distinct scoped Kit set is28methods51cases, not29methods by double-counting the earlier ordinary guard method.


## 2026-12-04 - Bound adjacent sections in the original mounted reader

Task1221158166982378: exact provider continuation could read a distinct bound adjacent section then lose it to normalized duplicate checks and outer SwiftUI section identity. Actual next and previous native controls first failed4issues each; admission-only correction still failed5issues with wrong mounted content/viewport. Two original duplicate guards plus one private bound-byte/legacy section key now pass2newmethods6cases, preserving public IDs, original row keys and source/scroll algorithms. Real next [1,100] rows/5144pt and previous [100,100]/10464pt with current NFD viewport restored at5316 are verified; legacy unbound aliases retain1read. Independent source+literal native review CLEAR;570inputs stable. Existing accepted suites reused, total distinct current component set30methods57cases. Full App/iPad/corpus/SDK and release remain separate. Literal phases, fixture version distinction and custody: docs/validation/20261204-reader-section-identity/README.md.

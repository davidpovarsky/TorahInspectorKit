# Original mounted reader restoration baseline — 2026-12-04

## Actual result

The original macOS reader mounts, calls its original provider registry, and records a viewport after actual native scrolling. Reopening that original reader with its own recorded session returns to the top instead of the recorded row. This is a **failed component acceptance case**, not a completed correction.

No production source was changed. The distinct UTF-8 identity hypothesis is not established: the initial ordinary-address control fails as well.

| Executed phase | New methods / invocations | Native observation | Terminal result |
| --- | --- | --- | --- |
| baseline-r1 | 1 / 2 | Ordinary and canonically equivalent Latin addresses both requested row81; both stayed at offset0, content5243, viewport760; registry read1 and original session row1 | Build22.32s succeeded; test2.359s; child1 / validator1; 2 issues |
| route-r2 | 1 / 1 | Actual NSClipView scrolled to3774.96; original reader saved row72. Reopened original reader revalidated provider (read2), then returned to0 and replaced session with row1 | Build3.67s succeeded; test2.324s; child1 / validator1; 1 issue |

The second method was selected by its unique method name. It did not rerun the first method or any earlier accepted suite. Existing A–F evidence remains reused:25 methods /47 invocations from separate component cohorts, with their original limitations and wrapper outcomes.

## Exact source and native route

- Base: TorahInspectorKit `10cd5ed06d316b7e45935cbfd7bf2044947c24d5`, tree `b65b4d73a89794a883cd7f64710a499e4c469689`.
- Original production file: `Sources/TorahInspectorUI/TorahSourceReaderView.swift`, SHA-256 `a29ee2072317435feb3b09e1a1a94e6ffe5eeb584a7b2676951ea266304a0dd8`.
- The only new executable fixture: `Tests/TorahInspectorUITests/BoundReaderIdentityHostTests.swift`.
- Each run used the entire original Package.swift graph and two Swift workers, filtered to the specified new method(s). All506 input hashes stayed unchanged during each run.
- R1 fixture: `6ce52baea99d8f17ec6ad271914a5beadefc73f11f1a94e35e5923afd404a81d`.
- R2 fixture: `726309d8ac5706fdb2baad53a46df4e3d7f96098bae4baeddb8e57c94272c581`.
- R1 manifest: `55a8b6267d9ca9e80aa3a2f714864a534b79619d1891299ddb209f52dfbff2c7`.
- R2 manifest: `ff07e09aeafac435928242fe153df80e05f1e4c1c9918e9e7f30de90c9a68399`.
- Mac2 host: `b9c3396a-d75c-4700-870e-9cb7387c97ae`; Xcode27.0 (27A266a), Swift6.4, macOS27.0.

The fixture supplies disposable provider data to the original registry/repository, then mounts the actual `TorahSourceReaderView` in a normal `NavigationStack`, NSHostingView and nonactivating NSPanel. The100 rows, geometry preferences, request lifetime, session storage and scroll restoration are production code. R2 uses the actual NSScrollView/NSClipView and observes the original session capture; it does not substitute another reader, ForEach or scroll model.

No system activation, global accessibility setting, App, simulator, original SDK producer, corpus, signing or release operation was performed. The native component result does not qualify physical touch, keyboard, iPad or full App behavior.

## Source custody and proposed follow-up

Task: https://app.asana.com/0/0/1221156949056505
Owner: PINKHA-COMPLETION-PRO / torah_integration, run `chat-94700f7a2bfc49c6925dd6128440ad92`.
Isolated test-only branch: `pinkha/completion-reader-identity-baseline-20261204`.

The original fc4 linked checkout existed clean at05:43 UTC but was absent at06:08. The original a8 checkout's Git worktree registry still retains that fc4 path as prunable; its ref/index/HEAD remain unchanged. No relocation/archive receipt was found in the observed registered locations. This is **not inferred release**. The old path was not recreated, and no production file lease was claimed. Parent authorized only this test-only baseline on the already owned frozen10cd snapshot.

A review-only proposal adds `pendingViewport == nil` to the existing `recordViewport` admission guard. The original method currently clears pending restoration during geometry publication while `restorePendingViewport` yields. The proposal is not applied or tested, and this explanation is a hypothesis until a separately authorized source correction and paired native run establish it. Public identities, source validation, edition/generation fences and all producer pins are unchanged.

The single producer adoption task remains the previously verified10cd + consumer a6d pair. This failed baseline does not change that pair or close any App gate.

## Preserved evidence and operational history

Literal native stdout/stderr is retained with terminal child and validator codes, exact source manifests, runner scripts, both fixture revisions, and ownership/capacity receipts.

- R1 native job `job_ffe2b56ce619`,06:16:17–06:16:45UTC; raw SHA-256 `d586610ed47e560f9fadffa8821a3e0cc10a5adf94f8d1b41628ea1173861885`.
- R2 native job `job_6e0feefab556`,06:19:59–06:20:11UTC; raw SHA-256 `f2fd057cf062e3facaff619cffc31d8f46b79a05b40b4eaa9ca36e6c2dea55b9`.
- Two initial staging guards matched their own large command payload instead of a compiler. Both aborted before directory creation or compiler launch; executable-based process inspection corrected that preflight after actual state reconciliation.
- A GCP tool error during an evidence-only write was reconciled as no files written. A later authorized exec copied and rehashed the exact native logs and receipts successfully.
- Native handback06:22:59UTC verified506 unchanged files, no own native process, removed only this task's temporary active marker, and measured107775627264 free bytes. Source and evidence remain available.

The missing original checkout and the native restoration failure remain open. No failed, incomplete or unrun check is counted as PASS.

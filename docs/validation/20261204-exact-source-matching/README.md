# Exact bound source segment matching — 2026-12-04

## Outcome and scope

Two existing consumers now preserve the exact reference admitted by the original source registry. `TorahInspectorSelection.prefers` uses the existing Core byte comparator when the selection has an expected source or source context. `TorahInspectorSegmentResolver` uses UTF8 byte equality when the original document carries a resolved source. Unbound legacy comparison remains unchanged.

Production changes are limited to `Sources/TorahInspectorCore/Models.swift` and `Sources/TorahInspectorUI/TorahInspectorView.swift`: eleven added lines and two removed lines. The original identifiers, normalization, registry, providers, edition metadata, source transfer API, package graph and Detail view are unchanged.

Base: `172990b9eaea3760cbbe9fd0fa4e77efa85ebb4d`, tree `06123e60edc72ed31d066d2c0f084400eb9f5702`. Isolated branch: `pinkha/completion-exact-source-matching-20261204`. Scoped execution task: [1221156146452720](https://app.asana.com/0/1219604672449660/1221156146452720).

## Original contract and consumer path

The original `TorahSourceReference` equality and `TorahProviderRegistry.read` validate byte identity. Registry segment uniqueness is checked using `Data(canonicalRef.utf8)`; two canonically equivalent String values with different bytes are therefore distinct admitted references. The registry binds the returned document with `resolvingSource`.

The original linked-source and relationships entries load `repository.document(for: selection)` and then call the existing segment resolver. Original source-reader highlighting calls `selection.prefers(segment)`. Before this change their String equality could select or highlight an equivalent sibling even after strict source admission. The original transfer constructor then faithfully copied that incorrectly selected segment's text and reference.

See [contract-and-callers.json](contract-and-callers.json) for the unchanged source hashes, exact caller locations and excerpts. Tests use the actual registry, original repository, both existing helpers, original transfer constructor/JSON codec and original citation implementation. Fixture registration supplies a local text capability; it is not a replacement provider or engine.

## Native results

Full original Package.swift remained unchanged and compiled on the existing Mac2 Apple toolchain: Xcode27.0 build27A266a, AppleSwift6.4, macOS27.0. Only `ExactSourceSegmentMatchingTests` ran. The established private Kit scratch was reused; no producer, simulator, whole-App build or previously accepted Notes/Related suite was started.

| Phase | Actual result | Source/test qualification |
| --- | --- | --- |
| red-r1, job_6f84647d164a | Four methods / nine invocations, 30 issues; Swift child1 | Initial candidate included SourceTextResolver assertions; all480 inputs unchanged |
| red-r2, job_8328f4f1c2ed | Four methods / nine invocations, 24 issues; Swift child1 | Final scoped fixture; original production; all480 inputs unchanged |
| green-r1, job_2cae4cd8f07f | Four methods / nine invocations PASS; child0, terminal-summary validator0 | Identical red-r2 fixture; only the two production helpers changed; all480 inputs unchanged |

The final native build took3.73seconds; Swift Testing reported0.001seconds for the focused suite. The wrapper's measured phase duration is retained separately in its receipt.

| Final method | Invocations | What it demonstrates |
| --- | ---: | --- |
| boundRegistryReadSelectsTheExactSegment | 4 | Latin composed/decomposed and Hebrew reordered-mark references, each through expectedSource and sourceContext; correct exact segment, highlight and original transfer text/reference/provenance |
| boundSectionDoesNotSubstituteAnEquivalentReference | 2 | A bound preference with no byte-exact segment returns no substitute and does not highlight a sibling |
| legacyUnboundReadKeepsExistingEquivalentReferenceMatching | 2 | Existing legacy reference comparison is preserved |
| ordinaryBoundReferenceRemainsAvailable | 1 | Ordinary bound selection remains available |

The original red-r2 failures were concrete wrong selected text/reference, incorrect original transfer text/reference and sibling preference matches. Legacy and ASCII controls passed before the fix. Exact source citation was already correct and stayed correct.

## Retained scope correction

Initial investigation proposed a third helper in `TorahSegmentDetailView`. Reading its actual caller showed that current `loadFullSource` calls legacy `repository.document(reference, providerID)`, without a bound selection. No strict current product path was established there.

That production change was excluded before editing. Six assertion statements concerning SourceTextResolver were removed from the final fixture; they caused six of the first baseline's30issue instances. The paired final fixture then independently reproduced the remaining24issues. The initial source fixture, manifest and complete30issue log are retained under `diagnostics` and `logs`; no failure was relabeled. Detail remains byte-identical to the base, SHA256 `3c832fbfc89ede4bd4b3fa345bb9a0d39b122a086d7414cbb52881e441e1c8a6`.

## Exact final input identity

| Input | SHA256 |
| --- | --- |
| Models.swift | 540830fcf873b5d5bf283587225c686cd17bd2d9d2fc01d4622d0aab1465a856 |
| TorahInspectorView.swift | a03e8ab2a89ff210378fe64b47aa7d118524e777ea9dc8f16558a3b52d7bcaca |
| ExactSourceSegmentMatchingTests.swift | 1cde1e6de70a0dcb006c33eb55586238596d5ceb63f204d998a2b9d87c425519 |
| Green source manifest | 53dd6e243ad77ede175b2ae945016150c15a42337e42854cdcadb4cef2db4651 |
| Green raw native log | 2430898eef39c11c43919280f013db4c20fc2deb35686d11f816dabdd7563e3f |

All original logs are literal bytes. Receipts preserve child exit, summary check, exact command, before/after source hashes, host and toolchain. The manifest describes the480 files present during execution; publication documentation is added afterward.

## Ownership, adoption and remaining gates

Before reservation, exact target-file status was checked in the original fc4 reader-viewport and a8 search worktrees, their live process ownership, current Git refs, Asana tasks and Development Heartbeat. The original FINAL03 T7/UI2, SDK/producer, corpus and Notebook ownership remained reserved. Only this isolated branch changed.

The single original producer intake remains [1221155239678734](https://app.asana.com/0/1219604672449660/1221155239678734), with root consumer successor `a6d0a26a54269dc7667a4b7f7d6b8c54c5138abd` unchanged. It advances to this verified Kit successor after publication; no second producer request or default pin change is made.

This is native component and original-call-site qualification. It does not claim live Sefaria/Otzaria reads, real corpus coverage, rendered Unicode row behavior, full App, physical-device or T7 acceptance. The independent authoring lane owns two-real-edition sourceContext/license evidence. Original coherent producer adoption and full App/release gates remain open.

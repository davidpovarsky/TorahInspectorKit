# PRO-02 native Kit evidence — 2 December 2026

## Qualified source

Published implementation: `968893c1eb902b7a78e227cb6df9aa26980f96f2`.
Google executed candidate: `88add2d51614cb444f1a96e0714f4676a07f93c5`.
Both have the exact Git tree `649b42380c5f6b8eca50281c8267f09aa911f33a`.
The connected GitHub Git Data API published the exact tree; host shell push had no credentials. The remote branch was fetched back to Google with an explicit ref map and verified. Original local commits remain retained. This evidence commit changes documentation only.

## Actual native execution

Apple Swift 6.4 / Xcode 27.0, arm64 macOS. One focused SwiftPM run completed at 2026-12-02T02:08:31.755537Z, exit 0, 46.8705 seconds including compilation. All 44 source input files remained unchanged.

| Cohort | New methods | Result |
| --- | ---: | --- |
| Corpus manifest / provider registry | 22 | PASS |
| Original-name shared file leases | 8 | PASS |
| Optional original-Sheet AI context | 10 | PASS |
| Total | 40 | PASS |

The raw Swift Testing and XCTest outputs are both retained. XCTest's UI target reports zero XCTest methods because its ten selected methods use Swift Testing; those ten actual results follow in the same log. No unchanged accepted cohort was replayed. Existing warnings in unchanged legacy toolbar tests are retained.

The file-lease cohort uses actual temporary files and an independent Python OS process to verify shared/exclusive flock behavior. It checks multiple readers, every original mutation-lock name, timeout/cancellation cleanup, missing corpus, lock replacement and ancestor/symlink replacement. These are component fixtures, not a real installed Torah corpus.

The initial `mac-storage build` invocation failed before test/compiler dispatch: that installed wrapper accepts xcodebuild arguments only. The successful SwiftPM run retained its original plan and same workspace lock, checked live resources against an incremental 1 GiB estimate plus 2 GiB reserve, and protected the task directory from cleanup. The failed invocation is retained separately rather than relabeled.

## Scope and remaining acceptance

| Acceptance | Evidence and limit |
| --- | --- |
| A01 single physical shared install | NOT_RUN; three signed apps on the same iPad required. |
| A02 manifest/checksum/profile integrity | Native component cases PASS; actual installed generation still required. |
| A03 concurrent update/crash rollback | Shared reader primitive PASS; original checked writer65d adoption and original paired publication/last-good rollback remain required. |
| A04 offline/local and online fallback | Registry component behavior PASS; actual original local engine export/adoption still required. |
| A05 source/citation precision | Exact UTF-8, edition/generation and sibling-citation regression PASS. |
| A06 genuine relationships/capabilities | Capability refusal PASS; actual app provider data remains its original owner. |
| A07 original Sheet AI | Context/retirement/legacy compatibility PASS; canonical Hanlin live mount and visual/device accessibility journey remain open. |
| A08 actual model/tools/consented write | NOT_RUN; shared Hanlin tool contribution and original host authority are separate consumers. |
| A09 cross-app source association | Canonical Unified Documents relation/identity API adoption pending; no shadow relation store. |
| A10 unavailable/stale host | Kit component refusal PASS; original consumer native checks follow separately. |
| A11 real corpus benchmark | NOT_RUN; existing installed corpus/profile must be supplied, no duplicate download. |
| A12 signed integration/release | Retained by PRO-03; no main merge, signing or release by this lane. |

## Retention

Raw log SHA256: `13dbeea0a2a34ffb4e57779dc1d23d51a985575e207da470e728683ab11f8038`.
The closed source/evidence packet is 88,363 bytes, SHA256 `e3966ad5815fb5386d922693030358c6b144f2ccc554a3e9c30fb6beb650e488`.
The first encrypted archive transfer encountered the service's Drive quota and is **FAILED_RETAINED**, not remotely verified. Original files and the pinned Mac workspace remain intact. This Git commit preserves the raw log, input manifest and exact result independently. Archive readback may be added in a later evidence-only commit.

# Original reader: preserve a pending viewport

## Source change and observed behavior

The original `TorahSourceReaderView.recordViewport` now ignores initial geometry while a viewport is awaiting restoration. Its existing request lifetime, scroll state machine, source/edition validation, pagination, row identifiers and public API are unchanged. This is a three-line addition and one-line replacement in the original renderer.

The baseline is published in parent `6aa09438dd5f19620c669a5bc7a856a4506dadd0`, under `docs/validation/20261204-reader-identity-baseline`. The ordinary mounted reader saved a real late viewport but lost it when reopened. The one-line admission condition corrects that race.

| Original native interaction | Baseline | Guard candidate |
| --- | --- | --- |
| Native scroll, save, close, reopen | Offset3774.96 saved row72; reopen offset0 and sessionrow1 | Reopen offset3761.0 and sessionrow72; original provider revalidated with read2 |
| First opening with ordinary preferred row81 | Offset0 | Offset4100; case passed |
| First opening with distinct UTF8 addresses that compare equal as Swift Strings, requested row81 | Offset0, ordinary restoration failure obscured identity behavior | Offset131 and sessionrow3; case FAILED |

**The canonical-equivalent row target remains a demonstrated, separate defect.** This delivery corrects ordinary pending restoration only. It does not claim complete reader acceptance or move the original producer's adoption pin.

## Actual focused native gates

The test source is unchanged from the published baseline: `Tests/TorahInspectorUITests/BoundReaderIdentityHostTests.swift`, SHA256 `726309d8ac5706fdb2baad53a46df4e3d7f96098bae4baeddb8e57c94272c581`. It mounts the actual original reader with its real registry/repository/session, NSHostingView and a nonactivating NSPanel. Actual NSScrollView/NSClipView geometry and original session output are observed.

- Ordinary run `job_bbcf950e38fa`, 2026-12-04 06:50:24–06:50:51UTC: **one method, one case PASS**, child0, validator0, required terminal summary present. Build21.87s, test2.016s.
- Requested-row run `job_22469d9e15b9`, 06:51:55–06:51:58UTC: **one method, two cases, one failure**. The ordinary case passed; the canonical-equivalent case failed. Child1 and validator1 are retained literally.
- Each run verified all532 physical tracked inputs before and after. All55 package/source/test inputs were included. No input changed during either run.
- Xcode27.0/27A266a, Apple Swift6.4, macOS27.0 on the existing Mac2. The original complete Package.swift was used, with the existing private SwiftPM cache.
- No previously accepted Notes, RelatedDocuments, exact-source helpers or original fc4 pagination suite was replayed. The ordinary method ran first, then only the previously failing requested-row method.
- This qualifies the original macOS component and actual native scrolling route. iPad, signed-device, whole-App and coherent SDK consumption remain separate gates.

## Source custody and preparation

Ownership was established from the original CODEX02 native thread history and terminal rollout, the actual retained Mac1 workspace, clean recovered Windows source, current Google Git/process state and Asana/Heartbeat. Directory disappearance was not treated as release. `CUSTODY.json` contains the bounded extraction. Original native sessions, writer locks, QA run, source checkouts and receipts were preserved.

The first source admission attempt caught the old506-file manifest's pre-publication PROJECT_BOARD. Parent6aa also added26 evidence files. No compiler ran in that failed preparation. The new full tracked archive contained532 files and matched both hosts. `PREPARATION-R0.json` preserves the failure and correction.

| Artifact | SHA256 |
| --- | --- |
| Production ReaderView | bed342309655bd8fe8e5bf2edb565608fb4c99705c5958c85144870821cebd88 |
| Full native manifest | 4950ab2841b0abdd355cd602ba9dc7047d80a570cc1ddf3d16f16334462d28f9 |
| Ordinary raw log | eeb8e18d0625e845a4c5604b6b5241e406fc10c1acad63031b60af6e52764ffe |
| Ordinary receipt | 7dd0b3b6718eaf5f316155de626e7425d570a5386e5ab2b04e5827f9c209f395 |
| Requested-row raw log | fade0876753b6b8eadc3bec1b9c45c223aebf76dd8f57a868a53daeb49385ce9 |
| Requested-row receipt | 1b44ec7ae3baccc91fdb8190a75aec7b40d0a9775fcd21041a30a1e8bb33a671 |

Native handback06:55:26UTC confirmed532 hashes unchanged, no remaining owned native processes and removal of only our temporary storage marker. Source and literal evidence remain available.

## Coordination and remaining work

Task1221157481757458 under PINKHA-COMPLETION journal1221170360846664 owns this guard-only correction. The original coherent producer adoption task1221155239678734 remains at greenKit10cd5ed0 with consumera6d0a26a. No App, SDK, simulator or release producer was launched.

The new observed canonical-equivalent wrong target needs a separate narrow review of the original private row identity used by ForEach, scroll target and geometry keys. No such identity change is included here. T7/UI2, original source association producers, corpus, editor and SDK ownership remain unchanged.

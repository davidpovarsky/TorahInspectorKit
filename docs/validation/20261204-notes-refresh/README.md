# Notes invalidation and caller lifetime

Date: 2026-12-04. Base: `0ab744a41e9179550caab4b5d3e44d22d3931c79`.
Task: [Original Notes invalidation leaf](https://app.asana.com/1/1219597879016953/project/1219604672449660/task/1221155221828462).

## Reproduced behavior

The original repository cancelled in-flight Notes reads on invalidation, but cancellation alone did not prevent a host read from completing. A late success unconditionally repopulated the cache and could replace refreshed read-only rows with older mutable rows. A late success or failure also removed the slot belonging to a newer refresh. Coalesced waiters returned the shared task's value directly, without checking invalidation or their own cancellation.

The baseline used the unchanged original production file and deterministic held host reads. All five new regression methods ran, covering 12 case invocations, and failed with 23 issues. The preserved red log shows both stale row publication and an unintended third read after an older failure removed the newer request.

## Change in the original repository

Only Notes fields and methods in `TorahInspectorRepository.swift` change. The existing related-documents flight/generation design supplies the pattern:

- All waiters retain the same flight identity and validate its generation before returning or caching a result.
- Cache publication and request cleanup require ownership of the current in-flight slot.
- Global Notes invalidation clears generations before cancelling and removing the old tasks. Existing notification and global-clear semantics remain.
- Cancellation is checked before cache/fetch admission and before returning either a value or a current error.
- Cancelling one caller leaves the shared host read available to its other callers. Current successful results remain cacheable; an ordinary failure remains visible to a live caller and a later request can retry.

No public API, selection identity, note content, permission calculation, provider, engine, UI renderer or transaction authority is added or replaced. The earlier per-row `canDelete` capability and its host guards are inherited unchanged from the base.

## Actual native regression

Both phases used the complete original package with its unchanged manifest on Mac2, Xcode 27.0 (27A266a), Apple Swift 6.4 (swiftlang-6.4.0.34.1). The original Core/UI and test targets compiled. Execution was limited to `NotesRefreshLifetimeTests`, using `--jobs 1` and a private package scratch directory.

| Method group | Cases | Baseline | Corrected |
| --- | ---: | --- | --- |
| Invalidated read, all coalesced waiters, uncooperative success/failure | 2 | Failed | Passed |
| Older completion while replacement refresh is pending | 2 | Failed | Passed |
| Older completion after replacement result is cached | 2 | Failed | Passed |
| Cancel creator/coalesced waiter with host success/failure; preserve live caller, retry and cache | 4 | Failed | Passed |
| Pre-cancelled read with/without cached data | 2 | Failed | Passed |

The unchanged test SHA-256 is `4a8fd907f269da2d84ad31c3a37612bbf19f37ed0d83e800859aee0e1490c7f5`. No assertion, fixture, selector or test byte changed between phases. Both phases verified all 422 source-file hashes before and after execution. The green compiler run completed in 18.02 seconds and the five methods / 12 cases passed with exit code 0. Raw red and green logs, command receipts, source hashes and manifest digests are retained beside this document.

The previous per-note action suite remains valid: its production/model/test inputs are unchanged. It was not executed again. Its separate post-test wrapper bookkeeping limitation remains documented in `../20261204-note-permissions`.

## Coherent application adoption

The coupled original Anytype consumer commit is `354d66492c4c5503e3f2c92cc579b23630bc04ab`, which propagates original row unlink permission at both existing projections. One [original producer intake task](https://app.asana.com/1/1219597879016953/project/1219604672449660/task/1221155239678734) tracks the final tested Kit successor and that consumer commit. This leaf does not start another SDK producer or alter the active default pins.

The original full App, mounted Notes menu, signed shared-container/device and release gates remain open. These are actual original component/lifetime regressions, not whole-product acceptance.

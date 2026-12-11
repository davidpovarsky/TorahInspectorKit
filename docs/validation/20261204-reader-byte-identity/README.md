# Original reader: exact bound row identity

## Product correction

The original source reader now carries a private segment key through its existing ForEach, row ID, geometry preferences, viewport lookup and scroll target. The key retains the original reference string. When the original document has a resolved source, it also includes that reference's exact UTF8 bytes. Unbound documents retain the original String equality.

No public source, segment, selection, navigation or accessibility identifier was changed. Existing source and edition validation, request lifetime, pending-viewport protection, scroll state machine and pagination remain in place. The original `viewport.isLoaded` predicate identifies the matching section before constructing the private scroll key. Its exact bound/normalized unbound admission semantics are preserved.

The immediate parent is `ec9a8b4c013079467f691304aedecf5d61f4f667`, which corrected ordinary pending restoration. That original mounted reader still scrolled to offset131/sessionrow3 when row81's bound address used a canonically equivalent but different UTF8 representation. The same ordinary row81 control reached offset4100. This actual wrong-target observation, not a static inference about String keys, established the defect.

## Original mounted native results

All observations use the actual original TorahSourceReaderView, original registry/repository/session and SwiftUI/AppKit hosting. A deterministic registered provider supplies100 real reader rows with Hebrew fixture text. Native NSScrollView/NSClipView geometry is observed. No replacement reader or mirrored ForEach implementation is used.

| Interaction | Before private-key correction | After correction |
| --- | --- | --- |
| Ordinary preferred row81 | Offset4100 | Offset4100 |
| Distinct bound NFC/NFD addresses, requested row81 | Offset131/sessionrow3; FAILED | Offset4100; PASS |
| Unbound normalized reference to row81 | Offset4100/source_boundfalse; PASS | Offset4100/source_boundfalse; PASS |
| Native manual scroll, close and reopen | Original guard retains row72 | Row72 retained at offset3761, original provider read2 |

The existing canonical failure is reused from parent `docs/validation/20261204-reader-pending-restore/requested-r2.log`, SHA256 `fade0876753b6b8eadc3bec1b9c45c223aebf76dd8f57a868a53daeb49385ce9`. Its original test source SHA is726309d8. The final fixture97b89121 adds one unbound normalization control and a default-false fixture option; existing bound arguments, assertions and default data remain unchanged. The entire test-file byte sequence is therefore not claimed identical to that earlier failure.

The new unbound control was first run on unchanged parent production sourcebed34230. It passed1method1case at07:09:23–07:09:51UTC, job_1655f5c3b77f. That same final test source97b89121 then qualified the production correction; only ReaderView changed between this baseline and green run.

The focused final job_9ad541ee1f5b ran07:12:35–07:12:48UTC on2026-12-04. **Three methods, four cases passed**, child0, validator0 and the required terminal summary. Build8.63s; test3.351s. Xcode27.0/27A266a, AppleSwift6.4, macOS27.0 on the existing Mac2.

All548 physical staged inputs remained hash-identical during each run. The original complete Package.swift graph and all55 package/source/test inputs were included. No previously accepted Notes, RelatedDocuments, Core matching, Session viewport or original fc4 pagination suite was replayed. The current hosted methods are directly affected by the changed row identity; their ordinary restore and new legacy cases qualify the specific regression risks.

This is macOS component acceptance with original mounted controls and deterministic provider data. Live-provider, whole-App, signed-device/iPad, canonical corpus and coherent SDK consumption remain separate gates.

## Source and evidence identity

| Artifact | SHA256 |
| --- | --- |
| Corrected ReaderView | eacebb21e7e8e45e7ead39ba1e0092afe515c984f962a3dd4c983fc9df5f1e60 |
| Final hosted test | 97b89121d7a482bac2c8d54d9d4ab2d4d948efdb0a0224ec22456ce39c683f66 |
| Green548-input manifest | de77c0596268e0e640e41f311660b1a6843cc785c4cd0bc326b0ebe7a58ab5b1 |
| Legacy baseline raw log | 5cb6465bdff3b1022269a913750393cc4691a2f66c00023ea7d9d6aa566b2ed5 |
| Final green raw log | e34ab49e66db481f777f9efceae40f1cd4c2dce84f380f9e651dc014da1557e9 |
| Final green receipt | c8cf4c4433465e4fb6bfa79388250c98fefa323bdf7498fffbeb5f79b7b542fc |

Native handback07:15:01UTC found all548 inputs unchanged and no remaining owned native process. Only this task's temporary storage marker was removed. Sources, manifests, logs and receipts remain retained.

## Ownership, review and integration

Task1221157794893570 is a separate child of execution journal1221170360846664. Before allocation,07:04–07:05UTC checks re-read the original CODEX02 child native completed turn, original Mac1 source/no handles/process, current Google exact-file status, Heartbeat and original Asana ownership. The original fixed-source QA run and all source checkouts were preserved. Root's unrelated flagged operation was not retried or taken over.

An independent peer reviewed the exact private-key delta and original isLoaded predicate and found no introduced defect. The peer separately read the literal green receipt and log and matched all55 compiler inputs against the548-input manifest. It ran no tests and changed no code, pins or cache.

Existing producer adoption task1221155239678734 remains the single coherent intake path with unchanged consumera6d0a26a. This isolated publication does not change a consumer pin or start a producer, App, simulator or release job. Earlier receipts and their scoped limitations remain in the ancestor commits.

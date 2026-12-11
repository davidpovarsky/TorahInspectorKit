# Original related-documents panel callback lifetime

## Result and scope

The original `TorahSegmentDetailView` now admits related-document refreshes only for its mounted focus. Its existing repository invalidation still runs for a mutation whose initiating detail has retired. No ordinary mutation notification, public API, provider, native engine, replacement view, SDK producer or consumer pin is introduced.

Base: `9c1a9e1d7e0a6166a4a109e07bff167c70dbb24a` (tree `6941d286cd68a63e428bd6a37ecf456308073f05`).
Branch: `pinkha/completion-related-view-lifetime-20261204`.
Implementation task: Asana `1221155842429894`; parent execution journal `1221170360846664`.
One existing producer adoption task remains `1221155239678734`; no extra producer/build request is made.

Production is only `Sources/TorahInspectorUI/TorahSegmentDetailView.swift`: 22 additions, 4 removals. The callback captures the existing `TorahDocumentLoadLifetime.Request` before queuing; it always invalidates its original selection, then refreshes only if the ticket remains current. Retry uses the same admission path. The actual related-documents load uses the existing lifetime helper and checks admission, current focus and cancellation before publishing success, cancellation or failure. Other tabs and repository semantics are unchanged.

Original host trace: `Modules/PinkhaAnyUI/Sources/PinkhaAnyUI/TorahEditorSession.swift` in the coupled Anytype source invokes `didChange` after native unlink/refresh and authority validation. Internal Kit focus can have changed independently. The related repository has only its original access-revocation notification; it has no ordinary global mutation notification. This correction preserves that distinction.

## Actual native evidence

The test mounts the original `TorahSegmentDetailView` using its public modern tool ID/configuration and the original `TorahInspectorRepository`. Only the public focus input and original fetcher seam are controlled. A nonactivating AppKit panel receives ordinary in-process `NSWindow.sendEvent` mouse events at its actual Add note, related-document row and Retry controls. Callback counters and opened document/source identities verify the actions. No replacement renderer, direct private method invocation, system event, global activation or accessibility permission change is used.

The Swift Testing host does not expose SwiftUI virtual accessibility children, as already diagnosed in the preceding Notes leaf. This suite reuses its qualified native window-event route. It uses English component labels and an isolated disposable provider, so it does not establish Hebrew/RTL, physical iPad, full Anytype App, actual native storage authorization, installed corpus, T7 or release acceptance.

All phases use the unchanged original Package.swift graph on Mac2 `b9c3396a-d75c-4700-870e-9cb7387c97ae`, Xcode 27.0 / 27A266a, Swift 6.4 / swiftlang-6.4.0.34.1, macOS 27.0. Every phase independently verified all 464 staged file hashes before/after. The exact previous frozen source was retained; 226849 bytes of missing/changed source and evidence were transferred to the new isolated source. The exclusively owned compatible SwiftPM scratch from the preceding Notes leaf was reused. No full App/simulator/SDK producer or unchanged accepted suite ran.

| Phase | Actual result | Job |
| --- | --- | --- |
| hosting-r1 | Fixture compilation failure: legacy TorahStudyTool has no relatedDocuments member; zero executed tests, child 1. Original product unchanged. | job_6f8b449f5316 |
| hosting-r2 | Fixture uses original TorahStudyToolID and public configuration. Actual Add note, refresh and related row control: 1 method / 1 case PASS; child 0, terminal summary present. | job_0b35930278a2 |
| red-r1 | Three previously unrun methods / four cases on original production. Retired callback made old Genesis read count 2 instead of 1: one issue, child 1. Held success/failure and real Retry controls passed. | job_13892ad3f235 |
| green-r1 | Corrected production, identical final test bytes: 4 methods / 5 cases PASS; child 0, terminal-summary validator 0. Original UI rebuild 11.70 s; actual tests 6.755 s. | job_4aad82c7d998 |

The original red demonstrates an unnecessary retired-source read. It did not demonstrate current-row replacement: the actual B row remained correct in that run. The correction and tests also retain successful current-focus refresh/open, old-selection cache invalidation, uncooperative held success/failure after retirement, and actual Retry behavior. There is no claim that every conceivable scheduling order or native permission boundary has been covered.

Final test:
`6ea2e5e8ab0d5aa58518251db59ea7c9bc1b7a6adb5024a9595270c45723626c`.

Original production:
`761a7a7e356df4b9c00cde9db5ced8bf208bb694e7400123250a339bc68989dd`.

Corrected production:
`3c832fbfc89ede4bd4b3fa345bb9a0d39b122a086d7414cbb52881e441e1c8a6`.

Green raw log:
`a2696de3cbbf9e6267bb0958a0cf3515c2aee8d800fa23be1abc3a60006d0042`.

Red raw log:
`857261ef0120633b49f6b1e6a8cf207331d1daa9c9f7363e9fbab65afd6dcd6b`.

Green source manifest:
`366ae51b5e52679238a2868d95cf35cd579417eb37fcd77c1c802645b5b8583e`.

## Retention and reproduction

The four raw logs and literal receipts are retained. The initial failed fixture and all three exact source manifests are included. `native-runner.py` is the actual final wrapper; its recorded argv uses a bounded original-package test filter. It records the Swift child exit separately from terminal-summary validation and rejects child 0 without the expected summary. Source changes also fail qualification. Existing compiler warnings and the AppKit ClientCallsAuxiliary interruption warning remain in the raw logs; their presence is not hidden by the passing assertions. Literal compiler diagnostics can contain trailing whitespace; code and non-log metadata are checked separately without editing raw output.

The native snapshot contains the exact parent source plus the new test and tested production correction. Its project board is the parent board; this commit's later board/evidence publication is not misrepresented as compiled source. The earlier permission 5/7, repository Notes 5/12 and Notes UI 3/4 accepted evidence is inherited and was not replayed.

Frozen native source:
`/Users/m1/builds/TorahInspectorKit-completion-related-view-lifetime-20261204/source`.
Use the existing TORAH_INSPECTOR_KIT_ROOT seam and distinct downstream scratch/cache for the original producer. The coupled Anytype consumer remains `a6d0a26a54269dc7667a4b7f7d6b8c54c5138abd` (actual two projection source commit `354d66492c4c5503e3f2c92cc579b23630bc04ab`). Coherent original SDK graph, native/full App/physical gates and release remain open.

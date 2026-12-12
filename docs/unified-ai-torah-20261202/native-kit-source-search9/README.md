# Native qualification: nine new exact-source and unified-search methods

## Qualified outcome

Source: `3fb9b701af7a31f6d04dc914b127ac92ac15ecfb`, tree `c4706f138f145c32aecdfc43f6bf37b24bcee52d`.

The original Mac run `job_1e04d4d0b0cb` compiled the complete 48-input TorahInspectorKit package with Swift 6.4, strict concurrency, one compiler job, and the actual Core/UI targets. Its selected four Core methods and five UI methods all passed: **9 distinct methods, zero failures, zero skips**, 49.701292667 seconds including compilation. No previously closed cohort was rerun.

Together with the inherited qualification under `../native-root3-kit4-paired7` and its earlier proofs, this is **105 distinct XCTest/Swift Testing methods plus 10 separate standalone native controls**. Standalone controls are not presented as XCTest methods.

## Literal runner result and independent qualification

The native command exited **0**. The original wrapper exited **97** because it incorrectly expected one summary `[9]`; the actual original test runner emitted separate UI and Core summaries `[5,4]`. The original result, command, log and XML remain unchanged. The raw log names all nine methods, and the actual Swift Testing XML independently contains the same nine successful cases.

The first read-only qualification collector also assumed one test binary. The original build produced two separate Core/UI binaries. That collector script and its failure are retained. The corrected collector verifies both actual binaries, all nine original method receipts, XML identity, the sum of both summaries, and all 48 physical source inputs against the exact published Git blobs. It did not run a compiler or test.

- Raw log SHA-256: `3579d058917120752d06cd23ee5ab36c4226ea1931ea972ffae67a6953a03212`.
- Actual XML SHA-256: `f95247c1a05b76b5e0967fbdae355e3841ae2f103023ffaa4b308983a631d9e7`.
- Independent qualification SHA-256: `2a1327cb7521b0a9ca3c5e3121fe09838fa495470e68ad59dc49162b99a40852`.
- Original Mac archive SHA-256: `5586ab4ccdb390d0e0afaf870836946159f9db238111319fab4db06570446f9c`.

## Selected controls

Core:
- Exact source/transfer identity retains edition bytes and legacy decoding.
- Strict repository reads reject unversioned cache and a missing original provider bridge.
- Adjacent actual references retain the resolved edition and corpus generation.
- An absent notes capability is not a successful empty original-notes result.

UI:
- All-provider and local-corpus scopes use the same registry and preserve offline partial failures.
- Continued pages use only original nonexhausted cursors.
- Cancelled held searches cannot replace newer results or open after retirement.
- Withdrawal of the original host validator blocks publication and the original library action.
- Corpus status and reader restoration require actual generation witnesses.

## Scope and remaining gates

These are original production Core/UI state and repository components exercised through constructed provider and host callbacks. They do not establish a live Sefaria API result, actual Zayit engine/full corpus performance, full App assembly, physical-device App Group provisioning, authenticated managed-document identity, live Hanlin model execution, or an atomic native quote writer.

The original nine-method source is unchanged by this evidence commit. Native evidence captures both source and test binaries; retained caches were not cleaned. The overlapping original Lorvex single UI test received its actual runtime-growth budget, and no peer job was stopped. All earlier failures and scope limits remain visible. PRO-03 retains final integration and release ownership.

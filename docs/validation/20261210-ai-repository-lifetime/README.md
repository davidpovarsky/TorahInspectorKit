# Original Inspector AI repository lifetime — 2026-12-10

## Result and source

The original mounted `TorahInspectorAISurface` now retires its AI context when its `TorahInspectorRepository` instance changes. The existing `activate()` path supplies the new repository, retains the current source checks, and issues a fresh context UUID. An unrelated SwiftUI redraw preserves the current context.

- Original repository: `davidpovarsky/TorahInspectorKit`.
- Original base: `1742ca3814f4722cc180c351c1e65ec54fd6b6fb`.
- Test-only baseline: `efd1da78d3e387a81497a11b15af4dac90aabaef`.
- Tested candidate: `6508a987785d8fb0f5bb7dc53e039d8b7b0914e8`.
- Branch: `otz/inspector-ai-repository-b1d56428`.
- Production change: one additional `.onChange(of: ObjectIdentifier(repository))` observation in the original AI surface. No public contract, package revision, corpus, database, model engine, chat store, or consumer pin changed.

## Reproduced behavior

The native test mounts the actual production AI surface in an AppKit `NSHostingView`. It keeps source focus and host capability ID identical, changes the original repository input, and observes the actual context supplied to the host. It then returns to the first repository instance. Neither a previously retired context nor its UUID may become current again. The second method verifies that an unrelated redraw does not retire or replace a valid context.

The baseline compiled and executed both methods. Repository replacement failed with ten assertions, including retained repository/UUID, missing retirement, and an old context that still validated. The redraw control passed. The candidate executed the same unchanged two methods; both passed.

| Phase | Exact commit | Child swift-test exit | Native methods | Input verification | Log SHA-256 |
|---|---|---:|---|---|---|
| Baseline | `efd1da78d3e387a81497a11b15af4dac90aabaef` | 1 | 1 failed / 1 passed; 10 issues | All 56 package/source/test/resource files unchanged | `a1bc24558434a2784da5e2e48dc84d873f25c820f3e1f020c84c9a7c7ba456d7` |
| Candidate | `6508a987785d8fb0f5bb7dc53e039d8b7b0914e8` | 0 | 2 passed / 0 issues | All 56 package/source/test/resource files unchanged | `63ac5cc8a2ac35954e2b1353d0c43545b6d3c996d2ef6b80d63aec0c414e980f` |

The Sentinel script wrapper finished successfully in both phases because it retained failed-test evidence; the child exit codes above determine the test result.

## Native execution

- Host: Mac1 `109bcd84-6a7a-475f-9c53-0cf427912d04`, normal `m1`, uid 501.
- Toolchain: Xcode 27.0, build 27A266a; Apple Swift 6.4 (`swiftlang-6.4.0.34.1`, `clang-2100.3.34.1`).
- Swift Testing target platform: `arm64e-apple-macos14.0`.
- Baseline terminal: 2026-12-10 15:06:58 UTC; 58.37 seconds overall, 2.171 seconds test execution.
- Candidate terminal: 2026-12-10 15:09:20 UTC; 6.50 seconds overall, 1.674 seconds test execution.
- Isolated source/build root: `/Users/m1/builds/otz-inspector-ai-repository-b1d56428`.
- No full application build or repeat of prior accepted test cohorts.

Both phases used:

```text
/usr/bin/xcrun swift test --package-path /Users/m1/builds/otz-inspector-ai-repository-b1d56428/source --scratch-path /Users/m1/builds/otz-inspector-ai-repository-b1d56428/scratch --jobs 1 --filter AIContextHostTests
```

The exact input manifests include each Git blob, SHA-256 and byte count. The fixture changed neither between phases nor while executing. Source tarballs are retained in the closed encrypted evidence object.

## Evidence retention and review

- Encrypted object: `dev_archive_crypt:evidence/Otzaria/inspector-ai-repository-b1d56428/otz-inspector-ai-repository-b1d56428-native-evidence.tar.gz`.
- Bytes: `254969`.
- SHA-256: `512acbb4c4b412bee31684432891fc56225fc7325b4f4fda37d34bf71b893b38`.
- Original archive helper returned `VERIFIED_OFFLOAD_OK`, then `VERIFIED_RESTORE_OK` to a new local readback path. The restored container hash and all nine payload members were verified. Source and local evidence remain retained.
- The helper reported the existing shared-rclone OAuth client retirement warning. No credentials, archive configuration, or account settings were changed.
- Independent root agent reviewed the exact one-line production diff and the mounted tests against the original base on 2026-12-10. Review accepted; no repeat native run was requested.

## Ownership and acceptance boundaries

- Conversation: `conv-b1d564284a25480897fa233d908265cf`.
- Agent: `agent-b6885630b648434b9689a5c8ebbcffec`; role `inspector_bridge_ui`.
- Heartbeat run: `chat-bc35e56ae94b4673b5bf5f9abaab95fa`.
- Related Asana: P2-03 `1221075720964714`; coherent original Kit adoption `1221155239678734`; Group C handoff `1221379792516307`.

This is real macOS SwiftUI component acceptance for repository replacement. It does not establish iPad presentation, physical-device behavior, live-model use, full host integration, or acceptance of the wider P2 program. The existing accepted Otzaria producer cohort remains unchanged. The original SDK/producer owners and PRO-01 must coordinate coherent source and artifact adoption before promoting a new consumer pin.

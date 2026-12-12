# Per-note destructive action permission

Date: 2026-12-04. Base: `fc4b0aca347e6ad9f9172231b3f06d0fba184fea`.
Task: [PINKHA-COMPLETION-PRO Kit permission leaf](https://app.asana.com/1/1219597879016953/project/1219604672449660/task/1221154986422685).

## Product change

The original Notes context menu offered its destructive host action whenever a global callback existed. It could therefore offer a source unlink for a read-only row even though the host service would reject that mutation.

`TorahInspectorNote.canDelete` carries the host's permission for this specific row. The original renderer requires both that permission and an installed host callback, and its dispatch path rechecks both before invoking the callback. The host still revalidates current authority before a mutation. A false capability affects neither note content nor the existing open-note action.

For hosts that set `noteActionUnlinksSource`, this permission concerns removal of the source association. It does not authorize deletion of the Note object. The original labels, accessibility identifiers, navigation lifetime, selection and refresh callback are retained.

## Source compatibility and adoption

The original initializer `init(id:selectedText:note:tag:)` remains an explicit overload and defaults to `canDelete == true`, including when referenced as a four-argument initializer function. A new overload adds the required final `canDelete: Bool` argument. The value participates in synthesized equality/hash while the note ID remains stable across a permission refresh.

Consumers with per-row authority must pass the original source capability into the new overload. In Anytype, the two original projections are:

- `Anytype/Sources/Pinkha/Torah/UI/AnytypeTorahNotesService.swift`
- `Modules/PinkhaAnyUI/Sources/PinkhaAnyUI/AnyTorahPresentationBridge.swift`

Their original `PresentedNote.spaceReference?.canUnlink` carries current linked-document permission. The parent execution owns those consumer changes separately. Keeping only this package's compatibility default does not change those consumers' current product behavior.

Adoption requires one coherent rebuilt Kit Core/UI dependency plus the consumer projections. This source change is not a binary ABI certification. The original package producer owns XCFramework rebuilding and default pin adoption; this branch changes neither. No T7/UI2 transaction supplier, provider corpus, engine, storage or SDK producer is replaced.

## Native evidence

The complete original Swift package was compiled with its unchanged `Package.swift`, including Core, UI and the existing test targets. Only `TorahInspectorNotePermissionsTests` ran. Mac2 used Xcode 27.0 (27A266a), Apple Swift 6.4 (swiftlang-6.4.0.34.1), and an isolated scratch directory with `--jobs 1`.

The actual Swift Testing output records **5 methods / 7 case invocations passed**, with no test issues:

- Mixed mutable and read-only rows, for both delete and source-unlink hosts.
- Missing host callback, with either row permission value.
- Host callback retired between presentation admission and dispatch.
- Refreshed read-only permission with preserved note identity and content.
- Original initializer function compatibility and original callback/refresh behavior.

The build log records `Build complete! (44,68 secs)`. Existing constant-expression warnings in `TorahInspectorHostActionsTests.swift` were not introduced or changed.

**Receipt limitation:** the wrapper failed after the child process finished because its post-run hash check indexed a Path instead of joining it. The child exit code was not persisted. Accordingly, `native-receipt.json` records `swift_returncode: null` and `wrapper_returncode: 1`; it does not relabel the wrapper as successful. The actual compiler/test output is retained unchanged in `permissions-native.log`. An independent post-run comparison confirmed that all 418 staged source-file hashes still matched. The coordinator accepted reuse of this actual completed suite evidence; unchanged tests were not rerun to repair bookkeeping.

Source manifest SHA-256: `650dd5599f9eebea2754c028d6f439df84fb84428bdee9e0e3f7747bf2163c8e`.
Raw log SHA-256: `bdc779bdbde3607b909d9e6101d6854c95e28e2f90477512022e7aee19542e93`.
The receipt contains all four changed source/test SHA-256 values and the original command. Full staged manifest and raw receipt remain in the dedicated native evidence directory named by that command.

This evidence establishes the changed original Core/UI build and focused permission behavior. App integration, native menu interaction, accessibility, iPad/device acceptance and release gates remain with their original owners.

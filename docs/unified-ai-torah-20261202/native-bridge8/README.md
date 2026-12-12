# PRO-02 — eight new original bridge-host native tests

## Actual result

Apple Swift 6.4 on arm64 macOS 27 ran **8 distinct new test methods, all passed** in the original `HanlinBridgeHostSceneTests` suite. Actual job: `job_924509b37c6a`; start 2026-12-02T05:27:24.525180Z; completion 05:27:36.184171Z. Test output reports eight tests in one suite, no failures or skips. The full stdout is retained. The requested xUnit file was **not produced**; no XML result is inferred.

Source published at `davidpovarsky/hanlin-ai` branch `pro02/bridge-hosts-20261202`:
- Commit `64965b65c9be72a03973ff7472d585abeb09b4b4`
- Full source tree `66b7e59caa37bb2e6fb674d240dd0b17d0741ab0`
- Original bridge package tree `314f8f96b0f1f8e2091b078c6b1747395b8518c5`
- Original AgentSDK package tree `edc841df0824a315596532302c3b7f62e632d8b6`
- Original Platform package tree `646605449ced5f9261769d809477c7d339dffd47`

The job compiled the exact original nested package composition. All 713 source inputs remained byte-identical. Its existing six dependency pins remained unchanged; retained lock SHA-256 `543da4b8e9fe589c8d071fa3599d30034cb39bd57e839ba6130f754cdad701ca`. The compiler reused the owned warm scratch and ran with one job under the original mac-storage plan/workspace lock and owned active marker.

## Actual method coverage

- absentInstallationHasNoConnectionOrGrantActions
- observationAndVisibilityNeverInvokeSetupOrOAuth
- retirementDrainsLateFactoryAndCannotActivateItsSession
- failedLateFactoryDrainBlocksEveryRetirementAwait
- reentrantNativeValidatorCannotPublishInstallation
- oneInstallationCannotBeClaimedByAnotherWindow
- inactivePermissionEnableCannotCallNativeAuthority
- hostNoticesHaveEnglishAndHebrewText

These exercise the original shared UI host, explicit authorization callbacks, exact installation ownership, late factory handling, and checked retirement failure retention. Injected test callbacks are constructed controls, not real OAuth credentials or native app mutation receipts.

## Attempts retained without inflated counts

R1 `job_fbb9ad5d7098`: another owner's native compiler was active. Admission stopped before starting any compiler or tests.

R2 `job_c1d0477f857f`: actual production/UI sources compiled, then Swift 6.4's frontend asserted at a nested `try await #require(... )()` test expression (`recordArgumentList`, ConstraintSystem.cpp:4111). **Zero tests ran.** The three required async closures were extracted to local variables; production sources and every assertion remained unchanged. Full failure log and input/result/driver are retained.

R3 `job_4ebaaf1b9e1b`: another original UI test xcodebuild was active. Admission again stopped before starting any compiler or tests.

R4: the actual eight-method successful run above. At admission there were no other detected native compiler/test processes. Free bytes before/after: 18,873,290,752 / 18,798,735,360. Owned scratch before/after: 1,200,115,712 / 1,274,671,104. The owned marker was removed and workspace lock released.

## Evidence and limits

`MANIFEST.json` records the SHA-256 and length of each original raw file. Successful log SHA-256: `dbbafc15f48aa5cd2f7d3ab040db435292aee8731fe939093c3f3820b90c2168`. The sealed source packet SHA-256 was `39f5b183629c328db55e173ac51e1668690f2f4ebb5a1f04cb5592bb40e4de21` (171,355 bytes); this folder preserves its file contents with this additional guide.

The original 40 Kit + 13 Hanlin Torah tool + 12 Notebook + 6 corpus reader methods are already retained in the sibling evidence folders. This adds 8, giving **79 distinct new P2 native methods passed**; it does not rerun or add the original P3's closed bridge/HTTP suites to that count.

This is **not** a full coherent Hanlin root SDK, three-app Xcode build, Simulator interaction, real account/deployment, installed App Group corpus pair, canonical shared conversation history, atomic document quote, signing, or device acceptance result. The original owner's reserved source preparation and coherent SDK composition gates remain explicit. PRO-03 retains final integration and release ownership.

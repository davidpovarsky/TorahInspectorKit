# Preserve exact bound adjacent sections in the original reader

## Result and source scope

Task **1221158166982378**, PINKHA-COMPLETION-PRO / torah_integration, conversation `conv-f3d749a0fdc446039333e82411318dfe`.

The original mounted reader now retains, renders and scrolls through adjacent registry-bound sections whose reference strings compare canonically equal but have different UTF8 bytes. The actual original next and previous routes pass **two new Swift Testing methods / six invocations** on macOS. Source and literal native evidence received an independent review.

Branch `pinkha/completion-reader-section-identity-20261204` starts from published `ea2fd77e714ee6f2e27987c00d466a3fc58977b9` (tree `d9e34bdfe31554fc10eb391e5de5facbe661f4e3`). One production file changes: `Sources/TorahInspectorUI/TorahSourceReaderView.swift`.

- The existing next/previous duplicate-section checks compare exact section-reference bytes when the returned document has resolved source provenance. Legacy unbound documents retain their original String comparison.
- A private `ReaderSectionIdentity` uses the existing document ID's bytes for bound sections and the existing String value for unbound sections. Only the original outer `ForEach` uses this key.
- Public document IDs, canonical references, source references, the previously accepted row keys, provider/edition/generation checks, request lifetime, viewport and native scrolling algorithms are unchanged.

The actual source is **882d6b4667ff118f524fc0841b07695aefd9f0b8e6f6386ae8fc3caaba07ef6a**. The final existing hosted test file is **1731d609918916e5acd4396e9d9fae02c6003444f30e024c0f924c5c35d4fa10**.

## Original contract and reproduced behavior

The original repository's `document(for:continuing:)` passes the original adjacent reference and previously admitted source context back through the existing registry. The registry validates exact source identity and continuation context. The original reader then used normalized String equality to reject duplicate sections and the public String document ID to identify SwiftUI section groups. These downstream comparisons could collapse distinct references that the original provider had admitted.

The fixture uses the actual original Registry, Repository, ReaderSession, ReaderView and native `NSHostingView`/`NSPanel`/`NSScrollView`. It supplies only deterministic provider data; it does not replace a view, registry, engine or scrolling model. Provider response lookup is byte-exact, so no test dictionary can collapse the two responses before the original consumer sees them.

The new tests record actual request bytes, original saved sections and provenance, native scroll content size, and the source identity captured after real native scrolling. A missing large section is an observed mounted-content failure; no OCR or accessibility extraction of row text is claimed.

## Literal native phases

All phases used the unchanged original full Package.swift graph, Apple Swift 6.4 / Xcode 27.0 / macOS 27.0, `--jobs 2`, and this agent's existing private SwiftPM scratch. Each phase verified **570 staged input files** before and after; **55** are package/source/test compiler inputs.

| Phase | Exact selection | Actual result | What it establishes |
| --- | --- | --- | --- |
| R1, `job_680cac748c22`, 07:35:27–07:36:07 UTC | New next-section method, three cases | FAIL, four issues; child 1 / validator 1 | Bound equivalent addresses cause two exact registry reads but only the first one-row section is saved/rendered (101 pt). Ordinary bound [1,100] rows render at 5144 pt and native scrolling reaches the second section. Legacy unbound keeps its original one cached alias/read. |
| R2, `job_e2a080f783af`, 07:40:06–07:40:21 UTC | Only the additional previous-section method, three cases | FAIL, four issues; child 1 / validator 1 | Real late-scroll then top triggers both exact provider reads, but the original equivalent previous section is dropped. Ordinary [100,100] and existing current-viewport behavior work; legacy normalization remains unchanged. |
| R3, `job_a32dd7b2158f`, 07:42:46–07:43:05 UTC | Both new methods, six cases | FAIL, five issues; child 1 / validator 1 | The two admission-check changes alone are insufficient. Bound next native content remains only 188 pt; previous holds both hundred-row sections but restores to offset 0 and the wrong NFC source. This actual rendering/restoration failure justified changing the private outer section key. |
| R4, `job_c031fa8c3ccc`, 07:48:11–07:48:44 UTC | Same two methods and identical final test bytes, six cases | **PASS**, child 0 / validator 0; required terminal summary present | Bound next retains [1,100] rows at 5144 pt, and real scrolling to 3703.68 captures the exact NFD next section. Bound previous retains [100,100] at 10464 pt, restores offset 5316 and preserves the exact current NFD section. Ordinary and unbound controls remain correct. |

R1 used test file `4f0d99f71997fd72db85ab1bade0542624db41a946887af0c9d32b6ca90cb1d6`, preserved in `baseline-next-fixture.swift`. R2 added the previous-direction method and a default-false fixture direction option, producing final test `1731d609...`; its existing next-direction defaults and assertions were retained. The whole R1 test file is **not** described as byte-identical to the final file. R2/R3/R4 use the identical final file. R1's failing next method was not replayed while qualifying the additional previous route.

The intermediate source `63fb8a4849f92551a7f6d498009c6449d29caf55c6c23bb89c0963852ffd4a9f` and its literal red are retained. It is not counted as accepted source. `admission-only-source.swift`, the exact diffs and full manifests make that intermediate result reviewable.

No earlier accepted Notes, related-document, matching, session or original `fc4` suite was selected again. Earlier 28 methods / 51 cases are reused. With these two new methods / six cases, this agent's distinct accepted component set is **30 methods / 57 cases**, without double-counting the earlier ordinary restoration method.

## Exact final evidence

- Green raw log: `section-identity-r4.log`, SHA256 **f5481bab7be96e4f2f95f64422c3e9ab6c189c0c700a97647c1d7e1f325790e3**.
- Green receipt: `section-identity-r4-result.json`, SHA256 **be5d160d39664c6169fff91217f91e77b00fb0ef5f18600a7d703e56474b32b2**.
- Green input manifest: `green-source-manifest.json`, SHA256 **d6666422098a65e3af010fec4187613403e72adf3f0a12cea979858b7293a078**.
- Final source change: `FINAL-SOURCE-CHANGE.json`.
- Intermediate raw log: `section-admission-r3.log`, SHA256 **f56d960f22e833355c40d852fb2d0c7fc5e5cda4b5dbe4868e0b9f1fbac56eba**.
- Original next raw log: `section-baseline-r1.log`, SHA256 **4f3ed8af3f1c3072b415f2bd6aa50fb8605f5cb39c0030a67e9b222a527b1ecc**.
- Original previous raw log: `section-previous-baseline-r2.log`, SHA256 **c3362ade53d49949dee224aa5826d39e6f17750a7ef1855d372401d572b36d0a**.
- Native handback: `NATIVE-HANDBACK.json`, SHA256 **ce8a966ca813682b8e1ddb921c433b312c964f2e9b275b5120b35a4cc172b5bf**.
- Independent source and literal native review: `INDEPENDENT-REVIEW.json`.

The raw compiler warnings from unchanged old test sources remain literal. Those test sources were compiled by the original package graph but were not selected/executed.

## Ownership, handback and integration limits

The original source owner's native Codex thread `01a238fb-f960-7a33-91ef-86bedb32fbbf` was directly re-read as completed before source reservation. The original Mac1 source and native receipt remained unchanged with no matching process/open handle. Current Google worktrees, Git state, actual process listings, Heartbeat sessions and relevant Asana handoffs were checked before allocation. The missing old Google worktree was never recreated or treated as proof of release. The first Google inventory used the wrong project-name field for its empty Heartbeat subset; the subsequent successful project.agent_sessions read, direct native terminal status and fresh 07:40/07:46 checks supplied ownership evidence. An empty subset was never treated as a release signal. Original QA fixed-source work, active SDK/T7/corpus/App owners and the root's blocked action remain outside this leaf.

Native source is retained at `/Users/m1/builds/TorahInspectorKit-completion-reader-section-identity-20261204/source`. At **07:49:48 UTC**, all 570 hashes still matched, no owned process remained, and only this leaf's storage pin was removed. The original Mac1 source, locks and evidence were untouched. Publication adds board and proof metadata after the gate; it does not falsely count those later files as compiler inputs. Final publication must verify all 55 compiler hashes against the retained native manifest.

This is original mounted **macOS component** acceptance with deterministic provider data. Coherent SDK and consumer adoption, the full Anytype App, actual mounted readonly Notes, physical iPad/device/shared container, installed/live corpus, T7 and release acceptance remain with their existing owners. No source pin, common integration branch, SDK generator, TestFlight run or second producer request is created by this work. The existing single intake task `1221155239678734` is updated only after the final public tree/ref and clean local readback agree; the unchanged Anytype consumer remains `a6d0a26a54269dc7667a4b7f7d6b8c54c5138abd`.

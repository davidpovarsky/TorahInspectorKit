# TorahInspectorKit

Reusable, provider-independent Torah Inspector core logic and SwiftUI interface extracted from Pinkha.

The package exposes two library products:

- `TorahInspectorCore`
- `TorahInspectorUI`

## Library services and whole commentaries

`TorahProviderRegistry` is the one entrance to a library for an app, the Inspector and an AI agent. A host registers its original engines; the Kit keeps no database, downloader or network client. Beside `read`, `links`, `topics`, `citation` and `search`, a provider may supply `TorahLibraryAdapters`:

| Registry call | Capability |
|---|---|
| `catalog`, `works(matching:)` | `.catalog` |
| `workMetadata` | `.workMetadata` |
| `authors` | `.authors` |
| `resolveReference` | `.referenceResolution` |
| `navigation` (all structures and their `units`) | `.navigation` |
| `editions` | `.editions` |
| `relatedReferences` | `.relatedReferences` |
| `offlineStatus` (read only) | `.offlineLibrary` |

- `relatedGroups(for:)` lists the commentators on a passage; `relatedText(_:)` returns their texts in full. A comment longer than a page continues through `nextCursor`, and a source that cannot be read carries a `failure`. When links arrive without text, as in a local library, each text is read by reference; set `passageRefs` on a comment that spans several references.
- `TorahSearchOptions` selects phrase, near, exact and other modes, the order, and the works to search. A provider declares what it honors in `searchOptions`; the registry reports the others as unavailable and does not run a search that would ignore them. A provider must bind its cursors to the options.

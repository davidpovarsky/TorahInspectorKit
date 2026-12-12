# PRO-02 shared corpus/provider handoff — 2026-12-02

## Scope and source

Task: https://app.asana.com/0/0/1221075583825090
Asana children: P2-00 1221075720857820; P2-01 1221075583891406; P2-02 1221075881095135.
Base: TorahInspectorKit 414e0d3e95d53509381d233a23fcdd28ef24167a.
Branch: pro02/shared-corpus-20261202.
Google worktree: /mnt/development/projects/worktrees/torah-pro02-corpus-20261202.

This additive implementation leaves existing ProviderProtocols.swift, Models.swift,
UI, package dependencies and all original tests unchanged. It adapts original
provider engines; it does not implement another downloader, SQLite engine,
Zayit engine, Sefaria transport or document database.

The current original corpus owner was inspected at clean Maktabah
65d0a2625b2aec09d8478b97ba9fc77d751742af
(/mnt/development/projects/otz-pro02-20261201/library).
Its integration was b4837c45a0748e0b88ecf785e12e0dea2e89cb7c.
The original OTZ integration/source carrier remains owned by OTZ-PRO-03;
this branch does not change or admit its current native release.

## Existing path and publication contract

- App Group: group.com.davidpovarsky.itorah.
- Production database: Otzaria/seforim.db and seforim-installation.json.
- Production Zayit: Otzaria/Zayit/zayit-search-index and adjacent zayit-installation.json.
- Other profiles: Otzaria/Profiles/<profileID>/{database,zayitSearch}.
- Shared lexical database: Otzaria/SearchResources/lexical.db.
- Original lock directory: Otzaria/.locks.
- Original lock order: migration-<profile>, database-mutation-<profile>,
  zayit-search-mutation-<profile>, lexical-db-mutation.

Do not alphabetically sort these locks: the original migrator takes migration
before component locks. Do not call a legacy exclusive-lock query wrapper from
inside a shared lease on those same lock files: it can self-deadlock.
Use direct already-prepared read/query methods in withSnapshot, or the original
engine's own lock wrapper outside that scope with exact source fences.

The root lane supplies the concrete same-file shared flock provider and owns its
cross-process contention tests. This lane defines its read-lease lifetime ABI.
Current manifests are separately published by the original component installers:
the SDK does not invent a global paired generation transaction, rewrite metadata,
recover an installer itself, delete previous generations or activate fallback data.

## Implemented validation

TorahCorpusAccess resolves only the existing layout. Physical App Group resolution
has no private fallback. It requires a real original-installer read lease and an
index validator. It checks small bounded metadata, local regular files/no symlink
redirection, SQLite headers, actual database/lexical SHA-256, file sizes, profile
and version, DB release and compressed digest, Zayit schema and canonical DB digest,
document counts, stable-book declaration and Tantivy metadata. Streaming SHA
verification uses 1 MiB. A verified immutable generation is cached only while its
complete metadata and file identities remain unchanged under original writer locks.
Before and after each async query it revalidates lease and source metadata, and
rejects cancellation or source changes before publication.

All mutable installation, crash recovery, and paired publication remain the
existing installer's responsibility. Adoption of the checked original writer-lock
implementation is required; an old fail-open writer cannot be made safe by a
correct read lock alone.

## Provider contract

TorahProviderRegistry is one actor per host. Registration capabilities must match
the supplied original engine callbacks. It refuses fabricated unsupported topics
or links, fences every async result to its provider registration, bounds requests,
retains per-provider errors, and disables network by default. Explicit online
access is separate from local results. Continuation searches only the providers
with remaining cursors unless the caller explicitly supplies another filter.

Zayit is a search provider over Otzaria, not an independent source corpus.
TorahSearchHit has both searchProviderID and a TorahSourceReference whose providerID
selects the actual text provider. A search provider declaring corpusID may return
only a text provider declaring that exact corpusID. Source refs include book, edition, profile,
generation, canonical address and optional range. Equality and hashing preserve
UTF-8 source identity, including niqqud and Unicode decomposition. Only byte-identical
search-hit records are deduplicated.

Citations call the actual text provider and select returned canonical segments;
search snippets cannot become trusted quotation text. Edition/generation mismatch
is rejected. A citation anchored to one exact segment cannot select sibling text
while retaining that segment's identity. Stable document associations intentionally omit installation generation,
while retaining edition/profile/address; reopening requires fresh resolution.

Legacy links/topics outputs do not carry edition or generation. Their callbacks
must validate the supplied TorahSourceReference against the original backend before
and after suspension, using that backend's lease or source fence. The registry
validates request shape, capability, cancellation and registration lifetime, but
does not claim independent edition verification for these legacy result types.
Provider IDs and all cursor keys use the same bounded ASCII registration grammar;
invalid untrusted IDs are rejected before they can enter per-provider error output.

## Existing source engine APIs

ZayitSearchRepository.configure(paths: ZayitSearchDataPaths) and
search(query:near:offset:limit:filters:) remain original.
ZayitSearchDataValidator.managedPaths(seforimDB:lexicalDB:indexDirectory:) resolves
the original engine paths. ZayitSearchExistingDatabaseProvider uses the existing
OtzariaMaktabahBridge database URL. Host source adapters retain original
BackendCoordinator/SQLite/Sefaria/Zayit parsing and reference mapping.

Upstream Zayit pin observed:
c53ea7b1a034c206f6c96c86188941c64b69ad2a.
Original THIRD_PARTY_NOTICES names kdroidFilter/SeforimLibrary and kdroidFilter/Zayit;
lexical.db distribution terms remain a separate original release requirement.

## Validation ownership and honest acceptance

This lane authored 13 registry tests and 9 manifest/lifetime tests.
They are synthetic boundary tests, explicitly not real-corpus or physical iPad evidence.
Root is the sole native Swift package test runner; no duplicate full suite or native
build was dispatched from this lane. Git diff whitespace/scope checks are mechanical.

Still required for acceptance:
A01 three signed apps sharing one real installed generation;
A03 original checked installer/cross-process update and crash rollback;
A04/A05/A06 live original providers and precise source round trips;
A11 real installed corpus benchmark and original-reader regression applicability;
A12 signed entitlements/device proof and final pinned consumers.
Root/other assigned lanes own actual UI, document tool consent, consumer wiring,
integration and coordinated validation; PRO-03 alone owns final merge/release.
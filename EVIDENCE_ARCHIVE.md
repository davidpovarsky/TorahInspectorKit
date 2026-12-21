# Evidence archive

This repository holds product code, tests and real documentation only.
Agent evidence, validation captures, QA run outputs and logs are stored outside the code repository.

| | |
|---|---|
| Offload date | 2026-12-15 |
| Branch | `sqc/torah-inspector-canonical-059263eb` |
| Last commit that still contained the offloaded files | `1406b7ef892d931d47cbd567dbc9cc1c8d687658` |
| Files offloaded | 618 (7,945,132 bytes) |
| Server archive | `/mnt/development/projects/agent-evidence/repo-offload-20261215/TorahInspectorKit/sqc__torah-inspector-canonical-059263eb/evidence.tar.zst` |
| Archive SHA256 | `db7a583d86f1eede347f20dfa06f3776c7bcfbb60cf987cbe1230d8dde702548` |
| Manifest | `/mnt/development/projects/agent-evidence/repo-offload-20261215/TorahInspectorKit/sqc__torah-inspector-canonical-059263eb/MANIFEST.tsv` |

Restore a file: `git checkout 1406b7ef892d931d47cbd567dbc9cc1c8d687658 -- <path>` (history is unchanged), or extract the archive.

Files that are referenced by code, scripts, CI workflows, Xcode/SPM manifests or agent instructions,
team docs (`ai-team`), license/provenance files, top-level guides and every path that exists in the
upstream project were kept in place.

New evidence and logs: write them to `/mnt/development/projects/agent-evidence/<repo>/` or to the
untracked `.reports/` folder of your worktree, and reference them from Asana by path and SHA256.
`.gitignore` and `.github/workflows/evidence-hygiene-guard.yml` enforce this.

`CODE_ATLAS.md` maps describe their recorded reference versions; offloaded evidence paths listed there
are available at the commit above.

<!-- hygiene-guard-v2-20261221 -->
Guard upgraded on `2026-12-21`: `.github/workflows/evidence-hygiene-guard.yml` now enforces cleanliness on both `pull_request` and `push` (blocking new evidence/logs, `* (2).*` duplicates, and new top-level case collisions).

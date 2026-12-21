# Evidence archive

This repository holds product code, tests and real documentation only.
Agent evidence, validation captures, QA run outputs and logs are stored outside the code repository.

| | |
|---|---|
| Offload date | 2026-12-15 |
| Branch | `integration/sqc-inspector-host-059263eb` |
| Last commit that still contained the offloaded files | `65ac9cf0a5acb30b75fc9675265913ca7575f445` |
| Files offloaded | 618 (7,945,132 bytes) |
| Server archive | `/mnt/development/projects/agent-evidence/repo-offload-20261215/TorahInspectorKit/integration__sqc-inspector-host-059263eb/evidence.tar.zst` |
| Archive SHA256 | `ad85939fcec7b79ac323ffb7ef4136d43f6bde29eb06001cbf81cb1ef15eb1ed` |
| Manifest | `/mnt/development/projects/agent-evidence/repo-offload-20261215/TorahInspectorKit/integration__sqc-inspector-host-059263eb/MANIFEST.tsv` |

Restore a file: `git checkout 65ac9cf0a5acb30b75fc9675265913ca7575f445 -- <path>` (history is unchanged), or extract the archive.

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

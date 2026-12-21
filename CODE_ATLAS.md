# TorahInspectorKit · מפת קוד וקטלוג מאגר

<!-- code-atlas-live-sync-20261221 -->
## קטלוג חי לענף הנוכחי (`pinkha/completion-reader-page-retry-20261204`)

- **מאגר:** `davidpovarsky/TorahInspectorKit` · **ענף:** `pinkha/completion-reader-page-retry-20261204` · **בסיס מסונכרן:** `1742ca3814f4` · **תאריך סנכרון:** `2026-12-21`
- **סה״כ נתיבים במעקב (אחרי ניקיון):** `111` · **תיקיות קוד:** `9`
- **קבצי הקטלוג החי:** [תיקיות מימוש](.github/code-atlas/current/MODULES.md) · [עץ מלא](.github/code-atlas/current/TREE.txt) · [מפתח נתיבים](.github/code-atlas/current/paths.tsv) · [הצהרות קוד](.github/code-atlas/current/symbols.tsv)
- **כללי נקיות וראיות:** [`EVIDENCE_ARCHIVE.md`](EVIDENCE_ARCHIVE.md) · [`.github/workflows/evidence-hygiene-guard.yml`](.github/workflows/evidence-hygiene-guard.yml)

### עץ ברמה העליונה (pinkha/completion-reader-page-retry-20261204)

```text
  .agents/  (16)
  .codex/  (7)
  .github/  (4)
  .gitignore
  AGENTS.md
  CLAUDE.md
  Demo/  (3)
  EVIDENCE_ARCHIVE.md
  GEMINI.md
  PROJECT_BOARD.md
  Package.swift
  README.md
  Sources/  (34)
  Tests/  (20)
  docs/  (16)
  scripts/  (2)
  tools/  (1)
```

### התפלגות נתיבים (pinkha/completion-reader-page-retry-20261204)

| סוג משוער | כמות | דוגמאות |
|---|---:|---|
| תיעוד | 37 | `.agents/agents/dana.md` · `.agents/agents/eitan.md` |
| מסכים וממשק | 21 | `Demo/App/TorahInspectorSheetDemoApp.swift` · `Sources/TorahInspectorUI/Resources/en.lproj/Localizable.strings` |
| בדיקות | 21 | `Demo/UITests/TorahInspectorSheetDemoUITests.swift` · `Tests/TorahInspectorCoreTests/DocumentConsumerCancellationTests.swift` |
| בנייה וכלים | 13 | `.codex/agents/dana.toml` · `.codex/agents/eitan.toml` |
| מימוש | 12 | `Sources/TorahInspectorCore/TorahCorpusAccess.swift` · `Sources/TorahInspectorCore/TorahCorpusFileLease.swift` |
| משאבים ונכסים | 3 | `.gitignore` · `docs/validation/20261122-common-sdk/selection.json` |
| שירותים וליבה | 3 | `Sources/TorahInspectorCore/ProviderProtocols.swift` · `Sources/TorahInspectorCore/TorahInspectorRepository.swift` |
| מודלים וחוזים | 1 | `Sources/TorahInspectorCore/Models.swift` |
<!-- /code-atlas-live-sync-20261221 -->

## לפני כתיבה ובדיקות

1. בדקו את הענף ואת השינויים המקומיים (`git status --short --branch` ו־`git rev-parse HEAD`).
2. קראו את `AGENTS.md` / `CLAUDE.md` ואת `EVIDENCE_ARCHIVE.md` לפני הוספת קבצים.
3. שמרו על הפרדת Upstream/Downstream; אל תשמרו ראיות, לוגים או `.xcresult` בתוך המאגר (שמרו תחת `/mnt/development/projects/agent-evidence/TorahInspectorKit/` או `.reports/`).
4. ודאו שכל קובץ קוד חדש רשום ב־`Package.swift` / `.xcodeproj` / מניפסט הבנייה המתאים.

# TorahInspectorKit · מפת קוד וקטלוג מאגר

<!-- code-atlas-live-sync-20261221 -->
## קטלוג חי לענף הנוכחי (`codex/inspector-card-buttons-20261221`)

- **מאגר:** `davidpovarsky/TorahInspectorKit` · **ענף:** `codex/inspector-card-buttons-20261221` · **בסיס מסונכרן:** `47fa5ef5d1b8` · **תאריך סנכרון:** `2026-12-21`
- **סה״כ נתיבים במעקב (אחרי ניקיון):** `100` · **תיקיות קוד:** `9`
- **קבצי הקטלוג החי:** [תיקיות מימוש](.github/code-atlas/current/MODULES.md) · [עץ מלא](.github/code-atlas/current/TREE.txt) · [מפתח נתיבים](.github/code-atlas/current/paths.tsv) · [הצהרות קוד](.github/code-atlas/current/symbols.tsv)
- **כללי נקיות וראיות:** [`EVIDENCE_ARCHIVE.md`](EVIDENCE_ARCHIVE.md) · [`.github/workflows/evidence-hygiene-guard.yml`](.github/workflows/evidence-hygiene-guard.yml)

### עץ ברמה העליונה (codex/inspector-card-buttons-20261221)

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
  Tests/  (13)
  docs/  (12)
  scripts/  (2)
  tools/  (1)
```

### התפלגות נתיבים (codex/inspector-card-buttons-20261221)

| סוג משוער | כמות | דוגמאות |
|---|---:|---|
| תיעוד | 33 | `.agents/agents/dana.md` · `.agents/agents/eitan.md` |
| מסכים וממשק | 21 | `Demo/App/TorahInspectorSheetDemoApp.swift` · `Sources/TorahInspectorUI/Resources/en.lproj/Localizable.strings` |
| בדיקות | 14 | `Demo/UITests/TorahInspectorSheetDemoUITests.swift` · `Tests/TorahInspectorCoreTests/DocumentConsumerCancellationTests.swift` |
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

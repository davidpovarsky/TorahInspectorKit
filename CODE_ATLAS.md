# TorahInspectorKit · מפת קוד וקטלוג מאגר

<!-- code-atlas-live-sync-20261221 -->
## קטלוג חי לענף הנוכחי (`agent/team-orchestration-20261018`)

- **מאגר:** `davidpovarsky/TorahInspectorKit` · **ענף:** `agent/team-orchestration-20261018` · **בסיס מסונכרן:** `4cc398049cf4` · **תאריך סנכרון:** `2026-12-21`
- **סה״כ נתיבים במעקב (אחרי ניקיון):** `62` · **תיקיות קוד:** `6`
- **קבצי הקטלוג החי:** [תיקיות מימוש](.github/code-atlas/current/MODULES.md) · [עץ מלא](.github/code-atlas/current/TREE.txt) · [מפתח נתיבים](.github/code-atlas/current/paths.tsv) · [הצהרות קוד](.github/code-atlas/current/symbols.tsv)
- **כללי נקיות וראיות:** [`EVIDENCE_ARCHIVE.md`](EVIDENCE_ARCHIVE.md) · [`.github/workflows/evidence-hygiene-guard.yml`](.github/workflows/evidence-hygiene-guard.yml)

### עץ ברמה העליונה (agent/team-orchestration-20261018)

```text
  .agents/  (16)
  .codex/  (7)
  .github/  (2)
  .gitignore
  AGENTS.md
  CLAUDE.md
  EVIDENCE_ARCHIVE.md
  GEMINI.md
  PROJECT_BOARD.md
  Package.swift
  README.md
  Sources/  (17)
  Tests/  (2)
  docs/  (8)
  scripts/  (1)
  tools/  (1)
```

### התפלגות נתיבים (agent/team-orchestration-20261018)

| סוג משוער | כמות | דוגמאות |
|---|---:|---|
| תיעוד | 30 | `.agents/agents/dana.md` · `.agents/agents/eitan.md` |
| מסכים וממשק | 11 | `Sources/TorahInspectorUI/Resources/en.lproj/Localizable.strings` · `Sources/TorahInspectorUI/Resources/he.lproj/Localizable.strings` |
| בנייה וכלים | 10 | `.codex/agents/dana.toml` · `.codex/agents/eitan.toml` |
| מימוש | 4 | `Sources/TorahInspectorCore/TorahInspectorCoordinator.swift` · `Sources/TorahInspectorCore/TorahReaderScrollStateMachine.swift` |
| משאבים ונכסים | 2 | `.gitignore` · `tools/ai-team/ensure-team.ps1` |
| שירותים וליבה | 2 | `Sources/TorahInspectorCore/ProviderProtocols.swift` · `Sources/TorahInspectorCore/TorahInspectorRepository.swift` |
| בדיקות | 2 | `Tests/TorahInspectorCoreTests/TorahInspectorCoreTests.swift` · `Tests/TorahInspectorUITests/TorahInspectorHostActionsTests.swift` |
| מודלים וחוזים | 1 | `Sources/TorahInspectorCore/Models.swift` |
<!-- /code-atlas-live-sync-20261221 -->

## לפני כתיבה ובדיקות

1. בדקו את הענף ואת השינויים המקומיים (`git status --short --branch` ו־`git rev-parse HEAD`).
2. קראו את `AGENTS.md` / `CLAUDE.md` ואת `EVIDENCE_ARCHIVE.md` לפני הוספת קבצים.
3. שמרו על הפרדת Upstream/Downstream; אל תשמרו ראיות, לוגים או `.xcresult` בתוך המאגר (שמרו תחת `/mnt/development/projects/agent-evidence/TorahInspectorKit/` או `.reports/`).
4. ודאו שכל קובץ קוד חדש רשום ב־`Package.swift` / `.xcodeproj` / מניפסט הבנייה המתאים.

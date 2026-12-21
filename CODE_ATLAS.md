# TorahInspectorKit · עיון במקורות · ענף המרשם

<!-- code-atlas-live-sync-20261221 -->
## קטלוג חי לענף הנוכחי (`integration/sqc-inspector-host-059263eb`)

- **מאגר:** `davidpovarsky/TorahInspectorKit` · **ענף:** `integration/sqc-inspector-host-059263eb` · **בסיס מסונכרן:** `e39043bdf5d2` · **תאריך סנכרון:** `2026-12-21`
- **סה״כ נתיבים במעקב (אחרי ניקיון):** `122` · **תיקיות קוד:** `9`
- **קבצי הקטלוג החי:** [תיקיות מימוש](.github/code-atlas/current/MODULES.md) · [עץ מלא](.github/code-atlas/current/TREE.txt) · [מפתח נתיבים](.github/code-atlas/current/paths.tsv) · [הצהרות קוד](.github/code-atlas/current/symbols.tsv)
- **כללי נקיות וראיות:** [`EVIDENCE_ARCHIVE.md`](EVIDENCE_ARCHIVE.md) · [`.github/workflows/evidence-hygiene-guard.yml`](.github/workflows/evidence-hygiene-guard.yml)

### עץ ברמה העליונה (integration/sqc-inspector-host-059263eb)

```text
  .agents/  (16)
  .codex/  (7)
  .github/  (4)
  .gitignore
  AGENTS.md
  CLAUDE.md
  CODE_ATLAS.md
  Demo/  (3)
  EVIDENCE_ARCHIVE.md
  GEMINI.md
  PROJECT_BOARD.md
  Package.swift
  README.md
  Sources/  (42)
  Tests/  (22)
  docs/  (16)
  scripts/  (2)
  tools/  (1)
```

### התפלגות נתיבים (integration/sqc-inspector-host-059263eb)

| סוג משוער | כמות | דוגמאות |
|---|---:|---|
| תיעוד | 38 | `.agents/agents/dana.md` · `.agents/agents/eitan.md` |
| מסכים וממשק | 29 | `Demo/App/TorahInspectorSheetDemoApp.swift` · `Sources/TorahInspectorUI/Resources/en.lproj/Localizable.strings` |
| בדיקות | 23 | `Demo/UITests/TorahInspectorSheetDemoUITests.swift` · `Tests/TorahInspectorCoreTests/DocumentConsumerCancellationTests.swift` |
| בנייה וכלים | 13 | `.codex/agents/dana.toml` · `.codex/agents/eitan.toml` |
| מימוש | 12 | `Sources/TorahInspectorCore/TorahCorpusAccess.swift` · `Sources/TorahInspectorCore/TorahCorpusFileLease.swift` |
| משאבים ונכסים | 3 | `.gitignore` · `docs/validation/20261122-common-sdk/selection.json` |
| שירותים וליבה | 3 | `Sources/TorahInspectorCore/ProviderProtocols.swift` · `Sources/TorahInspectorCore/TorahInspectorRepository.swift` |
| מודלים וחוזים | 1 | `Sources/TorahInspectorCore/Models.swift` |
<!-- /code-atlas-live-sync-20261221 -->

[תיקיות מימוש](.github/code-atlas/MODULES.md) · [עץ מלא](.github/code-atlas/TREE.txt) · [מפתח נתיבים](.github/code-atlas/paths.tsv) · [הצהרות נבחרות](.github/code-atlas/symbols.tsv)

**בחירת גרסה** · המדריך להלן מתייחס לענף ברירת המחדל `codex/shared-torah-inspector`. לפני עריכה השוו את ענף העבודה ואת מזהה הגרסה. המפה מתעדת את מבנה הפרויקט ואינה מעניקה הרשאות כתיבה.

מדריכים נוספים למבנים אחרים באותו מאגר

- [`integration/sqc-inspector-host-059263eb` · 1ce443d71b](.github/code-atlas/product/GUIDE.md)

**davidpovarsky/TorahInspectorKit** · [עץ הגרסה](https://github.com/davidpovarsky/TorahInspectorKit/tree/2127287f537e78d3c01b062b8b46425b246274c2/) · 58 נתיבים

`codex/shared-torah-inspector` · `2127287f537e78d3c01b062b8b46425b246274c2`

מקור ההשוואה — אין מקור השוואה במרשם. בדקו היסטוריית Git, קוד מיובא ותלויות לפני עריכה.

## משימה לדוגמה · בדיקת הפעולות הזמינות בגרסת הבסיס

| תפקיד | מקום בעץ | דוגמה או הצהרה | השוואת הדוגמה |
|---|---|---|---|
| פעולות מארח | [`Sources/TorahInspectorUI/TorahInspectorHostActions.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorUI/TorahInspectorHostActions.swift) | ↩ [TorahInspectorHostActions](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorUI/TorahInspectorHostActions.swift#L3) | אין מקור להשוואה |
| מסגרת | [`Sources/TorahInspectorUI/TorahInspectorView.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorUI/TorahInspectorView.swift) | ↩ [TorahInspectorView](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorUI/TorahInspectorView.swift#L16) | אין מקור להשוואה |
| תצוגת פרטים | [`Sources/TorahInspectorUI/TorahSegmentDetailView.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorUI/TorahSegmentDetailView.swift) | ↩ [TorahSegmentDetailView](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorUI/TorahSegmentDetailView.swift#L4) | אין מקור להשוואה |

זהו ענף מוקדם. לפני ייבוא מדור חדש ודאו שהצרכן משתמש בגרסת האינטגרציה ובחוזה המתאים.

## איפה משלבים שינוי

| תפקיד | מקום בעץ | דוגמה או הצהרה | השוואת הדוגמה |
|---|---|---|---|
| נתיב | [`Sources/TorahInspectorUI/TorahInspectorRoute.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorUI/TorahInspectorRoute.swift) | ↩ [TorahInspectorRoute](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorUI/TorahInspectorRoute.swift#L3) | אין מקור להשוואה |
| קריאה | [`Sources/TorahInspectorUI/TorahSourceReaderView.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorUI/TorahSourceReaderView.swift) | ↩ [TorahSourceReaderView](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorUI/TorahSourceReaderView.swift#L56) | אין מקור להשוואה |
| יעדים | [`Package.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Package.swift) | ↩  | אין מקור להשוואה |

הטבלה מתארת סדר בדיקה מומלץ. הדוגמאות בתיקיות הן נקודות עיון. התאימו את השינוי למחלקה או לממשק הקיימים לאחר בדיקת הקריאות והבעלות.

## לפני כתיבה ובדיקות

1. בדקו את הענף ואת השינויים המקומיים. קראו את הוראות המאגר והוראות התיקיות החלות על הקובץ. [`AGENTS.md`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/AGENTS.md)
2. השוו את שורות היעד למקור ולהיסטוריה. שמרו את קוד המקור ואת החוזים הקיימים. הרחבה מקומית שייכת לשכבת הפורק. נתיב חדש או שונה אינו הוכחת בעלות.
3. ודאו שהקובץ נכלל ביעד, בחבילה או ברישום הנכון. [`Package.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Package.swift)
4. התחילו בבדיקה הקרובה לפעולה, שחזרו את המקרה המקורי והוסיפו מקרה גבול. [`Tests/TorahInspectorCoreTests/TorahInspectorCoreTests.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Tests/TorahInspectorCoreTests/TorahInspectorCoreTests.swift) · [`Tests/TorahInspectorUITests/TorahInspectorHostActionsTests.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Tests/TorahInspectorUITests/TorahInspectorHostActionsTests.swift)
5. ודאו שההפרש כולל רק את השינוי שלכם. תעדו גרסה, קבצים ובדיקות בפועל.

```sh
git status --short --branch
git rev-parse HEAD
git log -5 --oneline -- "Sources/TorahInspectorUI/TorahInspectorHostActions.swift"
git diff --check
```

## עץ ברמה העליונה

```text
  .agents/  (16)
  .codex/  (7)
  .github/  (2)
  AGENTS.md
  Package.swift
  Sources/  (16)
  Tests/  (2)
  docs/  (7)
  scripts/  (1)
  tools/  (1)
```

## אינדקס לפי שמות ונתיבים

| סוג משוער | כמות | דוגמאות |
|---|---:|---|
| בנייה וכלים | 5 | [`Package.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Package.swift) · [`scripts/validate-project-board.sh`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/scripts/validate-project-board.sh) |
| מודלים וחוזים | 2 | [`Sources/TorahInspectorCore/ProviderProtocols.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorCore/ProviderProtocols.swift) · [`Sources/TorahInspectorCore/Models.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorCore/Models.swift) |
| ניווט ופעולות | 2 | [`Sources/TorahInspectorUI/TorahInspectorRoute.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorUI/TorahInspectorRoute.swift) · [`Sources/TorahInspectorCore/TorahInspectorCoordinator.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorCore/TorahInspectorCoordinator.swift) |
| אחסון ונתונים | 1 | [`Sources/TorahInspectorCore/TorahInspectorRepository.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorCore/TorahInspectorRepository.swift) |
| מימוש נוסף | 6 | [`Sources/TorahInspectorUI/TorahInspectorHostActions.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorUI/TorahInspectorHostActions.swift) · [`Sources/TorahInspectorUI/TorahStrings.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorUI/TorahStrings.swift) |
| מסכים ותצוגה | 3 | [`Sources/TorahInspectorUI/TorahInspectorView.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorUI/TorahInspectorView.swift) · [`Sources/TorahInspectorUI/TorahSourceReaderView.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Sources/TorahInspectorUI/TorahSourceReaderView.swift) |
| בדיקות | 2 | [`Tests/TorahInspectorCoreTests/TorahInspectorCoreTests.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Tests/TorahInspectorCoreTests/TorahInspectorCoreTests.swift) · [`Tests/TorahInspectorUITests/TorahInspectorHostActionsTests.swift`](https://github.com/davidpovarsky/TorahInspectorKit/blob/2127287f537e78d3c01b062b8b46425b246274c2/Tests/TorahInspectorUITests/TorahInspectorHostActionsTests.swift) |

העץ משקף את גרסת המקור שלפני הוספת המדריך. הסיווג האוטומטי הוא כלי איתור. סימוני ההצהרות נלקחו מסריקה טקסטואלית של קובצי מפתח לפי מזהה Git. היקף הבדיקות במדריך הוא המלצה בלבד.

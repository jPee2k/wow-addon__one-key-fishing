# Verification: Reports for the Author

These are assumptions only the game can confirm. The code carries a `-- VERIFY(<id>)` marker for each one until the
author confirms it in game or accepts it without a check. The steps are in [quickstart.md](quickstart.md), "In the
game", and in `docs/checklists/author-reports.md`. Everything else of the feature (the cleaning, the exchange's copy,
the export without the report with sharing off, the harvest's sections) is proved outside the game by the tests of
[quickstart.md](quickstart.md).

| ID | Where | Assumption | How to check | Status |
|---|---|---|---|---|
| V131 | `Core/Data.lua`, `ReportPath` (used by `ns.ReportText` and `ns.ReportStackLine`) | In WoW Forever the error log's messages and stack lines name the addon's files as `Interface/AddOns/OneKeyFishing/<path>.lua:<n>` (or with `\`, or inside `[string "@..."]`, or a stack line's `[<path>.lua]:<n>`), which the cleaning turns into `<path>.lua:<n>` (research R11). If wrong: the reported entries carry no stack lines and their messages a `?` where the file was; the reports still group by context and message, with less to read. | The checklist's step 2: an entry of the error log in `/okf debug` against the own record's `r.e` in the saved file after a logout (the same entry's file and line as `<path>.lua:<n>`, its stack lines `s` present) | Confirmed 2027-01-02: the harvest's problem reports of 7 players on 1.12.0 name the addon's files and lines and carry stack lines. Before that accepted 2026-12-23 (checklist step 2 needs an entry in the error log, which was empty: checked after the release, `docs/release-plan.md`; if wrong, the reported entries carry no stack lines and a `?` where the file was: less to read, nothing private leaves, since every pass of the cleaning masks whatever form the text has) |

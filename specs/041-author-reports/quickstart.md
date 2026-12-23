# Quickstart: Reports for the Author

What proves the feature works, outside the game and in it. Formats: [data-model.md](data-model.md),
[contracts/report-format.md](contracts/report-format.md), [contracts/harvest-report.md](contracts/harvest-report.md).

## Prerequisites

- Node.js 18+, `npm install` once.
- While building, only the test files of this feature (research R12); the full `npm test` once at the end, alone.

## Outside the game

```text
npm test -- report_text        # ns.ReportText / ns.ReportStackLine: paths, quotes, non-ASCII, the cut, idempotence
npm test -- problem_report     # the build, the R3 rule, the budget, the write at a settled cast, the debug line
npm test -- report_field       # CleanReport, CleanRecord / ForSending keep r, CheckRecord ignores it, OwnSendable order
npm test -- harvest            # the problem reports and the patch report of tools/harvest.mjs
npm run check
```

Expected:

1. A handler error with a name in quotes and a UTF-8 text in its message is reported with `'?'` and `?` in their
   place, its file as `Catch/Stats.lua:120`, and no line of another addon's folder (SC-003).
2. An error of code in another addon's folder is not reported; a game-named block is.
3. Twelve log entries give the 10 newest; long ones stop at 2,048 bytes of strings (SC-004).
4. A settled cast writes `r` once; a second cast with nothing new does not rewrite it; an empty log and guard remove
   it.
5. A record over 32 KB goes without `r`, then without `k`, and its catches still go (FR-009).
6. A received record with a broken `r` is accepted, its catches counted, the broken parts gone (FR-011).
7. The harvest over test saved files prints an auction item of 3 contributions with `candidate`, groups one error from
   two contributions into one line with both counted, leaves a blocked contribution out, puts `dev` and older versions
   into the last line, and `seed/contributions.json` holds no `r` afterwards (FR-012 to FR-015).
8. The patch report: nothing with one game version; a map with a strong share change and one with a new item listed
   with `--reset`; a reset map left out (FR-016, SC-006).
9. With sharing off, the export string still holds the own record but without `r`; with sharing on it carries `r`
   (FR-003, SC-005).

## In the game (the author's checklist)

`docs/checklists/author-reports.md`, written with the code (template in `docs/checklists/README.md`):

1. With sharing on, `/okf debug`, section "Shared database": the line `report: ...` (none, or the counts).
2. If the error log holds entries of this version: after one settled cast the line counts them (at most 10); the
   saved file (after a logout) shows `r.e` with the files as `<path>.lua:<n>` (V131).
3. Sharing off: the line says `sent: no (sharing off)`. (The export without `r` is proved outside the game, T004 and
   "Expected" 9: an own export cannot be imported on the same client, and the harvest reads no export string.)
4. A friend's or the export string's record, read by `npm run harvest` from the saved file: the report shows in
   "Problem reports".

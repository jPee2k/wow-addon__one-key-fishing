# Implementation Plan: Reports for the Author

**Branch**: `041-author-reports` | **Date**: 2026-12-23 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/041-author-reports/spec.md`; the author's decisions of the quiz of
2026-12-23 (in the spec)

## Summary

The own catch record gains a report field `r` ([research.md](research.md) R1): the addon version, the auction items
the house did not answer (the scan guard, R5) and up to 10 cleaned entries of the error log (R3, R4). A new file
`CatchDB/Report.lua` builds it, and `Settle` writes it at a settled cast when it changed (R2), so it rides on the
record's version step like `k` of spec 040. Two pure helpers in `Core/Data.lua` clean the texts (paths of the addon's
folder shortened, other paths and quoted values masked, non-ASCII masked, R4). The exchange copies `r` through
`Share.CleanReport` on every path and drops it first when a record is too large, and the check never refuses a record
for it (R6). `/okf debug` shows one line and the manual says what the report holds (R10). `npm run harvest` reads the
reports of its input (never stored), prints the auction items with their players and the candidates at 3, the errors of
the two newest addon versions grouped with their players and counts (R8), and a patch report of the maps whose catch
changed in the newest game version, with thresholds set against the measured noise (R9).

## Technical Context

**Language/Version**: Lua 5.1 (WoW Forever client 1.60.1, Interface 16001); tests in fengari (Lua 5.3); the harvest in
Node.js 18+

**Primary Dependencies**: no new WoW API: the error log (`ns.GetErrors`), the scan guard (`db.scanGuard`),
`GameData.AuctionUnanswered`, `ns.version`, the exchange's record path (`CleanRecord`, `Store.ForSending`,
`OwnSendable`, the export of spec 027). No library.

**Storage**: the own record's new field `r` ([data-model.md](data-model.md)); received records keep a cleaned `r`. No
new saved key, nothing renamed or reshaped: no `DB_SCHEMA` bump. The harvest keeps nothing of the reports (FR-012).

**Testing**: while building, only the new or edited test files ([quickstart.md](quickstart.md), research R12); the full
`npm test` once, after the final review round and its fixes, alone (constitution V). New test files:
`tests/core/report_text_test.lua`, `tests/catchdb/problem_report_test.lua`, `tests/exchange/share/report_field_test.lua`; extended:
`tests/tools/harvest_test.mjs`. `npm run check` after every change.

**Target Platform**: WoW Forever (Mainline API), Windows and macOS clients

**Project Type**: game add-on (single folder `OneKeyFishing/`) and its Node tools

**Performance Goals**: one report build per settled cast (at most 30 log entries and 16 IDs, string work only); the
exchange's cleaning once per record received or sent; the harvest's patch report one pass over the stored
contributions

**Constraints**: no traffic outside the game and no personal data (constitution I): the cleaning of R4, on the build
and on every receive; no new message or limit of the exchange; the record within 32 KB (`r` dropped first); no new
visible text (the debug report is English); a new file needs a game restart (the build guarded); `Core/Data.lua`
stays pure helpers

**Scale/Scope**: new files: `CatchDB/Report.lua`, three test files, `docs/checklists/author-reports.md`,
`specs/041-author-reports/verification.md`; changed: `Core/Data.lua` (two helpers), `Core/Core.lua`
(`ns.AddonStackLine`), `Catch/Auction.lua` (`UnansweredItems`), `CatchDB/CatchDB.lua` (`WriteReport` in `Settle`),
`Exchange/Share.lua` (`CleanReport`, `CleanRecord`, `ForSending`), `Exchange/ShareNode.lua` (`OwnSendable`), `Exchange/ShareTransfer.lua` (the export without `r` with sharing off),
`Core/Debug.lua` (the line), the TOC, `tools/harvest.mjs`, `tests/tools/harvest_test.mjs`, the docs below

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I. Policy | No game action. No traffic outside the game: the report rides in the record over the exchange's one queue and budget, only while sharing is on. No personal data: item IDs, the addon version, the addon's own contexts, cleaned messages and the addon's own file lines; names, chat, other addons' paths and non-ASCII text are masked on the build and again on every receive (R4, R6). Server-facing work: none of its own | Pass |
| II. Language-independent data | Items by ID; contexts are event and module names in English; no localized name is read or sent | Pass |
| III. Safe, restorable state | No CVar, gear or camera change; the error log and the scan guard are read only; a new record field, nothing renamed or reshaped | Pass |
| IV. Verified Forever API | No new API. One assumption only the game confirms: the form of the addon's paths in the error log's messages and stacks, `VERIFY(V131)` (R11); if wrong, the report loses its stack lines and masks the file, nothing else | Pass |
| V. Checked and tested | Tests for every rule of [quickstart.md](quickstart.md), each failing before its change; only new or edited test files while building; the full suite once at the end | Pass |
| VI. Simple boundaries | The build in layer 2 (`CatchDB/Report.lua`, one module `ns.CatchDB`) reads layers 0 and 1 only (`Core`, `Catch/Auction.lua`, `GameData`); the exchange's copy in layer 2; the helpers in layer 0; the debug line through `Core/Debug.lua`, which reads every module but the UI; no message, no frame, no command | Pass |

**Post-design re-check (after Phase 1)**: unchanged. The only new cross-module calls go downward (`CatchDB` ->
`Catch/Auction.lua`, `Core`) or are runtime calls inside layer 2 (`CatchDB.DescribeReport` -> `Share.IsEnabled`).

## Project Structure

### Documentation (this feature)

```text
specs/041-author-reports/
├── spec.md                    # the spec
├── plan.md                    # this file
├── research.md                # Phase 0: decisions R1-R12
├── data-model.md              # Phase 1: r, its validation, the harvest's run-local reports, the patch finding
├── contracts/
│   ├── report-format.md       # the functions, who writes and copies r, compatibility
│   └── harvest-report.md      # the "Problem reports" and "Patch report" sections
├── quickstart.md              # what the tests prove, the in-game steps
├── verification.md            # V131 (written with the code)
├── checklists/requirements.md # the spec's quality checklist
└── tasks.md                   # Phase 2 (/speckit-tasks)
```

### Source Code (repository root)

```text
OneKeyFishing/
├── Core/Data.lua              # ns.ReportText, ns.ReportStackLine (R4; VERIFY V131)
├── Core/Core.lua              # ns.AddonStackLine: AddonLine exposed, read only (R3)
├── Core/Debug.lua             # the report line in "Shared database" (R10)
├── Catch/Auction.lua          # Auction.UnansweredItems (R5)
├── CatchDB/CatchDB.lua        # WriteReport in Settle, guarded (R2)
├── CatchDB/Report.lua         # new: BuildReport, DescribeReport (R2-R5, R10)
├── Exchange/Share.lua         # Share.CleanReport; CleanRecord and Store.ForSending copy r (R6)
├── Exchange/ShareNode.lua     # OwnSendable drops r before k (R6)
├── Exchange/ShareTransfer.lua # the export leaves r out with sharing off (R6)
├── OneKeyFishing.toc          # CatchDB\Report.lua after CatchDB\Pools.lua
└── README.md                  # the manual: the report's paragraph (R10)
tools/
└── harvest.mjs                # cleanReport, the run-local reports, "Problem reports", "Patch report" (R8, R9)
tests/
├── core/report_text_test.lua           # new
├── catchdb/problem_report_test.lua     # new
├── exchange/share/report_field_test.lua # new
└── tools/harvest_test.mjs              # edited
docs/
├── architecture/catch-db.md   # the report (CatchDB/Report.lua, r)
├── architecture/exchange.md   # r on the record's paths, the drop order
├── architecture/core.md       # the two helpers, ns.AddonStackLine
├── architecture/catch-and-stats.md # Auction.UnansweredItems
├── development.md             # the harvest's two new sections
├── checklists/author-reports.md (new), checklists/README.md (its row)
├── ROADMAP.md                 # "Reports for the author" leaves when the feature is released
CLAUDE.md                      # the CatchDB row (Report.lua), 041 in the list of features with a verification.md
CHANGELOG.md                   # under [Unreleased]: the report, the harvest sections
```

**Structure Decision**: no new area. The report is part of the catch database (it is written into the own record),
its text rules are core helpers, its transport is the existing record path, and its reading is the harvest's. No new
message, frame, setting, command or translated text.

## Complexity Tracking

No constitution violation to justify.

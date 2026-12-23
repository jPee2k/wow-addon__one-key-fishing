---

description: "Task list for spec 041: reports for the author"
---

# Tasks: Reports for the Author

**Input**: `specs/041-author-reports/` (spec, plan, research R1-R12, data-model, contracts/report-format.md,
contracts/harvest-report.md, quickstart)

**Tests**: included (CLAUDE.md, constitution V: CatchDB, Share, the core helpers and the harvest get a test when they
change; each new test fails before its change). Tests run in fengari (Lua 5.3); the addon stays free of 5.1/5.3
differences. While building, run only the test files a task adds or edits (`npm test -- <filter>`); the full
`npm test` runs once, in T040, alone.

**Paths**: addon files under `OneKeyFishing/`, tests under `tests/<area>/`, tools under `tools/`, documents in the
repository root.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an unfinished task)
- **[Story]**: US1 auction items that jam the house, US2 the errors players hit, US3 the player sees what the record
  carries, US4 the harvest's patch report

## Architecture rules for this change (CLAUDE.md, constitution I, V, VI)

- **Layers** (plan, Constitution Check VI): `CatchDB/Report.lua` is layer 2 and reads only `Core/` (layer 0),
  `GameData/` (layer 0) and `Catch/Auction.lua` (layer 1); `Exchange/Share.lua` (layer 2) calls `ns.ReportText` /
  `ns.ReportStackLine` of `Core/Data.lua` (layer 0); no layer 0 or 1 file names `CatchDB` or `Share` for the report.
  `CatchDB.private.BuildReport` is read only inside `CatchDB/`; `Core/Debug.lua` calls the public
  `CatchDB.DescribeReport()`.
- **The restart rule** (CLAUDE.md, research R2): `CatchDB/Report.lua` is a new file, loaded only after a game restart;
  `Settle`'s `WriteReport()` does nothing while `CatchDB.private.BuildReport` is nil, and `Core/Debug.lua` guards
  `ns.CatchDB.DescribeReport`.
- **The version step** (research R2): `r` is written only inside `Settle`, when the record or the report's signature
  changed since the last write (`reportWritten = { record, signature }`, as `knowledgeWritten`); nil removes it.
- **Never refuse a record for its report** (FR-011, research R6): `CatchDB.CheckRecord` and the harvest's
  `checkRecord` do not read `r`.
- **No personal data** (constitution I, FR-008): every text of a report passes `ns.ReportText` on the build, on every
  receive (`Share.CleanReport`) and in the harvest (`cleanReport`).
- **The report's rules** (data-model.md, verbatim):
  - "`v` a whole number from 1 to 1,000"; "`a` a string of 1 to 32 bytes of `[%w%.%-]`" (else the report is dropped);
  - "`u` a list; each a whole number from 1 to 2,147,483,647, distinct, at most 16 (the first 16 after sorting)";
  - "`e` a list; at most 10 entries, at most 2,048 bytes of strings (the entries past the budget dropped from the
    end)";
  - "`e[i].x`, `e[i].m` strings; cleaned again by `ReportText` (64 and 160 bytes)" (else the entry is dropped);
  - "`e[i].s` a list of strings, each kept when `^[%w_%-/]+%.lua:%d+$` and at most 80 bytes, the first 4";
  - "`e[i].n` a whole number from 1 to 1,000,000,000" (else the entry is dropped);
  - "A report left with neither `u` nor `e` is dropped. Fields this version does not know are dropped."
- **Constants**: `REPORT_FORMAT = 1`, `MAX_REPORT_ITEMS = 16`, `MAX_REPORT_ERRORS = 10`, `MAX_REPORT_ERROR_BYTES =
  2048`, `MAX_MESSAGE_BYTES = 160`, `MAX_CONTEXT_BYTES = 64`, `MAX_STACK_LINES = 4`, `MAX_STACK_LINE_BYTES = 80`,
  `MAX_IDENTIFIER_BYTES = 40`; the harvest's `CANDIDATE_PLAYERS = 3`, `CURRENT_VERSIONS = 2`, and the patch report's
  `PATCH_PLACE_BEFORE = 100`, `PATCH_PLACE_AFTER = 50`, `PATCH_SCORE = 0.4`, `PATCH_MAP_AFTER = 200`,
  `PATCH_PLAYERS = 3`, `PATCH_NEW_CATCHES = 10`, `PATCH_NEW_PLAYERS = 3`, `PATCH_NEW_BEFORE = 2000` (research R9).
- **No new text, setting, message, frame or command** (SC-007): the debug line is English; nothing goes into
  `Locales/`.
- **No `DB_SCHEMA` bump**: `r` is a new field of the record; nothing renamed or reshaped (data-model.md).
- **VERIFY marker**: V131 only (the path form of the error log's messages and stacks, `Core/Data.lua`), explained in
  `verification.md`.

---

## Phase 1: Setup

- [X] T001 Run `npm run check` and `npm test` on `041-author-reports` before any change and note the counts (Lua
  files, declared globals, tests passed, open markers) for T040
- [X] T002 Add `CatchDB\Report.lua` to `OneKeyFishing/OneKeyFishing.toc` right after `CatchDB\Pools.lua`; create
  `OneKeyFishing/CatchDB/Report.lua` with its header comment (job: the own record's report `r` of spec 041, layer 2,
  research R2-R5 and R10) and `local _, ns = ...`, `local CatchDB = ns.CatchDB`, `local P = CatchDB.private`; run
  `npm run check`

---

## Phase 2: Foundational (the text rules and the record's path for `r`)

**Purpose**: everything both P1 stories need: the cleaning helpers, the write in `Settle`, the exchange's copy of `r`,
the drop order, and the harvest's run-local reports.

### Tests (write first)

- [X] T003 [P] Create `tests/core/report_text_test.lua` for `ns.ReportText(text, maxBytes)` and
  `ns.ReportStackLine(line)` (contracts/report-format.md): `Interface/AddOns/OneKeyFishing/Catch/Stats.lua:120:
  attempt to index a nil value (field 'cells')` becomes `Catch/Stats.lua:120: attempt to index a nil value (field
  'cells')`; the `\` form and `[string "@Interface/AddOns/OneKeyFishing/Core/Core.lua"]:12:` give the same short
  path; a path of another folder becomes `?`, and so does a folder whose name begins with `OneKeyFishing` (for example
  `OneKeyFishingExtra`); a path outside any addon folder (`Interface/FrameXML/ChatFrame.lua:42:`, `Foo.lua:7`) becomes
  `?` too (FR-007); a quoted identifier stays (`'SetText'`, `"x.y"`, `'Frame:Hide'`), a quoted value becomes
  `'?'` (`'Jane Doe'`, `"hello there"`, an identifier over 40 bytes); every byte outside 0x20-0x7E becomes `?` (a
  UTF-8 name written with decimal escapes, a tab, a newline); runs of spaces fold; the cut at `maxBytes` never splits
  past the limit; a non-string gives nil; `ReportText(ReportText(s, n), n) == ReportText(s, n)` over every fixture;
  `ReportStackLine` gives `<path>.lua:<n>` with `/` for a line of the addon's own folder and nil for Blizzard's, another
  addon's and a `[C]` line, and nil for a blocked action's state line `in combat: yes, last addon menu: x 3 s ago,
  addon line: Interface/AddOns/OneKeyFishing/UI/Widgets.lua:535` (the path not at the line's start). Run
  `npm test -- report_text` (fails)
- [X] T004 [P] Create `tests/exchange/share/report_field_test.lua` for `Share.CleanReport(r)` (data-model.md "Validation",
  the rules quoted above): a good report comes back as fresh tables equal in content; not a table, a bad `v` or a bad
  `a` give nil; bad `u` entries (0, negative, fraction, over 2,147,483,647, a string, a duplicate) dropped and the rest
  sorted and cut to 16; `e` cut to 10 and to 2,048 bytes from the end; an entry without `x` or `m`, or with a bad `n`,
  dropped; bad stack lines dropped, the first 4 kept; a raw text in `m` (a quoted name, a UTF-8 byte, another addon's
  path) comes back cleaned; unknown fields gone; a report left with neither `u` nor `e` gives nil; any input type
  never raises. Plus: `CleanRecord` of a received record and `Store.ForSending` of the own record copy `r` cleaned;
  `CatchDB.CheckRecord` accepts a record whose `r` is broken (a string, a table of junk) and its catches count; a
  record without `r` (a client before 041) is accepted unchanged; `OwnSendable` with a record just over
  `MAX_RECORD_BYTES` because of `r` sends it without `r` and with `k`, one still over without `r` sends it without
  `k`, and a record that fits keeps both; the export string of spec 027 (`Share.Export`) carries `r` and its import
  keeps it; a report at every limit (16 items, 10 entries filling the 2,048 bytes, 4 stack lines of 80 bytes each
  where the budget allows, the longest `a`) adds at most 2.5 KB to the record encoded as `OwnSendable` encodes it
  (SC-004); with sharing off, the own record with `r` is neither sent to a peer nor offered (`node:OwnData`), and
  `Share.Export` still holds every own unit (the live record and one a roll kept, each with its `r`) but without `r`,
  while with sharing on each own unit keeps its `r` (FR-003, SC-005). Run `npm test -- report_field` (fails)
- [X] T005 [P] Create `tests/catchdb/problem_report_test.lua` (write part): with `CatchDB.private.BuildReport` stubbed to
  return a report, a settled cast writes `own.r`; a second settled cast with the same report does not rewrite it (the
  same table stays); a changed report is written at the next settled cast; `BuildReport` returning nil removes
  `own.r`; a roll writes `r` into the new record at its next settled cast; with `BuildReport` nil (the file not
  loaded) `Settle` writes nothing and raises nothing; nothing outside `Settle` writes `r`. Run
  `npm test -- problem_report` (fails)
- [X] T006 [P] Extend `tests/tools/harvest_test.mjs`: `cleanReport` gives the same results as the Lua fixtures of
  T003 and T004 (the same inputs written in both files); the run-local reports keep the copy of the newest unit per
  contribution ID (the higher epoch, then the higher seq) across two saved files; a blocked ID and a disputed unit are
  left out; `seed/contributions.json` written by the run holds no `r` in any contribution; a record whose `r` is
  broken is still accepted and summed. Run `npm test -- harvest` (fails)

### Implementation

- [X] T007 In `OneKeyFishing/Core/Data.lua` add `ns.ReportText(text, maxBytes)` and `ns.ReportStackLine(line)` by
  research R4 and contracts/report-format.md (paths of the addon's folder shortened; paths of another addon's folder
  and every other `<path>.lua:<n>` masked; `ReportStackLine` takes a path only at the line's start), with the constants `MAX_IDENTIFIER_BYTES = 40` and the addon's folder
  name from the TOC's `...` name (the same name `Core/Core.lua` calls `ADDON_NAME`); a
  `-- VERIFY(V131): the error log's messages and stacks name the addon's files as Interface/AddOns/OneKeyFishing/<path>.lua:<n>`
  comment at the path rule; pure functions, no WoW call. Run `npm test -- report_text` (passes)
- [X] T008 In `OneKeyFishing/Exchange/Share.lua` add `Share.CleanReport(r)` by data-model.md "Validation" (the rules
  quoted above, verbatim), using `ns.ReportText` and `ns.ReportStackLine`; `CleanRecord` and `Store.ForSending` add
  `r = CleanReport(record.r)` next to `k`. Do not touch `CatchDB/Checks.lua` (`CheckRecord` never reads `r`)
- [X] T009 In `OneKeyFishing/Exchange/ShareNode.lua` `OwnSendable`: when the encoded record is over
  `MAX_RECORD_BYTES` and `outgoing.r` is set, drop `r` and encode again; then the existing `k` step; then the existing
  refusal. Update its comment (research R6). In `OneKeyFishing/Exchange/ShareTransfer.lua` `Share.Export`: with
  `Share.IsEnabled()` false, every own unit (the live record and those a roll kept, `ExportOrder`) goes into the
  string without `r` (research R6, FR-003). Run
  `npm test -- report_field` (passes)
- [X] T010 In `OneKeyFishing/CatchDB/CatchDB.lua` add `WriteReport()` beside `WriteKnowledge()` (research R2): when
  `P.BuildReport` exists, build the report, make its signature (a plain serialization of `v`, `a`, `u`, `e` in a
  fixed order), and write `own.r` only when `reportWritten.record ~= own` or the signature changed; nil removes it;
  call it in `Settle` right after `WriteKnowledge()`. Run `npm test -- problem_report` (passes)
- [X] T011 In `tools/harvest.mjs` add `reportText`, `reportStackLine` and `cleanReport` mirroring T007 and T008
  (the same rules and constants); while reading the input, keep every accepted record's `cleanReport(record.r)` in a
  run-local map by contribution ID, the copy of the newest unit; after the read, remove `store.blocked` IDs and
  `store.disputed` units; `checkRecord` still returns `{ id, epoch, seq, proof, builds, k }` without `r`. Run
  `npm test -- harvest` (passes)

**Checkpoint**: a record can carry `r` from end to end; nothing builds one yet.

---

## Phase 3: User Story 1 - The author learns which auction items jam the house (Priority: P1) 🎯 MVP

**Goal**: the scan guard's items reach the record and the harvest prints them with their players and the candidates
at 3.

**Independent Test**: spec US1: three test records with a shared item and a single one; the harvest prints the first
with 3 players and `candidate`, the second with 1; `GameData/AuctionUnanswered.lua` unchanged.

### Tests for User Story 1 (write first)

- [X] T012 [P] [US1] Extend `tests/catchdb/problem_report_test.lua` (auction part): `Auction.UnansweredItems()` gives the
  guard's IDs of the running version sorted, without the items of `GameData.AuctionUnanswered`, the 16 lowest of more;
  an earlier version's guard gives none and is not emptied by the call; `BuildReport()` puts them into `u` with
  `v = 1` and `a = ns.version`; an empty guard and an empty error log give nil. Run `npm test -- problem_report`
  (fails)
- [X] T013 [P] [US1] Extend `tests/tools/harvest_test.mjs` (auction items): three saved files whose records report
  item A and one that reports item B print, under "Problem reports", A with `3 player(s)` and `candidate for
  GameData/AuctionUnanswered.lua`, B with `1 player(s)` and no mark, A first; one contribution in two files counts
  once; items of an older version are not listed but counted in the "Older versions" line; no report in the input
  prints no section; `OneKeyFishing/GameData/AuctionUnanswered.lua` is not written (contracts/harvest-report.md). Run
  `npm test -- harvest` (fails)

### Implementation for User Story 1

- [X] T014 [US1] In `OneKeyFishing/Catch/Auction.lua` add `Auction.UnansweredItems()` (research R5, read only like
  `Auction.Describe`: an earlier version's guard counts as empty and is left as it is), `MAX_REPORT_ITEMS = 16`
- [X] T015 [US1] In `OneKeyFishing/CatchDB/Report.lua` add `P.BuildReport()` with the auction part (`u` from
  `ns.Auction.UnansweredItems()`, `v = REPORT_FORMAT`, `a = ns.version`), nil when there is nothing to report. Run
  `npm test -- problem_report` (passes)
- [X] T016 [US1] In `tools/harvest.mjs` add the "Problem reports" heading line (the contributions with a report per
  current version and older) and the auction items list by contracts/harvest-report.md (`CURRENT_VERSIONS = 2`,
  `CANDIDATE_PLAYERS = 3`, versions ordered as `x.y.z` numbers, anything else older), printed after the outlier
  report. Run `npm test -- harvest` (passes)

**Checkpoint**: US1 works alone: a jammed item reaches the author's harvest and can be added to the bundled list.

---

## Phase 4: User Story 2 - The author sees the errors players hit (Priority: P1)

**Goal**: the addon's own error entries, cleaned, reach the record; the harvest groups them per current version.

**Independent Test**: spec US2: the same error from two records prints once with 2 players and the summed count under
its version; entries of a third, older version only in the "Older versions" line.

### Tests for User Story 2 (write first)

- [X] T017 [P] [US2] Extend `tests/catchdb/problem_report_test.lua` (error part, `ns.GetErrors()` filled through
  `ns.Safe` and `ns.RecordEntry` as `tests/core/errors_test.lua` and `blocked_test.lua` do): a handler error of the
  addon's file is reported with `x`, the cleaned `m`, at most 4 stack lines of the addon's folder and `n`; an error
  whose first addon-folder stack line is another addon's folder (an extension point's handler failing in its own file,
  with Core's dispatch lines after it) is not reported; `ADDON_ACTION_BLOCKED` / `ADDON_ACTION_FORBIDDEN` entries are
  reported even with no addon line in their stack; `INTERFACE_ACTION_BLOCKED` is reported with its lead as the
  cleaned message; the blocked entries' first stack line (`in combat: ...`) is not a stack line in the report; twelve
  entries give the 10 newest, newest first; long entries stop at 2,048 bytes of strings; a quoted name and a UTF-8
  text in a message come out masked (SC-003); the error log itself is unchanged after the build. Run
  `npm test -- problem_report` (fails)
- [X] T018 [P] [US2] Extend `tests/tools/harvest_test.mjs` (errors): two contributions with the same context,
  message and first stack line on `1.12.0` print one line `2 player(s), <sum>x` with the stack line below; a third
  contribution on `1.11.1` prints under "Errors of 1.11.1"; `1.10.0` and `dev` go into "Older versions" with their
  entry and contribution counts; groups ordered by players, then count; the newest version first. Run
  `npm test -- harvest` (fails)

### Implementation for User Story 2

- [X] T019 [US2] In `OneKeyFishing/Core/Core.lua` expose `ns.AddonStackLine = AddonLine` (read only, no change of
  its logic), placed after `AddonLine`'s definition with a comment naming spec 041 research R3
- [X] T020 [US2] In `OneKeyFishing/CatchDB/Report.lua` add the error part to `P.BuildReport()` (research R3, R4): walk
  `ns.GetErrors()` from the newest; take an entry whose context is `ADDON_ACTION_FORBIDDEN`, `ADDON_ACTION_BLOCKED` or
  `INTERFACE_ACTION_BLOCKED`, or whose `ns.AddonStackLine(entry.stack)` is not nil; make `{ x = ReportText(context,
  64), m = ReportText(message, 160), s = the first 4 non-nil ReportStackLine of its stack lines, n = count }`, the
  entry dropped when `x` or `m` is nil; stop at 10 entries or when the next would take the strings over 2,048 bytes.
  Run `npm test -- problem_report` (passes)
- [X] T021 [US2] In `tools/harvest.mjs` add the per-version error groups and the "Older versions" line by
  contracts/harvest-report.md. Run `npm test -- harvest` (passes)

**Checkpoint**: US1 and US2 work together: the author's harvest shows jammed items and errors without a player
writing a report.

---

## Phase 5: User Story 3 - The player knows what their record carries (Priority: P2)

**Goal**: one debug line and the manual's paragraph.

**Independent Test**: spec US3: with entries and a guard item, a settled cast, then `/okf debug` names the counts;
with sharing off the line says the report is not sent.

### Tests for User Story 3 (write first)

- [X] T022 [P] [US3] Extend `tests/catchdb/problem_report_test.lua` (debug line; the test sets the own record's `r`
  directly, so it needs neither US1 nor US2): `CatchDB.DescribeReport()` gives `report: none` without `r`; `report: 2 error(s), 1 auction item(s) in the own record; sent: yes` with sharing on;
  `...; sent: no (sharing off)` with it off; and `Core/Debug.lua`'s "Shared database" section holds the line; with
  `CatchDB.DescribeReport` nil the section holds `report: not loaded (restart the game)` and raises nothing. Run
  `npm test -- problem_report` (fails)

### Implementation for User Story 3

- [X] T023 [US3] In `OneKeyFishing/CatchDB/Report.lua` add `CatchDB.DescribeReport()` (research R10; sharing state
  from `ns.Share.IsEnabled()`, read at call time)
- [X] T024 [US3] In `OneKeyFishing/Core/Debug.lua` section "Shared database" add the line before Share's lines,
  guarded for the missing file. Run `npm test -- problem_report` (passes)
- [X] T025 [P] [US3] `OneKeyFishing/README.md` (the player manual), the catch exchange part: a paragraph on the report
  (FR-017): with catch sharing on, the record also carries the addon version, the auction items the house did not
  answer and up to 10 of the addon's own error entries, cleaned; never names, chat, positions beyond the catch data,
  other addons' code or paths; sharing off stops it, also in an export string; `/okf debug` shows what it carries
- [X] T026 [P] [US3] `CHANGELOG.md` under `[Unreleased]`, Added: with catch sharing on, the record carries a small
  problem report for the author (auction items that jam the house, the addon's own errors, cleaned of anything
  personal); `/okf debug` shows it

**Checkpoint**: the player can see what the report holds; no new setting or translated text.

---

## Phase 6: User Story 4 - The harvest shows the maps a game patch changed (Priority: P3)

**Goal**: the "Patch report" section of `npm run harvest`.

**Independent Test**: spec US4: a map with a strong share change and a map with a new item listed with `--reset`, an
unchanged map not, a reset map left out after `--reset`.

### Tests for User Story 4 (write first)

- [X] T027 [P] [US4] Extend `tests/tools/harvest_test.mjs` (patch report, contracts/harvest-report.md and data-model.md
  "The patch finding"): contributions of one game version print nothing; two versions with a map whose places swap
  their main fish list it with its score, places, catches before and after, contributions and the `--reset` line; a
  map with a new item of 10 catches from 3 contributions on 2,000 catches before is listed with the item; 9 catches,
  2 contributions or 1,999 before are not; a score of 0.4 at 200 catches after from 3 contributions is listed, 0.39,
  199 or 2 contributions not; places under 100 before or 50 after are not compared; a map reset to the newest version
  is left out, and a map reset to an older version compares only from its reset on; blocked and disputed
  contributions do not count; the largest score first, maps listed only for new items last. Run
  `npm test -- harvest` (fails)

### Implementation for User Story 4

- [X] T028 [US4] In `tools/harvest.mjs` add `patchReport(store, newest)` by research R9 with the `PATCH_*` constants
  at the top of the file, over `included(store)`, the items' catches read from the cell's `i` (`entry["1"]` of each
  item, as `checkItems` reads it), and print it after "Problem reports" with the heading naming the thresholds. Run `npm test -- harvest`
  (passes)

**Checkpoint**: all four stories work.

---

## Phase 7: Polish & Cross-Cutting Concerns

- [X] T029 [P] Update `docs/architecture/catch-db.md` (a section "The report (`CatchDB/Report.lua`, spec 041)": `r`,
  what writes it and when, `BuildReport`, `DescribeReport`, the R3 rule), `docs/architecture/exchange.md` (spec 041:
  `CleanReport` on `CleanRecord` and `Store.ForSending`, `r` before `k` in `OwnSendable`, the export without `r` with
  sharing off (`Share.Export`), a client before 041 drops `r`), `docs/architecture/core.md` (`ns.ReportText`, `ns.ReportStackLine`, `ns.AddonStackLine`; the error log is read
  by the report), `docs/architecture/catch-and-stats.md` (`Auction.UnansweredItems`)
- [X] T030 [P] `docs/development.md` "`npm run harvest`": the two new sections, the reports read only from the run's
  input and never kept, the patch report's thresholds as constants in `tools/harvest.mjs`; the `harvest.mjs` header
  comment likewise
- [X] T031 [P] Update `CLAUDE.md`: the `CatchDB/` row of the module table gains `CatchDB/Report.lua` (the own record's
  problem report `r`, spec 041); a cross-module rule: "The own record's report `r` (spec 041) is written only by
  `CatchDB`'s `Settle`; the exchange copies it only through `Share.CleanReport`, and no check refuses a record for it;
  with sharing off it leaves the client by no path, the export string included; its texts pass `ns.ReportText`"; 041 in the list of features with a `verification.md`
- [X] T032 [P] Create `specs/041-author-reports/verification.md` with V131 (what, where, how to check, what happens if
  it is wrong; research R11)
- [X] T033 [P] Create `docs/checklists/author-reports.md` from the template in `docs/checklists/README.md` with the
  steps of `quickstart.md` "In the game" (each with its V reference and `Noted: ____`), and its row in
  `docs/checklists/README.md`; every chat command in it (`/run`, `/dump`) counted with a tool and at most 255
  characters, a longer one split into several (CLAUDE.md)
- [X] T034 [P] `docs/ROADMAP.md`: keep "Reports for the author" until the release (T042)
- [X] T035 Search for every other reader and writer of the record's fields (`grep -nE "CleanRecord|ForSending|OwnSendable|\.k\b|checkRecord"`
  in `OneKeyFishing/` and `tools/`) and confirm each copies or ignores `r` as research R6 says; confirm
  `CatchDB.private.BuildReport` is read only in `CatchDB/` and no file of layers 0 or 1 names `CatchDB` or `Share`
- [X] T036 Confirm no report field can carry personal data: grep the addon's `error(` / `assert(` / `ns.RecordEntry(`
  texts and every `ns.Safe(` context (`"menu " .. name`, `"/okf " .. name` and the rest) again for values of the
  player, chat, player input or another addon (research R4's list; a context built from a name must take it from the
  addon's code or a found command, never from raw input); confirm the author's private
  build is not named anywhere in the diff
- [X] T037 Dead code and duplicates check over the diff (one copy of the text rules in Lua, `Core/Data.lua`, and one in
  the harvest; no second copy of `AddonLine`)
- [X] T038 Review rounds by the review-fix loop (real holes only; blocker, high, medium and real lows fixed in the
  loop; each fix with a test that fails without it); one commit after the final round, only when the author asks
- [X] T039 `npm run check`
- [X] T040 `npm test`, once, alone, after the final review round; compare with T001 (the new tests added; V131 the only
  new `VERIFY` marker)
- [X] T041 Hand the in-game checklist `docs/checklists/author-reports.md` to the author, one check per message; record
  the results in `verification.md` and `docs/forever-api.md`; remove the marker only after the author's confirmation
  or acceptance
- [ ] T042 After the checks: the author decides the release; `docs/ROADMAP.md` loses "Reports for the author" at the
  release

---

## Dependencies & Execution Order

- **Setup** (T001, T002) first.
- **Phase 2** before every story: T007 (the helpers) before T008 and T011; T008 before T009; T010 needs T002.
- **US1** (Phase 3) needs Phase 2. **US2** (Phase 4) needs Phase 2 and T015 (the build it extends). **US3** (Phase 5)
  needs only Phase 2 (its test sets `r` directly). **US4** (Phase 6) needs only T001 (it reads the stored
  contributions, not the reports).
- Shared files are edited in task order, no [P] between them: `CatchDB/Report.lua` (T002, T015, T020, T023),
  `tests/catchdb/problem_report_test.lua` (T005, T012, T017, T022), `tests/tools/harvest_test.mjs` (T006, T013, T018, T027),
  `tools/harvest.mjs` (T011, T016, T021, T028).
- **Polish** after the stories it describes; T035-T040 after all stories; T041 and T042 last.

### Parallel opportunities

- Phase 2 tests T003-T006 together (four files).
- US1: T012 and T013 together; T014 beside T016.
- US2: T017 and T018 together; T019 beside T021.
- US3: T025, T026 beside T023-T024.
- US4: the whole phase beside US1-US3 once T011 is done (only `tools/harvest.mjs` and its test, edited after T021 in
  task order, or before US1's harvest tasks if done first).
- Documents T029-T034 together.

### Parallel example: User Story 1

```text
T012 catchdb/problem_report_test (auction part)   T013 harvest_test (auction items)
then: T014 Auction.UnansweredItems -> T015 BuildReport (u)
      beside them: T016 harvest "Problem reports" + auction items
```

## Implementation Strategy

1. **MVP = Phases 1-3 (US1)**: the jammed auction items reach the author's harvest; the record path of `r` (Phase 2)
   is in place for the rest.
2. **US2**: the error entries, cleaned, on the same path.
3. **US3**: the debug line, the manual and the changelog (the definition of done needs them in the same commit as the
   feature).
4. **US4**: the patch report, a tool change only.
5. **Polish**: documents, the checklist, the review loop and one commit after its final round when the author asks;
   then the author's checks in game. `npm run build` refuses open `VERIFY` markers: V131 is checked or accepted
   first, or the author forces the build.

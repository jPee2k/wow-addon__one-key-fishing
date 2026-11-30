---

description: "Task list for spec 032: honest misses"
---

# Tasks: Honest Misses

**Input**: `specs/032-honest-misses/` (spec with clarifications Q1-Q4, plan, research R1-R12, data-model,
contracts/catch.md, quickstart, verification V86-V87)

**Tests**: included (CLAUDE.md, constitution V: Catch, Stats, CatchDB, Share and the statistics window logic get a
test when they change; each new test fails on the code of 1.8.0). Tests run in fengari (Lua 5.3); the addon stays
free of 5.1/5.3 differences.

**Paths**: addon files under `OneKeyFishing/`, tests under `tests/<area>/`, documents in the repository root.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an unfinished task)
- **[Story]**: US1 a recast is not a miss in my statistics, US2 an honest miss rate for a place, US3 shared data stays
  valid for every client

## Architecture rules for this change (CLAUDE.md, constitution III, V, VI)

- **The judgment lives in `Catch/Catch.lua`** (layer 1) in a new module table `ns.Catch`; its listeners ask
  `ns.Catch.IsCut(castID)` inside their `FISH_MISSED` handler (research R2), as `Camp.CastMask(castID)` is asked.
  `FISH_MISSED (castID)` and `FISH_CAUGHT` keep their arguments; no new message.
- **`m` keeps its meaning** ("casts without loot"): a cut cast settles exactly as a miss today plus `u + 1` (research
  R3). Weights (`Casts = x + m`), `MIN_CAST_SECONDS`, `n`, `t`, `tc`, the record checks `seq <= c + m` and
  `t <= STEP_SECONDS * seq`, and the harvest's `c + m <= t` are not touched (FR-011).
- **The rule of `u`** (data-model.md, verbatim): "`0 <= u <= m`; absent reads 0; written once above 0";
  "`0 <= u <= part.m`; Σ parts' `u` <= cell `u`; `cell.u - Σ u <= cell.m - Σ m`". Not in `p`, not in `l`.
- **The margin** `END_MARGIN_MS = 1000`: a stop at `stopMS >= endMS - 1000` ran out (research R1).
- **Runtime only**: `UnitChannelInfo`, `GetTime` are read in handlers, never while the files load; both are in
  `.luacheckrc` already (no new API global).
- **Texts** (research R8): `L["Cut short"]`, `L["Casts you ended before the game did: a recast, a step, another
  spell."]`, `L["Casts the game ended without loot: no fish hooked, or the line ran out. Not those you cut short."]` (the last
  replaces `L["Casts that ended without loot."]`, which leaves all ten locale files). Nine translations each in the
  same change; no `L[...]` while the files load (the rows are built in `BuildRows()`).
- **VERIFY markers**: `-- VERIFY(V86): <what>` at the judgment in `Catch/Catch.lua`; V87 is accepted
  (verification.md) and needs no marker.
- **No `DB_SCHEMA` bump**: `u` and `cut` are new counts read with a default.

---

## Phase 1: Setup

- [X] T001 Run `npm run check` and `npm test` on `032-honest-misses` before any change and note the counts (files,
  globals, tests passed) for T046

---

## Phase 2: Foundational (the judgment of a cast)

**Purpose**: `ns.Catch.IsCut(castID)` and `CatchDB`'s `AddCounts` with `u`, which every story uses.

**⚠️ CRITICAL**: no user story work begins before this phase is done.

### Tests (write first; they fail on 1.8.0)

- [X] T002 [P] Create `tests/catch/cut_test.lua` (`load_addon()`, `channel_info` from `tests/wow.lua` with
  `endTimeMs` as the 5th value, `advance`): (a) an early stop with no loot and no fish line is cut
  (`ns.Catch.IsCut(id) == true`), `FISH_MISSED` still fires once for it; (b) a fish line (`UI_INFO_MESSAGE` 417
  `ERR_FISH_NOT_HOOKED`) before the stop gives a miss; (c) a stop at `endMS - 999` and one at `endMS + 1700` give a
  miss, one at `endMS - 1001` a cut; (d) `channel_info` nil at the start (unknown end) gives a miss; (e) a secret
  `endTimeMs` (marked in the stub's `secret_values`) gives a miss; (f) loot within `LOOT_GRACE` stays a catch and
  `IsCut` is false; (g) a recast: `FISHING_CAST_STOP` of cast 1 and `FISHING_CAST_START` of cast 2 in the same
  frame with a new `channel_info` keep cast 1's end; (h) a fish line named for cast 2 does not make cast 1 a miss;
  (i) `IsCut` answers for the last 10 judged casts and false for older ones; (j) a channel picked up after a
  `/reload` (`channel_info` set before `enter_fishing_mode()` of `tests/wow.lua`, whose `Action.Enable` fires
  `FISHING_CAST_START` for the running channel) reads its end and is judged by the same rule
- [X] T003 [P] Extend `tests/catch/cut_test.lua` with `ns.Catch.Describe()`: at most 5 lines, newest first, each
  `cast <n>: <catch|miss|cut>, stop <±ms> ms to the end` or `..., end unknown`, with `, fish line` when one came

### Implementation

- [X] T004 In `OneKeyFishing/Catch/Catch.lua` add `local Catch = {}`, `ns.Catch = Catch`, `KEEP_CASTS = 10`,
  `END_MARGIN_MS = 1000`, and per-cast state `casts[castID] = { endMS, stopMS, line }`: in the existing
  `FISHING_CAST_START` handler read `select(5, UnitChannelInfo("player"))` (nil when not a number or
  `ns.IsSecret`), in `FISHING_CAST_STOP` set `stopMS = GetTime() * 1000`; drop entries older than `castID -
  KEEP_CASTS`. In `OnGameLine`, where `FISH_ESCAPED` fires, also set `casts[castID].line = true` (the same cast it
  names). Update the file's header comment
- [X] T005 In `OneKeyFishing/Catch/Catch.lua` judge the cast in the `LOOT_GRACE` timer right before
  `ns.Fire("FISH_MISSED", stoppedID)` (research R1, in this order: line -> miss; end unknown -> miss;
  `stopMS >= endMS - END_MARGIN_MS` -> miss; else cut), store `judged[stoppedID]`, and add the comment
  `-- VERIFY(V86): the spike's rule holds in play (a press without a catch shows a fish line before the stop, a
  channel that runs out stops no earlier than 1 s before its end, any other early stop is the player's)`. In the
  `LOOT_READY` handler record `judged[castID] = "catch"`. Add `Catch.IsCut(castID)` (`judged[castID] == "cut"`) and
  keep `judged` to the last `KEEP_CASTS`
- [X] T006 In `OneKeyFishing/Catch/Catch.lua` keep the last 5 judged casts `{ castID, result, offsetMS, line }`
  (offset = `stopMS - endMS`, nil when the end is unknown) and add `Catch.Describe()` returning the lines of T003
  (English, `math.floor` of the offset with its sign)
- [X] T007 In `OneKeyFishing/CatchDB/CatchDB.lua` `AddCounts(target, cell, factor)` also adds
  `(tonumber(cell.u) or 0) * factor` into `target.u` (`target.u = (target.u or 0) + ...`), so `CheckBonusParts` and
  the views sum it; no other change to `AddCounts`

**Checkpoint**: T002-T003 pass; `npm test` otherwise unchanged (an unknown end is a miss, so the existing tests that
fire `FISHING_CAST_START` without `channel_info` still see misses).

---

## Phase 3: User Story 1 - A recast is not a miss in my statistics (Priority: P1) 🎯 MVP

**Goal**: "Nothing caught" counts only the game's misses; a "Cut short" row shows the cut casts; no notice for them;
`/okf debug` shows the last 5 judgments.

**Independent Test**: spike cases 1 to 7 in game give the "After this spec" column; in the tests, a cut cast adds to
`cut` and not to `misses` and shows no notice.

### Tests for User Story 1 (write first; they fail on 1.8.0)

- [X] T008 [P] [US1] Create `tests/catch/stats_cut_test.lua`: with fishing mode on, a cut cast (early stop,
  `channel_info` set) adds 1 to `cut` of the session, zone and total buckets and nothing to `misses`; a miss adds to
  `misses`; `casts` counts both at the start; `bonusCasts` as today (pattern of `tests/catch/stats_bonus_test.lua`);
  a bucket without `cut` (saved by 1.8.0) reads 0 and gets 1 on the first cut cast
- [X] T009 [P] [US1] Create `tests/ui/toast_cut_test.lua` (pattern of `tests/ui/toast_bonus_test.lua`): a cut cast
  shows no "Nothing caught" toast, a miss shows one
- [X] T010 [P] [US1] Update and extend `tests/ui/stats_layout_test.lua` (its assertions pin the 1.8.0 geometry; the
  new numbers follow `Layout` in `UI/StatsFrame.lua`, the layout is not bent to keep the old ones): the header comment
  "8 lines instead of 6" becomes "instead of 5"; the row list `casts, catches, misses, catchesPerHour` becomes
  `casts, catches, misses, cut, catchesPerHour` (18 px apart); with the four optional rows hidden `itemsHeader` at
  -378 (was -360), `topCount == 8`, the 8th line at -378 - 8 * 18 - 2, Zones at -378 - 9 * 18 - 12 = -552 (was -534),
  the window 736 high; the `cut` row is shown (the case with every row shown is tested in
  `tests/ui/stats_window_test.lua`, T011)
- [X] T011 [P] [US1] Update and extend `tests/ui/stats_window_test.lua`: the `cut` row's cells show the buckets' `cut`
  (0 for an old bucket), "Nothing caught" shows `misses`. Its three geometry tests pin 1.8.0 and take the numbers of
  `Layout` with the always-shown row (the layout is not bent to keep the old ones): "the camp bonus rows end the
  Results block" (only the camp bonus rows shown) `itemsHeader` -414 (was -432 + 36), `topCount == 7` (was 8, its
  title "8 lines" becomes "7 lines"), Zones -570 unchanged; "with every row shown the places are those of 1.8.0"
  `itemsHeader` -450 (was -432), `topCount == 5` (was 6, its title "lists 6" becomes "lists 5"), Zones -570
  unchanged; "a reset hides the four rows again" `itemsHeader` -378 (was -360), `topCount == 8`
- [X] T012 [P] [US1] Extend `tests/core/report_sections_test.lua`: the `/okf debug` report has a "Casts" section with
  `Catch.Describe()`'s lines (and "none" when no cast was judged)

### Implementation for User Story 1

- [X] T013 [US1] In `OneKeyFishing/Catch/Stats.lua`: `NewBucket()` gets `cut = 0` (comment beside the spec 020/028
  fields: missing in an older bucket, read as 0); the `FISH_MISSED` handler does `Add(ns.Catch.IsCut(castID) and
  "cut" or "misses", 1)` and keeps `AddBonus(castID, nil)`
- [X] T014 [US1] In `OneKeyFishing/UI/StatsFrame.lua` `BuildRows()`: after the `misses` row add `{ key = "cut",
  label = L["Cut short"], tip = L["Casts you ended before the game did: a recast, a step, another spell."], text =
  function(c) return tostring(c.bucket.cut or 0) end }`; change the `misses` row's tip to `L["Casts the game ended
  without loot: no fish hooked, or the line left until it ran out."]`; set `TOP_ITEMS = 5` and update its comment
  and `Layout`'s comment (every row shown keeps the places of 1.5.0 to 1.8.0)
- [X] T015 [P] [US1] In `OneKeyFishing/UI/Toast.lua` the `FISH_MISSED` handler takes `castID` and returns at once when
  `ns.Catch.IsCut(castID)`
- [X] T016 [P] [US1] In `OneKeyFishing/Core/Debug.lua` add a "Casts" section beside Camp's and Luremaster's, printing
  `ns.Catch.Describe()` (or "none")
- [X] T017 [P] [US1] In the ten `OneKeyFishing/Locales/*.lua` files: add `"Cut short"` and `"Casts you ended before
  the game did: a recast, a step, another spell."`, replace `"Casts that ended without loot."` by `"Casts the game
  ended without loot: no fish hooked, or the line left until it ran out."` (enUS the keys, nine translations in the
  style of each file's neighbouring statistics texts)

**Checkpoint**: T008-T012 pass; the statistics window and the notice are honest for new casts.

---

## Phase 4: User Story 2 - An honest miss rate for a place (Priority: P1)

**Goal**: a cut cast is recorded with `u`; "Catch here" shows `(m - u) / (x + m - u)`.

**Independent Test**: a cell with 10 catches, 20 misses, 15 cut gives a miss rate of 5 / 15; the same cell without
`u` gives 20 / 30.

### Tests for User Story 2 (write first; they fail on 1.8.0)

- [X] T018 [P] [US2] Create `tests/catchdb/cut_recording_test.lua` (pattern of
  `tests/catchdb/bonus_recording_test.lua`): a cut cast writes `m + 1`, `u + 1`, its seconds into `t`, `px`/`py` and
  `a` as a miss does, into the own record and `mine`; under a camp bonus the part of its mask gets `m + 1`, `u + 1`;
  a miss writes no `u` (the field stays absent); the own record still passes `CatchDB.CheckRecord` after T027
- [X] T019 [P] [US2] Create `tests/catchdb/cut_views_test.lua` (pattern of `tests/catchdb/skill_misses_test.lua` and
  `bonus_views_test.lua`): the miss rate is `(m - u)` over `(x + m - u)` for the own data, another player's part
  (same cast factors) and a seed cell; a cell without `u` gives today's rate; `missLittleData` counts catches plus
  honest misses; under a water filter no rate; under a bonus filter the part's `u`; `view.misses == raw.m - raw.u`;
  the weights, `catchesPerHour` and `seconds` equal those of the same data without `u`

### Implementation for User Story 2

- [X] T020 [US2] In `OneKeyFishing/CatchDB/CatchDB.lua` `Settle(cast, caught, castID, talent, cut)`: for a miss
  (`caught == nil`) with `cut`, each target (the cell and the bonus part) gets `target.u = (target.u or 0) + 1`
  beside `target.m + 1`; update the function's comment (the field rule, data-model.md)
- [X] T021 [US2] In `OneKeyFishing/CatchDB/Events.lua` the `FISH_MISSED` handler calls
  `Settle(cast, nil, castID, nil, ns.Catch.IsCut(castID))`; `BonusPart` creates parts as `{ c = 0, m = 0, i = {} }`
  (no `u` until a cut cast)
- [X] T022 [US2] In `OneKeyFishing/CatchDB/Views.lua`: `NewSum()` and the `weighted` / `raw` tables of `BuildView`
  and the outputs of `ThroughBonus` start `u = 0`; `ThroughWater` returns `u = 0` with its `m = 0`; `MissNumbers`
  returns honest misses `m - u` over `Casts(sum) - u` per part with the same `castFactors`, and raw casts
  `RawCatches(sum) + rawMisses - rawCut`; `view.misses = raw.m - raw.u`; `Casts(cell)` and the other readers of `m`
  stay as they are (comment why, FR-011)
- [X] T023 [US2] In `OneKeyFishing/CatchDB/Views.lua` `CatchDB.DescribeBonusParts` adds `/ %d cut` to a part's line
  when its `u` is above 0 (the debug report of the place, FR-016: the report shows the cut casts where they are
  recorded too)

**Checkpoint**: T018-T019 pass; "Catch here" shows an honest rate for new data.

---

## Phase 5: User Story 3 - Shared data stays valid for every client (Priority: P1)

**Goal**: checks refuse a bad `u`; the exchange, import and harvest keep it; 1.8.0 clients accept the records.

**Independent Test**: an updated record passes the current checks and those of 1.8.0 (u dropped, totals kept); a cut
count above its misses is refused; the harvest keeps `u <= m` after scaling.

### Tests for User Story 3 (write first; they fail on 1.8.0)

- [X] T024 [P] [US3] Create `tests/catchdb/cut_check_test.lua` (pattern of `tests/catchdb/bonus_check_test.lua`): a
  valid `u` passes, a cell without `u` passes; refused with its reason: `u` not a count, `u > m`, a part's `u` not a
  count, a part's `u > part.m`, Σ parts' `u > u`, the rest's `u >` the rest's `m`
- [X] T025 [P] [US3] Create `tests/exchange/share/cut_clean_test.lua` (pattern of
  `tests/exchange/share/bonus_clean_test.lua` and `bonus_old_client_test.lua`): `CleanCell` keeps `u` and a part's
  `u`; a copy without `u` (as 1.8.0 cleans it) keeps `c`, `m`, `t` and passes `CheckRecord` under the same seq; an
  export string of a record with `u` imported by `Share.Import` keeps `u`
- [X] T026 [P] [US3] Extend `tests/tools/harvest_test.mjs`: `checkCell` refuses each broken rule of T024; a
  contribution with `u` is summed into the seed cell; weighted (`missFactor` below 1) the seed cell and each part
  keep `u <= m` and the rest's `u <=` the rest's `m`; `cellLines` writes `u = n` after `m` only when above 0 (cell
  and part head); the written seed reads back and passes `checkCell`

### Implementation for User Story 3

- [X] T027 [US3] In `OneKeyFishing/CatchDB/Checks.lua` `CheckCell`: `u` nil or `IsCount(u) and u <= m`, else
  `"the cut casts do not fit the misses"`; `CheckBonusParts`: each part's `u` nil or a count `<= part.m`
  (`"bonus part <key>: the cut casts do not fit"`), after the sum `sum.u <= (cell.u or 0)` and
  `(cell.u or 0) - sum.u <= cell.m - sum.m` (`"no bonus: the cut casts do not fit"`)
- [X] T028 [US3] In `OneKeyFishing/Exchange/Share.lua` `CleanCell` copies `u`, `CleanPart(part, withMisses)` copies
  `u` with `m` (only for `q`'s parts); update the comments (a client before 032 drops `u` and relays the totals)
- [X] T029 [US3] In `tools/harvest.mjs`: `checkCell` / `checkBonusParts` mirror T027 with the same reasons;
  `cleanCell` keeps `u` and a part's `u`; `sumContributions` sums `u` like `m` (cell and `q` totals); `scaleCell`
  and `scaleBonusCell` scale `u` by `missFactor` and clamp it to the scaled `m` (per part, and the rest to the
  rest's `m`); `cellLines` writes `u` after `m` when above 0, in a part's head too. `u` (and a part's `u`) is set
  only when the source has it as an own property and it is above 0 (in `cleanCell`, the sums and the scaled cells),
  so a cell without cut casts keeps exactly the keys of 1.8.0 (`tests/tools/harvest_test.mjs` "a cell's extra fields
  stay out of the contributions": `c, i, m, t`) and `seed/contributions.json` does not change for it
- [X] T030 [US3] In `tests/catchdb/seed_test.lua` (or a new case beside it) check that every cell of the bundled
  `OneKeyFishing/CatchDB/SeedData.lua` (no `u` yet) still passes `CheckCell` after T027, and run `npm test`

**Checkpoint**: T024-T026 pass; records with `u` are valid everywhere.

---

## Phase 6: Polish & Cross-Cutting Concerns

- [X] T031 [P] `docs/architecture/catch-and-stats.md`: Catch's judgment (the rule, the margin, the end per cast),
  `ns.Catch.IsCut` / `Describe`, `FISH_MISSED` "every cast without loot, ask `Catch.IsCut`", Stats' `cut`, the row
- [X] T032 [P] `docs/architecture/catch-db.md`: the cell's `u` and `q[mask].u` (rules, inclusive in `m`, what reads
  `m` unchanged), `Settle`'s `cut`, the honest miss rate, `DescribeBonusParts`
- [X] T033 [P] `docs/architecture/exchange.md`: `CleanCell` / `CleanPart` keep `u`; the old-client limit (as `q`, `l`); the
  hourly limits and the record budget do not change (`u` adds a few bytes per cell)
- [X] T034 [P] `docs/architecture/ui.md` (the "Cut short" row, `TOP_ITEMS` 5, the notice) and
  `docs/architecture/core.md` (the report's "Casts" section; the saved fields' row `stats`: "since spec 032 `cut`,
  read as 0 when missing")
- [X] T035 `CLAUDE.md`: the module row of `Catch/Catch.lua` (`ns.Catch`: the judgment, `IsCut`, `Describe`); the
  `FISH_MISSED` message line ("every cast without loot; a cut cast is told by `ns.Catch.IsCut(castID)`"); a
  cross-module rule beside `Camp.CastMask`: "Whether a cast without loot was cut short is asked from
  `ns.Catch.IsCut(castID)` (Stats, CatchDB/Events, Toast), never sent in a message; a cell's cut count `u` is
  inclusive in `m` (and in each `q` part), `m - u` are the honest misses, and nothing else that reads `m` changes"; add
  032 to the features with a `verification.md`
- [X] T036 [P] `CHANGELOG.md` under `[Unreleased]` (1.8.1, beside spec 031's lines): Fixed: a cast you cut short (a
  recast, a step, another spell) no longer counts as "Nothing caught" and shows no notice; the statistics window has
  a "Cut short" row; "Catch here"'s miss rate counts only the casts the game ended (older data keeps its old misses);
  `/okf debug` shows the last casts' judgments
- [X] T037 [P] `OneKeyFishing/README.md` (player manual): the statistics rows ("Nothing caught", "Cut short") and the
  miss rate of "Catch here"
- [X] T038 [P] Create `docs/checklists/honest-misses.md` from the template in `docs/checklists/README.md` with the
  steps of `quickstart.md` "In game" (step 5's sum holds for the session's finished casts; each with its V86 reference and a `Noted: ____`), and add its row to
  `docs/checklists/README.md`
- [X] T039 [P] `docs/ROADMAP.md`: remove the "Honest misses" item (the feature is built); in "Interface optimization"
  the sentence "with all four rows hidden, Zones moves up 36 px" becomes 18 px, and the always-shown "Cut short" row
  is named among the table's rows; keep the cross-reference in `docs/fishing-investigation.md` pointing at the
  CHANGELOG instead of the ROADMAP item
- [X] T040 Search the addon and the tools for every other reader of `m` or `misses` (`grep -nE "\.m\b|misses"`
  in `OneKeyFishing/` and `tools/`) and confirm each is in FR-010 (honest) or FR-011 (unchanged); fix any missed;
  confirm that `Fishing/Sound.lua` and the catch notices listen to no `FISH_MISSED` (FR-015)
- [X] T041 Dead code and duplicates check over the diff (no unused local, no second copy of the judgment or of the
  `u` rules outside Checks and harvest)
- [X] T042 `npm run check` and `npm test`; compare with T001 (the new tests added, V86 the only new `VERIFY`; V88 added in review round 4)
- [X] T043 Hand the in-game checklist `docs/checklists/honest-misses.md` to the author (V86); record the results in
  `verification.md` and `docs/forever-api.md` if anything new is seen

---

## Dependencies & Execution Order

- **Phase 1 -> Phase 2**: the judgment (T004-T006) and `AddCounts` (T007) before any story.
- **US1** (Phase 3) needs only Phase 2. **US2** (Phase 4) needs Phase 2; T018's last check needs T027 (US3).
- **US3** (Phase 5) needs T007; T025's import case needs T020 to write `u`, or builds the record by hand.
- **Polish** after the stories it describes; T040-T042 after all stories; T043 last.
- Shared files: `OneKeyFishing/CatchDB/CatchDB.lua` (T007, T020), `OneKeyFishing/CatchDB/Views.lua` (T022, T023),
  `OneKeyFishing/Catch/Catch.lua` (T004-T006) are edited in task order, no [P] between them.

### Parallel opportunities

- Tests of a phase: T002/T003 (one file, write together); T008-T012; T018-T019; T024-T026.
- T015, T016, T017 beside T013-T014 (different files).
- Documents T031-T034, T036-T039 together.

### Parallel example: User Story 1

```text
T013 Stats cut in Catch/Stats.lua   |  T015 Toast in UI/Toast.lua
T014 the row in UI/StatsFrame.lua   |  T016 the report in Core/Debug.lua
                                    |  T017 the texts in the ten Locales/*.lua
```

## Implementation Strategy

1. **MVP = Phase 2 + US1**: the player's own statistics and notice are honest; nothing shared changes yet.
2. **US2 + US3 together**: the cut count enters the shared data only with its checks, exchange and harvest, so a
   record with `u` never meets a client of this branch that refuses or drops it.
3. **Polish**: documents, checklist, the definition of done (CHANGELOG and manual in the same commit); then the
   author's checks in game; released with spec 031 as 1.8.1 per `docs/publishing.md`, the seed harvested after the
   merge (not part of these tasks). 1.8.1 is built only after V86 is checked or accepted (T043): `npm run build`
   refuses an open `VERIFY` marker.

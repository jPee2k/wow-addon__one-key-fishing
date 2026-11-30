# Implementation Plan: Honest Misses

**Branch**: `032-honest-misses` | **Date**: 2026-11-30 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/032-honest-misses/spec.md`

## Summary

Every Fishing cast without loot is a miss today, so the casts a player cuts short (a recast, a step, a shapeshift)
inflate "Nothing caught" and the "Catch here" miss rate. `Catch/Catch.lua` judges each cast without loot by the rule
the spike of 2026-11-30 found ([research.md](research.md) R1): a fish line or a stop at the channel's end (1 s margin)
is a miss, an unknown end is a miss, any other early stop is cut short. A new `ns.Catch.IsCut(castID)` answers the
three listeners of `FISH_MISSED`, which keeps its arguments (R2). The catch database records a cut cast as before plus
one count `u` inside `m`, in the cell and its camp bonus part (R3), so every check, weight and pace stays as it is; the
views show honest misses `m - u` (R4); checks, exchange and harvest carry `u` (R5 to R7). The statistics count `cut`
apart in an always-shown "Cut short" row (R8), the notice skips a cut cast (R9), and `/okf debug` lists the last 5
judged casts (R10). Released with spec 031 in 1.8.1.

## Technical Context

**Language/Version**: Lua 5.1 (WoW Forever client 1.60.1, Interface 16001); tests in fengari (Lua 5.3); the harvest
in Node.js 18+

**Primary Dependencies**: the WoW API already used (`UnitChannelInfo`, `GetTime`, `UI_INFO_MESSAGE` /
`UI_ERROR_MESSAGE`, `LOOT_READY`, `C_EncodingUtil`); no new API global, no library

**Storage**: `OneKeyFishingDB.shared` cells and records gain an optional `u` (and `q[mask].u`);
`OneKeyFishingCharDB.stats` buckets gain `cut`; the seed (`CatchDB/SeedData.lua`) gains `u` at the next harvest. No
`DB_SCHEMA` bump (new counts read with a default)

**Testing**: `npm test` (fengari, `tests/wow.lua` stubs incl. `channel_info`; `tests/tools/harvest_test.mjs`),
`npm run check` (luacheck, layers, locales, docs)

**Target Platform**: WoW Forever (Mainline API), Windows and macOS clients

**Project Type**: game add-on (single folder `OneKeyFishing/`) plus the harvest tool

**Performance Goals**: none new: one table write per cast, one comparison at the settle; the views add one field to
the sums they already build

**Constraints**: records of updated clients must pass 1.8.0's checks (FR-014); `FISH_MISSED` and `FISH_CAUGHT` keep
their arguments (`CLAUDE.md`); nine translations for each new text; no `L[...]` at load

**Scale/Scope**: modules changed: `Catch/Catch.lua`, `Catch/Stats.lua`, `CatchDB/CatchDB.lua`, `CatchDB/Events.lua`,
`CatchDB/Checks.lua`, `CatchDB/Views.lua`, `Exchange/Share.lua`, `UI/StatsFrame.lua`, `UI/Toast.lua`,
`Core/Debug.lua`, ten locale files, `tools/harvest.mjs`; three texts

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I. Policy | Nothing new reacts to the bobber or acts in the game: the judgment only reads events and counts; no cast, hook or gear swap changes | Pass |
| II. Language-independent data | The fish lines are compared with the client's own `ERR_FISH_*` strings (unchanged); the three new texts go through `ns.L` with nine translations; the report lines stay English | Pass |
| III. Safe, restorable state | No CVar, gear or camera change; the saved data gains counts with defaults; old records and buckets read as before; no field renamed, so no migration | Pass |
| IV. Verified Forever API | Every event fact comes from the spike of 2026-11-30, recorded in `docs/forever-api.md` and `CLAUDE.md`; no new API global; the rule in play is V86 with an in-game checklist; V87 accepted | Pass |
| V. Checked and tested | New tests for Catch, Stats, CatchDB (recording, views, checks), Share, the harvest, the stats layout, the toast and the report ([quickstart.md](quickstart.md)); each new behaviour test fails on 1.8.0, the seed test (T030) guards against a regression | Pass |
| VI. Simple boundaries | The judgment lives in Catch (layer 1), asked like `Camp.CastMask`; CatchDB (layer 2) and the UI ask it; no new message, setting or frame; `ns.Catch` is a new module table, listed in `CLAUDE.md` | Pass |

**Post-design re-check (after Phase 1)**: unchanged, all pass. No complexity to justify.

## Project Structure

### Documentation (this feature)

```text
specs/032-honest-misses/
├── spec.md              # the spec, clarified 2026-11-30
├── plan.md              # this file
├── research.md          # Phase 0: decisions R1-R12
├── data-model.md        # Phase 1: the cell's u, the bucket's cut, the cast's states
├── contracts/catch.md   # Phase 1: ns.Catch, FISH_MISSED's listeners, the cell rules
├── quickstart.md        # Phase 1: what the tests prove, the in-game steps
├── verification.md      # V86 (open), V87 (accepted)
├── checklists/requirements.md
└── tasks.md             # /speckit-tasks
```

### Source Code (repository root)

```text
OneKeyFishing/
├── Catch/Catch.lua      # ns.Catch: the channel's end per cast, the judgment, IsCut, Describe (VERIFY V86, V87)
├── Catch/Stats.lua      # bucket field cut; FISH_MISSED asks Catch.IsCut
├── CatchDB/CatchDB.lua  # AddCounts adds u; Settle(cast, caught, castID, talent, cut) writes m and u
├── CatchDB/Events.lua   # FISH_MISSED passes Catch.IsCut(castID) to Settle
├── CatchDB/Checks.lua   # CheckCell / CheckBonusParts: the rules of u
├── CatchDB/Views.lua    # NewSum, ThroughWater, ThroughBonus, MissNumbers, view.misses
├── Exchange/Share.lua   # CleanCell / CleanPart keep u
├── UI/StatsFrame.lua    # the "Cut short" row, the new tooltip, TOP_ITEMS 5
├── UI/Toast.lua         # no notice for a cut cast
├── Core/Debug.lua       # the "Casts" section from Catch.Describe
└── Locales/*.lua        # three texts (one replaces the old tooltip), ten files
tools/harvest.mjs        # checkCell, checkBonusParts, cleanCell, sums, scaleCell, scaleBonusCell, cellLines
tests/
├── catch/cut_test.lua, catch/stats_cut_test.lua                         # new
├── catchdb/cut_recording_test.lua, cut_views_test.lua, cut_check_test.lua  # new
├── exchange/share/cut_clean_test.lua                                     # new
├── ui/toast_cut_test.lua                                                 # new
├── ui/stats_layout_test.lua, core/report_sections_test.lua               # extended
└── tools/harvest_test.mjs                                                # extended
docs/
├── architecture/catch-and-stats.md, catch-db.md, exchange.md, ui.md, core.md (the report's section)
├── checklists/honest-misses.md (new), checklists/README.md (its row)
└── ROADMAP.md (the item leaves)
CLAUDE.md                 # Catch/Catch.lua's job, ns.Catch.IsCut rule beside Camp.CastMask, FISH_MISSED line
CHANGELOG.md, OneKeyFishing/README.md   # under [Unreleased] (1.8.1); the statistics' new row
```

**Structure Decision**: the existing layout; the judgment stays in the Catch area (layer 1), the counts in CatchDB
(layer 2) and Stats, the row in `UI/`. No new folder, message or setting; one new module table (`ns.Catch`).

## Complexity Tracking

No violation.

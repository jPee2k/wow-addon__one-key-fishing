# Quickstart: Honest Misses

**Feature**: [spec.md](spec.md)

## Automated (`npm test`, `npm run check`)

| Test file | What it proves |
|---|---|
| `tests/catch/cut_test.lua` (new) | the rule of research R1 with `channel_info`: an early stop with no loot or line is cut; a fish line, a stop within 1 s of the end or after it, an unknown end each give a miss; a catch stays a catch; a recast in the same frame keeps the old cast's end; `Catch.IsCut` for the last 10; `Catch.Describe` lists the last 5 newest first |
| `tests/catch/escaped_test.lua` | unchanged: `FISH_ESCAPED` as before |
| `tests/catch/stats_cut_test.lua` (new) | a cut cast adds to `cut`, not to `misses`, in every live bucket; `casts` and `bonusCasts` as today; an old bucket without `cut` reads 0 |
| `tests/catchdb/cut_recording_test.lua` (new) | a cut cast writes `m + 1`, `u + 1`, its time and position, and the same in its camp bonus part; a miss writes no `u` |
| `tests/catchdb/cut_views_test.lua` (new) | the miss rate is `(m - u)` over `(x + m - u)`; a cell without `u` as today; the little-data threshold leaves out the cut casts; the water filter shows no rate; a bonus filter uses the part's `u`; weights and pace unchanged |
| `tests/catchdb/cut_check_test.lua` (new) | each broken rule of research R5 is refused with its reason; a valid `u` passes; a record written by this client passes `CheckRecord` |
| `tests/exchange/share/cut_clean_test.lua` (new) | `CleanCell` keeps `u` and a part's `u`; a cell cleaned as 1.8.0 does (no `u`) keeps its totals and passes the check; an import string carries `u` |
| `tests/tools/harvest_test.mjs` | `checkCell` refuses a bad `u`; `scaleCell` keeps `u <= m` after rounding, per part and the rest; the seed writer emits `u`; the seed's cells pass |
| `tests/ui/stats_layout_test.lua` | the "Cut short" row is always shown; with every row shown "Top catches" has 5 lines and Zones keeps its place of 1.8.0; hidden optional rows still give their room |
| `tests/ui/toast_cut_test.lua` (new) | no "Nothing caught" notice for a cut cast; one for a miss |
| `tests/core/report_sections_test.lua` | the "Casts" section of `/okf debug` |

The existing tests that fire `FISHING_CAST_START` / `STOP` without `channel_info` keep passing: an unknown end is a
miss (FR-003).

## In game (`docs/checklists/honest-misses.md`, after the build)

With `/okf debug` open after each step (section "Casts"), the statistics window on the session column:

1. Hook a fish: `catch`; Catches + 1.
2. Press before the bite: `miss, fish line`; Nothing caught + 1, the notice shown.
3. Leave the line until it runs out: `miss` at about +1700 ms; Nothing caught + 1.
4. A step, then a recast before a bite, then a shapeshift or another spell: three `cut`; Cut short + 3, Nothing
   caught unchanged, no notice.
5. Casts = Catches + Nothing caught + Cut short for the session's finished casts (a cast still running is already in
   Casts).
6. Fish a pool with recasts for a while: "Catch here" at the spot shows a lower "Nothing caught" rate than before
   for the own data (`/okf debug` place line).
7. Share or import with a 1.8.0 client if one is at hand: the record is accepted both ways.

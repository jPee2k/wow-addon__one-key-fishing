# Quickstart: The Stranglethorn Fishing Extravaganza Helper

**Feature**: [spec.md](spec.md) | **Contract**: [contracts/contest.md](contracts/contest.md) | **Data**:
[data-model.md](data-model.md)

## Run

```text
npm install          # once
npm run check        # luacheck, layers (the new Contest folder), locales, docs, the command in the manual
npm test             # fengari tests, the harvest's tests
npm run harvest      # writes the seed's contest table (with the contributions at hand)
npm run dev          # package the working folder; a game restart loads the new files
```

## What the tests prove

| Test | Proves (spec) |
|---|---|
| `tests/contest/next_contest_test.lua` | the next contest from realm time: Saturday, Sunday 13:59, 14:00, 15:59, 16:00, 16:59, 17:00, a realm 8 h off the local clock, across midnight and a month's end; the phases (FR-001) |
| `tests/contest/schedule_calendar_test.lua` | a calendar event 301 at another time wins for that contest; no event, a secret value, chat lockdown or a missing API change nothing; no `SetAbsMonth` while the calendar frame shows (FR-002) |
| `tests/contest/schedule_text_test.lua` | times in realm or local time, 12 or 24 h; countdown texts (FR-003) |
| `tests/contest/day_text_language_test.lua` | the weekday and the 12 hour mark in the addon's language, not the client's (FR-003) |
| `tests/contest/thresholds_test.lua` | each threshold once per account and contest, kept across a reload and for a second character; a login between thresholds gives one notice with the time left and none caught up; the 5 min one is a warning; nothing without Fishing or with the switches off (FR-004, FR-005, FR-007) |
| `tests/contest/notices_held_test.lua` | a notice in an instance or a fight waits, comes after with the time brought up to date, or is dropped once its phase passed (FR-008) |
| `tests/contest/notices_contest_test.lua` | start, first winner (a yell of NPC 15077 after start + 5 min, not another NPC, not a secret GUID, once), end with the turn-in time; a login during the contest gives the start (FR-006) |
| `tests/contest/counter_test.lua` | the count from the bags, the pace after 3 fish and 5 min of fishing mode in the contest, late in red, past 40; the fishing time kept across a reload (FR-009, FR-010) |
| `tests/contest/checklist_test.lua` | the four rows (skill, pole, lure, free slots) ok and failing, each failing row with its advice (225 for the skill); the rare fish held (FR-016) |
| `tests/contest/progress_win_test.lua` | quest 8193 sets the win and its toast; the title's end; "Master Angler" replaces the counter (FR-010, FR-014) |
| `tests/contest/pin_test.lua` | the pin on Riggle at the first 40, once per contest, not again after removal, after a fight, not with its switch off (FR-012) |
| `tests/contest/squares_test.lua` | the seed's squares, contest points (the 50 % rule, its edge), the square of a point, the weights, bands and paleness (FR-020, FR-021) |
| `tests/contest/map_held_test.lua` | held records the seed does not hold are added, absorbed ones not; the own record; sharing off leaves only the imported (FR-021) |
| `tests/contest/places_test.lua` | the window's places sorted by the band of their best square, then by the map's sums; uncovered spots last (FR-016, SC-005) |
| `tests/catchdb/each_counted_record_test.lua` | `CatchDB.EachCountedRecord`: counted records not absorbed by the seed, the imported ones with sharing off, the own record (FR-021) |
| `tests/contest/describe_test.lua` | `Contest.Describe()`'s lines and the "Contest" section of `/okf debug` |
| `tests/core/command_event_test.lua` | `/okf event` prints the status line and opens the window, also with the main switch off (FR-018) |
| `tests/contest/settings_test.lua` | defaults; the main switch stops notices, toasts, counter, pin, areas, tooltip line and menu entry; `/okf event` still opens (FR-024, FR-025) |
| `tests/ui/indicator_contest_test.lua`, `stats_compact_contest_test.lua` | the two lines (and in the timer's place), the compact line and "Master Angler until" (FR-009 to FR-011) |
| `tests/ui/toast_contest_test.lua` | `CONTEST_NOTICE` colours and sounds; the rare sound only once for a rare fish; no "pin set" toast for the automatic pin, the red line for a refused click (`tests/contest/pin_test.lua`: none for a refused automatic pin) (FR-012, FR-013) |
| `tests/ui/contest_tabs_test.lua` | the two tabs, status, progress, checklist rows, places and NPC rows, "No contest data yet" without places, the guide's rows; the chat link opens it (FR-015 to FR-017) |
| `tests/ui/contest_layer_test.lua` | one provider and one pin; the areas only on map 1434, by band and paleness; none on the continent; the minimap's areas within its radius and turned with the facing; no draw when not shown (FR-019, FR-022, FR-023) |
| `tests/ui/minimap_contest_test.lua`, `extravaganza_page_test.lua` | the menu entry's text and its absence; the tooltip line's window; the page's rows and greying (FR-018, FR-024) |
| `tests/tools/harvest_test.mjs` | the contest table: points, weights, rounding, no IDs; `seedProblems` on a bad table; a seed without it stays valid |
| `tests/tools/media_check_test.mjs` | a texture `Media/Textures/<name>.tga` accepted and packaged; a `.png`, an upper-case name, a `.tga` outside `Textures/` refused |

## In game (on a Sunday; `docs/checklists/extravaganza.md`)

1. Saturday or Sunday morning: a notice with the time left, once; `/reload` gives none; `/okf event` opens the window on
   "Contest" with the countdown and prints the status (V108).
2. With the calendar's weekly holidays on: `/okf debug` "Contest" shows the calendar's event 301 (V107).
3. At 13:00 the world map of Stranglethorn Vale shows the areas; open the map, close it, start a fight: no "Interface
   action failed", `/okf debug` lists no blocked action (V113); the zone map shows them too.
4. On the coast: the minimap's areas follow the zoom and the rotation and stay inside the round edge (V114); their look,
   size and opacity (V115).
5. At 14:00 the start notice; in fishing mode the indicator's lines; after 5 minutes and 3 fish the forecast.
6. The first winner yell: the toast once; `/okf debug` shows the yell's NPC ID 15077 (V109).
7. At 40: the loud toast, the rare sound, the pin on Riggle; Riggle, Jang and Fishbot where the window's pins say (V110).
8. Click the link in a notice's chat line: the window opens; a fight after it shows no blocked action (V112).
9. Turn in: the win toast; "Master Angler until <date>" in the compact view and the window (V111).
10. At 16:00 the end notice; Riggle takes fish until 17:00 (V108).

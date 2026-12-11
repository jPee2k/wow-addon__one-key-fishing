---

description: "Task list for spec 025: the Stranglethorn Fishing Extravaganza helper"
---

# Tasks: The Stranglethorn Fishing Extravaganza Helper

**Input**: `specs/025-fishing-extravaganza/` (spec, plan, research R1-R25, data-model, contracts/contest.md, quickstart,
verification V107-V115) and the research with the author's decisions
`docs/research/extravaganza-research.md` (sections 1 to 17)

**Tests**: included (CLAUDE.md, constitution V: a change of logic that runs without the game gets a test; each new
behaviour test fails on the code of 1.9.1). Tests run in fengari (Lua 5.3); the addon stays free of 5.1/5.3
differences. The harvest's tests run in Node.

**Paths**: addon files under `OneKeyFishing/`, tests under `tests/<area>/`, tools under `tools/`, documents in the
repository root.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an unfinished task)
- **[Story]**: US1 know when the contest is and be told in time, US2 count to 40 and know when to go to Riggle, US3
  the contest map, US4 the contest window, US5 rare fish and the own win, US6 turn it off or tune it

## Architecture rules for this change (CLAUDE.md, constitution I to VI)

- **A new area `Contest/`, layer 2** (research R1): one module `ns.Contest` in `Contest/Schedule.lua`,
  `Contest/Progress.lua`, `Contest/Notices.lua`, `Contest/Map.lua` (TOC order, right after `Catalog\BestCatches.lua`),
  sharing internals through `Contest.private` (no file of another folder reads it). It may use layers 0-2 (`ns.Skill`,
  `ns.Mode`, `ns.CatchDB`, `ns.Catalog`, `ns.Share`, `ns.MapPin`) and names no UI module. The frames are
  `UI/ContestWindow.lua`, `UI/ContestMapLayer.lua`, `UI/ContestSettings.lua`. `tools/addon.mjs` gets
  `Contest: 2` in `LAYERS`, `"Contest"` in the folder list and `contest: "Contest"` in the test-folder map.
- **Game data by ID** in `GameData/Extravaganza.lua` (data only: no function, call, `L` or module; research R24).
  Riggle's yell by the GUID's NPC ID 15077, never by text (R6).
- **Saved keys** (data-model.md, verbatim): settings `contestHelper`, `contestBefore`, `contestDuring`,
  `contestIndicator`, `contestCompact`, `contestPin`, `contestAreas` booleans default `true`; `contestAreasWhen`
  `"day"` | `"always"`, default `"day"`, "another value reads as `"day"`"; each "written by its row of the
  "Extravaganza" page, which fires `SETTINGS_CHANGED(key)`". Account `contest = { id, shown }` ("replaced by `{ id =
  <new>, shown = {} }` when the next contest's ID differs"); character `contest = { id, pinned, fished, winners, won,
  titleUntil }` ("replaced when the contest ID changes, but `titleUntil` is carried over while it is in the future").
  No `DB_SCHEMA` bump, no migration.
- **Two new messages** (CLAUDE.md lists them): `CONTEST_NOTICE (text, kind, sound)` (`kind` `"default"`, `"gain"`,
  `"warning"`; `sound` `"rare"`, `"warning"` or nil) and `CONTEST_CHANGED (what)` (`"phase"`, `"progress"`, `"map"`).
  `Contest` checks every switch before it fires a notice; `UI/Toast.lua` and `Fishing/Sound.lua` only show and play.
- **No game action** (constitution I): the helper shows, tells and pins. The world map (R20): one data provider, one
  permanent pin with the mouse off and `CheckMouseButtonPassthrough` a no-op, no hook on `WorldMapFrame`, no map set,
  opened, zoomed or panned. The toasts never take the mouse (R13): the window opens from the chat line's
  `|Haddon:OneKeyFishing:event|h` link.
- **Secrets and lockdown**: calendar values and yell arguments through `ns.IsSecret`; no calendar read while
  `C_ChatInfo.InChatMessagingLockdown()` is true; auras read out of combat only.
- **Texts**: every visible text through `ns.L` with a literal English key in `Locales/enUS.lua` and its nine
  translations in the same change as its use; no `L[...]` while the files load; colour codes outside the strings;
  weekday names from the client's `CALENDAR_WEEKDAY_NAMES`, 12-hour formats from `TIME_TWELVEHOURAM` / `PM`. The
  command's description is English (`Core/Commands.lua`).
- **VERIFY markers**: `-- VERIFY(V107)` to `-- VERIFY(V115)` at the places verification.md names.
- **New files**: the game must be restarted after the update, a `/reload` is not enough.
- **Test runs** (constitution V, 1.8.0): `npm run check` after every change; while building, only the test files a
  task added or edited, or that failed (`npm test -- contest/next_contest`, `npm test -- contest`), never the whole
  suite; one run at a time, never beside another run or a review agent. The full `npm test` runs once, in T070, after
  the final review round and its fixes.
- **Test file names**: a test names its subject, never a module file of its area, letter case and `_` aside
  (`npm run check`, `testNameProblem` of `tools/addon.mjs`, once T004 maps `tests/contest/` to `Contest/`): so
  `contest/next_contest_test.lua`, not `schedule_test.lua` (`Contest/Schedule.lua`), and `ui/contest_tabs_test.lua`,
  not `contest_window_test.lua` (`UI/ContestWindow.lua`).
- **The texture** (research R20, §14: no Blizzard soft spot fits): the addon ships its own
  `Media/Textures/contest_area.tga`, which the constitution's Technical Constraints do not allow yet (`Media/` holds
  only `.ogg` sounds). T039 amends them (1.9.0, through `/speckit-constitution`) in the same change as the check and
  the packaging (plan, Complexity Tracking).

---

## Phase 1: Setup

- [X] T001 Run `npm run check` on `025-fishing-extravaganza` before any code change and note its counts (Lua files,
  declared globals) and the number of test files under `tests/` for T070; no test run (develop's last full run passed
  for 1.9.1, constitution V)

---

## Phase 2: Foundational (data, area, saved keys, schedule core, messages, stubs)

**Purpose**: everything the stories share: the game data, the new area and its files, the saved keys, the realm clock
and the contest's phases, the switches, the notice message and its toast and sound, the test stubs. No visible change
yet.

**⚠️ CRITICAL**: no user story work begins before this phase is done.

- [X] T002 Create `OneKeyFishing/GameData/Extravaganza.lua` (`ns.GameData.Extravaganza`, data only, research R24):
  `HOLIDAY = 301`, `QUEST = 8193`, `TITLE_MASK = 37`, `AURA = 1299323`, `MAP = 1434`, `TASTYFISH = 19807`, `GOAL = 40`,
  `RARE = { [19803] = 19969, [19805] = 19972, [19806] = 19971, [19808] = false }`, `NPCS` (`riggle` 15077, `jang`
  15078, `fishbot` 15079, each `{ id, x, y }` on map 1434: Riggle 0.276, 0.776; Jang 0.2673, 0.7633; Fishbot 0.274,
  0.768 (no source of its own: Riggle's LFCarry point, the comment says it is a guess), with a comment on the sources
  and `-- VERIFY(V110)`), `PRIZES` (276272, 276273, 276274, 276275, 19979),
  `COIN = 274026`, `COIN_BAGS` (`{ 276278, 1 }`, `{ 276279, 5 }`, `{ 276280, 10 }`), `POLE = 19970`,
  `SKILL_ADVISED = 225`, `FREE_SLOTS = 4`, `SCHEDULE = { weekday = 1, hour = 14, minute = 0, hours = 2, turnIn = 1,
  dayFrom = 13 }`, `THRESHOLDS` (`{ "d1", 86400 }`, `{ "h1", 3600 }`, `{ "m30", 1800 }`, `{ "m5", 300 }`),
  `WINNER_AFTER = 300`, `GRID = 50`, `PACE_FISH = 3`, `PACE_SECONDS = 300`; add it to the TOC after
  `GameData\TownFactions.lua` and to the list in `docs/architecture/game-data.md`
- [X] T003 Create `OneKeyFishing/Contest/Schedule.lua`, `Progress.lua`, `Notices.lua`, `Map.lua`, each with its header
  comment (its job, the research entries), `local _, ns = ...`, `local L = ns.L`; `Schedule.lua` creates
  `local Contest = { private = {} }`, `ns.Contest = Contest`, the others take `ns.Contest`; add the four lines to
  `OneKeyFishing/OneKeyFishing.toc` right after `Catalog\BestCatches.lua`
- [X] T004 In `tools/addon.mjs` add `Contest: 2` to `LAYERS`, `"Contest"` to the folder list (line 23) and
  `contest: "Contest"` to the test-folder map (line 181); create `tests/contest/` and `docs/architecture/contest.md`
  (a stub: the area's job and files; filled in T061) so `npm run check` accepts the folder
- [X] T005 In `OneKeyFishing/Core/Core.lua` add the defaults (data-model.md): in the account `settings` the eight
  `contest*` keys with a comment (spec 025, the "Extravaganza" page); the account's `contest = {}` and the character's
  `contest = {}` ("the contest's state, spec 025: replaced when the contest changes")
- [X] T006 [P] In `tests/wow.lua` add the stubs, each documented in the header list: a settable realm clock
  (`calendar_time = { year, month, monthDay, weekday, hour, minute }` read by `C_DateAndTime.GetCurrentCalendarTime`,
  `server_time` read by `GetServerTime`), `C_Calendar` (`OpenCalendar`, `GetMonthInfo`, `GetNumDayEvents`, `GetDayEvent`
  from a settable `calendar_events` table, `SetAbsMonth` recorded), `C_ChatInfo.InChatMessagingLockdown`
  (`chat_lockdown`), `IsInInstance` (`in_instance`), `IsTitleKnown` (`titles_known`), `C_Item.GetItemCount` per item
  (`item_counts`), `C_Map.GetBestMapForUnit` / `GetMapInfo` parent chain / `GetPlayerMapPosition` /
  `GetMapWorldSize`, `C_Minimap.GetViewRadius`, `GetPlayerFacing`, CVars `timeMgrUseLocalTime`,
  `timeMgrUseMilitaryTime`, `rotateMinimap`, `CALENDAR_WEEKDAY_NAMES`, `TIME_TWELVEHOURAM` / `PM`, a
  `WorldMapFrame` with `AddDataProvider` and a canvas (`AcquirePin`, `GetMapID`, `GetCanvas`, `DenormalizeHorizontalSize`),
  `MapCanvasDataProviderMixin`, `MapCanvasPinMixin`, `CreateFromMixins`, `EventRegistry` (`RegisterCallback`,
  `TriggerEvent`), and a helper to fire `CHAT_MSG_MONSTER_YELL` with a GUID as the 12th value
- [X] T007 [P] Add every new WoW global the addon reads (`C_Calendar`, `C_ChatInfo`, `IsTitleKnown`, `GetPlayerFacing`,
  `C_Minimap`, `WorldMapFrame`, `BattlefieldMapFrame`, `MapCanvasDataProviderMixin`, `MapCanvasPinMixin`,
  `CreateFromMixins`, `EventRegistry`, `CALENDAR_WEEKDAY_NAMES`, `TIME_TWELVEHOURAM`, `TIME_TWELVEHOURPM`,
  `CalendarFrame`, the rest as the code needs) to `.luacheckrc` `read_globals`
- [X] T008 Write `tests/contest/next_contest_test.lua` (fails before T009): the next contest from the realm clock on
  Saturday 14:30, Sunday 13:59, 14:00, 15:59, 16:00, 16:59, 17:00, Monday; the phases `"before"`, `"on"`, `"turnin"`;
  the contest ID (the start's epoch) the same at each of these moments of one contest and different the next week; a
  realm 8 h off the local clock; a Sunday across a month's and a year's end; `dayFrom` (13:00)
- [X] T009 In `OneKeyFishing/Contest/Schedule.lua` implement the realm offset, `Contest.Current(now?)` and
  `Contest.Phase()` (research R2, data-model "The contest"), from `GameData.Extravaganza.SCHEDULE`, with
  `-- VERIFY(V108): the contest starts at 14:00 of GetCurrentCalendarTime, Riggle takes fish until 17:00`
- [X] T010 In `OneKeyFishing/Contest/Schedule.lua` add the switches of contracts/contest.md: `Contest.IsOn()`
  (`settings.contestHelper`), `Contest.Enabled()` (and the character knows Fishing, from `ns.Skill`; research R7),
  `Contest.InZone()` (map 1434 or a map under it, the parent chain of `C_Map.GetBestMapForUnit("player")`), and
  `Contest.private.State()` (the account's and the character's tables, replaced when the contest ID changes;
  `titleUntil` carried while ahead), with a test in `tests/contest/next_contest_test.lua`
- [X] T011 Write `tests/ui/toast_contest_test.lua` (fails before T012): `CONTEST_NOTICE` shows a toast in the kind's
  colour; the `warning` kind and `sound == "warning"` play the warning sound by its switch; `sound == "rare"` plays
  the rare sound only in fishing mode with the fishing sounds on; nothing else plays
- [X] T012 Handle `CONTEST_NOTICE` in `OneKeyFishing/UI/Toast.lua` (the toast; `Warn` for the `warning` kind,
  `ns.Sound.PlayWarning()` for `sound == "warning"` of another kind) and in `OneKeyFishing/Fishing/Sound.lua` (the
  rare sound for `sound == "rare"` under `Allowed()`); add both messages to the message list in `CLAUDE.md`

**Checkpoint**: `npm run check` and the phase's test files (`npm test -- contest`, `npm test -- ui/toast_contest`)
pass; five new Lua files load; nothing visible changed.

---

## Phase 3: User Story 1 - Know when the contest is and be told in time (Priority: P1) 🎯 MVP

**Goal**: the schedule corrected by the calendar, the times as the player's clock shows them, the notices before the
start and during the contest, once per account and contest, only with Fishing, held in instances and fights.

**Independent Test**: with the clock set to Saturday 14:30 realm time, log in: one notice "in 23 h 30 min"; at Sunday
13:00, 13:30, 13:55 the next; at 14:00 the start; at 16:00 the end (spec, story 1).

### Tests for User Story 1 (write first; they fail on 1.9.1)

- [X] T013 [P] [US1] Write `tests/contest/schedule_calendar_test.lua`: a `HOLIDAY` event with `eventID` 301 on the
  contest's Sunday at 15:00-17:00 moves the start, end and turn-in end of that contest and `fromCalendar` is true; no
  event, another event ID, a secret value, chat lockdown, a missing `C_Calendar` change nothing; the month offset from
  `GetMonthInfo(0)` and no `SetAbsMonth` while `CalendarFrame` is shown; `OpenCalendar` called once at login
- [X] T014 [P] [US1] Write `tests/contest/schedule_text_test.lua`: `TimeText` in realm and in local time, 24 h and
  12 h (`TIME_TWELVEHOURPM`); `DayText` with the client's weekday name; `CountdownText` for 2 d 5 h, 3 h 20 min,
  30 min, 1 min, 0
- [X] T015 [P] [US1] Write `tests/contest/thresholds_test.lua`: each threshold once per account and contest (a `/reload`
  simulated by reloading the module with the saved tables; a second character sharing the account table); a login at
  Sunday 11:00 gives one notice "in 3 h", marks `d1`, and the `h1` comes at 13:00; the `m5` notice is the `warning`
  kind; a chat line with the window's link per notice; nothing on a character without Fishing, with `contestHelper`
  or `contestBefore` off
- [X] T016 [P] [US1] Write `tests/contest/notices_held_test.lua`: a threshold due in an instance or in a fight waits;
  after it, it comes with the time left at that moment; one whose contest started meanwhile is dropped (marked shown);
  a `start` held past 16:00 is dropped; the toasts of US2 and US5 are not held
- [X] T017 [P] [US1] Write `tests/contest/notices_contest_test.lua`: the `start` notice at 14:00 and at a login during
  the contest (once); the first yell of a GUID `Creature-0-1-2-3-15077-0000` after start + 300 s gives "The first winner
  is announced" (`warning`) once per account and contest and counts `winners`; a yell before start + 300 s, of NPC
  15078, with a secret GUID, outside the contest counts nothing; the `end` notice at 16:00 names the turn-in end by
  `TimeText`; held by a fight until 16:06 or missed at a login at 16:30 it is marked shown without a toast; `contestDuring` off silences all three (the count still grows)

### Implementation for User Story 1

- [X] T018 [US1] In `OneKeyFishing/Contest/Schedule.lua` add the calendar's correction (research R3): `OpenCalendar`
  once at login, the read on `CALENDAR_UPDATE_EVENT_LIST` and at login, the checks of T013, the corrected epochs kept
  for that contest ID, with `-- VERIFY(V107): GetDayEvent lists holiday 301 as HOLIDAY with its realm start and end
  when weekly holidays are shown; OpenCalendar taints nothing`
- [X] T019 [US1] In `OneKeyFishing/Contest/Schedule.lua` add `Contest.TimeText`, `DayText`, `CountdownText` (research
  R4) and their texts (`"in %d d %d h"`, `"in %d h %d min"`, `"in %d min"`, nine translations each)
- [X] T020 [US1] In `OneKeyFishing/Contest/Notices.lua` implement `Contest.Check()` (research R5, R6, R8): the due
  thresholds and contest notices from `Current()` and the account's `shown`; the nearest one shown, the rest marked;
  held while `IsInInstance()` or `InCombatLockdown()`; `start` and `first` only while the contest is on, `end`
  only within 5 minutes after the end, else marked shown without a toast (research R8); each notice `ns.Print` with the link
  `|cff33ff99|Haddon:OneKeyFishing:event|h[<L["Extravaganza"]>]|h|r` and `ns.Fire("CONTEST_NOTICE", text, kind)`; the
  checks at login (after 5 s), on `PLAYER_REGEN_ENABLED`, `PLAYER_ENTERING_WORLD`, `ZONE_CHANGED_NEW_AREA` and on a
  ticker (900 s, 15 s within the last hour and during the contest), each through `ns.Safe`; `CONTEST_CHANGED("phase")`
  when the phase changes
- [X] T021 [US1] In `OneKeyFishing/Contest/Notices.lua` handle `CHAT_MSG_MONSTER_YELL` (research R6): the 12th value
  not secret, NPC ID by `strsplit("-", guid)` 15077, between start + `WINNER_AFTER` and the end: `winners + 1`,
  `CONTEST_CHANGED("progress")`, the first one's notice by `Check`; with `-- VERIFY(V109): Riggle's winner yells carry
  a readable GUID with 15077 in Stranglethorn; none in the first 5 minutes is a winner's`
- [X] T022 [US1] Add the notices' texts to `OneKeyFishing/Locales/enUS.lua` and the nine translations
  (`"Extravaganza"`, `"Stranglethorn Fishing Extravaganza %s"`, `"The Extravaganza has begun"`, `"The first winner is
  announced"`, `"The schools are gone; Riggle Bassbait takes fish until %s"`)

**Checkpoint**: US1 works alone: the notices come in chat and as toasts; `/okf event` follows in US4.

---

## Phase 4: User Story 2 - Count to 40 and know when to go to Riggle (Priority: P1)

**Goal**: the Tastyfish counter with pace in the indicator and the compact view, the 40 toast, the pin on Riggle once.

**Independent Test**: in fishing mode on the coast during the contest: "Tastyfish 3/40", after 5 minutes "~0:40 to 40 ·
1:30"; at 40 a loud toast and the arrow to Riggle (spec, story 2).

### Tests for User Story 2 (write first; they fail on 1.9.1)

- [X] T023 [P] [US2] Write `tests/contest/counter_test.lua`: the count from `GetItemCount(19807)` on
  `BAG_UPDATE_DELAYED`; `fished` grows only in fishing mode while the phase is `"on"` and survives a reload; no forecast
  below 3 fish or 300 s; the forecast `(40 - n) / (n / fished)`, `late` when after the end; at 45 the counter reads
  45/40; `CounterLines()` and `CounterText()` for each case ("1:12 left", "~0:18 to 40 · 1:12", "Bring them to Riggle")
- [X] T024 [P] [US2] Write `tests/contest/pin_test.lua`: the first 40 in a contest fires the loud toast (`gain`,
  `sound = "rare"`) and calls `MapPin.Set` on Riggle's point once; 39 then 40 again does not pin again; `pinned` kept
  across a reload, reset by the next contest; in a fight the pin waits for `PLAYER_REGEN_ENABLED`; `contestPin` off: the
  toast without the pin; the main switch off: neither; the automatic pin passes `auto` and fires `MAP_PIN_SET(name,
  true)`, for which `UI/Toast.lua` shows no toast, while a refused click (`MAP_PIN_SET(nil)`) still shows its red line (a
  refused automatic pin, `MAP_PIN_SET(nil, true)`, is silent: review of 2026-12-11)
  (extend `tests/ui/toast_contest_test.lua`, created by T011 in Phase 2)
- [X] T025 [P] [US2] Write `tests/ui/indicator_contest_test.lua` and `tests/ui/stats_compact_contest_test.lua`: the two
  lines under the session timer, in its place with the timer off, green at 40, the forecast red when late, "Master
  Angler" after the win; hidden outside the contest, outside map 1434, with `contestIndicator` (or `contestCompact`) off;
  the compact view's line and its "Master Angler until <date, time>" while `titleUntil` is ahead, also outside the
  contest and outside Stranglethorn Vale (the title's line follows the main switch and `contestCompact` only)

### Implementation for User Story 2

- [X] T026 [US2] In `OneKeyFishing/Contest/Progress.lua` implement the count, the fishing time (on `MODE_CHANGED` and a
  1 s add while fishing in the contest), `Contest.Counter()`, `CounterLines()`, `CounterText()` (research R10,
  data-model "The counter") and `Contest.ShowsCounter(view)`; `CONTEST_CHANGED("progress")` when the count changes
- [X] T027 [US2] In `OneKeyFishing/Contest/Notices.lua` add the 40 rule (research R11, R12): the toast "40 Speckled
  Tastyfish: bring them to Riggle Bassbait" (`gain`, `"rare"`, under `Contest.Enabled()`), and with `contestPin`
  `pinned = true` before `ns.MapPin.Set(target, L["Riggle Bassbait"], true)`, after a fight when in one (needs T028)
- [X] T028 [US2] In `OneKeyFishing/Core/MapPin.lua` add the third argument `auto` to `MapPin.Set` (fires
  `MAP_PIN_SET(placeName, true)`; a click keeps today's call) and in `OneKeyFishing/UI/Toast.lua` skip the "pin set"
  toast when `MAP_PIN_SET`'s second value is true, the red line of a refused click unchanged (research R11)
- [X] T029 [US2] In `OneKeyFishing/UI/Indicator.lua` add the two font strings under `frame.timer` (in its place with the
  timer off) filled on the 1 s tick from `Contest.CounterLines()` when `Contest.ShowsCounter("indicator")` (research R15)
- [X] T030 [US2] In `OneKeyFishing/UI/StatsCompact.lua` add the counter line (`Contest.CounterText()` when
  `ShowsCounter("compact")`) and "Master Angler until %s" (`Contest.TitleUntil()`, `DayText`; shown whenever it is set with the main switch and
  `contestCompact` on, not tied to the phase or the zone) under the numbers, the
  compact height grown only while a line shows
- [X] T031 [US2] Add the texts (`"Tastyfish %d/%d"`, `"%s left"`, `"~%s to 40"`, `"Bring them to Riggle"`, `"Master
  Angler"`, `"Master Angler until %s"`, `"Riggle Bassbait"`, `"40 Speckled Tastyfish: bring them to Riggle Bassbait"`)
  with nine translations

**Checkpoint**: US1 and US2 make the contest playable without the window or the map.

---

## Phase 5: User Story 3 - Know where to fish: the contest map (Priority: P2)

**Goal**: the fine grid of contest points from the seed and the held records, drawn as soft areas on the world map, the
zone map and the minimap, on contest day or always.

**Independent Test**: on contest day the world map of Stranglethorn Vale shows patches along the coast in four colours,
the minimap the patches near the player, the continent none (spec, story 3).

### Tests for User Story 3 (write first; they fail on 1.9.1)

- [X] T032 [P] [US3] Extend `tests/tools/harvest_test.mjs`: `contestSquares` from contributions on map 1434 (a cell at
  least half Tastyfish at its own point counts, one under half does not, one without `px` does not), the square index
  `row * 50 + col`, the weights from 5 players (none above 1/5 of a square), `t` rounded to one decimal, `p` the
  players, no IDs; a blocked contribution and a reset left out; `seedProblems` on a bad `contest` table (index out of
  range, `t <= 0`, `p < 1`, missing `grid`) and none for a seed without it; the written text holds the table
- [X] T033 [P] [US3] Write `tests/contest/squares_test.lua`: the seed's squares read; `best`; `Contest.Band` at 0.75, 0.5,
  0.25 and below; pale with `p == 1`; an empty or missing table gives no squares and no error
- [X] T034 [P] [US3] Write `tests/contest/map_held_test.lua`: a held record's contest points added (weighted among the
  added players, `p` grows); an absorbed unit not added; the own record added; sharing off: only the imported records;
  a new catch (`CatchDB.MapStamp(1434)` changed) rebuilds and fires `CONTEST_CHANGED("map")`
- [X] T035 [P] [US3] Write `tests/ui/contest_layer_test.lua`: one provider added at login, one pin acquired once and
  never again across `RefreshAllData`, `OnMapChanged`, `OnCanvasSizeChanged`; areas only when the canvas shows 1434 and
  `Contest.AreasShown()`; one texture per square, coloured by band, half alpha when pale, size 1.6 squares; none on the
  continent; the minimap overlay: only on 1434, the areas within `GetViewRadius()`, turned by the facing with
  `rotateMinimap`, none when not shown; `contestAreasWhen` `"day"` between Sunday 13:00 and the end, `"always"` any time

### Implementation for User Story 3

- [X] T036 [US3] In `tools/harvest.mjs` add `contestSquares(store)` (research R17, data-model "In the seed") over
  `included(store)` with the resets, the 50 % rule, the point `px / n / 1000`, the weights of `weightFactors` per
  square; write `contest = { map = 1434, grid = 50, squares = { ... } }` in `seedText` (sorted indexes, one per line);
  check it in `seedProblems`; export what the tests need
- [X] T037 [US3] Run `npm run harvest` to write the contest table into `OneKeyFishing/CatchDB/SeedData.lua` (the new
  table changes the seed's text, so the harvest raises its epoch as in every release; the other tables keep their sums); check the squares against the cells of
  section 14 of the research (the top places: Yojamba Isle, Grom'gol, the Bloodsail coast, Nek'mani)
- [X] T038 [US3] In `OneKeyFishing/Contest/Map.lua` implement the run-time map (research R17, R19): the seed's squares,
  the held records' contest points through a new `CatchDB.EachCountedRecord(mapID, fn)` in
  `OneKeyFishing/CatchDB/Views.lua` (research R17, contracts "Changes to other modules": `fn(cells)` per counted record
  of another player not absorbed by the seed, and for the own record; `CatchDB.private` is not read from `Contest/`),
  with its test in `tests/catchdb/each_counted_record_test.lua` (sharing on and off, an imported record, an absorbed
  unit, the own record), built in frame steps after login and again on a
  `MapStamp(1434)` change; `Contest.Squares()`, `Band()`, `MapVersion()`; `Contest.AreasShown()` (research R22)
- [X] T039 [US3] Create `tools/textures.mjs` (`npm run textures` in `package.json`) that writes
  `OneKeyFishing/Media/Textures/contest_area.tga`: 64 x 64 (a power of two), uncompressed true colour (TGA type 2),
  32-bit with 8 alpha bits, white, alpha a smooth radial falloff from the centre to 0 at the edge; the same bytes on
  every run; run it and commit the file. The texture's rules, in one change:
  - amend the constitution through `/speckit-constitution` to 1.9.0 (MINOR, materially expanded guidance): Technical
    Constraints allow, beside the `.ogg` sounds, textures `.tga` under `Media/Textures/`, no code, packaged without a
    TOC line; the rationale names the contest map's soft spot (no Blizzard texture fits, research §14);
  - `tools/addon.mjs`: `mediaProblems` accepts `Media/Textures/[a-z0-9_]+\.tga` beside the sounds (anything else
    still refused), and the packaged file list (today `.ogg` only) takes the `.tga` files too; `tools/build.mjs`'s
    header comment; cases in `tests/tools/media_check_test.mjs` (a texture accepted, a `.png`, an upper-case name and
    a `.tga` outside `Textures/` refused, the texture in the package list)
  - `docs/development.md` (the layout, the check's list, the packaging, `npm run textures`) and the repository
    `README.md` (the `Media/` line)
- [X] T040 [US3] Create `OneKeyFishing/UI/ContestMapLayer.lua` (`ns.ContestLayer`, research R20, R21): the world map
  provider and its single pin (mouse off, `CheckMouseButtonPassthrough` a no-op, `PIN_FRAME_LEVEL_FOG_OF_WAR`), a
  texture pool in the pin, the provider added at `PLAYER_LOGIN` out of combat and for `BattlefieldMapFrame` on its
  `ADDON_LOADED`, with `-- VERIFY(V113): one provider with one permanent pin causes no blocked action in a later fight`;
  the minimap overlay (a clipping child of `Minimap`, the mask `ui-hud-minimap-frame-generic-mask`, the scale from
  `GetViewRadius` and `GetMapWorldSize(1434)`, the facing with `rotateMinimap`, a 0.05 s throttle, rebuilt on
  `MINIMAP_UPDATE_ZOOM`, zone, `CONTEST_CHANGED`, `SETTINGS_CHANGED`, a 60 s ticker), with `-- VERIFY(V114)` and
  `-- VERIFY(V115)` at the size and opacity constants; `ContestLayer.Refresh()`; add it to the TOC before
  `UI\ShareNotice.lua`

**Checkpoint**: the areas show with the defaults on contest day; nothing else of the map changes.

---

## Phase 6: User Story 4 - The contest window: status, checklist, places, guide (Priority: P2)

**Goal**: a window of its own with "Contest" and "Guide", opened by the minimap menu, `/okf event` and the chat link.

**Independent Test**: `/okf event` opens the window on "Contest" and prints the countdown; "Guide" lists the rules, the
advice, the rewards and the NPCs (spec, story 4).

### Tests for User Story 4 (write first; they fail on 1.9.1)

- [X] T041 [P] [US4] Write `tests/contest/places_test.lua`: `Contest.Places()` from the catalog's spots of 19807 on 1434
  with each spot's `tasty` (the squares inside its cell), its band, a pin target; groups summed; sorted by the band
  (green, yellow, orange, red), then by `tasty`; a place of many orange squares stays below one with a green square;
  spots without a square last
- [X] T042 [P] [US4] Write `tests/contest/checklist_test.lua`: `Contest.Checklist()`, the four rows `skill`, `pole`,
  `lure`, `bags` ok and failing, each failing row with its advice (225 named for the skill), and `Contest.RareHeld()`
- [X] T043 [P] [US4] Write `tests/ui/contest_tabs_test.lua`: `ContestWindow.Toggle` / `Open`, the two tabs and the
  last one kept, the status lines for `"before"`, `"on"`, `"turnin"`, the progress (counter, rare fish, "winners heard on
  your layer", "Master Angler until"), the checklist rows, the place rows with their pins and the three NPC rows, the
  "No contest data yet" line in place of the place rows when `Contest.Places()` is empty (the NPC rows stay), the
  guide's item rows (icon, tooltip, link on Shift-click), Escape closes it; the chat link `addon:OneKeyFishing:event`
  through `EventRegistry` opens it, another addon's link does not
- [X] T044 [P] [US4] Write `tests/ui/minimap_contest_test.lua`: the menu entry "Extravaganza: in 2 d 5 h", "on, 1:12
  left", "turn in until 17:00" opens the window, absent with the main switch off; the tooltip line only within 24 h of
  the start, during the contest and the turn-in hour; create `tests/core/command_event_test.lua`: `/okf event` prints `Contest.StatusLine()` and opens the window, also with the
  main switch off

### Implementation for User Story 4

- [X] T045 [US4] In `OneKeyFishing/Contest/Progress.lua` add `Contest.Checklist()` (data-model "The checklist": the
  rank from `ns.Skill`, the lowest skill of the catalog's Tastyfish spots, a pole from `GameData.FishingPoles` worn or
  in the bags, a lure from `GameData.Lures` in the bags or the pole's lure enchant, free slots from the bag helper),
  `Contest.RareHeld()`, `Contest.Winners()`, `Contest.TitleUntil()`
- [X] T046 [US4] In `OneKeyFishing/Contest/Map.lua` add `Contest.Places()` (research R16)
- [X] T047 [US4] In `OneKeyFishing/Contest/Schedule.lua` add `Contest.Status()`, `StatusLine()`, `TooltipLine()`
  (contracts/contest.md) and their texts
- [X] T048 [US4] Create `OneKeyFishing/UI/ContestWindow.lua` (`ns.ContestWindow`, research R13, R14, R16): the window
  (`ns.CreateWindow`, `ns.SetupWindow` with a global name), the tabs, the "Contest" tab (status, progress, checklist,
  "Where to fish" through `ns.PlaceList` with the NPC rows first; with no place, the line "No contest data yet"
  under them; spec, Edge Cases), the "Guide" tab (paragraphs and item rows), the 1 s
  tick while shown, redraws on `CONTEST_CHANGED`; the `EventRegistry` callback for the link, with `-- VERIFY(V112): an
  addon link in a chat line reaches SetItemRef and opening the window taints nothing`; add it to the TOC after
  `UI\ContestMapLayer.lua`
- [X] T049 [US4] In `OneKeyFishing/UI/Minimap.lua` add the menu entry after "Best places" (with `Contest.IsOn()`) and the
  tooltip line from `Contest.TooltipLine()`
- [X] T050 [US4] In `OneKeyFishing/Core/Commands.lua` add `event` ("Open the Stranglethorn Fishing Extravaganza
  window"): print `Contest.StatusLine()`, open the window
- [X] T051 [US4] Add the window's and the guide's texts with nine translations: the tabs, headings, status lines, the
  progress lines, the checklist rows and advice, "Where to fish", "No contest data yet", the guide's paragraphs (rules: 40 Speckled Tastyfish
  to Riggle Bassbait, the first 250 per game mode, schools along the coast 14:00-16:00 realm time, Riggle one more hour,
  the 4 h expiry; preparation: Fishing 225, a lure, the Hearthstone in Booty Bay, free bag slots, the coast's monsters
  and PvP on a PvP game mode; the rare fish and Fishbot's rewards; the coin, Jang's prizes and coin bags; where the NPCs
  stand)

**Checkpoint**: the window holds everything of the contest; the other stories still work without it.

---

## Phase 7: User Story 5 - Rare fish and the own win (Priority: P2)

**Goal**: loud toasts for a rare contest fish and the own win; the win replaces the counter.

**Independent Test**: catch Keefer's Angelfish: a loud toast names Fishbot 5000, the Lucky Fishing Hat and the 4 h;
turn in the Master Angler quest: "You are this week's Master Angler!" (spec, story 5).

### Tests for User Story 5 (write first; they fail on 1.9.1)

- [X] T052 [P] [US5] Write `tests/contest/progress_win_test.lua`: `FISH_CAUGHT` with 19805 fires the toast with the
  fish's link, Fishbot and the reward's link (`gain`, no sound: the rare sound plays once, from `FISH_CAUGHT`), with
  catch notifications off too; 19808 without a reward, and with `sound = "rare"` when the loot's quality is below
  Uncommon or nil; a hidden reward name falls back to the item ID's link;
  `QUEST_TURNED_IN` 8193 sets `won` and fires the win toast (`gain`, `"warning"`), another quest nothing; the title's end
  read from the aura out of combat only, into `titleUntil`; the main switch off: no toast

### Implementation for User Story 5

- [X] T053 [US5] In `OneKeyFishing/Contest/Notices.lua` handle `FISH_CAUGHT` for `GameData.Extravaganza.RARE` and
  `QUEST_TURNED_IN` 8193 (research R12: `sound = "rare"` only when the loot's quality is below Uncommon or nil); in `OneKeyFishing/Contest/Progress.lua` read the title and the aura on
  `KNOWN_TITLES_UPDATE`, `PLAYER_REGEN_ENABLED` and at login (out of combat), with `-- VERIFY(V111): QUEST_TURNED_IN
  gives 8193, IsTitleKnown(37) after it, the aura's end out of combat`
- [X] T054 [US5] Add the texts (`"Rare fish: %s! Fishbot 5000 gives %s for it. Expires in 4 h"`, `"Rare fish: %s!
  Expires in 4 h"`, `"You are this week's Master Angler!"`) with nine translations

---

## Phase 8: User Story 6 - Turn it off or tune it (Priority: P3)

**Goal**: the "Extravaganza" settings page with the main switch and its rows.

**Independent Test**: untick "Extravaganza helper": the rows grey out and nothing of the contest comes but `/okf event`
(spec, story 6).

### Tests for User Story 6 (write first; they fail on 1.9.1)

- [X] T055 [P] [US6] Write `tests/contest/settings_test.lua`: the defaults; with `contestHelper` off no notice, toast,
  counter, pin, area, tooltip line or menu entry; each row off stops only its part, at once (`SETTINGS_CHANGED`)
- [X] T056 [P] [US6] Write `tests/ui/extravaganza_page_test.lua`: the page is registered as "Extravaganza" through
  `SettingsUI.AddPage`, the last page, after "Import and export" (pages added by other files follow the addon's own,
  in TOC order); the rows in the order of data-model "Settings"; a click writes the key and fires
  `SETTINGS_CHANGED(key)`; the main switch greys the others and keeps their values; "When" as two radio rows; the
  areas' tooltip holds the legend

### Implementation for User Story 6

- [X] T057 [US6] Create `OneKeyFishing/UI/ContestSettings.lua` (research R18): the page through
  `ns.SettingsUI.AddPage(page, L["Extravaganza"])`, the checkboxes and the radio rows, the greying, the legend; add it
  to the TOC after `UI\TransferPage.lua`
- [X] T058 [US6] Make every reader follow `SETTINGS_CHANGED` of the `contest*` keys at once: the indicator, the compact
  view, the map layer, the minimap tooltip (the menu is built when it opens)
- [X] T059 [US6] Add the page's texts with nine translations (`"Extravaganza helper"`, `"Notices before the start"`,
  `"Notices during the contest"`, `"Show the Tastyfish counter under the indicator"`, `"Show the Tastyfish counter in
  the compact statistics"`, `"Pin Riggle at 40"`, `"Show catch areas on the maps"`, `"When"`, `"On contest day"`,
  `"Always"`, the legend and the rows' tooltips)

---

## Phase 9: Documents and polish

- [X] T060 [P] In `OneKeyFishing/Core/Debug.lua` add the "Contest" section from `Contest.Describe()` (research R23) and
  implement `Contest.Describe()` in `OneKeyFishing/Contest/Schedule.lua`, with its test in
  `tests/contest/describe_test.lua` (fails before T060): `Contest.Describe()`'s lines (contracts/contest.md "Debug":
  the epochs and their source, clock or calendar, the phase, `shown`, the character's state, the map's squares and
  best, the last calendar answer) and the "Contest" section in `Debug.Report()`
- [X] T061 [P] Write `docs/architecture/contest.md` (the area: files, `ns.Contest`, the schedule and the calendar, the
  notices and their once, the counter and the pace, the contest map, the messages, the saved state; the layer) and add
  it to `docs/README.md`; update `docs/architecture/ui.md` (the window, the map layer, the page, the indicator's and the
  compact view's lines, the minimap entry), `docs/architecture/core.md` (the saved keys, the two messages, the command),
  `docs/architecture/catch-db.md` (the seed's `contest` table, `EachCountedRecord` if added), `docs/development.md`
  (`npm run textures`)
- [X] T062 [P] Update `CLAUDE.md`: the layer table (`Contest/` in layer 2), `MAP_PIN_SET`'s second value (`true` for
  the automatic pin, no toast) in the message list (the two new messages are added by T012), `CatchDB.EachCountedRecord`
  beside `CountedOthers()` in the cross-module rules, the module table (`GameData/Extravaganza` in the GameData list,
  the four `Contest/` files, the three UI files), 025 in the list of features with a `verification.md`, the
  `npm run textures` tool
- [X] T063 [P] Update `CHANGELOG.md` under `[Unreleased]` and the manual `OneKeyFishing/README.md`: the helper (notices,
  counter, pin, toasts, the window and its guide, the map areas), the "Extravaganza" page, `/okf event`, the link in
  the notices' chat lines, and that a game restart is needed after the update
- [X] T064 [P] Create `docs/checklists/extravaganza.md` from the template of `docs/checklists/README.md` with the ten
  steps of quickstart.md "In game" (V107 to V115 at their steps; needs a contest Sunday, a character with Fishing on the
  coast, the calendar's weekly holidays on and off, a fight after the map) and add its row to the table of
  `docs/checklists/README.md`
- [X] T065 [P] Update `docs/research/extravaganza-research.md` (status: built in spec 025) and `docs/ROADMAP.md` (the
  item leaves when the feature is released)
- [X] T066 Look for dead code and duplicates: a time or countdown format written twice (Schedule and the window), a bag
  count beside `Fishing/Bags.lua`'s, a point rule beside `CatchDB/Views.lua`'s, a locale key without a reader
  (`npm run check`); make sure each `VERIFY` marker of verification.md is in the code
- [X] T067 Before any commit, grep the repository for the names the author keeps out of it (zero matches)
- [X] T068 Review the result against FR-001 to FR-028 and SC-001 to SC-007, and the tests against the table of
  quickstart.md (each row has its test; each new behaviour test fails when its code is reverted)
- [X] T069 Run the review-fix loop (real findings only, blocker to low fixed in the loop, nothing of the feature into
  `docs/tech-debt.md`), then record what differs from these tasks in an "As built" section below
- [X] T070 After the final review round and its fixes, run `npm run check` and the full `npm test` once, alone (no
  other test run or review agent beside it); compare with the counts of T001 (the new Lua files, the new test files,
  no test file lost); a failure is fixed and only its files run again, then the full suite once more before the commit
- [ ] T071 Hand `docs/checklists/extravaganza.md` to the author for the in-game run on a contest Sunday, one check per
  message, and record the answers in `specs/025-fishing-extravaganza/verification.md` (V107 to V115: confirmed or
  accepted); a marker leaves the code only then; facts confirmed go into `docs/forever-api.md` (constitution IV)

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)** → **Foundational (Phase 2)** → the stories.
- **US1 (Phase 3)**: after Phase 2.
- **US2 (Phase 4)**: after Phase 2; uses US1's `TimeText` / `CountdownText` (T019) for its lines.
- **US3 (Phase 5)**: after Phase 2; independent of US1 and US2 (the harvest T036-T037 can start at once).
- **US4 (Phase 6)**: after US1 (status texts), US2 (counter) and US3 (`Contest.Places` reads the map).
- **US5 (Phase 7)**: after US2 (the win replaces the counter); the toasts alone need only Phase 2.
- **US6 (Phase 8)**: after the rows it switches exist (US1 to US3); the keys and their reads exist from Phase 2.
- **Polish (Phase 9)**: after the stories; T071 last, on a Sunday.

### Within Each User Story

- Tests first; they fail before the implementation.
- `Contest/` before `UI/`; `tools/harvest.mjs` (T036) before the seed (T037) before `Contest/Map.lua` reads it (T038).
- Each story's texts in the same change as their use, with the nine translations.

### Parallel Opportunities

- T006 and T007 beside T002-T005.
- US1 tests T013-T017 together (five new files). T017 and T021 also cover story 5's scenario 4 (the first winner is
  a notice during the contest, FR-006).
- US2 tests T023-T025 together; T029 (`UI/Indicator.lua`) beside T030 (`UI/StatsCompact.lua`).
- US3 tests T032-T035 together; T039 (the texture tool) beside T036-T038.
- US4 tests T041-T044 together; T049 (`UI/Minimap.lua`) beside T050 (`Core/Commands.lua`).
- US3 as a whole beside US1 and US2 (different files: `tools/`, `Contest/Map.lua`, `UI/ContestMapLayer.lua`).
- Polish T060-T065 together (different files).

### Parallel Example: User Story 1

```text
Task: "T013 Create tests/contest/schedule_calendar_test.lua"
Task: "T014 Create tests/contest/schedule_text_test.lua"
Task: "T015 Create tests/contest/thresholds_test.lua"
Task: "T016 Create tests/contest/notices_held_test.lua"
Task: "T017 Create tests/contest/notices_contest_test.lua"
```

### Parallel Example: User Story 3

```text
Task: "T032 Extend tests/tools/harvest_test.mjs"
Task: "T033 Create tests/contest/squares_test.lua"
Task: "T034 Create tests/contest/map_held_test.lua"
Task: "T035 Create tests/ui/contest_layer_test.lua"
then
Task: "T036 contestSquares in tools/harvest.mjs"
Task: "T039 tools/textures.mjs and Media/Textures/contest_area.tga"
```

---

## Implementation Strategy

### MVP First

User Story 1 alone keeps a player from missing the contest: the notices before and during it. Stop after Phase 3 to
check the schedule's math on the clock of a test run.

### Incremental Delivery

1. Phases 1 and 2: the data, the area, the keys, the schedule core, the message (`npm run check`; only the new test files run).
2. US1: the notices.
3. US2: the counter, the pace, the 40 toast and the pin.
4. US3: the contest map (the harvest first).
5. US4: the window and `/okf event`.
6. US5: the rare fish and the win.
7. US6: the settings page.
8. Phase 9, the review loop, then the in-game checklist on a Sunday.

## Notes

- One commit for the feature when the author asks (no commit or push without the author's word).
- New files in the TOC: the game must be restarted after the update (the changelog says so, T063).
- The exchange is not touched; the seed gains a table an older client ignores; the harvest writes it.
- The release (1.10.0) comes after spec 038 (1.9.1) and after the in-game checks on a Sunday.

---

## As built (2026-12-11)

What differs from the tasks above, after the implementation and its review round:

- **Contest ID**: the scheduled start in the realm's wall time, not the start's epoch, and the realm's offset is
  rounded to the nearest quarter hour (review: a skew of seconds between `GetServerTime` and the calendar time, or a
  daylight saving change on the Sunday, gave a new ID and wiped the saved state, repeating notices and the pin).
  `data-model.md`, `docs/architecture/contest.md` and `core.md` say so; two tests in `contest/next_contest_test.lua`.
- **`CatchDB.EachCountedRecord(mapID, fn)`** calls `fn(cells, id, inSeed, own)` once per player (the contract said per record), and
  `CatchDB.CappedSum(amounts, base, players)` was added for the weights; the contest map needs no frame steps (the others are read
  through the index's entries of map 1434). `contracts/contest.md`, `research.md` R17 and `data-model.md` updated.
- **Shared code moved**: the tabs of the statistics window became `ns.CreateTabs` / `ns.SetTab` (`UI/Widgets.lua`),
  used by the contest window too; the aura guard of `Fishing/Camp.lua` became `ns.AurasRestricted()`
  (`Core/Data.lua`), used by the title's read; the bands' colours are `ns.ContestLayer.COLORS`, read by the window's
  list and the settings page's legend.
- **The minimap's areas** are drawn at a lower opacity (0.35) than the world map's, over the minimap's own icons; the
  overlay is hidden without squares; the minute's ticker starts with the first redraw that finds the realm's clock
  (review). A checklist line for the pool icons under the areas (step 4).
- **The window**: the guide's paragraphs are one key per sentence (each fits a source line) and its blocks are
  anchored one under another; the status and the checks stay on one line; the rare fish held share one line
  (`"Rare fish in the bags: %s"`); the Tastyfish column ends left of the pin icon (review).
- **The indicator** fills its contest lines at once on `SETTINGS_CHANGED` and `CONTEST_CHANGED`, not only on its
  second's tick (T058).
- **`VERIFY(V108)`** was missing from the code and was added in `Contest/Schedule.lua` (T066).
- **Review rounds (2026-12-11)**: the account's notices per realm (`contest[realm] = { id, shown }`: realms in other
  time zones, on another week's contest at times); the notices' ticker asks again without a clock; one rare sound a
  cast (`CONTEST_NOTICE`'s castID); the window's 1 s tick redraws the status only, the rest every 10 s; the calendar's times kept in wall time (a
  daylight saving change) and read again for a contest new to the session; the own catch never capped on the map; the helper's tuning (thresholds, pace, grid, free slots, the contest day's
  hour) moved from `GameData/Extravaganza.lua` into `Contest/` (CLAUDE.md: addon tuning stays in its module); a
  placeholder calendar time is no clock; no winner in the contest's last minute; a fight's owed pin saved;
  the 40 toast once a contest and never after the win (`reached`); the title's aura read again 1, 3 and 10 s after
  the turn-in; a refused automatic pin silent (`MAP_PIN_SET(nil, true)`); the weekday and AM/PM texts in `ns.L`;
  the lure row counts a lure hat (`Luremaster.HasLureItem`); `EachCountedRecord` passes `inSeed` (a player the seed
  holds counts only above its `p`); the login's check waits for its delay (no immediate `PLAYER_ENTERING_WORLD` check);
  a calendar paged far away keeps the correction; one rare sound a loot; the compact view kept on the screen when a
  contest line comes; `Contest.MapVersion`, `ContestWindow.Toggle` and dead private exports removed; shared
  helpers `ns.MapAndParents`, `ns.CreateCheckRow`, `CatchDB.CellXY` / `GRID`.
- **The seed** was harvested at epoch 22 with its `contest` table (T037); its two new items (7351, 15260) were added
  to `GameData/ItemKinds.lua` (the full run of T070 found them missing).
- **The contest map's change check** sets no timer while the map was never built (the full run of T070: a frame
  step on every catch and every shared change for nothing, and a step taken from the exchange's load test).
- **T070**: `npm run check` and the full `npm test`: 2149 passed, 0 failed (2026-12-11).

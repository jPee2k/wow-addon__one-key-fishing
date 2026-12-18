---

description: "Task list for spec 040: fishing pools"
---

# Tasks: Fishing Pools

**Input**: `specs/040-fishing-pools/` (spec, plan, research R1-R23, data-model, contracts/pools.md, quickstart)

**Tests**: included (CLAUDE.md, constitution V: the game data, CatchDB, Share, the harvest and every new logic module
get a test when they change; each new test fails before its change). Tests run in fengari (Lua 5.3); the addon stays
free of 5.1/5.3 differences.

**Paths**: addon files under `OneKeyFishing/`, tests under `tests/<area>/`, tools under `tools/`, documents in the
repository root.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an unfinished task)
- **[Story]**: US1 pool catches apart, US2 notices while fishing, US3 finding pools on the maps and in the lists, US4
  pool knowledge shared between players

## Architecture rules for this change (CLAUDE.md, constitution I, II, VI)

- **The name only at the input** (constitution 1.10.0, research R1): a pool's localized name is looked up in a name
  table and becomes object IDs at once; only the name tables (`GameData.PoolNames`, `db.pools.names`, the record's
  `k.n`, the seed's `pools.names`) hold a name. Cells, points, judgments and views hold IDs.
- **`Pools/` is layer 1** (research R2): it may use `Core/`, `Locales/`, `GameData/`, `Fishing/`, `Catch/`; never
  `CatchDB`, `Exchange`, `Catalog`, `Contest` or a UI module. Layer 2 pushes the shared knowledge down by
  `Pools.SetShared`. One module table `ns.Pools`, its files share `Pools.private` (no other folder reads it).
- **The judgment is asked, never sent** (research R8): `CatchDB` asks `ns.Pools.IsPoolCast(castID)` /
  `CastJudgment(castID)` inside its `FISH_CAUGHT` / `FISH_MISSED` handlers. `FISH_CAUGHT` and `FISH_MISSED` keep their
  arguments. The `Pools/` files load before `CatchDB/` (TOC), so the judgment exists when CatchDB settles.
- **Passive only** (constitution I, FR-050): read `C_TooltipInfo.GetWorldCursor`, the position, the facing, the loot;
  no cast, click, target, camera or CVar change.
- **The pool part** (data-model.md, verbatim): "`m` count, `<= cell.m`; always written by this version (0 allowed)";
  "`u` absent or a count, `<= p.m`, `<= (cell.u or 0)`; `(cell.u or 0) - p.u <= cell.m - p.m`; written once above 0";
  inclusive in the cell; a cast may be in `p` and in a `q` part.
- **The record's `k`** (data-model.md, verbatim): "`n` and `s` lists within their limits" (32 names, 200 points); "`l`
  one of the ten locales of `GameData.PoolNames` or `itIT`; `t` a string of 1 to 64 bytes without control characters;
  `i` a list of 1 to 8 whole numbers, IDs not in `GameData.Pools.ORDER` dropped (an entry left with none is dropped);
  `v` a count from 1 to 10,000; `m` a whole number from 1 to 2,147,483,647; `x`, `y` whole numbers from 0 to 10,000. A
  broken rule rejects the record."
- **Constants** (research): `HOVER_POLL = 0.2`, `HOVER_SECONDS = 60`, `HOVER_YARDS = 5`, `GEO_NEAR = 6`, `GEO_FAR = 27`,
  `GEO_ANGLE = 17.5` degrees, `GEO_SLACK = 7`, `STICKY_SECONDS = 40`, `STICKY_YARDS = 3`, `STICKY_TURN = 20` degrees,
  `KEEP_CASTS = 10`, `LEARN_VISITS = 2`, `MAX_LEARNED_NAMES = 64` per locale, `MERGE_YARDS = 8`, `MAX_OWN_POINTS = 400`,
  `REPORTERS = 3`, `MAX_RECORD_NAMES = 32`, `MAX_RECORD_POINTS = 200`.
- **No frame in `Pools/`** (constitution VI, `tools/addon.mjs` `FRAMES_OUTSIDE_UI`): events through `ns.RegisterEvent`
  and `ns.On`, the poll through `C_Timer`; no `CreateFrame` outside `UI/`.
- **ASCII Lua files** (constitution, Technical Constraints): a pool name is never a table key in a Lua file; UTF-8 only
  as string values in `GameData/`; the seed writes names with decimal escapes; a test file is ASCII too, so a
  non-English name in a test (T014, T051, T053, T055) is written with decimal escapes (`"\208\154..."`).
- **Runtime only**: every WoW API call in handlers or tickers, never while the files load; every new WoW global into
  `.luacheckrc` `read_globals` (`GetMouseFoci`, `WorldFrame`, `IsMouselooking`, `GetLocale` if missing, others as met).
- **Texts** (contracts/pools.md "Texts"): nine texts through `ns.L` with a literal English key in `Locales/enUS.lua`
  and nine translations in the same change; no `L[...]` while the files load.
- **VERIFY markers**: V126 (the world-only filter, `Pools/Hover.lua`), V127 (the loot tables, `Pools/Judge.lua`), V128
  (the other locales' names, `GameData/PoolNames.lua`), V129 (icons and tooltip, `UI/PoolMapLayer.lua`), V130 (no
  blocked action after the layer, `UI/PoolMapLayer.lua`); each explained in `verification.md`.
- **No `DB_SCHEMA` bump**: only keys are added (research R23).

---

## Phase 1: Setup

- [X] T001 Run `npm run check` and `npm test` on `040-fishing-pools` before any change and note the counts (files,
  globals, tests passed) for T076
- [X] T002 Amend the constitution to 1.10.0 through `/speckit-constitution` (research R1): Principle II gains the
  bullet of R1 verbatim; the Sync Impact Report; Technical Constraints gain R1's bullet for
  third-party data in `GameData/`; `Last Amended` 2026-12-17. In `CLAUDE.md` the hard rule "By ID, never
  by name" gets one sentence: "Exception (constitution 1.10.0): a world object the game gives no ID for (a fishing
  pool) may be recognised by its localized name, turned at once into its ID through a name table." Run `npm run check`
- [X] T003 In `tools/addon.mjs` add `Pools` to `LAYERS` at layer 1 and to the folder and test-folder maps
  (`tests/pools/`); create `tests/pools/` with a placeholder only if the check needs one; run `npm run check`
- [X] T004 Add to `OneKeyFishing/OneKeyFishing.toc`: `GameData\Pools.lua`, `GameData\PoolNames.lua`,
  `GameData\PoolSpots.lua` after `GameData\Extravaganza.lua`; `Pools\Knowledge.lua`, `Pools\Hover.lua`,
  `Pools\Judge.lua` after `Fishing\Sound.lua`; `CatchDB\Pools.lua` after `CatchDB\Events.lua`; `UI\PoolMapLayer.lua`
  after `UI\ContestMapLayer.lua`. Create each file with its header comment (job, layer, research references) and
  `local _, ns = ...`
- [X] T005 In `OneKeyFishing/Core/Core.lua` `DB_DEFAULTS`: `pools = { names = {}, points = {}, tipShown = false }` and
  in `settings` `poolNotices = true`, `poolMap = true` (beside the notice and contest keys, with a comment naming spec
  040); extend `tests/core/migrations_test.lua` (or the defaults test it uses) so an old DB gets the three keys. In
  `OneKeyFishing/Core/Localization.lua` expose `ns.ClientLocale()`: `GetLocale()` through `LOCALE_ALIASES` (`enGB` ->
  `enUS`, `ptPT` -> `ptBR`); create `tests/core/client_locale_alias_test.lua` (`CLIENT_LOCALE` of `tests/wow.lua`) for
  both aliases and a plain locale
- [X] T006 [P] Add to `tests/wow.lua` only the stubs it lacks: `C_TooltipInfo.GetWorldCursor()` as a new field of
  the existing `C_TooltipInfo` table (keep `GetItemByID`), returning a settable table (`world_cursor = { type = 4, lines
  = { { type = 0, leftText = name } } }` or nil), `Enum.TooltipDataType.Object = 4`, `GetMouseFoci()` (settable list,
  default `{ WorldFrame }`), `WorldFrame` if missing, `IsMouselooking()` (settable), and a settable name for
  `UnitName("softinteract")` in the existing `UnitName`; list the new settable globals in the reset table. Already there
  and reused as they are: `player_facing` (`GetPlayerFacing`), `item_icons` (`C_Item.GetItemIconByID`, default
  134400: tests set the icons they read), `player_map_positions[mapID]`, `C_Map.GetMapWorldSize`, `C_Minimap`, and the
  client locale through `CLIENT_LOCALE`

---

## Phase 2: Foundational (the game data and the knowledge core)

**Purpose**: `GameData.Pools`, `PoolNames`, `PoolSpots` and the spots of `Pools/Knowledge.lua`, which every story uses.

**⚠️ CRITICAL**: no user story work begins before this phase is done.

### Tests (write first)

- [X] T007 [P] Create `tests/gamedata/pools_data_test.lua`: every `ORDER` ID has a `KINDS` entry with `items`, `max`
  from 2 to 8, `zones` (a list, empty only for 180369) and `sign` (an item of its `items`; absent only on a `partial`
  kind); every `ONLY` item is in some `KINDS[].items`; every
  `PoolNames` key is an ID of `ORDER` whose locale keys are among the ten and whose names are non-empty strings; the
  runtime lookup of `Pools/Knowledge.lua` finds every name folded; every `PoolSpots` list
  is triples with x and y from 0 to 1000 and a mask whose bits name kinds that list the map in `zones`
- [X] T008 [P] Create `tests/pools/spots_test.lua`: `Pools.Spots(mapID)` merges bundled, seed, shared and own points
  within `MERGE_YARDS` (8 yards by `C_Map.GetMapWorldSize`; the bundled position wins, then the seed's, the shared, the
  own; the masks join); `confirmed` true for a seed spot, a shared spot (already filtered by `SetShared`) or an own
  point with `n >= 1` on a known spot, false for a bundled-only spot; an own point not near a known spot counts as a
  spot only with `n >= 2`; `Stamp()` rises on `SetShared` and on an own point; `KindIDs(mask)` in `ORDER`;
  `NearestSpot` and `HasSpots`; a map without spots gives an empty list

### Implementation

- [X] T009 Create `OneKeyFishing/GameData/Pools.lua` (data only, research R6, data-model): `ORDER` (the 25 IDs of
  research section 2 and 9.2: 180184, 180248, 180369, 180582, 180655, 180656, 180657, 180658, 180661, 180662, 180663,
  180664, 180682, 180683, 180684, 180685, 180712, 180750, 180751, 180752, 180753, 180900, 180901, 180902, 572928),
  `KINDS[id] = { items, max, zones, sign }`, `ONLY` (data-model's list), `NOT_POOLS = {}`. Write `KINDS` from the table
  "The loot tables by ID" of research R6 (items, `max`, `zones` with Riverglades 2548 for 180684 and 180712, `sign`,
  `partial = true` for 180184 and 572928; 180369 with empty `zones`); nothing from the emulators' files. Add `--
  VERIFY(V127): in Forever a pool's loot holds only items of its table` above `KINDS`
- [X] T010 [P] Create `OneKeyFishing/GameData/PoolNames.lua` (data only, research R15), in the shape of
  `GameData/NpcNames.lua`: `[objectID] = { enUS = "...", deDE = "...", esES = "...", esMX = "...", frFR = "...", koKR =
  "...", ptBR = "...", ruRU = "...", zhCN = "...", zhTW = "..." }` from `specs/040-fishing-pools/pool-names.csv`
  (Wowhead Forever's names by object ID, 2026-12-17), the names as the clients show them (not folded); skip a bracketed
  placeholder (`[Muddy Churning Waters]` in esMX) and an empty cell. Names are UTF-8 string values only; every key stays
  ASCII (constitution, Technical Constraints). Add `-- VERIFY(V128): the names of the locales other than enUS are the
  names their clients show`
- [X] T011 Create `tools/pool-spots.mjs` and the `npm run pool-spots` script in `package.json` (research R14): arguments
  the paths of pfQuest's `db/objects.lua` and Forever Nodes' `Data.lua` (downloaded at a pinned commit into the
  gitignored `static/`), and the two commits; parse both with luaparse (never execute); keep the pool objects of `ORDER`
  (read from `OneKeyFishing/GameData/Pools.lua` by luaparse); map Forever Nodes' kind names to object IDs by the enUS
  names of `PoolNames`; convert to tenths of a percent; merge points within 8 yards per map (the yards of each map from
  the Forever client's DB2 `UiMapAssignment` (wago.tools, product `wowf`, build 1.60.1.71427, CSV), the source of the
  coverage survey, kept as a small table in the tool and tested on Tanaris (map 1446: the spike's player at 67.47, 21.11
  lies 16 yards from the spot at 67.7, 21.0 within 2 yards); pfQuest's position wins, the kinds join; drop the points of
  a kind on a map its `zones` do not list and print them, so the author adds the map to research R6's table and T009, as
  for Riverglades 2548); write `OneKeyFishing/GameData/PoolSpots.lua` with a header holding both MIT notices verbatim
  (pfQuest "Copyright (c) 2017-2021 Eric Mauser (Shagu)", Forever Nodes "Copyright (c) 2026 Lvcid" and its GatherLite
  credit "Copyright (c) 2019 Wuild"), the sources' commits, and lines of at most 120 characters. Add
  `tests/tools/pool_spots_test.mjs` (a small fixture of each format gives the expected file)
- [X] T012 Run `npm run pool-spots` and keep the written `OneKeyFishing/GameData/PoolSpots.lua` (about 7 KB); in the
  Steamwheedle Port check the spot at 67.7, 21.0 of map 1446 holds 180712, 180750, 180751, 180752
- [X] T013 Create `OneKeyFishing/Pools/Knowledge.lua` part one (research R10): `ns.Pools`, `Pools.private`; the spots
  per map from `GameData.PoolSpots`, the shared and seed spots of `SetShared`, the own points of `db.pools.points`,
  merged by T008's rules and cached per map and stamp; `Pools.Spots`, `Stamp`, `KindIDs`, `NearestSpot`, `HasSpots`,
  `SetShared(names, spots)` (keeps both, raises the stamp and fires `POOLS_CHANGED` when anything changed); the name
  lookup `P.LookupName(text)`: `ns.FoldCase(text)` in the runtime table built once per locale from
  `GameData.PoolNames` (`[ns.FoldCase(name)] = { objectID, ... }`, the IDs that share a name listed together), then the
  learned names
  (`learned` true), then the shared names, minus `GameData.Pools.NOT_POOLS` and the seed's blocked names; returns the
  IDs or nil

**Checkpoint**: T007-T008 pass; `npm run check` passes with the new files.

---

## Phase 3: User Story 1 - Pool catches kept apart from open water (Priority: P1) 🎯 MVP

**Goal**: each cast is judged certain, hover, geometry, sticky or open; pool casts go into the cell's pool part with
their catches, items, misses and cut casts; the Water filter shows them with a miss rate; `/okf debug` shows the
judgments.

**Independent Test**: in the tests, a cast with a pool-only item, a hovered cast with fitting loot, a cast facing a
spot and the sticky casts after them land in `p` of both target cells; a cast with a grey item lands in open water; the
Water filter splits catches and misses.

### Tests for User Story 1 (write first)

- [X] T014 [P] [US1] Create `tests/pools/mouse_hover_test.lua`: in fishing mode a poll of a world object named in the
  enUS table makes a hover (IDs, time, position); a name narrowed to the zone's kinds; no hover when `GetMouseFoci()`
  holds a UI frame, the player is mouselooking, the tooltip type is not 4, the text is secret, the name is the bobber's
  (`UnitName("softinteract")`), the player is in a fight, or fishing mode is off; the hover ends after 60 s, a 5-yard
  move or a turn of more than 20 degrees from the read's facing (a nil facing skips the turn check); a new pool read
  replaces it; an unknown name is kept as a candidate (for US4); a client whose `GetLocale()` is `enGB` finds the enUS
  name, `ptPT` the ptBR one
- [X] T015 [P] [US1] Create `tests/pools/geometry_test.lua`: the case of spike 2 (map 1446, the player at 67.47, 21.11,
  facing 5.130, the spot at 67.7, 21.0) finds the spot; the same spot with the facing 55 degrees off (the limit
  there is about 42, and the spike faced the spot 6 degrees off), a spot 30 yards
  away and one 4 yards away do not; no map position or a secret facing gives no geometry; the bearing in map space
  follows research R5 (`atan2(-dx_yards, -dy_yards)`)
- [X] T016 [P] [US1] Create `tests/pools/cast_judgment_test.lua`: a pool-only item makes `certain` whatever else holds
  on a map of a kind whose table holds it, and only fits on another map (Mount Hyjal 2482 with 7080) or in an instance
  without a hover naming such a kind; only the base slots of `ns.Luremaster.Sort` are read (a camp's Bloated fish or a
  Hut's Stranglekelp 3820 after the base slot neither ends a sticky pool nor makes a cast certain; a loot of quest items
  only is judged as a miss); a partial kind (572928) fits any base loot without a grey item; loot fitting the hover's
  IDs makes `hover`; loot fitting the geometry's kinds makes `geometry`; a grey item or an item outside the tables makes
  `open`; a miss after a valid hover is `hover`, a miss with only the geometry is `open`; a cut cast is judged as a
  miss; `CastJudgment` keeps the last 10 casts; `IsPoolCast` is false for `open` and nil
- [X] T017 [P] [US1] Create `tests/pools/sticky_test.lua`: after a pool catch the next cast within 40 s, 3 yards and 20
  degrees is `sticky` (catch or miss); a move, a turn, 41 s, the kinds' `max` catches, or a catch that does not fit end
  it (that catch is `open`)
- [X] T018 [P] [US1] Create `tests/catchdb/pool_part_test.lua` and edit `tests/catchdb/recording_test.lua` (its case
  "writes no pool part" becomes "a pool cast writes the pool part"): a pool cast's catch adds `c`, `i` to `p` of both
  target cells (`mine` and the own record), its miss `m`, a cut pool cast also `u`; an open cast writes no `p`; a cast
  in a camp bonus and a pool is in both `q` and `p`; `HasPoolData()` turns true at the first own write (the cached
  false answer dropped); a part with only misses counts
- [X] T019 [P] [US1] Create `tests/catchdb/pool_check_test.lua`: `CheckRecord` accepts `p` with `m` and `u` by
  data-model's rules and rejects `p.m > cell.m`, `p.u > p.m`, `p.u > cell.u`, `cell.u - p.u > cell.m - p.m`; an old
  `p` without `m` is accepted
- [X] T020 [P] [US1] Edit `tests/catchdb/water_test.lua`: "Pools" gives `p.m` misses and a miss rate, "Open water" the
  rest; a scope holding an old part without `m` gives no miss rate; the little-data rule follows the filtered counts
- [X] T021 [P] [US1] Edit `tests/exchange/share/bonus_old_client_test.lua` (or add `pool_part_clean_test.lua`):
  `CleanCell` keeps `p.m` and `p.u`; an older field list drops them without rejecting the record
- [X] T022 [P] [US1] Edit `tests/tools/harvest_test.mjs`: `checkCell` mirrors T019; `sumContributions` sums `p.m` and
  `p.u`; `scaleCell` scales the part's misses by `missFactor`; a cell with `q` keeps its `p` in the seed, and
  a case for each clamp rule of T030 (rounding that would give `p.c > c`, an open-water item below 0, `p.m > m`, or
  `u - p.u > m - p.m`) passes `checkCell` after scaling (the
  `withoutPoolBesideBonus` case is replaced)
- [X] T023 [P] [US1] Create `tests/core/debug_pools_test.lua`: the `/okf debug` report has a "Fishing pools" section
  with the hover, the sticky pool, the last judgments (`cast <n>: <how> <ids>`), the counts of names and the current
  map's spots by source and state

### Implementation for User Story 1

- [X] T024 [US1] Create `OneKeyFishing/Pools/Hover.lua` (research R3, R4): a ticker of `HOVER_POLL` running while
  `MODE_CHANGED` says on and the player is out of a fight (`InCombatLockdown()`, `ns.Mode.InFight()`), stopped
  otherwise; each read applies the filter of R3 and keeps the hover `{ ids, time, mapID, x, y, facing, name }` (the name
  only for the notice text and the learning, never stored); clears it by R4 (time, move, turn); keeps unknown names of
  the session as candidates (`P.unknownNames`) for US4. Add `-- VERIFY(V126): GetMouseFoci() gives WorldFrame over the
  3D world and a frame over the UI, so the filter takes world objects only` at the filter. `P.Hover()` returns the valid
  hover or nil
- [X] T025 [US1] Create `OneKeyFishing/Pools/Judge.lua` (research R5, R6, R8, R9): on `FISHING_CAST_START` keep the
  cast's map, position, facing and time for `ns.GetFishingCastID()` (the last `KEEP_CASTS`); `P.Geometry(start)` over
  `Pools.Spots(mapID)` by R5; `P.Fits(base, ids)` and `P.Certain(base, mapID, hover)` by R6 over the base slots of
  `ns.Luremaster.Sort(items, castID)` only (quality 0 or an item outside every candidate table does not fit; a partial
  kind fits any base without a grey item; certain only on a map in the `zones` of a kind holding the item, or with no
  map when the hover names such a kind); on `FISH_CAUGHT (items, castID)` and `FISH_MISSED (castID)` judge by R8's order
  with the hover (a read during the cast counts), the geometry and the sticky pool (R9), store `{ how, ids }`, update
  the sticky pool; `Pools.CastJudgment(castID)`, `Pools.IsPoolCast(castID)`. Its handlers are registered in this file,
  which loads before `CatchDB/Events.lua`
- [X] T026 [US1] In `OneKeyFishing/CatchDB/CatchDB.lua` add `PoolPart(cell)` (makes `{ c = 0, m = 0, i = {} }` on
  first use, sets `P.poolData = true`) and in `Settle` append it to the targets with `table.insert` (the bonus slot
  of `targets` may be nil, and `ipairs` stops there) when `ns.Pools and
  ns.Pools.IsPoolCast(castID)`; the existing loop writes `c`, `i`, or `m` and `u` (once above 0). Replace the comment
  "No catch writes a pool part" with the rule
- [X] T027 [US1] In `OneKeyFishing/CatchDB/Checks.lua` `CheckCell` add the `p.m`, `p.u` rules of data-model (reasons in
  the style of the existing ones: "the pool part's misses", "the pool part's cut casts")
- [X] T028 [US1] In `OneKeyFishing/CatchDB/Views.lua`: `ThroughWater` splits `m` and `u` by research R17; `missRate`
  under a water filter only when every cell of the scope with `p` has `p.m`; `AnyPool` / `HasPoolData` count `c > 0`
  or `m > 0`; update the comments at the water filter
- [X] T029 [US1] In `OneKeyFishing/Exchange/Share.lua` `CleanCell` use `CleanPart(cell.p, true)`
- [X] T030 [US1] In `tools/harvest.mjs`: `cleanCell` and `checkCell` mirror T027; `sumContributions` sums `p.m`, `p.u`;
  `scaleCell` scales the part's misses by `missFactor` and its `u` alike, beside `q` too (after the bonus
  branch, `p` clamped to the scaled cell by research R18's rules: each `p.i` item at most the cell's, `p.c` their sum
  and at most `c`, `p.m <= m`, `u - (m - p.m) <= p.u <= min(u, p.m)`); the seed writer prints `p` (with `m`, and `u`
  above 0) beside `q`; remove `withoutPoolBesideBonus` and the `delete sum.p` beside `q`
- [X] T031 [US1] In `OneKeyFishing/Pools/Knowledge.lua` add `Pools.Describe()` and in `OneKeyFishing/Core/Debug.lua`
  a built-in section "Fishing pools" written like the "Contest" one (`Section(lines, ...)`, guarded by `ns.Pools`;
  not `Debug.AddSection`, the extension point for code loaded after the addon; research R22)

**Checkpoint**: T014-T023 pass; US1 works alone (no notices, no maps, no sharing of knowledge).

---

## Phase 4: User Story 2 - Notices while fishing (Priority: P2)

**Goal**: a one-time tip to hover a pool, a "pool nearby" notice once per spot and session, one switch on the
Notifications page, silent in a fight.

**Independent Test**: with the switch on, the tip shows once at a place with spots, the notice once per spot; in a
fight or with the switch off nothing shows, and the judgments are the same.

### Tests for User Story 2 (write first)

- [X] T032 [P] [US2] Create `tests/pools/notices_test.lua`: `POOL_NOTICE` fires the tip once per account
  (`db.pools.tipShown`) at the first fishing mode with a spot within 60 yards; the notice "Fishing pool nearby: %s"
  with the hovered name once per spot (the nearest spot within 30 yards of 15 yards ahead, else the 30-yard square) per
  session; nothing in a fight or with `settings.poolNotices` false; the judgments of T016 unchanged with it false
- [X] T033 [P] [US2] Create `tests/ui/notifications_pools_test.lua`: the Notifications page has a "Fishing pools"
  group with the "Fishing pool notices" row bound to `settings.poolNotices`; `UI/Toast.lua` shows `POOL_NOTICE` as a
  `"default"` toast

### Implementation for User Story 2

- [X] T034 [US2] In `OneKeyFishing/Pools/Hover.lua` add the tip and the notice by research R19 (texts looked up at the
  time of the notice, never while the file loads), firing `POOL_NOTICE (text)`
- [X] T035 [P] [US2] In `OneKeyFishing/UI/Toast.lua` hear `POOL_NOTICE` and show a `"default"` toast
- [X] T036 [P] [US2] In `OneKeyFishing/UI/Settings.lua` `NotificationGroups()` add the group "Fishing pools" with
  `{ key = "poolNotices", label = L["Fishing pool notices"] }`
- [X] T037 [US2] Add the texts "Fishing pools", "Fishing pool notices", "Hover a fishing pool with the mouse before you
  cast: its catches are then counted apart.", "Fishing pool nearby: %s" to `OneKeyFishing/Locales/enUS.lua` and their
  translations to the nine other locale files

**Checkpoint**: T032-T033 pass.

---

## Phase 5: User Story 3 - Finding pools on the maps and in the lists (Priority: P3)

**Goal**: the own points; the pools layer on the world map and the minimap (confirmed bright, bundled faint, a
tooltip on the world map), its switch; the pools line in "What can be caught here" with a pin; the pools tag in the
best places.

**Independent Test**: in the tests, a pool catch makes an own point that confirms its spot; the layer draws the spots
by state and the switch removes both layers; the pools line and its pin; the tag on a place with pool data.

### Tests for User Story 3 (write first)

- [X] T038 [P] [US3] Extend `tests/pools/spots_test.lua`: a pool catch marks the geometry's spot (`n` + 1, `known`) or
  an estimate 15 yards ahead, merged within 8 yards (averaged by `n`); the own points' limit of 400 drops the least
  used; `POOLS_CHANGED` fires
- [X] T039 [P] [US3] Create `tests/ui/pool_layer_test.lua`: the world map provider draws one icon per spot of the
  shown map (the first kind's `sign` icon), alpha 1 for confirmed and 0.45 desaturated for faint; `settings.poolMap`
  false hides the world map and the minimap layers; the minimap places spots through `ns.MinimapOffset` and hides
  those outside the view; the tooltip names the kinds by item name and the state for the nearest spot within 8 px
- [X] T040 [P] [US3] Create `tests/ui/minimap_offset_test.lua`: `ns.MinimapOffset(mapID, x, y, margin)` gives `dx, dy,
  scale` equal to the contest layer's old math (a rotated and an unrotated case; an area whose `dist - margin` exceeds
  the radius gives nil, one whose centre is outside but within the margin does not), and
  `tests/ui/contest_layer_test.lua` still passes. Built as two steps, `ns.MinimapView(mapID)` once per placement and
  `ns.MinimapOffset(view, x, y, margin)` per area or spot (a cache keyed by time gave stale values); the contest test
  now finds its own provider and pin, since the pools layer adds a second one
- [X] T041 [P] [US3] Create `tests/ui/here_pools_test.lua`: "What can be caught here" shows "Fishing pools: %d spots"
  with the kinds' icons when the current map has spots, none otherwise; the pin button pins `Pools.NearestSpot`
- [X] T042 [P] [US3] Create `tests/ui/best_places_pools_test.lua`: a zone with spots and a spot or group whose cells
  have `p.c > 0` (`CatchDB.PoolPlaces`) carry the pools tag and the tooltip line "Fishing pools"; the others none

### Implementation for User Story 3

- [X] T043 [US3] In `OneKeyFishing/Pools/Knowledge.lua` add the own points (research R11): `Judge.lua` calls
  `P.MarkPoint(start, judgment, geometrySpot)` for a pool catch; limits; raise the stamp, fire `POOLS_CHANGED`
- [X] T044 [US3] In `OneKeyFishing/UI/Widgets.lua` add `ns.MinimapOffset(mapID, x, y, margin)` (the player's map
  position, `C_Map.GetMapWorldSize`, `C_Minimap.GetViewRadius`, the `rotateMinimap` CVar and `GetPlayerFacing`; returns
  `dx, dy` in yards rotated with the minimap and `scale` in pixels per yard, nil when the distance minus `margin` yards
  exceeds the radius; the contest layer passes its area's half size and sizes the texture with `scale`, the pool layer
  passes 0) and make `OneKeyFishing/UI/ContestMapLayer.lua` `PlaceMinimap` use it (no behaviour change)
- [X] T045 [US3] Create `OneKeyFishing/UI/PoolMapLayer.lua` (research R20) on the pattern of `UI/ContestMapLayer.lua`:
  the provider for `WorldMapFrame` and `BattlefieldMapFrame` (added out of combat, owed to `PLAYER_REGEN_ENABLED`
  after a `/reload` in a fight), one permanent pin taking no mouse, icon textures pooled on it (14 px, the `sign`
  item's icon, faint: alpha 0.45 and desaturated); the minimap overlay (masked, clipping child of `Minimap`, 10 px
  icons placed every 0.05 s while the current map has spots); the world map tooltip from the canvas's normalized
  cursor position every 0.1 s (`GameTooltip`: the kinds' item names, "Confirmed by players" or "Possible spot");
  refresh on `POOLS_CHANGED`, `SETTINGS_CHANGED("poolMap")`, `ZONE_CHANGED_NEW_AREA`, `MINIMAP_UPDATE_ZOOM`,
  `PLAYER_ENTERING_WORLD`, the `rotateMinimap` CVar. Add `-- VERIFY(V129): the item icons show on the world map and
  the minimap at their spots, faint ones dimmed, and the world map's tooltip follows the cursor over a spot` and
  `-- VERIFY(V130): no blocked action in a fight after the world map showed the pools layer and its tooltip`
- [X] T046 [US3] In `OneKeyFishing/UI/Settings.lua` the main page's "Features" gets the row
  `{ key = "poolMap", label = L["Show fishing pools on the maps"] }`
- [X] T047 [US3] In `OneKeyFishing/CatchDB/Views.lua` add `CatchDB.PoolPlaces(mapID)`: the place keys of the map whose
  counted cells (seed, own, `CountedOthers`) have `p.c > 0`, cached per map and `MapStamp`
- [X] T048 [US3] In `OneKeyFishing/Catalog/BestPlaces.lua` set `place.pools = true` on a zone with `Pools.HasSpots`
  and on a spot or group with a key in `CatchDB.PoolPlaces`; in `OneKeyFishing/UI/PlaceList.lua` show the tag icon (a
  fish icon: the icon of the item `GameData.Pools.TAG_ITEM`, by ID; `ns.ShowPoolTag`, beside the camp tag; a zone with
  pool catches but no spots is tagged too) and in
  `OneKeyFishing/UI/BestPlacesTab.lua` the tooltip line "Fishing pools"
- [X] T049 [US3] In `OneKeyFishing/UI/CatchHere.lua` add the pools line (research R21; built at the right end of the
  place line, which gives up half its width, since the rows below the counts sit at fixed places): the kinds'
  `sign` icons, "Fishing pools: %d spots", a pin button with the tooltip "Nearest fishing pool" calling
  `ns.MapPin.Set(ns.MapPin.Target({ mapID }, spot.x, spot.y), ...)`; refresh on `POOLS_CHANGED` and the map change
- [X] T050 [US3] Add the texts "Show fishing pools on the maps", "Fishing pools: %d spots", "Nearest fishing pool",
  "Confirmed by players", "Possible spot" to `OneKeyFishing/Locales/enUS.lua` and the nine other locale files

**Checkpoint**: T038-T042 pass; the contest layer's tests unchanged.

---

## Phase 6: User Story 4 - Pool knowledge shared between players (Priority: P3)

**Goal**: names learned from visits; the own knowledge in the record's `k`; others' knowledge used at 3 players; the
harvest's `pools` table and blocklist.

**Independent Test**: in the tests, two visits on two spots learn an unknown name; `k` survives the exchange and the
import; three players' reports make a name and a spot used, two do not; the harvest writes the seed's `pools`.

### Tests for User Story 4 (write first)

- [X] T051 [P] [US4] Create `tests/pools/learn_test.lua`: an unknown name hovered, then a cast with a pool-only item of
  one name group, on two spots, learns the name for `ns.ClientLocale()`; one visit, two casts on one spot within 30
  minutes, or a visit for another group do not (the last drops the candidate); the 64-name limit drops the oldest; the
  learned name then makes hovers; `POOLS_CHANGED` fires
- [X] T052 [P] [US4] Create `tests/exchange/share/pool_knowledge_test.lua`: `k` survives `CleanRecord`,
  `Store.ForSending`, `Share.Encode` / `Decode` and the import and export; an older field list drops `k` without
  rejecting the record; `CleanRecord` drops unknown object IDs from `k` (and an entry left with none); `CheckRecord`
  rejects each broken rule of data-model's `k` list and changes nothing
- [X] T053 [P] [US4] Create `tests/catchdb/pool_reports_test.lua`: three distinct records reporting a name (same
  locale, folded name, IDs) or a spot (within 8 yards) make `SetShared` carry it, two do not; a bundled name of the
  same locale for other IDs wins; a reported point at a bundled spot with other kinds adds its kinds to that spot
  (FR-042); the seed's blocked names and spots are left out; the seed's `pools` is always
  carried; sharing off carries the seed and the imported records only
- [X] T054 [P] [US4] Extend `tests/catchdb/pool_part_test.lua`: the own record gets `k = Pools.OwnKnowledge()` at the
  `Settle` after the stamp changed, within 32 names and 200 points; an empty knowledge writes no `k`
- [X] T055 [P] [US4] Extend `tests/tools/harvest_test.mjs`: `checkRecord` keeps a valid `k`, drops unknown IDs in
  its copy and rejects a broken one; `foldCase` gives `ns.FoldCase`'s results on its Latin and Cyrillic cases;
  `poolKnowledge(store)` writes `pools.names` and `pools.spots` for entries of 3 contributions or more and not in
  `seed/pool-blocklist.json`; `seedProblems` checks the table; a learned name with bytes above 127 is written as a
  string value with Lua decimal escapes and the written seed is ASCII (and reads back as the UTF-8 name); `--pool-check`
  prints differences and writes nothing

### Implementation for User Story 4

- [X] T056 [US4] In `OneKeyFishing/Pools/Knowledge.lua` add the learning (research R7; each name keeps the
  text the client showed in `name`, sent as `k.n.t`) fed by `Judge.lua` at a certain
  cast in a hover of an unknown name, and `Pools.OwnKnowledge()` (data-model: learned names, own points with `n >= 2` or
  `known`, x and y times 10000 rounded, the limits)
- [X] T057 [US4] In `OneKeyFishing/CatchDB/Checks.lua` `CheckRecord` add the `k` rules (a `CheckKnowledge` beside
  `CheckBonusParts`; it only validates, every broken rule rejects; built: an object ID is any whole number there,
  since `Store.Accept` checks before `CleanRecord`, which then drops the IDs not in `ORDER`)
- [X] T058 [US4] In `OneKeyFishing/Exchange/Share.lua` add `CleanKnowledge(k)` (fixed fields; IDs not in
  `GameData.Pools.ORDER` dropped, an entry left with none dropped) and keep `k` in
  `CleanRecord` and `Store.ForSending`
- [X] T059 [US4] In `OneKeyFishing/CatchDB/CatchDB.lua` `Settle` writes the own record's `k` from
  `Pools.OwnKnowledge()` when `Pools.Stamp()` changed since the last write (nil removes it)
- [X] T060 [US4] Create `OneKeyFishing/CatchDB/Pools.lua` (research R13): count distinct record IDs of `CountedOthers()`
  per name and per merged spot, apply `REPORTERS`, the blocklist and the bundled names, add `pools = {}` to `EMPTY_SEED`
  in `CatchDB/CatchDB.lua`; add the seed's (its name lists `{ name, ids... }` folded into `[folded] = { ids }`) `pools`
  (`SeedField("pools")`), call `Pools.SetShared` after the index is built and on every `SHARED_DATA_CHANGED` (in frame
  steps above 200 records). Built: `Pools.SetShared(names, spots, blocked)` also takes the seed's blocklist;
  `Pools.BundledIDs(locale, folded)` and `Pools.MaskOf(ids)` are public for it; the first build runs at `PLAYER_LOGIN`
- [X] T061 [US4] In `tools/harvest.mjs`: `checkRecord` keeps `k` by data-model's rules; `poolKnowledge(store)` over
  `included(store)` writes the seed's `pools = { names, spots, blocked }` (spots merged within 8 yards in map space,
  tenths of a percent); reads `seed/pool-blocklist.json` (create it with empty lists; names compared by a
  `foldCase` port of `ns.FoldCase`); `seedText` writes the table
  (names as string values in lists, every byte above 127 as a Lua decimal escape, data-model "The seed's `pools`
  table"); `seedProblems` checks it (optional for older seeds) and that the seed is ASCII; `--pool-check <ForeverTDB
  export>` prints the bundled spots and kinds that differ, writes nothing. Built: the points merge on maps of a known
  size (`MAP_YARDS` of `tools/pool-spots.mjs`, whose `readKinds` also gives the names); the export is a CSV
  `objectID,uiMapID,x,y` (x, y in percent) made from ForeverTDB's spawns

**Checkpoint**: T051-T055 pass.

---

## Phase 7: Polish & Cross-Cutting Concerns

- [X] T062 [P] Create `docs/architecture/pools.md` (the module, its three files, the judgment, the hover, the geometry,
  the sticky pool, the knowledge, the spots, the messages, the constants) and add it to `docs/README.md`
- [X] T063 [P] Update `docs/architecture/catch-db.md` (the pool part with `m`, `u`, `PoolPart`, the water filter's
  misses, `PoolPlaces`, `CatchDB/Pools.lua`, the record's `k`, the seed's `pools`; drop "Since spec 011 no own catch
  writes a pool part"), `docs/architecture/exchange.md` (`k`, `CleanKnowledge`, `p`'s misses), `docs/architecture/ui.md`
  (the pools layer, `ns.MinimapOffset`, the pools line, the tag, the settings rows, `POOL_NOTICE`),
  `docs/architecture/game-data.md` (the three files, the MIT data), `docs/architecture/core.md` (`db.pools`, the two
  settings, the two messages)
- [X] T064 [P] Update `CLAUDE.md`: the module table (`GameData/Pools`, `PoolNames`, `PoolSpots`; `Pools/` with its
  three files; `CatchDB/Pools.lua`; `UI/PoolMapLayer.lua`), the layer table (`Pools/` in layer 1), the messages
  `POOL_NOTICE (text)` and `POOLS_CHANGED`, a cross-module rule ("whether a cast went into a pool is asked from
  `ns.Pools.IsPoolCast(castID)` / `CastJudgment`, never sent in a message; the pool part `p` is inclusive with `m` and
  `u`; a pool's name lives only in the name tables"), 040 in the list of features with a `verification.md`
- [X] T065 [P] Create `specs/040-fishing-pools/verification.md` with V126-V130 (what, where, how to check, open)
- [X] T066 [P] Create `docs/checklists/fishing-pools.md` from the template in `docs/checklists/README.md` with the steps
  of `quickstart.md` "In game" (each with its V reference and `Noted: ____`), and its row in `docs/checklists/README.md`
- [X] T067 [P] `CHANGELOG.md` under `[Unreleased]`: Added: catches from fishing pools are counted apart (with their
  misses) and the Water filter shows them; a tip and a "Fishing pool nearby" notice (switch on the Notifications
  page); fishing pools on the world map and the minimap (switch in Features), in "What can be caught here" and in the
  best places; pool names and spots are learned and shared through the catch exchange
- [X] T068 [P] `OneKeyFishing/README.md` (player manual): fishing pools (how a cast counts, the mouse hover, the
  notices, the maps, the switches, the Water filter's misses)
- [X] T069 [P] Repository `README.md`: the credits of the bundled spots (pfQuest, Forever Nodes, GatherLite with
  their MIT notices) and `npm run pool-spots` in the tools list; `docs/development.md` the tool
- [X] T070 [P] `docs/research/fishing-pools-research.md`: status (spec 040 built, the plan's decisions);
  `docs/ROADMAP.md` keeps the item until the release
- [X] T071 Search for every other reader of `cell.p`, `HasPoolData`, `ThroughWater` and the record's fields
  (`grep -nE "\.p\b|HasPoolData|ThroughWater|CleanRecord|ForSending"` in `OneKeyFishing/` and `tools/`) and confirm
  each handles `p.m`, `p.u` and `k`; fix any missed (`Core/Debug.lua`'s seed item kinds reads `cell.p.i`)
- [X] T072 Confirm no file outside `Pools/` reads `Pools.private`, no layer 1 file names a layer 2 module, no name is
  written outside the name tables (`grep` for `leftText` and `GetWorldCursor`)
- [X] T073 Dead code and duplicates check over the diff (no second copy of the minimap math, of the `p` rules outside
  Checks and the harvest, or of the 3-player rule)
- [X] T074 Review rounds by the review-fix loop (real holes only; blocker, high, medium and real lows fixed in the
  loop; each fix with a test that fails without it); one commit after the final round
- [X] T075 `npm run check`
- [X] T076 `npm test`, once, alone, after the final review round; compare with T001 (the new tests added; V126-V130 the
  only new `VERIFY` markers)
- [X] T077 Hand the in-game checklist `docs/checklists/fishing-pools.md` to the author, one check per message; record
  the results in `verification.md` and `docs/forever-api.md`; remove a marker only after the author's confirmation or
  acceptance
- [ ] T078 After the checks: the author decides the release; `docs/ROADMAP.md` loses the item at the release; a harvest
  reset of the pool zones (`npm run harvest -- --reset <mapID>`) stays the author's later step (research R18)

---

## Dependencies & Execution Order

- **Phase 1 -> Phase 2**: the constitution (T002) before any code that reads a pool's name (T013, T024); the layer
  (T003) and the TOC (T004) before the new files are checked; the stubs (T006) before the tests.
- **Phase 2 -> stories**: the game data (T009-T012) and the spots (T013) before US1 to US4.
- **US1** (Phase 3) needs Phase 2. **US2** (Phase 4) needs T024 (the hover). **US3** (Phase 5) needs T025 (the
  judgment, for the own points) and T026-T028 (the pool part, for `PoolPlaces`). **US4** (Phase 6) needs T024, T025
  (the hover and the certain cast for learning) and T043 (the own points for `k`).
- Shared files are edited in task order, no [P] between them: `Pools/Knowledge.lua` (T013, T031, T043, T056),
  `Pools/Hover.lua` (T024, T034), `CatchDB/CatchDB.lua` (T026, T059), `CatchDB/Checks.lua` (T027, T057),
  `CatchDB/Views.lua` (T028, T047), `Exchange/Share.lua` (T029, T058), `tools/harvest.mjs` (T030, T061),
  `UI/Settings.lua` (T036, T046), the locale files (T037, T050).
- **Polish** after the stories it describes; T071-T076 after all stories; T077 and T078 last.

### Parallel opportunities

- Setup: T006 beside T002-T005.
- Foundational: T007, T008 together; T010 beside T009 and T011.
- US1 tests T014-T023 together; T029 and T030 beside T026-T028.
- US2: T035, T036 beside T034.
- US3 tests T038-T042 together; T044 beside T043.
- US4 tests T051-T055 together; T057, T058 beside T056.
- Documents T062-T070 together.

### Parallel example: User Story 1

```text
T014 mouse_hover_test   T015 geometry_test   T016 cast_judgment_test   T017 sticky_test
T018 pool_part_test   T019 pool_check_test   T020 water_test   T021 share clean   T022 harvest_test   T023 debug
then: T024 Hover.lua -> T025 Judge.lua -> T026 CatchDB -> T027 Checks -> T028 Views
      beside them: T029 Share.lua | T030 harvest.mjs
```

## Implementation Strategy

1. **MVP = Phases 1-3 (US1)**: pool catches apart with their misses, judged by the bundled data and the player's own
   hovers, geometry and items; nothing new is shared except the part's misses.
2. **US2**: the tip and the notice teach the hover.
3. **US3**: the maps and the lists, with the own points.
4. **US4**: names and spots shared and gathered into the seed; the record's `k` meets only clients that check it.
5. **Polish**: documents, the checklist, the definition of done (CHANGELOG and manual in the same commit); the review
   loop and one commit after its final round; then the author's checks in game. `npm run build` refuses open `VERIFY`
   markers: V126-V130 are checked or accepted first, or the author forces the build.

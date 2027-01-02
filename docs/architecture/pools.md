# Architecture: fishing pools

The area `Pools/` (layer 1, spec 040): one module `ns.Pools` in three files, `Pools/Knowledge.lua`, `Pools/Hover.lua`,
`Pools/Judge.lua` (TOC order, after `Fishing/Sound.lua`), sharing internals through `Pools.private` (no file of another
folder reads it). It tells each cast into a fishing pool from open water, keeps the pools' spots and names, and gives
the notices. Its data by ID is in `GameData/Pools.lua`, `GameData/PoolNames.lua` and `GameData/PoolSpots.lua`
([game-data.md](game-data.md)); the catch database writes the pool part and pushes the other players' knowledge down
(`CatchDB/CatchDB.lua`, `CatchDB/Pools.lua`, [catch-db.md](catch-db.md)); its frames are in `UI/` ([ui.md](ui.md):
`UI/PoolMapLayer.lua`, the pools line of `UI/CatchHere.lua`, the tag of `UI/PlaceList.lua`, the rows of
`UI/Settings.lua`, the toast of `UI/Toast.lua`); its `/okf debug` section is in `Core/Debug.lua`. The spec, model and
contract are in `specs/040-fishing-pools/` (`data-model.md`, `contracts/pools.md`); the research behind it in
[fishing-pools-research.md](../research/fishing-pools-research.md); the in-game checklist is
[fishing-pools.md](../checklists/fishing-pools.md). Tests: `tests/pools/`, the pool tests of `tests/catchdb/`
(`pool_part_test.lua`, `pool_check_test.lua`, `pool_reports_test.lua`, `water_test.lua`), `tests/ui/` (`pool_layer_test`,
`minimap_offset_test`, `here_pools_test`, `best_places_pools_test`, `notifications_pools_test`),
`tests/exchange/share/pool_knowledge_test.lua`, `tests/exchange/share/pool_part_clean_test.lua`,
`tests/gamedata/pools_data_test.lua`, `tests/core/debug_pools_test.lua`, `tests/tools/pool_spots_test.mjs` and
`tests/tools/harvest_test.mjs`.

**The rule** (constitution 1.10.0, Principle II): a pool has no ID for an addon (no `id`, no `guid` in the world
cursor's tooltip data, `softinteract` is never a pool). Its localized name under the mouse is looked up at once in the
name tables (the bundled `GameData.PoolNames`, the names this account learned, the shared ones) and becomes object IDs;
from then on everything is by ID. A name is kept only in the name tables: the hover holds it in memory for the notice
and the learning, the record's `k.n.t` carries a learned name.

The module uses layers 0 and 1 only (`Fishing/Mode`, `Fishing/Luremaster`); the catch database asks it by castID, the
UI listens to `POOLS_CHANGED` and `POOL_NOTICE` and calls its functions. A file an update adds loads only after a game
restart, so every reader checks `ns.Pools` first.

## The knowledge (`Pools/Knowledge.lua`)

- **Kinds and masks**: a spot's kinds are a mask, bit `2^(index - 1)` per index of `GameData.Pools.ORDER` (the order
  never changes; a new kind is appended). `Pools.KindIDs(mask)`, `Pools.MaskOf(ids)`; `P.NarrowToZone(ids, mapID)` keeps
  the kinds that spawn on the map (all of them when none does).
- **Places**: `P.PlayerPlace()` gives `{ mapID, x, y, facing, time }` (`C_Map.GetBestMapForUnit`,
  `GetPlayerMapPosition`, `GetPlayerFacing`; a secret facing is none). `P.Yards` measures on a map with
  `C_Map.GetMapWorldSize`; a map without a size measures nothing (the moves of the hover and the sticky pool are then
  not checked, and the map has no spots).
- **Names** (research R3, R7, R15): `P.LookupName(text)` folds the text (`ns.FoldCase`) and finds it, in the client's
  locale (`ns.ClientLocale()`: `enGB` as `enUS`, `ptPT` as `ptBR`), among the bundled names, then the learned ones, then
  the shared ones; `GameData.Pools.NOT_POOLS` and the seed's blocklist refuse a name. `Pools.BundledIDs(locale,
  folded)` gives the bundled IDs (CatchDB/Pools.lua compares reported names with them).
- **Learning** (research R7): a certain cast (below) while the mouse last rested on a name no table holds, with no
  valid hover of a known pool whose kinds hold the item (that pool explains the catch: an object beside it, such as a
  Fishing Rack hovered after it, gains no visit) (the unknown
  hover of `Hover.lua`, newer than any known hover) gives a visit to that name for the cast's name group (the IDs one
  enUS bundled name stands for; casts of two groups give none). A visit counts at the point 15 yards ahead of the cast
  (`P.Ahead`) only farther than 30 yards from every earlier visit of the name on its map, whenever it was (an object
  beside the water, such as a Fishing Hut hovered before a catch, is never learned at one place); at
  `LEARN_VISITS` (2) the name is learned for the locale (`db.pools.names[locale][folded]`, `learned = true`). A visit
  for another group drops the candidate for good (`other = true`, no IDs). At most `MAX_LEARNED_NAMES` (64) per locale,
  the oldest `last` dropped, candidates and `other` entries before learned names (a learned name is never visited
  again, so its `last` stays old); at most `MAX_NAME_SPOTS` (8) spots per candidate.
- **The spots** (research R10): `Pools.Spots(mapID)` merges, within `MERGE_YARDS` (8), the bundled points
  (`GameData.PoolSpots`, faint), the shared ones (the seed's and three players', confirmed; their kinds join a bundled
  spot's), minus the seed's blocked spots, plus the own points (one at a spot confirms it; a new one counts from its
  second pool catch). Kept per map until `P.Changed(maps)` names the map (every map's without `maps`: the shared tables, a
  learned name); a map whose size the game does not give yet is not kept. The map layer keeps each spot's item icon on
  the spot (`spot.icon`). `Pools.HasSpots`, `Pools.NearestSpot(mapID, x, y)`.
- **The own points** (research R11): `P.MarkPoint(start, ids, spot)` after each pool catch: at the spot ahead
  (`known`; any spot for a certain, hover or sticky cast, so a faint spot is confirmed first-hand; the confirmed one a
  geometry cast was judged by), else 15 yards ahead along the facing (snapped to a spot within 8 yards); a mark within 8 yards adds to an
  own point (`n` + 1; an estimate averaged by `n`, a known position kept). At most `MAX_OWN_POINTS` (400) over all maps,
  the lowest `n` dropped, never the point just added (it could not reach its second catch).
- **The shared knowledge** (research R13): `Pools.SetShared(names, spots, blocked)`, called by `CatchDB/Pools.lua`
  only: `names[locale][folded] = { ids }`, `spots[mapID] = { x, y, mask, ... }` (tenths of a percent), `blocked = {
  names = { [locale] = { [folded] = true } }, spots = { [mapID] = { x, y, ... } } }`. Nothing changes for the same
  tables.
- **The own knowledge** (research R12): `Pools.OwnKnowledge()` gives the record's `k = { n, s }` or nil: the learned
  names (newest first, at most `Pools.MAX_RECORD_NAMES` = 32) and the own points with `n >= 2` or `known` (most used
  first, at most `Pools.MAX_RECORD_POINTS` = 200), x and y in ten-thousandths of the map. `Pools.IsRecordName` and the
  limits are public: `CatchDB.CheckRecord` reads them.
- **The stamp**: `Pools.Stamp()` rises at every change of the knowledge (`P.Changed(maps)`), which also fires
  `POOLS_CHANGED`; the catch database writes the own record's `k` when it moved. A catch that only confirms (an own point
  at a known position, already caught at twice, no new kind) raises the stamp for its count in `k` and nothing else: no
  spot changes, so no message and no redraw (spec 044).
- `Pools.Describe()`: the lines of `/okf debug`'s section "Fishing pools" (the hover, the sticky pool, the last five
  judgments, the names of the locale, the current map's spots by state and source, the own points).

## The hover and the notices (`Pools/Hover.lua`)

- **The poll**: a hidden frame's `OnUpdate`, shown only while fishing mode is on (`MODE_CHANGED`), reads every
  `HOVER_POLL` (0.2 s) out of a fight and alive; a timer chain would run on in the tests' long waits. `P.poller`.
- **The object under the mouse** (research R3, V126 confirmed 2026-12-18): only over the 3D world (`GetMouseFoci()` empty, as the
  game gives it over the world, or `WorldFrame` alone; not `IsMouselooking()`), a tooltip of type Object (`C_TooltipInfo.GetWorldCursor()`), a plain text
  that is not the bobber's name (`UnitName("softinteract")`, and every name the own bobber had under the soft target
  this session, so another player's bobber is never a candidate). A name of the tables makes the hover `{ ids, time, mapID,
  x, y, facing, name }` (the kinds narrowed to the zone); a name no table holds makes the unknown hover (the learning's)
  and is listed for `/okf debug` (`MAX_UNKNOWN_NAMES`, 32 a session).
- A poll that reads the same name on the same map and stamp keeps its answer (`KindsOf`) and writes into the hover's
  table; the player's place is read once a poll and handed on (`P.Hover(place)`), spec 044.
- **Its validity** (research R4): `HOVER_SECONDS` (60), the same map, within `HOVER_YARDS` (5), turned no more than
  `STICKY_TURN` (20 degrees). `P.Hover()`, `P.UnknownHover()`, `P.ClearHover()`.
- **The notices** (research R19), each with `settings.poolNotices` and out of a fight: the tip (once per
  session, in memory; `P.ResetTip` for the tests) when fishing mode is on within `TIP_YARDS` (60) of a spot, checked
  every 5 s, as `POOL_NOTICE(text, true)` (a toast of a warning's 10 s) and a chat line (`ns.Print`); "Fishing pool
  nearby: %s" once per spot and session at a new hover, as `POOL_NOTICE(text)`. The texts are looked up at runtime.

## The judgment (`Pools/Judge.lua`)

At `FISHING_CAST_START` the player's place is kept per castID (the last `KEEP_CASTS`, 10). This file loads before
`CatchDB/`, so its handlers of `FISH_CAUGHT` and `FISH_MISSED` judge the cast before the catch database settles it.

- **The loot** (research R6): only the base slots of `ns.Luremaster.Sort` count (the camp's and the talent's extras and
  the fished quest items left out). `P.Fits(base, ids)`: every base item in the union of the kinds' tables and none
  grey; a `partial` kind fits any base loot without a grey item.
- **The geometry** (research R5): `P.Geometry(start)` takes the spots between `GEO_NEAR` (6) and `GEO_FAR` (27) yards
  whose bearing (`atan2(-dx, -dy)` in map yards) is within `GEO_ANGLE` (17.5 degrees) plus `asin(GEO_SLACK / d)` (7
  yards) of the facing, and gives the one nearest to 15 yards among those whose kinds the catch fits
  (`P.Geometry(start, base)`: a catch never marks a spot of another kind), or nil; `P.Geometry(start, base, true)`
  takes the confirmed spots only.
- **The order** (research R8): a base slot with a pool-only item (`GameData.Pools.ONLY`) of a kind of the cast's map:
  `certain` (in an instance, a hover naming the kind), its kinds narrowed to the valid hover's and then to the spot
  ahead's that hold the item (when they share one: the own point and the sticky pool take the pool's kinds, not
  every kind of the zone; the learning takes them all); else `hover` when the loot fits a valid hover; else
  `geometry` with the kinds of the **confirmed** spot ahead the loot fits (a faint spot is a bundled spawn point whose
  pool may not be up: alone it never judges a cast, so open water does not count as pool catches nor confirm it; the
  review of 2026-12-18); else `sticky` when the loot fits the sticky pool; else
  `open` (a hover or spots ahead that the loot does not fit leave the cast to the next step). A cast without base
  loot (a miss, a cut cast, quest items only) counts for a valid hover, then the sticky pool; a miss also settles
  every earlier unjudged cast.
- **The sticky pool** (research R9): a pool catch keeps it at the cast's place; the next cast stays in it within
  `STICKY_SECONDS` (40) of the last cast, on the same map, within `STICKY_YARDS` (3), turned no more than 20 degrees,
  below the kinds' largest catch count (the count goes on only for catches of the same kinds: one judged into another
  pool starts it again); a catch that does not fit ends it. A catch also drops the starts of the earlier unsettled
  casts, as the catch database does, so a later miss never judges them.
- After a pool catch: the sticky pool, the own point, and for a certain cast the learning.
- `Pools.CastJudgment(castID)` gives `{ how, ids }`, `Pools.IsPoolCast(castID)` true for every judgment but `open`;
  nil for a cast not judged or older than the last 10. Asked by `CatchDB`, never sent in a message.

## Messages

- `POOL_NOTICE` (text, tip): the tip (`tip` true) or the "Fishing pool nearby" notice; `UI/Toast.lua` shows a
  `"default"` toast, the tip's as long as a warning's.
- `POOLS_CHANGED`: the knowledge changed (a learned name, an own point, the shared tables; not a catch that only
  confirms one); the map layer, the pools
  line and the best places' tag redraw.

## Saved data

`OneKeyFishingDB.pools` (account; defaults by `ApplyDefaults`, no `DB_SCHEMA` bump): `names[locale][folded]` (`{ name,
ids, v, last, learned, other, spots }`), `points[uiMapID]` (`{ x, y, mask, n, known }`). The settings
`poolNotices` (Notifications, group "Fishing pools") and `poolMap` (main page, Features), both on by default.

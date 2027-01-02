# Architecture: catch database

The `CatchDB/` folder: recording catches by place, the bundled seed and the views. The model and contracts
are in `specs/002-local-catch-db/` (`data-model.md`, `contracts/catchdb-api.md`, `contracts/seed-data.md`,
`contracts/harvest-command.md`), the later additions in `specs/004-public-channel-sync/` (weights, the version
chain) and `specs/005-catch-catalog/` (views across maps, areas, the water filter); the design is recorded in
[history/shared-db-plan.md](../history/shared-db-plan.md). The in-game checklist is
[catch-database.md](../checklists/catch-database.md); the catalog built on the views is [catalog.md](catalog.md).

One module, `ns.CatchDB`, in seven files (TOC order): `SeedData.lua` (the seed, generated), `CatchDB.lua` (the
module table, constants and change stamps, place keys, the seed accessors, the own record (`CatchDB.OwnRecord`, also
for the exchange), its version chain, roll and settle), `Checks.lua` (the checks of other players' records, pure
functions), `Index.lua` (the indexes the views read: the seed's keys, the cells of others' records, the frozen own
records, the own places and items), `Views.lua` (sums, weights, the queries, `Describe`) and `Events.lua` (the game's
events: `ADDON_LOADED`, casts and catches, the index upkeep on `SHARED_DATA_CHANGED`, logout), `Pools.lua` (the other
players' pool knowledge pushed down to `ns.Pools`, spec 040, below) and `Report.lua` (the own record's problem report
`r`, spec 041, below). The files share their
internals through `CatchDB.private` (not an API): a name a later file re-binds into a local is never reassigned; the
reassigned state (`version`, `ownItems`, `ownIndex`, `poolData`, `others`, `frozen`) lives on that table as
`P.<name>`.

## Places and recording

- A place is `<mapID>:<range>:<cell>`: the map as `C_Map.GetBestMapForUnit` returns it,
  `min(4, floor(base rank / 75))`, and a 10x10 grid cell (`"x"` without a position): its column and row digits
  (`CatchDB.CellXY(cell)`, the side `CatchDB.GRID`; spec 025 reads them for the contest map).
- A continent is never a place (spec 011): where the game reports a map of type Continent or above (a cave, such
  as the one before Wailing Caverns, gives Kalimdor 1414), `CatchDB.GetCurrentPlace` takes the zone under the
  player's point (`C_Map.GetMapInfoAtPosition`, The Barrens 1413) and reads the cell and position on it. Without a
  zone there, or without a position on it, there is no place and the cast is not recorded.
- The place is read at every `FISHING_CAST_START` under Catch.lua's cast number (`ns.GetFishingCastID()`), and the
  cast that `FISH_CAUGHT` or `FISH_MISSED` names is settled.
- Every catch and miss goes into `OneKeyFishingDB.shared.mine` (lifetime, never reset) and the account's
  contribution record `shared.records[myID]` (split by game version, read by the harvest).
- `myID` is 8 random base32 characters and never appears in the debug report.
- The subzone (`specs/011-catch-place-fixes` research R3): at `FISHING_CAST_START`, with a position,
  `CatchDB.LookupArea(done)` gives the lowest area ID whose `C_Map.GetAreaInfo` name equals `GetSubZoneText()`,
  both folded with `ns.FoldCase` (Principle II). The answer (an ID, or none) is cached per subzone text for the
  session; the first cast in a subzone walks the IDs 1 to 20000 (`P.MAX_AREA_ID`) in steps of 2000
  (`P.AREA_CHUNK`: the first at once, the rest as the job `areas`), and the cast gets its area when the walk ends (a
  lookup for another subzone during a walk gets none). Settling the cast adds 1 to the cell's `a[areaID]` (at most
  8 areas; a ninth is not added; never for cell `"x"`). Only the ID is stored; every client names it in its own
  language.

## The seed

- `ns.SeedData` is the seed written by `npm run harvest` ([development.md](../development.md)).
- Equal `{ catches, pieces }` entries of its items are one table (spec 044,
  [seed-layout.md](../../specs/044-performance/contracts/seed-layout.md)): the file declares them once in a local `P` and
  the cells name `P[n]`. So **no code writes into a table of the seed**: a write would change every place that shares it.
  The views copy what they add up. V132: the game's Lua loads the file in this layout.
- Its `absorbed[id][epoch] = seq` names every unit it holds and up to which seq (`CatchDB.AbsorbedSeq`,
  `IsAbsorbed`).
- Its `contest` table (spec 025): `{ map = 1434, grid = 50, squares = { [row * 50 + col] = { t, p } } }`, the
  Extravaganza's contest map built by the harvest (`tools/harvest.mjs` `contestSquares`: the contest points of the
  included records, with the reset filter and the player weights, `t` rounded to one decimal, `p` the players); read
  only by `Contest/Map.lua` ([contest.md](contest.md)), which adds the run-time part.

## Rolling the own record

The own record rolls (`specs/002-local-catch-db/data-model.md`, "Rolling the own record") when the seed names it
or before a 501st place:

- a new record starts at the next epoch;
- the old one stays under `"<myID>@<epoch>"` (unless empty or held whole by the seed), counts like the live one
  (not when the seed holds it in part) and goes to peers until a seed holds it whole, so nothing counts twice and
  nothing is lost.

## Queries

- `CatchDB.Query(mapID, cell, filter)` sums the seed and the own record (or `mine`) for a spot, or for the whole
  map when the spot has fewer than 50 catches.
- With `settings.shareDB` on, source "all" also sums every other player's record
  (`shared.records["<id>@<epoch>"]`, the reset rule per build; not one the seed holds in part). With it off, only
  the imported ones (spec 027): the views read others' cells only through `CountedOthers()` (`CatchDB/Index.lua`),
  which gives the whole index with sharing on and its `imported` sets (the entries of units `Share.IsImported`
  marks, the same entry tables) with sharing off. A newer version of a marked unit stays marked.
- A view has `players`: records with a summed cell plus the seed's largest `k`, an ID the seed absorbed only above
  that `k` (a lower bound, never an overcount); and `others`: another player's record has a catch in the sum
  (spec 012: the no-bundled-data hint of "What can be caught here").
- Indexes: the seed gets a per-map key index once, and all stored other records share one index by place key and
  by map (updated in place for the keys `SHARED_DATA_CHANGED` names, dropped without keys). An entry is
  `{ cell, place, src, at }`: `src` (the record's ID and build) and `at` (the prefix, its map and range) are shared
  tables, since there are thousands of entries. The job `others index` builds it after the login; a query that comes
  first finishes it at once (`Others()`), so a reader never sees half of it.
- Results are cached until `CatchDB.GetVersion()` changes, which `SHARED_DATA_CHANGED` bumps (so
  `Share.SetEnabled`, not a direct write of `settings.shareDB`, switches sharing).
- Weights: where five or more other contributions report a cell, none counts for more than a fifth of the
  others' part (water-filling over the raw counts); the seed and the own catch are not scaled. Chances and pieces
  are weighted by catches, `missRate` by casts (so many misses with few catches are capped too); `catches` stays raw
  (a seed cell the harvest weighted gives its raw catches as `r`).
- The skill filter (specs/021-cumulative-skill-filter): `filter.range` is `0` to `3` or `"all"`; `Ranges`
  reads a range r as the ranges 0 to r (more skill never undoes what less skill catches) and `"all"` (or a stray
  `MAX_RANGE`) as every range, for every view. `CatchDB.RangeOf(rank)` is a rank's range (the place keys, the own
  range); `CatchDB.SkillFilter(range)` its filter value (300+ and none are `"all"`). The miss rate is the one
  exception: `Query` sums the chosen range alone (`MissRange`: 300+ for `"all"`) at the scope it chose (the list's
  own sum for range 0) and `BuildView` builds `missRate` and `missLittleData` (fewer than `LITTLE_DATA` raw
  casts) from it, since less skill misses more. Only `Query`'s views carry them; `QueryMap` and `QueryCells`
  (the catalog's) have no miss rate.
- Items: an item neither in the seed nor in the own catch shows only once 3 other IDs reported it on the map
  (`reporters` and `inSeed` per item). Items the client does not know yet are kept and shown as "Unknown item"
  ([ui.md](ui.md)), which the tab reads when it draws the row.

- `CatchDB.ScanItems()` (spec 018): the auction scan's items beyond the own catches, two sets: the seed's items
  and, while sharing is on, the items of other players' counted records that the catalog shows (in the own catch,
  or reported by 3 other contributions on one map), so one forged record cannot add an item. `Views.lua` hands it to
  `Auction.SetItemSource` when it loads.

## Views across maps

For the catch catalog ([catalog.md](catalog.md), `specs/005-catch-catalog`):

- `CatchDB.QueryMap(mapID, filter)`: the whole map's view without the spot fallback (scope `"map"` or `"none"`);
  `CatchDB.QueryCells(mapID, filter)`: one spot view per cell with catches (`cell`, `point` = the average catch
  position, `area` = the subzone with the most casts, other players' parts scaled by their cast factors, ties to the
  lower ID); `CatchDB.Maps(filter)`: the map IDs with data under the source. Every view's items carry `ranges`
  (`{ min, max }`, the skill ranges the item was caught in).
- Change stamps: `CatchDB.MapStamp(mapID)` is `"<global>:<map>"`. A settled cast moves its map;
  `SHARED_DATA_CHANGED` with keys moves the maps of the named records' entries before and after the change; without
  keys (sharing switched, a store rebuilt), a change to an own record, login, and an item new to the own catch move
  the global part. `CatchDB.GetStampVersion()` grows with any move, so a reader skips the comparison while nothing
  moved. QueryMap and QueryCells keep their views until their map's stamp moves, for the `KEEP_FILTERS` (5) filters used
  last; `Maps` its list per source and `Reporters` its counts per map as long; Query keeps its version cache. What
  they return is read only.
- A map with many players is some 20 ms of sums, so a job prepares its view in chunks (spec 044): `CatchDB.WalkMap(mapID,
  filter)` makes a walk its caller holds, `CatchDB.StepWalk(walk)` does one chunk (`WALK_UNITS`: about 30 cells, or 120
  entries of the reporters) and returns true while more is left, and `QueryMap(mapID, filter, walk)` uses the finished sum
  while the map's stamp is still the walk's. Data that moved between two chunks starts the walk again, three times at
  most; then, and for every caller without a walk, `QueryMap` sums all at once, through the same `MapEntries` and
  `AddCell`. The making of the list from the sum (`BuildView`) is one chunk.
- Casting time (spec 024 research R1): every view of `Query`, `QueryMap` and `QueryCells` carries `seconds` (its raw
  cells' summed `t`) and `catchesPerHour` (`3600` x their catches over `seconds`; a seed cell the harvest weighted
  has its `t` scaled with its `c`, so its `c` goes with it, not its raw `r`; nil without time), summed before the water and camp bonus filters (those parts keep no
  time); another player's time is weighted like its catches (from five contributions on) and counts at least 5 s a
  cast (`MIN_CAST_SECONDS`), so a forged record cannot set a place's pace. The best places multiply it by the value of
  one catch.
- The own items (spec 023): `P.ownItems`, item ID -> true for `shared.mine` and every record of the own ID, built on
  first use (Index.lua `OwnItems`). `CatchDB.IsOwnItem(itemID)` reads it (the catalog's trophy collection). `Settle`
  builds it before it writes a catch, adds each new item and, after the write, fires
  `ITEM_FIRST_CAUGHT(itemID, castID)` once per new item (ascending by ID), so the first catch is seen even when no
  view built the set yet. A cast without a place is not settled, so it brings no new item.
- The counted records of one map (spec 025, for the contest map): `CatchDB.EachCountedRecord(mapID, fn)` calls
  `fn(cells, id, inSeed, own)` once per player ID (`inSeed`: the seed holds an older epoch of that player; `own`: the
  character's own ID) with that map's cells (every skill range) of the own record (with the frozen own
  records) or of the records `CountedOthers()` holds, the reset filter applied, the same sources as the views' `"all"`;
  both through the map's prefixes of their indexes (`EachRecordCell`), no frame steps. `CatchDB.CappedSum(amounts, base, players)` sums the other
  players' amounts with the views' player weights (`WeightFactors`: `base`, the seed's and the own amount, is never
  capped but counts in the whole; `players` all the players, the seed's included, default the amounts') and gives
  the capped total.
- The own-cells index: the keys of `mine`, the own record and the frozen own records by `"<mapID>:<range>"`, built
  on first use and grown by `Settle`, so a map's sum no longer walks every own cell. Dropped on a roll, at login and
  on a `SHARED_DATA_CHANGED` without keys or naming an own record (data written past `Settle` needs one).
- The water filter: `filter.water` (`"all"` by default, `"open"`, `"pool"`) reads each cell through its pool part
  `p` (`ThroughWater`): pools `p.c`, `p.m`, `p.u` and `p.i`, open water the rest; players and the 50-catch rule count
  the filtered catches. The miss rate shows under a water filter only when every summed part carries `m` (spec 040,
  research R17): a part of an older build has none (`sum.oldPool`), and the rate is then nil. `CatchDB.HasPoolData()`
  is true once any held cell has a pool part with catches or misses (a false answer is read again after
  `SHARED_DATA_CHANGED`).
- The pool part (spec 040, research R16): `Settle` asks `ns.Pools.IsPoolCast(castID)` (`Pools/Judge.lua` judged the
  cast before) and writes a pool cast into `p = { c, m, u, i }` of both target cells (`PoolPart`, which also sets
  `P.poolData`), beside the cell's totals and a bonus part; the part is inclusive (already in `c`, `m`, `u`, `i`). A
  cast is in `p` and `q` both when it is a pool cast under a camp bonus; the views never combine them (a bonus filter
  reads water as `"all"`). Between spec 011 and 040 no own catch wrote a pool part. An own part of an older build
  (catches, no `m`) stays one: it takes catches but no miss, so its miss rate stays unknown.
- `CatchDB.PoolPlaces(mapID)`: the cells (`{ [digits] = true }`) of the map whose counted data (the seed, the own
  records, `CountedOthers`) has pool catches; the best places' pools tag (spec 040, research R21). Read through the map's
  prefixes of the three indexes, cached per map and `MapStamp`.

## Camp bonus parts

Spec 020 (`specs/020-camp-buffs/`, `data-model.md` "The bonus parts of a cell"): catches made under a camp bonus
(the fishing buff of a Fishing Rack or a Fishing Hut, [fishing-mode.md](fishing-mode.md) `Fishing/Camp.lua`) are
kept apart inside the cell.

- A cell may carry `q = { ["<mask>"] = { c, m, i } }`: one part per mask of bonuses (`"1"` the Rack, `"2"` the Hut,
  `"3"` both), keyed by `tostring(mask)`, never by a number. The parts are **inclusive** (a part's catches, misses
  and items are also in the cell's `c`, `m`, `i`, so no total changes because of `q`) and **disjoint** (a cast is in
  one part at most). A part exists once a cast was written to it. In the seed only, a part may also carry `k`, `r`
  and `x`, written by the harvest over the part's own contributions; records never carry them. A cell without `q`
  is "bonus not known" and counts for `"all"` and `"none"` only.
- Writing: the `FISH_CAUGHT` / `FISH_MISSED` handlers (`Events.lua`) set `cast.mask = ns.Camp.CastMask(castID)`
  before `Settle`; a cast with `mask > 0` also adds to `q[tostring(mask)]` of both target cells (`mine` and the own
  record): `c` and the items, or `m`. A mask of 0 writes no part.
- The filter: `filter.bonus` is `"all"` (default), `"none"` or a bonus key (`"rack"`, `"hut"`). `ThroughBonus` reads
  a cell through it: a key sums the parts whose mask has the key's bit (a cast under both counts for both; a seed
  part's largest `k`, its `r` and `x`), `"none"` is the cell minus all its parts (a part of a mask this version
  does not know included; a cell without parts is read whole, a seed cell's `r` and `x` included). Under a filter
  other than `"all"` the water filter is read as `"all"` (they do not combine), and the miss rate stays (a part has its misses); `littleData` and `catches` are the filtered ones.
  `CatchDB.FilterKey` is `range|source|water|bonus`, a missing `bonus` read as `"all"`.
- The tag, `item.bonus` (data-model.md "A view item's bonus"), in four shapes: nil (an ordinary item);
  `{ key, chance, littleData, catches, players }` (a tagged item with the numbers under its bonus);
  `{ key, littleData = true, catches = 0, players = 0 }` (a known item with no data under its bonus, in an `"all"`
  view); `{ key, plain = true }` (a known item under `"none"` or another bonus's key: the tag is shown, the numbers
  are the view's own). A known item (`GameData.CampBonuses[].items`, `Camp.KnownBonuses`) carries a key in every
  view: in an `"all"` view the bonus of its list under which it has the most catches in the scope (that bonus's
  sub-view gives the numbers), with none under any the lowest-ranked (the Rack, "Little data"); in a view under one
  of its keys that key with the view's numbers; under `"none"` or another key the first of its list, `plain`. Every
  tag of an item known to more than one bonus (a Bloated fish) carries `several = true` (spec 020 decision 32). Else
  an item is
  tagged from the data when every raw catch of it in the scope lies under the bonus and the seed, or at least 3
  players (the own catch one of them), hold it under that bonus (`AddHolders`, `Holds`); never under the source
  `"mine"` (one player). In an `"all"` view the higher-ranked bonus wins (the Hut over the Rack) for an item tagged
  from the data.
- The tag is computed in the pass that sums the view's own scope (the spot or the map `Query` chose), never from
  another scope and never by fetching another view (research R7): `StartTagSums` gives the sum, under `"all"`, one
  sub-sum per bonus the scope holds a part for, filled from the same cells by `AddCell`, and under a key or `"none"`
  `rawAll`, each item's unfiltered catches. A view with `bonus == "all"` gives every untagged item the numbers of
  1.4.0.
- `CatchDB.HasBonusData(key)`: whether any held cell has a part with the bonus's bit (without a key: any part of a
  known bit; an unknown bit counts for nothing): the seed, `mine`, the own record and other players' records only
  while sharing is on. The "Camp bonus" button shows only then. Cached per key in `P.bonusData`, dropped whole at
  `ADDON_LOADED`, on every `SHARED_DATA_CHANGED` (a record with the only part may have left) and when the own catch
  makes a new part (`BonusPart` in `CatchDB.lua`).
- `CatchDB.BonusKeys()`: the keys of `GameData.CampBonuses` in rank order (the menus).
  `CatchDB.DescribeBonusParts(placeKey)`: the own counts of each part of that place by mask ("bonus parts here:
  1 = 12 catches / 3 misses" or "none"), the line `CatchDB.Describe` adds after the current place.
- The harvest (`tools/harvest.mjs`) checks `q` by the client's rules (`checkBonusParts`) and skips a cell that
  breaks them; it sums the parts per mask with their own `k`, `r` and `x`, scales each part and the rest apart and
  builds the cell's totals as their sum; a pool part beside bonus parts is kept and scaled after the cell, clamped to
  the scaled cell (`scalePoolBeside`, spec 040: a cast is in both legitimately).

## The Luremaster part

A cell's optional `l` (spec 028, data-model.md of specs/028-luremaster): `l["<rank>"] = { c, i = { [itemID] = {
extra catches, extra pieces } } }`, the rank as a string. `c` counts the catches that could have had a proc (a lure
on and rank 1 or 2, `Luremaster.CouldProc`), `i` the talent's extras: a later slot is an extra catch and its pieces,
a merge pieces only. It is exclusive: `CatchItems(items, sorted)` writes the base slot at its base pieces and the
camp's slots into `c`, `i` and `q` as before, and leaves the talent's slots out; `Settle(cast, caught, castID,
talent)` writes `l` into both target cells (`TalentPart`, which resets `P.talentData`). A cast whose state is unknown
writes no `l`; a miss neither. The own items (`AddItemsOf`) read `l` too, so a trophy that came as an extra is
caught, and `ITEM_FIRST_CAUGHT` fires for it.

- The check (`CheckTalent` in `CheckCell`, mirrored by `checkTalent` in `tools/harvest.mjs`): keys "1" or "2" only, `c`
  a count, the ranks' together within the cell's (a catch counts in one rank; the harvest's scaling keeps it), each item two counts with the extra catches at most `c`, the pieces at least the
  catches, at least 1, at most `MAX_PIECES * c`.
- The views: `AddCell` sums every cell's `l` into `sum.l` before the filters (another player's into its part of the
  sum, weighted in `BuildView` by the factor of its catches before the water and camp filters, `tc`, as the harvest
  scales it), also into the tag sub-sums,
  since the talent and the camp roll apart; `BuildView` gives each listed item `item.talent[rank] = { chance, perCatch }` (the
  extras per catch of the rank, scaled by the item's base in the whole scope, `sum.lb`, over its base in the cells
  that hold the rank, `bc` and `bi` of `sum.l`, both before the water and camp filters: a proc is a second roll of
  the water's loot; never scaled up from fewer than `MIN_TALENT_BASE` base catches), and with `filter.talent` a rank adds its extras to the item's chance and pieces (the
  base kept in `baseChance` / `basePieces`, the chance at most 1: a water filter's base comes from its sample, the
  talent's rate from the whole cell); an item only in `l` is listed only then. `FilterKey` has a fifth field
  (the rank, `-` when off). `CatchDB.HasTalentData(rank)` answers whether a counted cell holds the rank (cached in
  `P.talentData` like `P.bonusData`); `AddReports` counts the items of `l`, so `Reporters` and `ScanItems` see them.
- `CatchDB.DescribeTalentData()`: the own talent part by rank for the debug report.
- The harvest carries `l`: `cleanCell`, `checkCell`, `sumContributions` (per rank), `scaleCell` (`scaleTalent`, with
  the cell's factor) and `cellLines` (after `q`).

## The casts cut short

A cell's optional `u` (spec 032, data-model.md of specs/032-honest-misses): the casts cut short among its misses (a
recast, a step, another spell before a bite: `Catch.IsCut(castID)`, [catch-and-stats.md](catch-and-stats.md)). It is
**inclusive** in `m`, like `q`: a cut cast settles exactly as a miss (`m + 1`, its seconds in `t`, its position
and subzone) plus `u + 1`, in the cell and in the camp bonus part of its mask (`q[mask].u`); `Settle(cast, nil,
castID, nil, cut)` writes it only once above 0, so a cell without cut casts keeps the fields of 1.8.0. Not in `p`
(no misses) nor in `l` (catches only). `m` keeps meaning "casts without loot"; the honest misses are `m - u`.

- What reads `m` unchanged (FR-011): the record's `seq` and its checks (`seq <= c + m`, `t <= STEP_SECONDS * seq`),
  the harvest's `c + m <= t`, the weights by casts (`Casts = x + m`), `MIN_CAST_SECONDS`, the positions' `n`, the
  subzone counts and the best places' pace (`t`, `tc`).
- The views: `AddCounts` sums `u` with `m`; `ThroughWater` gives `u = 0` with its `m = 0`; `MissNumbers` gives
  the honest misses `m - u` out of `x + m - u` per part with the same cast factors, and the raw casts of
  `missLittleData` without the cut ones; `view.misses` is `raw.m - raw.u`. A cell without `u` (the seed and the
  records before 032, clients not updated) reads 0, so its cut casts stay in its misses and dilute as new casts
  come in.
- `CatchDB.DescribeBonusParts` adds `/ <n> cut` to a part with cut casts (`/okf debug`).
- The harvest carries `u` as an own property above 0 only: `cleanCell`, `checkCell` / `checkBonusParts`,
  `sumContributions` (cell and `q` totals), `scaleCell` / `scaleBonusCell` (scaled by the miss factor and kept
  at most the scaled `m`, per part and for the rest) and `cellLines` (`u = n` after `m`, in a part's head too).

## Checking a received record

`CatchDB.CheckRecord(record)` checks a received record like the harvest's `checkRecord`, but rejects it whole.
Plus: an 8-character base32 ID, at most 1,000 places, `seq` not above the record's casts, item IDs up to
2,147,483,647 (an item the client does not know is accepted), a `proof` of 16 base32 characters, at most
`STEP_SECONDS` (180 s) of casting per step of `seq`, and a cell's `a` absent or at most 8 area IDs from 1
to 2,147,483,647 with counts summing to at most `c + m`, and the open water of a pool part
(`i - p.i` out of `c - p.c`) holding the same item rules. The pool part's misses (spec 040): `p.m` absent (an older
build) or a count at most `m`, `p.u` absent or a count at most `p.m` and at most `u`, and the open water's cut casts
within its misses ("the pool part's misses do not fit the totals", "the pool part's cut casts do not fit its misses").
The record's pool knowledge `k` (spec 040, `CheckKnowledge`) refuses the record only for a broken shape: absent, or
`n` and `s` lists; a name's locale and text strings, at least one whole-number object ID, visits a whole number from
1; a point's map 1 to 2,147,483,647, `x` and `y` 0 to 10,000, its IDs and visits as a name's. What a later version may
widen (a locale, a longer name, more entries, IDs or visits) passes and is cut by `Share.CleanKnowledge`
([exchange.md](exchange.md)), like an unknown object ID. A cell's `q` (spec 020, `CheckBonusParts`): a table
of at most 8 parts (`MAX_BONUS_PARTS`, every mask of three bonuses), each key the decimal text of a whole number
from 1 to 255 with no leading zero, each part a table with counts `c` and `m` and items passing the item rules
against its `c`; the parts' `c` and `m` sum to at most the cell's, every part item is in the cell's `i`, and the
cell minus the parts passes the item rules. The reasons: "the bonus parts are not a table", "too many bonus parts",
"bonus part <key>: not a mask" / "not a part" / the item rule's reason, "the bonus parts do not fit the totals",
"no bonus: " and the rule's reason. A mask with bits this version does not know (4 and above) is valid and kept.
The cut count (spec 032): a cell's `u` absent or a count at most `m` ("the cut casts do not fit the misses"); a
part's `u` absent or a count at most its `m` ("bonus part <key>: the cut casts do not fit"); the parts' `u` at most
the cell's ("the bonus parts' cut casts do not fit the totals") and the rest's `u` at most the rest's `m` ("no bonus:
the cut casts do not fit"). `P.CheckCell` is
exposed for the test of the bundled seed's cells.
Share's `CleanCell` copies `a`; the harvest checks, sums
(the 8 largest), scales and writes it the same way. The own ID is refused by Share's `Store.Accept`, not here
([exchange.md](exchange.md)). `CatchDB.IsBlocked(id)` reads the seed's `blocked`.

## The pool knowledge (`CatchDB/Pools.lua`, spec 040)

- The own record's `k` (research R12): `Settle` writes `Pools.OwnKnowledge()` into the live record when
  `Pools.Stamp()` moved since the last write to that record (nil removes it); the learning and the own points change
  only at a settled cast, so the change rides on its seq.
- The others' knowledge (research R13): `CatchDB.RebuildPoolKnowledge()` walks the records of `CountedOthers()` (every
  record with sharing on, the imported ones with it off; `P.CountedKeys`, which needs no index) for their `k`, as the job
  `pool knowledge`; the old tables stand until its end.
  It counts distinct record IDs per name (locale, folded name, sorted IDs) and per point (merged within
  `Pools.MERGE_YARDS`); `REPORTERS` (3) players make a name or a spot used. The most reported group of a name wins (a
  tie: the lower IDs); a bundled name of the same locale for other IDs, or the seed's blocklist, refuses it. The seed's
  `pools` (`SeedField("pools")`, `EMPTY_SEED.pools = {}`) comes first: its names and spots always, its blocklist as
  the third table. The result goes to `Pools.SetShared(names, spots, blocked)`. Built at `PLAYER_LOGIN` and 2 s after
  the last `SHARED_DATA_CHANGED` of the player's store (`REBUILD_DELAY`: a sync merges record after record).
- The harvest (`tools/harvest.mjs`): `checkRecord` checks `k` by the same rules and keeps a cleaned copy;
  `poolKnowledge(store)` writes the seed's `pools = { names = { [locale] = { { "<name>", id, ... } } }, spots = {
  [mapID] = { x, y, mask, ... } }, blocked = { names, spots } }` from 3 players or more (points merged within 8 yards on
  maps of a known size, `MAP_YARDS` of `tools/pool-spots.mjs`), minus the author's `seed/pool-blocklist.json` (names and
  spots with a reason); names are string values with decimal escapes for every byte above 127, so the seed stays ASCII.
  `npm run harvest -- --pool-check <file.csv>` compares `GameData/PoolSpots.lua` with a ForeverTDB export
  (`objectID,uiMapID,x,y` in percent) and writes nothing.

## The problem report (`CatchDB/Report.lua`, spec 041)

Spec `specs/041-author-reports/` (data-model.md, research R2-R5 and R10, contracts/report-format.md).

- The own record's `r = { v, a, u, e }` (format, addon version, unanswered auction items, cleaned error entries),
  absent when there is nothing to report. `Settle` calls `WriteReport()` right after `WriteKnowledge()`: it builds the
  report through `P.BuildReport()` (in `ns.Safe("CatchDB.WriteReport")`: a failing build is recorded and keeps the old
  report) and writes `own.r` only when the record or the report's signature changed since the last write to that
  record (`reportWritten = { record, signature, inputs }`), so the change rides on that cast's seq; nil removes it. It is
  built only when an input moved: the record, `ns.ErrorsVersion()` or the unanswered auction items (spec 044). A roll
  starts the new record without `r`; its next settled cast writes it. Nothing outside `Settle` writes `r`.
- The restart rule: `Report.lua` is new in 041. While it is not loaded (`P.BuildReport` nil) `Settle` writes nothing,
  and `Core/Debug.lua` says `report: not loaded (restart the game)`.
- `P.BuildReport()`: `u` from `Auction.UnansweredItems()` (the scan guard of the running version, sorted, without
  `GameData.AuctionUnanswered`, at most 16); `e` from `ns.GetErrors()`, newest first: an entry is the addon's own when
  its context is a block the game named the addon for (`ADDON_ACTION_FORBIDDEN`, `ADDON_ACTION_BLOCKED`,
  `INTERFACE_ACTION_BLOCKED`) or when `ns.AddonStackLine(stack)` gives a place (the first stack line in an addon's
  folder is in this one: code loaded after the addon, an extension point's handler, fails in its own folder first and
  is never reported). Each goes as `{ x = context, m = message, s = the ReportStackLine places of its stack, n =
  count }` into `Share.CleanReport`, which cleans the texts (`ReportText`, 64 and 160 bytes) and applies every limit
  (10 entries, 2,048 bytes of strings, 4 stack lines, 16 items): the build and a receiver use the same rules. Nil when
  it holds neither.
  The error log and the guard are read, never written.
- `CatchDB.DescribeReport()`: `report: <n> error(s), <m> auction item(s) in the own record; sent: yes` or `...; sent:
  no (sharing off)`, or `report: none`; the "Shared database" section of `/okf debug` starts with it.
- The exchange copies `r` only through `Share.CleanReport` and never refuses a record for it
  ([exchange.md](exchange.md)). The harvest reads the reports of its input only, never stores them, and prints the
  "Problem reports" and "Patch report" sections ([development.md](../development.md)).

## The version chain

Each epoch of the own record has a chain of 4,096 links from a 26-character secret in `shared.chain` (never sent,
never shown): link 4,096 is `ns.ProofStep(secret)`, each lower link the step of the one above, and the record at seq
`i` carries link `i` as `proof`. Only the owner can name a link above the newest one it published, so nobody can
make up a newer version. Marks every 64 links are built by the job `marks` after a roll or a login
(`CatchDB.private.OwnProofReady()`, read by the tests); a roll starts a new chain, and the seq reaching the top rolls
too. The seq moves in the frame of a catch, at most once a minute, so its proof must be there already: the job
`proof gap` walks the links between the mark above the next version and that version ahead of time (`FillGap`, at the
login and at every bump onto a mark), and `ProofFor` looks the link up (spec 044); only a bump that comes before the
job is done walks it itself. `CatchDB.CheckVersion(held, incoming, steps, state)` steps the incoming proof down to the held seq (resumable) and
compares; the seed carries the `proofs` of the versions it absorbed.

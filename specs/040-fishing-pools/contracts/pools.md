# Contract: Fishing Pools

**Feature**: [../spec.md](../spec.md) | **Data**: [../data-model.md](../data-model.md)

## `ns.Pools` (layer 1, `Pools/`)

| Function | Returns | Notes |
|---|---|---|
| `Pools.CastJudgment(castID)` | `{ how, ids }` or nil | `how`: `"certain"`, `"hover"`, `"geometry"`, `"sticky"`, `"open"`; `ids` the candidate object IDs (for `"certain"` the kinds of the cast's zone whose table holds the pool-only item, research R6); nil for a cast older than the last 10 or not judged. Judged before any layer 2 listener of `FISH_CAUGHT` / `FISH_MISSED` runs (TOC order) |
| `Pools.IsPoolCast(castID)` | boolean | true for every `how` but `"open"`; false for nil |
| `Pools.Spots(mapID)` | list of `{ x, y, mask, confirmed, sources }` | x, y map fractions; `sources` a set of `"bundled"`, `"seed"`, `"shared"`, `"own"`; cached per map and `Pools.Stamp()` |
| `Pools.Stamp()` | number | raised by every change of the knowledge |
| `Pools.KindIDs(mask)` | list of object IDs | the kinds of a spot's mask, in `ORDER` |
| `Pools.NearestSpot(mapID, x, y)` | spot, yards or nil | for the pin of "What can be caught here" |
| `Pools.HasSpots(mapID)` | boolean | |
| `Pools.OwnKnowledge()` | `{ n = {...}, s = {...} }` or nil | the record's `k` (data-model), nil when empty |
| `Pools.SetShared(names, spots, blocked)` | – | called by `CatchDB/Pools.lua` only; `names[locale][folded] = { ids }` (runtime tables, built from the seed's lists and the records), `spots[mapID] = { x, y, mask, ... }` (tenths of a percent), already filtered (3 players, blocklist, seed included); `blocked` the seed's blocklist (`{ names = { [locale] = { [folded] = true } }, spots = { [mapID] = { x, y, ... } } }`), which also hides a bundled name or spot (built: the plan named two arguments); fires `POOLS_CHANGED` when it changed anything |
| `Pools.BundledIDs(locale, folded)`, `Pools.MaskOf(ids)`, `Pools.MERGE_YARDS` | IDs or nil; mask; 8 | built: read by `CatchDB/Pools.lua` (a reported name against the bundled one, the reported kinds' mask, the merge of reported points) |
| `Pools.IsRecordName(text)`, `Pools.MAX_RECORD_NAMES` (32), `MAX_RECORD_POINTS` (200), `MAX_RECORD_IDS` (8), `MAX_NAME_BYTES` (64) | boolean; numbers | built: the `k` limits, read by `CatchDB.CheckRecord` |
| `Pools.Describe()` | list of strings | the debug section's lines |

No other module writes `db.pools`. The UI reads only the functions above.

## Messages

| Message | Arguments | Fired by | Heard by |
|---|---|---|---|
| `POOL_NOTICE` | `text`, `tip` (true for the session's tip: a toast as long as a warning's) | `Pools/Hover.lua`, after checking `settings.poolNotices` and that the player is out of a fight | `UI/Toast.lua` (a `"default"` toast) |
| `POOLS_CHANGED` | – | `Pools` (a learned name, an own point, `SetShared`) | `UI/PoolMapLayer.lua`, `UI/CatchHere.lua` (not `CatchDB/Pools.lua`, whose `SetShared` fires it: the own record's `k` follows `Pools.Stamp()` at the next settle, no listener) |

`FISH_CAUGHT` and `FISH_MISSED` keep their arguments.

## `CatchDB` (layer 2)

| Change | Contract |
|---|---|
| `Settle` | appends `PoolPart(cell)` to its targets with `table.insert` (the bonus slot may be nil, so a third list element would be skipped by `ipairs`) when `ns.Pools.IsPoolCast(castID)`; writes `c`, `i` or `m`, `u` as for a bonus part; sets the own record's `k` from `Pools.OwnKnowledge()` when `Pools.Stamp()` changed since the last write |
| `CheckRecord` / `CheckCell` | the rules of `p.m`, `p.u` and `k` (data-model) |
| `HasPoolData()` | true for a part with `c > 0` or `m > 0`; the cached answer drops on an own write of a part |
| `ThroughWater` | misses and cut casts split by the part (research R17) |
| `CatchDB/Pools.lua` (new) | counts the counted records' `k` and the seed's `pools`, calls `Pools.SetShared` at `PLAYER_LOGIN` and 2 s after the last `SHARED_DATA_CHANGED` of the player's store (`CatchDB.RebuildPoolKnowledge()`, in frame steps of 200 records) |
| `CatchDB.PoolPlaces(mapID)` (new) | `{ [cell digits] = true }` for the cells of a map whose counted data has `p.c > 0`, for the best places' mark (built: cells, not place keys, so every skill range counts) |

## Exchange

`Store.ForSending`, `CleanRecord`: keep `k` through `Share.CleanKnowledge` (the IDs not in `ORDER` dropped, an entry
left with none dropped; the check before it accepts any whole-number IDs). `CleanCell`: `p` with `m` and `u`
(`CleanPart(cell.p)`: built as one function for `p` and `q`, both parts carry `m` and `u`). The import and export carry `k` with the record. No new message type.

## Harvest (`npm run harvest`)

- reads and checks `k`, sums `p.m` and `p.u`, writes `p` beside `q`, writes the seed's `pools` table (data-model);
- `seed/pool-blocklist.json`: `{ "names": { "<locale>": [ { "name": "...", "why": "..." } ] }, "spots": { "<uiMapID>":
  [ { "x": n, "y": n, "why": "..." } ] } }` (x, y in tenths of a percent; a spot within 8 yards is left out), read by
  the run, written by hand (built: keyed by map, a list per locale);
- `--pool-check <file.csv>`: a ForeverTDB export as CSV `objectID,uiMapID,x,y` (x, y in percent); prints the spots
  missing from the bundled ones, those of another kind and the extra ones (8 yards), writes nothing.

## UI

| File | Entry |
|---|---|
| `UI/PoolMapLayer.lua` (new) | world map and battlefield map provider, minimap overlay; `settings.poolMap` |
| `UI/Widgets.lua` | built in two steps: `ns.MinimapView(mapID)` (the player's position, the map's size, the view radius, the minimap's size, the rotation; nil without them) once per placement, then `ns.MinimapOffset(view, x, y, margin)` -> dx, dy in minimap pixels or nil (beyond the radius plus `margin`), used by both map layers; `ns.ShowPoolTag(tag, campTag, name, pools)`, the pools tag beside the camp tag |
| `UI/CatchHere.lua` | the pools line with its pin button (built at the right end of the place line, the place text narrowed while it shows) |
| `UI/PlaceList.lua`, `Catalog/BestPlaces.lua` | `place.pools` true marks a row with the icon of `GameData.Pools.TAG_ITEM` (6358); the tooltip line "Fishing pools" (`UI/BestPlacesTab.lua`) |
| `UI/Settings.lua` | the Notifications group "Fishing pools" (`poolNotices`), the Features row (`poolMap`) |
| `Core/Debug.lua` | a built-in section "Fishing pools" (`Section(lines, ...)`, like "Contest"; not `Debug.AddSection`) |

## Texts (`ns.L`, nine translations each)

- "Fishing pools" (the Notifications group, the best places' tooltip line, the debug section stays English)
- "Fishing pool notices"
- "Show fishing pools on the maps"
- "Hover a fishing pool with the mouse before you cast: its catches are then counted apart."
- "Fishing pool nearby: %s"
- "Fishing pools: %d spots"
- "Nearest fishing pool"
- "Confirmed by players"
- "Possible spot"

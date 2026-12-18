# Data Model: Fishing Pools

**Feature**: [spec.md](spec.md) | **Research**: [research.md](research.md)

## Game data (`GameData/`, layer 0, data only)

### `GameData.Pools` (`GameData/Pools.lua`)

| Field | Shape | Meaning |
|---|---|---|
| `ORDER` | `{ objectID, ... }` | the 25 pool object IDs in a fixed order; a spot's `mask` has bit `2^(index-1)` per kind |
| `KINDS[objectID]` | `{ items = { [itemID] = true }, max = n, zones = { uiMapID, ... }, sign = itemID, partial = true or nil }` | the pool's loot table by item ID, its largest number of catches, the zones it spawns in (empty for Zul'Gurub's), its signature item (the map icon; absent for a partial kind without one), `partial` when its table is not fully known (research R6's table) |
| `ONLY` | `{ [itemID] = true }` | the pool-only items (research 9.3): Raw Sagefish 21071, Raw Greater Sagefish 21153, Elemental Water 7070, Essence of Water 7080, Globe of Water 7079, the trunks 20708, 21113, 21150, 21228, the rums 20709, 21114, 21151, Stranglekelp 3820, Speckled Tastyfish 19807, and School of Whimsyfin's 251524 |
| `NOT_POOLS` | `{ [locale] = { "name", ... } }` | names never taken for a pool, as string values (empty at first) |

Rules: every `ORDER` ID has a `KINDS` entry; every `ONLY` item is in at least one `KINDS[].items`; `max` from 2 to 8;
`sign` an item of `items` when present, absent only on a partial kind. The values are research R6's table.
A test checks them (`tests/gamedata/`).

### `GameData.PoolNames` (`GameData/PoolNames.lua`)

`[objectID] = { enUS = "...", deDE = "...", ... }`: per pool object ID its official name in each of the ten locales of
research R15 (no `itIT`), the shape of `GameData/NpcNames.lua`. Names are string values (UTF-8 literals); keys stay
ASCII (constitution, Technical Constraints). `Pools/Knowledge.lua` builds the lookup `[locale][ns.FoldCase(name)] = {
objectID, ... }` at runtime, once per locale on first use; a name that several IDs share lists them all. A test checks
that every key is in `GameData.Pools.ORDER` and every locale key is one of the ten.

### `GameData.PoolSpots` (`GameData/PoolSpots.lua`)

`[uiMapID] = { x1, y1, mask1, x2, y2, mask2, ... }`: x and y in tenths of a percent of the map (0 to 1000), `mask` the
kinds (bits of `ORDER`). The header holds the MIT notices of pfQuest and Forever Nodes (research R14). A test checks
the triples, the ranges and that every mask bit names a kind whose `zones` list the map.

## Saved data

### `OneKeyFishingDB.pools` (account; new, defaults by `ApplyDefaults`)

| Field | Shape | Written by |
|---|---|---|
| `names[locale][folded]` | `{ name = shown, ids = { objectID, ... }, v = visits, last = serverTime, learned = bool, other = bool }` | `Pools` learning (R7): a candidate until `learned`; `name` the text the client showed (the last read), sent as `k.n.t`; `other` set when a visit pointed to another name group (built: the entry stays as `{ name, other = true, v = 0, last }` without IDs or spots, so the name is never learned again from a mixed case; a later visit only moves `last`, and it ages out by the 64 limit) |
| `names[locale][folded].spots` | `{ { m = uiMapID, x, y, t = serverTime }, ... }` | the visits' points (15 yards ahead of the cast), at most 8 per name, the oldest dropped; a visit counts only farther than 30 yards from every earlier one on its map, whenever it was (built after the code review: a spot key changed when an own point became a spot, and an object beside the water could be learned at one place) |
| `points[uiMapID]` | `{ { x, y, mask, n, known }, ... }` | `Pools` own points (R11): x, y map fractions; `known` true when on a bundled or seed spot |

Limits: 64 names per locale (oldest `last` dropped), 400 points over all maps (the lowest `n` dropped, the first in map order among equals, never the point just added: built, the points keep no time).

### `OneKeyFishingDB.settings` (new keys)

| Key | Default | Where |
|---|---|---|
| `poolNotices` | `true` | Notifications page, group "Fishing pools" (R19) |
| `poolMap` | `true` | main page, "Features" (R20) |

No `DB_SCHEMA` bump: only keys are added.

## The cell's pool part `p` (catch database, records, seed)

`cell.p = { c, m, i, u }`, inclusive in the cell:

| Field | Rule |
|---|---|
| `c` | count, `<= cell.c` |
| `m` | count, `<= cell.m`; always written by this version (0 allowed); absent in a part of an older build, which makes the water filter's miss rate unknown (R17) |
| `i` | items by the item rules against `p.c`; every item also in `cell.i`; the open water (`cell.i - p.i` out of `cell.c - p.c`) holds the item rules |
| `u` | absent or a count, `<= p.m`, `<= (cell.u or 0)`; `(cell.u or 0) - p.u <= cell.m - p.m`; written once above 0 |

A cast is in `p` when `Pools.IsPoolCast(castID)`; it may also be in a bonus part `q` (the two are read apart: a bonus
filter reads water as "all"). The seed's cells carry `p` scaled with the cell (catches by the catch factor, misses by
the miss factor, research R18).

## The record's knowledge `k` (exchange, import and export, harvest)

```text
record.k = {
  n = { { l = "deDE", t = "<names[l][folded].name>", i = { 180750 }, v = 2 }, ... },       -- at most 32
  s = { { m = 1446, x = 6768, y = 2097, i = { 180712, 180752 }, v = 3 }, ... },          -- at most 200
}
```

Checks (`CatchDB.CheckRecord`, the harvest's `checkRecord`) refuse the record only for a broken shape: `k` a table
or absent; `n` and `s` lists; `l` and `t` strings; `i` a list of at least one whole number from 1; `v` a whole number
from 1; `m` a whole number from 1 to 2,147,483,647; `x`, `y` whole numbers from 0 to 10,000. `CatchDB.CheckRecord`
changes nothing. What a later version may widen is cut, not refused (built after the code review), by
`Share.CleanKnowledge` (which `CleanRecord` and `ForSending` run) and the harvest's `checkRecord` (a cleaned copy): IDs
not in `GameData.Pools.ORDER` dropped and at most 8 kept, an entry left with none dropped; a name dropped when its `l`
is not one of `GameData.Pools.LOCALES` (the ten with names and `itIT`; a client's `enGB` and `ptPT` are written as
`enUS` and `ptBR`, `ns.ClientLocale()`) or its `t` is not 1 to 64 bytes without control characters; `v` at most
10,000; at most 32 names and 200 points. The own record goes without `k` when only `k` takes it over the 32 KB a peer
takes (`OwnSendable`). `CleanRecord` and `ForSending` keep `k` through `CleanKnowledge` (fixed fields, the same order). The
own record's `k` is `Pools.OwnKnowledge()`: the learned names (`learned` true) and the own points with `n >= 2` or
`known`.

## The seed's `pools` table (written by `npm run harvest`)

```text
pools = {
  names = { [locale] = { { "<name>", objectID, ... }, ... } },  -- reported by at least 3 players
  spots = { [uiMapID] = { x, y, mask, ... } },                   -- triples as in GameData.PoolSpots
  blocked = { names = { [locale] = { "<name>", ... } }, spots = { [uiMapID] = { x, y, ... } } },
}
```

A name is a string value, never a key, written with Lua decimal escapes for every byte above 127 (`"\208\154..."`), so
`CatchDB/SeedData.lua` stays ASCII (constitution, Technical Constraints) and the value read in game is the UTF-8 name.
Optional: an older seed has none, and `EMPTY_SEED` (`CatchDB/CatchDB.lua`) gains `pools = {}` so that
`SeedField("pools")` gives an empty table, not nil. `seedProblems` checks it, and that the
written seed is ASCII. `CatchDB/Pools.lua` folds the names (`ns.FoldCase`) when it builds `SetShared`'s tables.

## Runtime state (memory only)

| State | Owner | Lifetime |
|---|---|---|
| hover `{ ids, time, x, y, mapID, name }` | `Pools/Hover.lua` | until 60 s, a 5-yard move or a new read |
| cast starts `[castID] = { mapID, x, y, facing, time }` | `Pools/Judge.lua` | the last 10 casts |
| judgments `[castID] = { how, ids }` | `Pools/Judge.lua` | the last 10 casts |
| sticky `{ ids, mapID, x, y, facing, endTime, catches }` | `Pools/Judge.lua` | until R9 ends it |
| shared knowledge `{ names, spots }` | `Pools/Knowledge.lua` (from `SetShared`) | until the next `SetShared` |
| spots per map, stamp | `Pools/Knowledge.lua` | until `POOLS_CHANGED` |
| noticed spots `[spotKey] = true`, unknown names seen | `Pools/Hover.lua` | the session |

## States

A cast: `started` (position and facing kept) -> `judged` (`certain` / `hover` / `geometry` / `sticky` / `open`) ->
settled by `CatchDB` (written to `p` unless `open`).

A name candidate: `unknown` (read, in no table) -> `candidate` (a visit) -> `learned` (2 visits, none elsewhere);
`candidate` -> dropped (a visit elsewhere, or the limit).

A spot: `faint` (bundled only) -> `confirmed` (own pool catch, the seed, or 3 players).

# Research: Fishing Pools

**Feature**: [spec.md](spec.md) | **Date**: 2026-12-17

The game facts come from the two spikes of 2026-12-17 ([forever-api.md](../../docs/forever-api.md), "Fishing pools";
[fishing-pools-research.md](../../docs/research/fishing-pools-research.md), sections 7 and 11), the data facts from
that research (sections 2 and 9) and a fourth survey of the spawn point sources (R14); the code facts from `develop`
at 4452f65. Each decision lists what was rejected.

## R1. The rule: constitution 1.10.0

**Decision**: Principle II gains one bullet: "A world object the game gives an addon no ID for (a fishing pool) MAY be
recognised by its localized name, turned at once into the object's ID through a table of names (bundled, learned by the
client, or shared); the cells, the points, the judgments, the exchange's counts and the views hold the ID only. A name
table keeps the name with the ID it stands for." `CLAUDE.md`'s hard rule "By ID, never by name" gets the same exception
in one sentence. Technical Constraints gain one bullet for third-party data: "Game data from another project's files (a
fishing pool's spawn points) MAY be bundled in `GameData/` when its license allows redistribution: converted by a tool
of the repository into the addon's own format (never a copied file), its license notices kept in the file's header and
in the credits; data under a license that does not allow it (GPL) is only read by checks." MINOR bump (materially
expanded guidance), through `/speckit-constitution`, in the same change as the first code that reads a pool's name
(tasks).

**Rationale**: the author's decision (Q3 of the quiz: the broad wording, the narrow mechanics). Version 1.9.0 is taken
by the textures (spec 025), so this is 1.10.0.

**Alternatives rejected**: a narrow rule for pools only (the author chose the broad wording); a spec-only exception
(the constitution says every deviation is justified in the plan, but a lasting rule belongs in the constitution).

## R2. Where the feature lives: a new area `Pools/` in layer 1

**Decision**: one module `ns.Pools` in a new folder `Pools/` of layer 1 (Game), three files sharing `Pools.private`:

- `Pools/Knowledge.lua`: the names (bundled, learned, shared), the spawn points (bundled, own, shared, seed), the
  learning of names and points, the spots of a map for the views and the maps.
- `Pools/Hover.lua`: the poll of the object under the mouse, the hover state, the session's tip and the "pool nearby"
  notice (`POOL_NOTICE`).
- `Pools/Judge.lua`: each cast's position and facing, the geometry, the loot's fit, the sticky pool, the judgment
  asked by `Pools.CastJudgment(castID)`, the last judgments for `/okf debug`.

The game data by ID in `GameData/Pools.lua` (kinds, items, loot tables, zones), `GameData/PoolNames.lua` (localized
names) and `GameData/PoolSpots.lua` (bundled points). The frames in `UI/PoolMapLayer.lua`; small additions to
`UI/CatchHere.lua`, `UI/PlaceList.lua` / `Catalog/BestPlaces.lua`, `UI/Settings.lua`, `UI/Toast.lua`,
`Core/Debug.lua`. `tools/addon.mjs` puts `Pools` in layer 1, its document is `docs/architecture/pools.md`, its tests
`tests/pools/`.

**Rationale**: the judgment must exist before `CatchDB` settles the cast (layer 2 asks layer 1, as with
`Camp.CastMask` and `Luremaster.Sort`), and it reads the loot of `FISH_CAUGHT` and the cast start of
`FISHING_CAST_START`, both layer 1 messages. The shared knowledge comes from the records (layer 2): `CatchDB` pushes
it down with `Pools.SetShared(...)` (a lower layer exposes a setter, the higher one calls it, the rule of
`Auction.SetItemSource`). A new area keeps `Fishing/` and `Catch/` from growing a third job.

**Alternatives rejected**: inside `Fishing/` (the folder of fishing mode's state; pools are knowledge, not mode);
inside `CatchDB/` (layer 2: the judgment would come after `Settle` has to know it, and the UI's hover notice would
depend on the catch database); one file (about 900 lines with three clocks of their own).

## R3. Reading the object under the mouse

**Decision**: while fishing mode is on, out of a fight (`InCombatLockdown()` false and `ns.Mode.InFight()` false), alive
and not in a vehicle, a ticker of `HOVER_POLL` = 0.2 s reads `C_TooltipInfo.GetWorldCursor()`. A read counts only when
the mouse is over the world (`GetMouseFoci()` holds `WorldFrame` and nothing else; built: also empty, which the game
gives over the world, seen 2026-12-18; the player is not mouselooking), the
data is type 4 (`Enum.TooltipDataType.Object`) and its first line's `leftText` is a string that is not a secret value.
The text is folded (`ns.FoldCase`, the addon's text folding) and looked up in the name tables (R6) for the client's
locale: `GetLocale()` through the addon's aliases (`enGB` -> `enUS`, `ptPT` -> `ptBR`, the `LOCALE_ALIASES` of
`Core/Localization.lua`, made public as `ns.ClientLocale()`); a hit gives one or more object IDs, narrowed to the kinds
of the current zone (`GameData.Pools` zones) when that leaves any. A miss of the tables is kept as an unknown name for
learning (R7), except the bobber's own name (the name of `softinteract` while the bobber is out) and names on the
blocklist.

**Rationale**: spike 2 showed the name under the mouse before and during the channel with a 0.2 s poll; the event
`WORLD_CURSOR_TOOLTIP_UPDATE` alone does not fire again while the mouse rests on the same object, which a poll does
not need. The world-only filter is the prior art's (section 9.5 of the research: a crate or an NPC under the mouse
for a session is the common pitfall). Folding meets the lower-case esES names.

**Alternatives rejected**: the Object tooltip post call (`TooltipDataProcessor`: runs only while the game shows the
tooltip, which the player's settings may hide); the event alone (above); polling outside fishing mode (no use for the
judgment; the notices are for fishing).

**VERIFY(V126)**: `GetMouseFoci()` gives `WorldFrame` over the 3D world and the addon's or the game's frame over the
UI, so the filter takes world objects only (confirmed 2026-12-18; over the world an empty table).

## R4. The hover's validity

**Decision**: a hover is the last pool read: its IDs, `GetTime()`, the player's map position and facing. It stays valid
while the last read is at most `HOVER_SECONDS` = 60 s old, the player is within `HOVER_YARDS` = 5 yards of the place of
that read and has not turned more than `STICKY_TURN` = 20 degrees from its facing (a secret or missing facing skips the
turn check); a new read of a pool replaces it, a move, a turn or the time's end clears it. A read during a cast's
channel counts for that cast.

**Rationale**: the prior art uses 30 to 90 s and "the player has not moved" (The Fishing Log, Fishing Buddy). Five
yards lets the player step on the shore, not walk to the next pool (points lie 30 yards and more apart); the turn limit
keeps a player who faces open water after a hover from writing those misses into the pool part (SC-003).

**Alternatives rejected**: a count of casts instead of time (a slow player loses it); no move check (a hover would
follow the player along the coast).

## R5. The geometry

**Decision**: at `FISHING_CAST_START` the judge keeps the cast's map ID, map position (`C_Map.GetBestMapForUnit`,
`C_Map.GetPlayerMapPosition`) and `GetPlayerFacing()`. In yards (`C_Map.GetMapWorldSize`, as the contest layer does),
a spawn point of that map counts when its distance `d` lies in `GEO_NEAR` = 6 to `GEO_FAR` = 27 yards and its bearing
lies within `GEO_ANGLE` = 17.5 degrees plus `asin(min(1, GEO_SLACK / d))` of the facing, `GEO_SLACK` = 7 yards (the
pool's radius 4 plus the data's precision 3). The bearing in map space: north is `-y`, west is `-x`, the facing turns
counterclockwise from north (`atan2(-dx_yards, -dy_yards)`, the frame of spike 2, check 3). No map position (an
instance) or a secret facing gives no geometry. The points are the map's spots of R10 (every source, faint ones too)
for narrowing a certain cast and for the mark (R11); **a `geometry` judgment (R8) takes the confirmed spots only**
(changed after the review of 2026-12-18: a faint spot is a bundled spawn point whose pool may not be up, and fitting
loot from open water, any loot for a partial kind, counted as pool catches and confirmed the spot for everyone).

**Rationale**: the cast lands 10 to 20 yards ahead within about 17 degrees (the emulators, research 9.1); spike 2 hit a
point at 16.0 yards and 0.01 rad. The sources round to a tenth of a percent, 2 to 7 yards (R14). Map space avoids a new
API (`UnitPosition` agrees, spike 2, but the map functions are already verified in game) and is the space the points
come in.

**Alternatives rejected**: world coordinates from `UnitPosition` and `C_Map.GetWorldPosFromMapPos` per point (a second
frame to keep in step, no gain); the camera's direction (the cast follows the character, research 9.1).

## R6. The loot's fit and the pool-only items

**Decision**: `GameData.Pools` holds, per pool object ID, its loot table by item ID (the signature fish, the kelp, the
rum and the trunk of its tier; the wreckage's trunks, rums and kelp; Elemental Water's three items), its largest number
of catches and its zones; and the set of pool-only items (research 9.3). The judgment reads only the **base slots** of
`ns.Luremaster.Sort(items, castID)` (layer 1): the camp's and the talent's extras (a Bloated fish of a camp bonus, a
Fishing Hut's herb or ore) and the fished quest items are left out; a loot with no base slot says nothing and is judged
as a miss (R8). Base loot **fits** the candidate IDs when every item of it is in the union of their tables and no item
is grey (quality 0); a **partial** kind (its table not fully known, below) fits any base loot without a grey item.
Base loot holding a pool-only item is **certain** only where that item can come from a known pool: the cast's map is in
the `zones` of a kind whose table holds it, or the cast has no map (an instance) and the hover names such a kind; the
candidates become those kinds' IDs. Elsewhere (Mount Hyjal's water essences, an item of a pool no source knows) the
item only fits, like any other.

**Rationale**: the pool's loot rolls only its own table (research 9.1), so an item outside it proves open water; the
pool-only items are certain by the tables against the open water tables and the seed. The tables are written from
the research's facts by ID (sections 9.1 and 9.3: each kind's signature item, the kelp, the rum and the trunk of its
zone's tier) and the seed's items of the pool zones; the emulators' loot data (GPL) is only read by a scratch check of
the tables, never copied, as with the spots (R14).

**Alternatives rejected**: the signature fish alone (open water gives it too, 10 to 25 %); a likelihood score with a
threshold (the author chose fixed classes, Q2).

**The loot tables by ID** (`GameData.Pools.KINDS`). Facts by item and object ID: the items from the emulators' loot
tables (read, not copied: a list of IDs per object, checked against the seed of epoch 24), `max` the largest number of
catches (the client cache's answers for 180656, 180658, 180663, 180684, 180750, 180752; the others from the same
tables), `zones` from the spawn sources (research section 2 and R14; Riverglades 2548 from Forever Nodes). `sign` is
the item whose icon marks the kind on the maps.

| Object ID | Kind | `sign` | `items` | `max` | `zones` |
|---|---|---|---|---|---|
| 180582 | Oily Blackmouth School | 6358 | 6358, 3820, 20708, 20709 | 6 | 1413, 1421, 1436, 1439 |
| 180664 | Oily Blackmouth School | 6358 | 6358, 3820, 21113, 21114 | 6 | 1424, 1437 |
| 180682 | Oily Blackmouth School | 6358 | 6358, 3820, 21150, 21151 | 6 | 1413, 1417, 1434, 1443, 1445 |
| 180750 | Oily Blackmouth School | 6358 | 6358, 3820, 21151, 21228 | 6 | 1444, 1446, 1447 |
| 180900 | Oily Blackmouth School | 6358 | 6358, 3820, 21151, 21228 | 6 | 1434 |
| 180657 | Firefin Snapper School | 6359 | 6359, 3820, 21113, 21114 | 6 | 1424, 1437 |
| 180683 | Firefin Snapper School | 6359 | 6359, 3820, 21150, 21151 | 6 | 1413, 1417, 1434, 1443, 1445 |
| 180752 | Firefin Snapper School | 6359 | 6359, 3820, 21151, 21228 | 6 | 1444, 1446, 1447 |
| 180902 | Firefin Snapper School | 6359 | 6359, 3820, 21151, 21228 | 6 | 1434 |
| 180656 | Sagefish School | 21071 | 21071, 3820, 20708, 20709 | 6 | 1421, 1432 |
| 180663 | Sagefish School | 21071 | 21071, 3820, 21113, 21114 | 8 | 1416, 1424, 1440, 1442 |
| 180684 | Greater Sagefish School | 21153 | 21153, 3820, 21150, 21151 | 6 | 1416, 1434, 2548 |
| 180712 | Stonescale Eel Swarm | 13422 | 13422, 3820, 21151, 21228 | 6 | 1434, 1444, 1446, 1447, 2548 |
| 180658 | School of Deviate Fish | 6522 | 6522, 3820, 20708, 21114 | 6 | 1413 |
| 180753 | Patch of Elemental Water | 7070 | 7070, 7079, 7080 | 4 | 1447 |
| 180661 | Oil Spill | 6359 | 6359, 3820, 21113, 21114 (the emulators give it Firefin Snapper's table) | 6 | 1442 |
| 180655 | Floating Debris | 20708 | 20708, 20709, 3820, 6643, 6645, 21162 | 6 | 1413, 1421, 1432, 1436, 1439 |
| 180662 | Floating Wreckage | 21113 | 21113, 21114, 3820, 6647, 13881 | 4 | 1424, 1437, 1442 |
| 180685 | Floating Wreckage | 21150 | 21150, 21151, 3820, 8366, 21164 | 4 | 1413, 1416, 1417, 1434, 1443, 1445 |
| 180751 | Floating Wreckage | 21228 | 21228, 21151, 3820, 13881, 13891, 21243 | 4 | 1444, 1446, 1447 |
| 180901 | Floating Wreckage | 21228 | 21228, 21151, 3820, 13881, 13891, 21243 | 4 | 1434 |
| 180248 | School of Tastyfish | 19807 | 19807, 19803, 19805, 19806, 19808, 6358, 6359, 13422 | 5 | 1434 |
| 180369 | Muddy Churning Waters | 19975 | 19975 | 3 | none (Zul'Gurub, an instance) |
| 180184 | School of Fish | none | partial (the emulators' table is a placeholder) | 6 | 1429 |
| 572928 | School of Whimsyfin | 251524 | 251524, partial (new in Forever) | 6 | 1433 |

A **partial** kind (`partial = true`) fits any base loot without a grey item; its known items still make a certain
cast; with no `sign` the maps show the fishing icon of `GameData/Icons.lua`. `max` 6 where no source gives it.

**VERIFY(V127)**: in Forever a pool's loot holds only items of its table (no item outside it reaches the pool part);
the share of pool-only items among the pool part's catches is 10 to 20 % (SC-001).

## R7. Learning a name

**Decision**: an unknown name (R3) read in a valid hover is a **candidate**. When a cast in that hover yields a
pool-only item whose candidate IDs (R6) narrowed to the zone are of one name group (the IDs one bundled name stands
for in enUS; a single ID when no group holds it), the candidate gains a **visit** for that group, at most one per spot
(R10's nearest point, else a 30-yard grid square of the map; built: a spot counts once, never again after 30 minutes,
so an object beside the water such as a Fishing Hut is never learned at one place). At `LEARN_VISITS` = 2 visits with no
visit for another group the name is learned for the locale; a visit for another group clears it. Learned names live
in the account's `db.pools.names[locale][folded]` with their IDs and visits; at most `MAX_LEARNED_NAMES` = 64 per
locale, the oldest dropped.

**Rationale**: the author's decision (Q4: counted by visits, not casts); two visits keep one odd catch from teaching a
wrong name and stay within SC-006's three. A name group, not a single ID: one name stands for several IDs by zone
(spike 2, check 5).

**Alternatives rejected**: learning from the signature fish (open water gives it); one visit (a pool-only item caught
while a crate's name was under the mouse would teach the crate).

## R8. The cast's judgment

**Decision**: `Judge.lua` judges each cast when its loot or its miss is known, before `CatchDB` settles it (TOC order:
layer 1 hears `FISH_CAUGHT` and `FISH_MISSED` first), in this order:

1. loot with a pool-only item: **certain**;
2. loot that fits the hover's IDs: **hover**; loot that fits the geometry's IDs (the kinds of the points R5 found):
   **geometry**; loot that does not fit: **open** (built: a hover or spots ahead the loot does not fit leave the cast
   to the next step, and a certain cast's kinds are narrowed to the hover's, then the spot ahead's);
3. a valid sticky pool (R9) and loot that fits it: **sticky**; loot that does not fit ends it: **open**;
4. a miss (or a cut cast): **hover** with a valid hover, **sticky** with a valid sticky pool, else **open**.

`Pools.CastJudgment(castID)` returns `{ how, ids }` (`how` one of `"certain"`, `"hover"`, `"geometry"`, `"sticky"`,
`"open"`; `ids` the candidate object IDs) for the last `KEEP_CASTS` = 10 casts, nil for an older or unknown one.
`Pools.IsPoolCast(castID)` is true for every `how` but `"open"`. A cast in an instance or without a place is judged
the same (the hover and the items still work), though `CatchDB` writes no cell there.

**Rationale**: the author's classes (Q2) and the miss rule (Q6, Q8); the bus rule of `CLAUDE.md` (asked from the
module, never sent in a message), as `Camp.CastMask` and `Catch.IsCut`.

**Alternatives rejected**: a new argument of `FISH_CAUGHT` (the bus rule); judging at `CatchDB`'s `Settle` (layer 2
would need the hover).

## R9. The sticky pool

**Decision**: a cast judged certain, hover, geometry or sticky with a catch starts or keeps the sticky pool: its IDs,
the player's position and facing at that cast, the time of its end, its catches. The next cast is in it when it starts
at most `STICKY_SECONDS` = 40 s after the last cast's end, within `STICKY_YARDS` = 3 yards of its position and
`STICKY_TURN` = 20 degrees of its facing, and the catches are below the largest `max` of its IDs. A catch that does not
fit, a move, a turn, the time's end or the count ends it. A miss in it counts and keeps it (no catch).

**Rationale**: Fishing Buddy's sticky pool (5 casts, 32 s, 6 yards) tightened, since our geometry and items already
take the casts it was made for; the count ends it when the pool must have gone (research 9.1: 2 to 8 catches).

**Alternatives rejected**: no count limit (a pool that despawned would keep the open water's casts); Fishing Buddy's
6 yards (one step to a second pool).

## R10. The spots

**Decision**: a map's spots are one list per uiMapID: each spot `{ x, y, mask, sources, confirmed }` (the contract's
shape), the bundled ones (R14) merged with the seed's, the shared and the own (R11) within `MERGE_YARDS` = 8 yards (the
bundled position wins, then the seed's, the shared, the own; the kinds join). A spot is **confirmed** when the player's
own pool cast found it (R11), the seed holds it, or at least `REPORTERS` = 3 other players report it (R12); else
**faint**. `Pools.Spots(mapID)` gives the list, built once per map and stamp (`Pools.Stamp()`, raised on any change) and
dropped on `POOLS_CHANGED`.

**Rationale**: the author's map decision (Q15: confirmed bright, bundled faint); 8 yards joins a source's rounding (up
to 7 yards) without joining neighbours (30 yards and more apart).

**Alternatives rejected**: drawing the sources apart (two markers for one pool, a pitfall of the prior art).

## R11. The own points

**Decision**: a pool cast with a catch (certain, hover, geometry, sticky) marks a spot: the geometry's point when R5
found one (the nearest to 15 yards ahead), else an estimate 15 yards ahead along the facing. The account keeps
`db.pools.points[mapID]` = list of `{ x, y, ids mask, n }`: a mark within `MERGE_YARDS` of a kept point adds to it
(position averaged by `n` for an estimate, the known point's position kept), else a new one; at most
`MAX_OWN_POINTS` = 400 over all maps, the least used dropped. A kept point with `n` >= 1 on a known spot confirms it; a
new point needs `n` >= 2 to count as a spot (one estimate may be off by the cast's spread). Since a geometry cast is
judged only by a confirmed spot (R5), a faint spot is confirmed only by a certain, hover or sticky cast.

**Rationale**: first-hand only (the author's Q7 and Q9); 15 yards is the middle of the cast's reach.

**Alternatives rejected**: points from hovers alone (a name is shown from 40 yards and more: the prior art's 13 to 17
yards guess is what the estimate already does, and a hover without a catch proves nothing).

## R12. The pool knowledge in the record

**Decision**: the record gains one top-level field `k = { n = { ... }, s = { ... } }`, sent only with sharing on and
only when not empty:

- `n`: the own learned names, each `{ l = locale, t = name, i = { objectID, ... }, v = visits }`, at most
  `MAX_RECORD_NAMES` = 32;
- `s`: the own points with `n` >= 2 or on a known spot, each `{ m = uiMapID, x = 0..10000, y = 0..10000, i = { objectID,
  ... }, v = n }` (map fraction times 10000, whole numbers), at most `MAX_RECORD_POINTS` = 200.

`Store.ForSending` and `CleanRecord` (Share.lua) keep `k` through a `CleanKnowledge` with fixed fields;
`CatchDB.CheckRecord` checks it (a table; known locales; a name of 1 to 64 bytes without control characters; object IDs
of `GameData.Pools`, an unknown one dropped, not rejected; whole numbers in range; the limits) and rejects a record
whose `k` breaks a rule. The own record's `k` is written by `CatchDB` from `Pools.OwnKnowledge()` at `Settle` of a cast
that changed it (learning happens only at a settled cast, so the seq rule holds: a change rides on a cast that bumps
the seq). An older client drops `k` (`CleanRecord` whitelists the fields) and relays the record without it, as with
every newer field (exchange.md, spec 032's `u`).

**Rationale**: the author's Q9 (names and points); the record's fixed fields and size (32 KB, research of the exchange)
leave room: 32 names and 200 points are under 4 KB before compression. A top-level field: a name is not a place, and a
point is finer than a cell.

**Alternatives rejected**: points inside the cells (`p.s`: a cell is coarser than a point, and the cell rules would
grow a list); a message of its own (a second protocol, against the record's one queue and budget).

## R13. Accepting others' knowledge

**Decision**: `CatchDB/Pools.lua` (layer 2, a new file of the catch database) walks the counted records
(`CountedOthers()`, the imported ones with sharing off, R16 of spec 027) for their `k` and counts distinct record IDs
per (locale, folded name, ID group) and per spot (merged within `MERGE_YARDS`). A name or a spot with at least
`REPORTERS` = 3 distinct players, not on the seed's blocklist and not against the bundled data (a bundled name of the
same locale standing for other IDs is refused; a spot at a bundled spot whose kinds differ adds its kinds to it,
FR-042), is pushed down by `Pools.SetShared(names, spots)`, together with the seed's `pools` table, at load (after the
index) and on `SHARED_DATA_CHANGED`. With sharing off and nothing imported, `SetShared` gets the seed only.

**Rationale**: the catalog's rule of 3 players (`NEW_ITEM_REPORTERS`, `Holds`), the author's Q9; the layer rule.

**Alternatives rejected**: using one player's report (a single forged record would teach every client); building it in
`Views.lua` (the views are about cells).

## R14. The bundled spawn points and their licences

**Decision**: `GameData/PoolSpots.lua` holds per uiMapID a flat list `x, y, mask` (x and y in tenths of a percent,
`mask` a bit per index of `GameData.Pools.ORDER`), from **pfQuest** (`shagu/pfQuest`, MIT, "Copyright (c) 2017-2021
Eric Mauser (Shagu)": 617 points, 98 % of ForeverTDB's positions within 5 yards, the same kinds at 532 of 541 matched
points), plus the points of **Forever Nodes** (`LvcidLabs/ForeverNodes`, MIT, "Copyright (c) 2026 Lvcid", from
GatherLite, MIT, "Copyright (c) 2019 Wuild") that pfQuest lacks (Riverglades, uiMap 2548). Both MIT notices are in the
file's header, as their licences ask. The 50 School of Tastyfish points stay (Q17: no special rules), the contest map
does not use them. About 7 KB. ForeverTDB (GPL-2.0) and vmangos (GPL-2.0) are used only by a check run in the tasks
(positions within 5 yards, kinds), never copied.

**Provenance, for the author**: pfQuest's README says its vanilla data is "powered by the database of VMaNGOS"
(GPL-2.0); Forever Nodes and GatherLite are scraped from Wowhead. Every permissive source has such roots; the
positions are facts of the game world, and the repositories license them under MIT. With Forever Nodes and GatherLite
alone (Wowhead-derived), 36 % of the spots and three kinds (School of Deviate Fish, Oil Spill, Patch of Elemental
Water) would be left for the players to learn. **The author's choice (2026-12-17): both, pfQuest and Forever Nodes.**

**How the data gets in**: no file of either addon is copied into the repository or the package. A tool
`tools/pool-spots.mjs` (`npm run pool-spots -- <pfQuest objects.lua> <Forever Nodes Data.lua>`, the files downloaded
at a pinned commit into the gitignored `static/`) parses both as data (luaparse, never executed), keeps only the pool
objects of `GameData.Pools.ORDER`, maps Forever Nodes' kind names to object IDs, merges points within 8 yards (pfQuest's
position wins, the kinds join), and writes `GameData/PoolSpots.lua` in the addon's own format (`[uiMapID] = { x, y,
mask, ... }`) with both MIT notices and the sources' commits in its header. The repository's `README.md` credits both.
A rerun after a source's update gives a reviewable diff.

**Rationale**: the author's Q7 (MIT sources with their notice); the survey of 2026-12-17 (four sources, licences from
their `LICENSE` files, coverage computed with the Forever map bounds; Tanaris: every source has the point 1.6 yards
from ForeverTDB's).

**Alternatives rejected**: ForeverTDB (GPL-2.0 in an MIT addon); GatherMate2_Data (no licence, no fish data in Forever);
pfQuest-turtle (Turtle WoW's world).

## R15. The bundled names

**Decision**: `GameData/PoolNames.lua` holds, per pool object ID, its official name in each locale (`[objectID] = { enUS
= "...", deDE = "...", ... }`, the shape of `GameData/NpcNames.lua`), from Wowhead Forever's tooltips for enUS, deDE,
esES, esMX, frFR, koKR, ptBR, ruRU, zhCN, zhTW (research 9.2; the table by object ID is kept in this folder as
`pool-names.csv`, the source of `GameData/PoolNames.lua`); itIT has none and learns. Names are official game strings in
UTF-8 **values**, which the constitution allows in `GameData/`; its keys stay ASCII, so a name is never a key in a Lua
file. `Pools/Knowledge.lua` builds the lookup by folded name at runtime; a name two kinds share (frFR and ptBR Debris
and Wreckage) then lists both IDs. A blocklist `GameData.Pools.NOT_POOLS` (names as values) is empty at first; the
harvest's blocklist (R18) reaches the clients through the seed.

**Rationale**: the author's Q4; spike 2 matched all six enUS names of the author's client cache.

**VERIFY(V128)**: the bundled names of the nine other locales are the names the clients show (accepted until a player
of that language reports otherwise; the learning corrects a missing one).

## R16. The pool part

**Decision**: `p = { c, m, i, u }`: `c` and `i` the pool casts' catches and items, `m` their misses (`m` always present
in a part this version writes, 0 allowed), `u` the cut casts among them (written once above 0); inclusive in the cell
(no total changes), next to the bonus parts `q` and the talent part `l` (a cast may be in `p` and in a `q` part). A
`PoolPart(cell)` constructor in `CatchDB.lua` makes `{ c = 0, m = 0, i = {} }` on first use and sets
`P.poolData = true`; `Settle` adds it to its targets when `Pools.IsPoolCast(castID)`. `CheckCell` adds: `p.m` absent
or a count with `p.m <= cell.m`; `p.u` absent or a count with `p.u <= p.m`, `p.u <= (cell.u or 0)`, and
`(cell.u or 0) - p.u <= cell.m - p.m`. `CleanCell` keeps `m` and `u` (`CleanPart(cell.p, true)`). `HasPoolData`
counts a part with `c > 0` or `m > 0`.

**Rationale**: the author's Q6 and Q12 (one part, misses and cut casts); the models of `q` (spec 020) and `u` (spec
032); a part from a build before spec 011 has no `m` and is read as "misses unknown" (R17).

**Alternatives rejected**: an exclusive part (every reader of `c` and `m` would change); a part per kind (Q12).

## R17. The Water filter with misses

**Decision**: `ThroughWater` gives "pool" `{ c = p.c, m = p.m, u = p.u or 0, i = p.i }` and "open" `c - p.c`,
`m - p.m`, `u - (p.u or 0)`, `i - p.i`. `missRate` is shown under a water filter when every cell of the scope with a
pool part has `p.m` (a part of an older build makes it nil, as today); the misses' little-data rule follows the filtered
counts. Nothing else of the filter changes (`FilterKey`, the bonus filter forcing "all").

**Rationale**: FR-015; an old part without misses cannot say how many of the cell's misses were the pool's.

## R18. The harvest

**Decision**: `tools/harvest.mjs`:

- the pool part: `cleanCell` and `checkCell` mirror R16; `sumContributions` sums `p.m` and `p.u`; `scaleCell` scales the
  part's misses by `missFactor` like the cell's, beside `q` too: the bonus branch scales the cell first, then `p` is
  scaled and clamped to the scaled cell: each `p.i` item at most the cell's item, `p.c` the sum of its items and at most
  `c`, `p.m` at most `m`, `p.u` at most `u` and `p.m` and at least `u - (m - p.m)` (open water's cut casts stay within
  its misses), so `checkCell` holds after rounding; the seed writer prints `p` beside `q` (the `else if` goes);
  `withoutPoolBesideBonus` goes (a cast is now in both legitimately, and the views never combine them: a bonus filter
  reads water as "all");
- the knowledge: `checkRecord` keeps `k` by R12's rules; a new `poolKnowledge(store)` counts distinct contributions per
  name and per merged point (8 yards in map space) and writes a seed table `pools = { names = { [locale] = { { name,
  ids... }, ... } }, spots = { [uiMapID] = { x, y, mask, ... } }, blocked = { ... } }` of the entries with at least 3
  players and not on `seed/pool-blocklist.json` (names and spots the author refuses, with a reason; names compared by
  the harvest's `foldCase`, a port of `ns.FoldCase` tested on the same cases); a name is a string value written with Lua
  decimal escapes for every byte above 127, so the seed file stays ASCII (data-model); `seedProblems` checks the table
  (optional for older seeds, as `contest`) and that the seed is ASCII;
- a check `--pool-check` (not in the default run) compares `GameData/PoolSpots.lua` with a local ForeverTDB export given
  on the command line and prints the spots and kinds that differ (GPL data read, nothing written from it).

The reset of the pool zones stays a later manual step (`--reset <mapID>`, Q13).

**Rationale**: the author's Q4, Q9 and Q13; the harvest's existing patterns (`contestSquares`, `--block`).

## R19. Notices

**Decision**: one switch `settings.poolNotices` (default true) on the Notifications page, a new group "Fishing pools"
(the page's groups, `NotificationGroups`). `Hover.lua` fires `POOL_NOTICE (text)` after checking the switch and that
the player is out of a fight; `UI/Toast.lua` shows it as a `"default"` toast. The tip ("Hover a fishing pool with the
mouse before you cast: its catches are then counted apart.") once per session (in memory; built after the author's
check of 2026-12-18, which found it too short to read: at first once per account in `db.pools.tipShown`), the first
time fishing mode is on with a spot of the current map within 60 yards, as a toast of a warning's 10 seconds
(`POOL_NOTICE(text, true)`) and a chat line. The notice ("Fishing pool nearby: %s", the name the
game showed) once per spot (R10's nearest spot within 30 yards of 15 yards ahead, else the 30-yard square) per session
(in memory). The detection does not read the switch.

**Rationale**: the author's Q10 and Q14; the name shown is the game's own text of that client, not data.

**Alternatives rejected**: a warning toast (it is no warning); the indicator (Q10 did not choose it).

## R20. The map layer

**Decision**: `UI/PoolMapLayer.lua`, built like `UI/ContestMapLayer.lua` (one data provider per map, added out of
combat, one permanent pin taking no mouse, textures pooled on it; one masked, clipping overlay child of the minimap
placed every 0.05 s), for every uiMap: each spot of `Pools.Spots(mapID)` is the icon of its first kind's signature item
(`C_Item.GetItemIconByID`), 14 px on the world map and 10 px on the minimap, alpha 1 when confirmed and 0.45 desaturated
when faint. The minimap's math (`PlaceMinimap`: the player's map position, `GetMapWorldSize`, `C_Minimap.GetViewRadius`,
the rotation) moves into a shared helper `ns.MinimapOffset(mapID, x, y)` in `UI/Widgets.lua`, which the contest layer
then uses too. A point's tooltip: while the world map shows the layer, the pin's `OnUpdate` (0.1 s) compares the
canvas's normalized cursor position (`ScrollContainer:GetNormalizedCursorPosition`) with the spots and shows
`GameTooltip` (kinds by their item names, "Confirmed by players" or "Possible spot") for the nearest within 8 px; the
pin itself keeps taking no mouse (the protected passthrough of the contest layer). The switch `settings.poolMap`
(default true) on the main page's "Features"; off removes both layers at once. Refresh on `POOLS_CHANGED`,
`SETTINGS_CHANGED("poolMap")`, the map's own callbacks, zone and zoom events.

**Rationale**: the author's Q11, Q15 and Q18 (both maps, every kind); the contest layer's design passed in game (V113,
V115); an item icon needs no new texture file.

**Alternatives rejected**: one frame per point with the mouse on (the protected `CheckMouseButtonPassthrough` the
contest layer had to avoid); a new texture in `Media/Textures/` (the item icons say the kind).

**VERIFY(V129)**: the item icons show on the world map and the minimap at their spots, faint ones dimmed, and the
world map's tooltip follows the cursor over a spot. **VERIFY(V130)**: no blocked action in a fight after the world map
showed the pools layer and its tooltip (as V113).

## R21. The lists

**Decision**: "What can be caught here" gets one line under the counts when the current map has spots: the kinds'
signature item icons and "Fishing pools: N spots", with a pin button to the nearest spot (`MapPin.Target` /
`MapPin.Set`). The best places mark a zone, a subzone group or a spot with pool data (its cells' `p.c > 0` in the
counted sources) or, for a zone, spots in `Pools.Spots`, with a tag icon after the name (`ns.ShowTag`'s pattern, a
fish icon by file ID) and a tooltip line "Fishing pools".

**Rationale**: the author's Q16 (A + C).

**Changed** (the author's check of 2026-12-18): nearly every fishing zone has bundled spots, so a zone's tag told
nothing. Only subzones and spots carry the tag; the zone keeps a tooltip line. The line is a sentence for each level:
"This zone has fishing pools.", "This subzone has fishing pools.", "This spot has fishing pools."

## R22. Debug and messages

**Decision**: a built-in section "Fishing pools" of `Core/Debug.lua`, written like the "Contest" one (`Section(lines,
...)`, guarded by `ns.Pools`; `Debug.AddSection` is the extension point for code loaded after the addon): the hover
(IDs, age, distance), the sticky pool, the last 10 judgments (`castID how ids`), the counts of bundled, learned and
shared names for the locale, the current map's spots by source and state, the unknown names seen this session. Two new
messages: `POOL_NOTICE (text)` (R19) and `POOLS_CHANGED` (the knowledge or the spots changed: a learned name, an own
point, `SetShared`), both listed in `CLAUDE.md`.

## R23. Saved data

**Decision**: `OneKeyFishingDB.pools = { names = {}, points = {} }` (account; built: `tipShown` dropped when the tip
became once per session, before any release, so no migration), two settings keys
(`poolNotices`, `poolMap`), defaults through `ApplyDefaults`; no `DB_SCHEMA` bump (only added keys). The record's `k`
and the cell's `p.m`, `p.u` are covered by the exchange's checks, not by `DB_SCHEMA`.

## The open VERIFY markers

V126 (the world-only filter), V127 (the loot tables), V128 (the names of other locales), V129 (the icons and the
tooltip on the maps), V130 (no blocked action after the layer). The other game facts this plan builds on were seen in
the spikes: the name under the mouse during the channel, the frame of the position and the facing, the tooltip's one
line.

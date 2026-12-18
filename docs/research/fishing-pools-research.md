# Fishing pools: research

Pre-spec research for the ROADMAP item "Fishing pools" (2026-12-17): telling a cast into a fishing pool apart from
open water, so `Settle` can write a cell's pool part `p`, and finding pools near the player.

**Status (2026-12-17)**: decided (section 10), both spikes done (sections 8 and 11), and built as spec 040 on its
branch: [specs/040-fishing-pools](../../specs/040-fishing-pools/spec.md) (the plan's decisions in its `research.md`,
R1 to R21), the module in [architecture/pools.md](../architecture/pools.md). The in-game checklist
[fishing-pools.md](../checklists/fishing-pools.md) closes V126 to V130. Sections 1 to 9 are the research as it was
before the decisions; where they differ, section 10 and the spec win.

Sources are marked: **[Data]** the game's DB2 tables from wago.tools, product `wowf`, build 1.60.1.71427, and
Wowhead's Forever tooltip API; **[Client]** the author's interface export (build 1.60.1.70685, see
[forever-api.md](../forever-api.md)); **[Addon]** this repository; **[Others]** other addons' source code (installed
in the author's client, the author's local examples, GitHub); **[Game]** seen in game.

## 1. What is known

- **[Game]** A pool's loot has the bobber as its source (`GetLootSourceInfo` gives `GameObject-...-35591-...`), the
  same as open water (V3, Ratchet, 2026-11-06). An independent probe on the Forever beta (Pagle, build 70338,
  2026-10-11, `timemir/pagle-addon`, `probes/fishing-signals/results/2026-10-11-build70338-report.md`) saw the
  same on all 15 loot windows, two of them right after hovering "Oily Blackmouth School".
- **[Others]** Private-server emulators (TrinityCore, CMaNGOS) look for a fishing hole within its radius of the
  bobber and send the loot with the pool's GUID. Blizzard's Forever server does not, so the loot source cannot
  show a pool.
- **[Game]** Pools have loot of their own: Azshara's water essences came only from the pool (2026-11-29,
  [fishing-investigation.md](../fishing-investigation.md)). The coastal cells there hold far more misses per catch,
  because players recast until the bobber lands in the pool.
- **[Addon]** The cell's pool part `p = { c, i }`, the Water filter and `CatchDB.HasPoolData()` are ready. Nothing
  writes `p` since spec 011. A miss has no pool part (`p` has no `m`), so the Water filter shows no miss rate.

## 2. The game's data

- **[Data]** Pools are server objects (game object type 25, fishing hole). The client's `GameObjects` table holds
  only client-spawned objects: no pool, no bobber. So no pool name or ID can be looked up in the client. An object's
  name comes from the server in the client's language.
- **[Data]** Pool object IDs, each checked one by one against Wowhead's Forever tooltip API (type "Fishing Pool").
  The zones come from Polestar's Forever data (built from pfQuest and Questie):

| Object ID(s) | Name | Zones (uiMapID) | |---|---|---| | 180582, 180664, 180682, 180750, 180900 | Oily Blackmouth
School | 1413, 1417, 1421, 1424, 1434, 1436, 1437, 1439, 1443-1447 | | 180657, 180683, 180752, 180902 | Firefin Snapper
School | 1413, 1417, 1424, 1434, 1437, 1443-1447 | | 180656, 180663 | Sagefish School | 1421, 1424, 1432, 1440, 1442 | |
180684 | Greater Sagefish School | 1416, 1434 | | 180712 | Stonescale Eel Swarm | 1434, 1444, 1446, 1447 | | 180658 |
School of Deviate Fish | 1413 | | 180753 | Patch of Elemental Water | 1447 | | 180661 | Oil Spill | 1442 | | 180655 |
Floating Debris | 1413, 1421, 1432, 1436, 1439 | | 180662, 180685, 180751, 180901 | Floating Wreckage (Schooner,
Waterlogged, Bloodsail are Retail names) | coasts | | 180184 | School of Fish | 1429 | | 180248 | School of Tastyfish |
1434 (the Extravaganza) |

  Not known: pools of the Forever zones (Mount Hyjal 2482 has the water essences in the seed; Riverglades 2548
  has Greater Sagefish and Stonescale Eel points in Forever Nodes, section 9.2), IDs outside this list (a scan of the ID
  range was not run).
- **[Data]** Find Fish (spell 43308): apply aura, track resources, lock type 19 "Fishing" (Find Herbs and Find
  Minerals are 2 and 3). It is taught by item 34109 (Weather-Beaten Journal), which has an `Item` row but no
  `ItemSparse` row: probably not obtainable in Forever.
- **[Data]** Items against the seed (epoch 24): an item caught where its pool never spawns came from open water.
  - Pool and open water: Oily Blackmouth (6358), Firefin Snapper (6359), Stonescale Eel (13422).
  - Probably pool only: Raw Sagefish (21071), Raw Greater Sagefish (21153), Elemental Water (7070), Essence of
    Water (7080), Globe of Water (7079), the trunks (20708, 21113, 21150, 21228), Speckled Tastyfish (19807).
  - Not decided by the data: Deviate Fish (6522).

## 3. The client's API

**[Client]** Nothing in the export says "the bobber is in a pool": no pool or fishing-hole API, flag, enum, event or
loot field. `IsFishingLoot()` is one boolean, the same for both. Candidates that could give a pool's GUID, and so
its ID:

- **The world cursor's tooltip.** `C_TooltipInfo.GetWorldCursor()` (no restriction flag) and the event
  `WORLD_CURSOR_TOOLTIP_UPDATE` fire when the mouse is over a world object. An object's tooltip is type 4
  (`Enum.TooltipDataType.Object`). Whether it carries `guid` is not documented. The Pagle probe saw `data.id` nil
  over a pool but did not print `data.guid`.
- **The soft interact target.** `PLAYER_SOFT_INTERACT_CHANGED (oldTarget, newTarget)` carries GUIDs;
  `UnitIsGameObject("softinteract")` is Blizzard's own existence check. Pools cannot be clicked, so they are most
  likely never the soft target. The Pagle probe (SoftTargetInteract 3, range 60) never saw a pool there, only
  creatures, a mailbox, a crate and the bobber.
- **Object nameplates.** With `SoftTargetNameplateInteract` on, the soft target object gets a nameplate (seen by
  Lueur). Only the soft target, so no pool.
- **The minimap.** `Minimap:UpdateMouseoverAtPoint` with `C_TooltipInfo.GetMinimapMouseover()` read the minimap's
  dots, but the forced mouseover stopped answering in a client update of November 2026 (two addons report it).
  It needs Find Fish anyway.
- **No signal:** `UNIT_SPELLCAST_SENT`'s target is empty for Fishing, the channel events carry no place, the
  combat log is restricted, `UnitPosition` answers only for the player and the group, pools have no vignette.

## 4. What other addons do

- **[Others]** Every addon that knows pools learns them from the **name in the mouseover tooltip**, read before the
  cast, and places the pool at the player's position plus 13 to 17 yards in the facing direction: GatherMate2,
  LibFishing (Fishing Buddy and its Forever fork "Fishing Buddy Forever"), Rarity, Hooked, OneCast, ForeverNodes,
  ForeverPlusPlus, Fishing Log Pool Atlas, GathererReforged. They match English words ("School", "Swarm",
  "Wreckage", "Debris", "Oil Spill") or per-language name tables. None knows whether the bobber landed in the
  pool: a hover followed by a catch within 30 to 90 seconds counts as a pool catch.
- **[Others]** Hooked adds a second clue by item: a trunk comes only from a pool, so a trunk marks one.
- **[Others]** DaylightUI and ForeverDB read `GetWorldCursor().guid` first and fall back to the name "when its GUID
  is absent or restricted"; Questie (Forever) says object tooltips "do not reliably supply an ID". Whether the GUID
  comes in Forever is not shown by any of them.
- **[Others]** A group of Forever addons assumes the loot source names the pool (GoldScout, Polestar, TightLines,
  CraftWise): broken in Forever by V3.
- **[Others]** Static data: FishFry and Forever Fishing list pools per zone as text; Fishing Buddy Forever draws map
  pins of fishing places. No live detection.

## 5. The options

| | Signal | By ID | What it marks | Needs the game |
|---|---|---|---|---|
| A | The world cursor tooltip's GUID before the cast | yes, if the GUID comes | a cast the player aimed at a pool | the spike, check 1 |
| B | A pool as the soft target | yes | a pool near the player | the spike, check 2 (the probe says no) |
| C | Pool-only items in the loot | yes | a catch from a pool, never a miss | no |
| D | The tooltip's name | **no** (constitution: by ID) | as A | |
| E | The player's position against known pool spawns | yes | a guess | no, but pools move |

- A says where the player pointed the mouse, not where the bobber landed: a bobber outside the radius gives open
  water loot under a pool mark. The players of a one-key addon do not use the mouse to cast, so A needs the player
  to hover the pool once before fishing there.
- C is certain but partial: it marks only the casts whose loot holds a pool-only item; an Oily Blackmouth from a
  school stays in open water, and the misses stay unknown.
- A with C: a pool hovered within N seconds and the cast's loot fits that pool. Only the hover is new.
- Without A and B nothing in the game tells a pool apart by ID, and the item becomes "pool loot by item"
  (C) alone, or is dropped.

## 6. Questions for the spec

- Is `p` "the bobber in a pool" (impossible without a signal from the bobber) or "a cast at a pool" (A)?
- A miss: should `p` get a miss count (`m`), so a pool's recasts stop diluting the open water's miss rate?
- Finding pools (the ROADMAP's second part): with A, the addon learns pools from hovers and can show them; with B
  only as near the player.
- The exchange: a new field of `p` is stripped by older clients (`CleanCell`); `p.c` and `p.i` are already known.

## 7. The spike's checks

In this order, one per message, each command counted to 255 characters first:

1. Hover a pool: what does `C_TooltipInfo.GetWorldCursor()` give: `type`, `id`, `guid`, the first line? A
   `GameObject-...-<poolID>-...` GUID makes option A possible. **[Game] 2026-12-17:** `4 nil nil Oily Blackmouth
   School` on `WORLD_CURSOR_TOOLTIP_UPDATE`: an object tooltip with the name only, no ID and no GUID. Option A
   fails; the hover gives only the name (option D).
2. Face a pool with fishing mode on (it sets `SoftTargetInteract` 3 and the object icons): does
   `UnitGUID("softinteract")` ever name the pool, before or during a cast?
3. With the bobber out: does `PLAYER_SOFT_INTERACT_CHANGED` show only the bobber, or a pool too?

   **[Game] 2026-12-17 (checks 2 and 3):** at an Oily Blackmouth School, with fishing mode on, three casts into
   the school (one catch of Oily Blackmouth): `PLAYER_SOFT_INTERACT_CHANGED` named only the bobber
   (`GameObject-...-35591-...`, "Fishing Bobber") and nil between casts, never the school (`SoftTargetInteractRange`
   10). The Pagle probe saw the same at range 60. The bobber's own world cursor tooltip is `4 nil nil Fishing
   Bobber`: object tooltips carry no GUID at all. Option B fails.
4. Is Find Fish (43308) known or in the tracking list (`C_Minimap.GetNumTrackingTypes` /
   `C_Minimap.GetTrackingInfo`)? **[Game] 2026-12-17:** `C_SpellBook.IsSpellKnown(43308)` false; the 24 tracking
   types are Track Humanoids (spell 5225) and the town services, Points of Interest, quests and Digsites: no Find
   Fish, no resource tracking at all. The minimap cannot show pools.
5. If 1 gives the GUID: does the tooltip stay readable in a fight and in an instance (`issecretvalue`)? Not
   needed: check 1 gave no GUID.

## 8. Result of the spike (2026-12-17)

Nothing in the game names a pool by ID: not the loot source (V3), not the world cursor's tooltip (no `id`, no
`guid`), not the soft target (only the bobber), not the minimap (no Find Fish). The only pool signal the game gives
an addon is the pool's localized name in the mouseover tooltip, which the constitution's "by ID" rule rules out.
What is left by ID is option C, the pool-only items of section 2.

## 9. Deep research with an exception to "by ID" (2026-12-17)

The author allowed, for this feature, an exception to the constitution's "by ID" rule (not written into the
constitution yet): the pool's name in the mouseover tooltip may be used, together with every other signal and with
names the client learns itself. This section collects what that opens. Scratch data of the research (CSV tables,
parsers) is in the session's scratchpad, not in the repository.

### 9.1 How a pool works (the server)

- **[Data]** The author's client cache (`Cache/WDB/enUS/gameobjectcache.wdb`, build 71427) holds Blizzard's answers
  for six pools; each matches the Classic emulators' data byte for byte: **radius 4 yards**, 2 to 6 catches (Sagefish
  180663: 4 to 8; wreckage and Elemental Water: 2 to 4; Tastyfish radius 3, 3 to 5). The cache is the client's own
  localized data, readable by the author's tools, not by an addon.
- **[Data]** Fishing (7620, 7731, 7732, 18248): range 10 to 20 yards, 30 s, the bobber at a "fishing spot near the
  caster". **[Others]** The emulators place it at a uniform 10 to 20 yards and about ±14 to ±17.5 degrees around the
  character's facing (not the camera's, no pitch), and count a cast as a pool cast when a fishing hole is within its
  radius of the bobber. A model of that (not data): facing the pool's centre at 14 to 16 yards about two casts of
  three land in it, at 10 or 20 yards one of three, 20 degrees off one of five. That fits Azshara's 33 catches to 151
  misses.
- **[Others]** A pool's loot rolls only the pool's table, never the zone's: the signature fish 85 %, then about 5 %
  each Stranglekelp (3820), one rum and one trunk of the zone's tier; wreckage and debris trunk 60 %, rum 20 %,
  kelp 20 %; Elemental Water 7070 40 %, 7080 30 %, 7079 30 %. Measured in the original game: 77 to 83 % signature.
  The same fish in open water: 10 to 25 % (Deviate Fish 30 %).
- **[Others]** Pools spawn only at fixed points: each point holds one of 2 to 4 kinds, a zone keeps N of M points up
  (Darkshore 21 of 46, Stranglethorn 45 of 104), respawn mostly 180 s. A miss uses nothing; a pool despawns after its
  rolled number of catches.

### 9.2 The pools in Forever

- **[Data]** 25 pool objects, the list of section 2 plus **Muddy Churning Waters 180369** (Zul'Gurub, 7 points) and
  **School of Whimsyfin 572928** (Redridge, new in Forever, item 251524; its points are in no source). No pool in Mount
  Hyjal or the other new zones was found, although the seed has pool-type loot in Hyjal (water essences): unknown pools
  or loot of another kind. Riverglades (2548) has Greater Sagefish and Stonescale Eel points in Forever Nodes (spec
  040's planning, 2026-12-17), which fits the seed's Greater Sagefish and trunks there.
- **[Data]** Localized names by ID from Wowhead Forever for enUS, deDE, esES, esMX, frFR, koKR, ptBR, ruRU, zhCN, zhTW;
  itIT has none. Collisions: frFR "Débris flottants" and ptBR "Destroços Flutuantes" are both Floating Debris and
  Floating Wreckage; esES names are lower case. Every name needs a check in game.
- **[Data]** Spawn points: ForeverTDB (GPL, a reconstruction from beta sniffs) has 1389 points with the active
  limits; pfQuest, Forever Nodes and GatherLite (MIT) have points too. Licences decide what the addon may ship.

### 9.3 Pool-only items (by ID)

From the pool tables against the open-water tables and the seed: **Raw Sagefish 21071, Raw Greater Sagefish 21153,
Elemental Water 7070, Essence of Water 7080, Globe of Water 7079, the trunks 20708, 21113, 21150, 21228, the rums
20709, 21114, 21151, Stranglekelp 3820 (for fishing), Speckled Tastyfish 19807**. Not pool-only: Oily Blackmouth,
Firefin Snapper, Stonescale Eel, Deviate Fish, Oil Covered Fish, the Bloated fish (everywhere in the Forever seed).
Every pool kind yields some pool-only item (about 15 % of its catches, Elemental Water and Sagefish all of them).

### 9.4 Signals the client gives

| Signal | What it tells | Cost |
|---|---|---|
| The name under the mouse (`WORLD_CURSOR_TOOLTIP_UPDATE`, a poll of `GetWorldCursor`, the Object tooltip post call) | the player pointed at a pool of that kind | the mouse on the pool |
| A pool-only item in the loot | the cast landed in a pool (certain) | none, 15 % of pool catches |
| The signature fish in the loot | a likelihood ratio of 3.5 to 8.5 for the pool | none |
| A grey item in the loot | the cast was not in a pool | none |
| The player's position and facing at the cast against the known points | the chance the bobber reached a point (9.1) | point data, open world only |
| The bobber's nameplate against the cursor's spot where the pool name showed | the bobber on the pool's model | the mouse near the bobber; untested |
| A camera nudge around the bobber (ForeverFishing's sweep) | a pool name next to the bobber | moves the view; untested |
| The bobber's distance bracketed by stepping `nameplateGameObjectMaxDistance` | the landing spot as position + facing x distance | CVar writes during the cast; untested |

None of them is the server's own answer; a pool part from them is an estimate, its error measurable against the
pool-only items (a cast judged "pool" must yield them at about 15 %).

### 9.5 What others do (prior art)

- **[Others]** All use the hover name with a time window (2 to 90 s) and place the pool 13 to 17 yards ahead. The
  better ones add: a world-only filter (tooltip owner, `GetMouseFoci`, no unit, item or spell, not mouselooking), the
  player not moved since the hover (The Fishing Log, Fishing Buddy, GatherLog), loot by item ID (OneCast, Hooked's
  trunk), a "sticky" pool (Fishing Buddy: later casts without a new hover for up to 5 casts, 32 s, 6 yards, ended by a
  grey item), merging spawn points regardless of kind with the kinds seen.
- **[Others]** Pitfalls: English word lists, hand translations that disagree, the hovered object being the bobber,
  a non-pool object recorded (a crate or an NPC under the mouse for a whole session), radii in map fractions, two
  markers for one pool. No addon learns names from catches, judges a catch by likelihood or tells "your bobber
  missed the pool".
- **[Others]** The Fishing Log (all rights reserved: ideas only) shares pools between players: first-hand evidence
  only, never relayed, several distinct witnesses, caps per sender and session, shared entries expire.

### 9.6 A design to discuss

1. **Pool data by ID** in `GameData`: the 25 kinds with their IDs, the pool-only and signature items, the radius, and
   (licence allowing) the spawn points with the zone limits.
2. **Names**: the bundled names per locale (Wowhead Forever, checked in game) as a start; names the client learns
   itself (a hovered name followed by a pool-only item of one kind, counted by visits, not casts); names shared
   through the exchange and gathered by the harvest into the seed, with a blocklist.
3. **Per cast, an evidence score**: the hover (kind and age), the geometry (position and facing against active
   points), the loot (pool-only, signature, grey), the sticky pool. Classes: certain (pool-only item), aimed (hover or
   geometry plus loot that fits), unknown.
4. **The cell**: `p` gets the certain and aimed casts, perhaps with misses (`p.m`) for the aimed ones, so the pool's
   recasts leave the open water's miss rate.
5. **Finding pools**: the spawn points on the map, the points where a pool was seen (hover) or fished, a notice when
   a pool is under the mouse, "the bobber missed the pool" after a hover with loot that does not fit.
6. **Checks in game** before the spec: the bobber's nameplate (forever-api.md says none; Lueur reads one), the hover
   poll during a channel, `UnitPosition` against the spawn points' frame, the names of the author's client.

## 10. The agreed decisions (2026-12-17)

- **Scope**: one spec (040) with three parts: pool catches apart (P1), notices (P2), finding pools on the maps (P3).
- **The rule**: constitution 1.10.0 (1.9.0 is taken by the textures): a world object the game gives no ID for may be
  recognised by its name; the name is turned into the object's ID through a table at once, and data, the exchange and
  the views use the ID only.
- **`p`**: one pool part for all pools (no part per kind). A cast goes there when it is certain (a pool-only item),
  aimed (a hover **or** the geometry, and the loot fits the pool, no grey item) or sticky (later casts at the same
  spot after a confirmed one). New `p.m` and `p.u`: a miss counts for the pool in a sticky pool or after a hover, not
  by the geometry alone. Old mixed data stays; a harvest reset of the pool zones later.
- **Names**: the bundled table (Wowhead Forever, 10 languages) as a start, names the client learns itself (a hovered
  name followed by a pool-only item, counted by visits), names shared through the exchange and gathered into the seed
  by the harvest, with a blocklist.
- **Spawn points**: bundled from MIT sources (pfQuest, Forever Nodes, GatherLite) with their notice, plus points
  players learn (first-hand only, at least 3 players, limits); ForeverTDB only for checks by a tool. The exchange
  carries names and points.
- **Maps**: a pools layer on the world map and the minimap, on by default, every kind; points confirmed by players
  bright, the bundled ones faint. **Lists**: in "What can be caught here" and in the best places.
- **Notices**: a one-time tip to hover a pool before casting, a toast when a pool is under the mouse ("a pool
  nearby"); their own switch on the Notifications page, on by default, silent in a fight.
- **Zul'Gurub and Tastyfish**: included without special rules; the contest map stays as it is.
- **Next**: a second spike before the spec: the bobber's nameplate, the hover read during the channel, the frame of
  `UnitPosition` against the points, the pool tooltip's other lines, the names of the author's client.

## 11. The second spike (2026-12-17)

1. **The bobber's nameplate**: `C_NamePlate.GetNamePlateForUnit("softinteract")` 0.3 s after each
   `PLAYER_SOFT_INTERACT_CHANGED` was nil on every cast, with `SoftTargetNameplateInteract` 0 and with it 1. Only the
   soft target icon (a gear, `SoftTargetIconGameObject`) shows over the bobber, and no frame of it is readable. The
   screen comparison of the bobber and the hovered pool is closed.
2. **The hover during the channel**: a 0.2 s poll of `C_TooltipInfo.GetWorldCursor()` read the pool's name ("Firefin
   Snapper School") before the cast and during the Fishing channel alike, and "Fishing Bobber" over the bobber, nil
   over empty water; the line changes as the mouse moves. The hover signal works while fishing; a poll is enough.
3. **`UnitPosition` against the spawn points**: Tanaris, Steamwheedle Port, the bobber nearly in the middle of an
   Oily Blackmouth School. `UnitPosition("player")` gave `-6846.10, -4874.30, 0, 1` (instance 1 = Kalimdor), map
   1446 at 67.47, 21.11 (the world map showed 67.5, 21.1), facing 5.130. The nearest spawn point of the emulator
   tables (vmangos and TrinityCore agree, map 1) is `-6839.8, -4889.0`, one spot shared by Firefin Snapper School,
   Floating Wreckage, Oily Blackmouth School and Stonescale Eel Swarm: 16.0 yards away at a bearing of 5.12
   (`atan2(dy, dx)`), against the facing 5.13. So `UnitPosition`'s first two values are the server's X and Y, the
   facing follows the same angle, and the emulators' points are the Forever points. The next point is 72 yards away,
   well apart. The geometry works where the points are known; points stored as map percentages need
   `C_Map.GetWorldPosFromMapPos` to meet these coordinates.
4. **The pool tooltip's lines**: `GetWorldCursor()` over an Oily Blackmouth School is type 4, no `id`, no `guid`, one
   line (type 0, the name as `leftText`, no `rightText`, no `id`). The name is all there is.
5. **The names of the author's client**: the object cache (`gameobjectcache.wdb`, build 71427, written 2026-12-16)
   holds six pools, each with the name of the bundled table: Sagefish School 180656 and 180663, School of Deviate
   Fish 180658, Greater Sagefish School 180684, Oily Blackmouth School 180750, Firefin Snapper School 180752. A name
   is not unique: Oily Blackmouth School is six IDs, one per zone group, so a name becomes an ID only with the place
   (the zone, or the nearest spawn point).

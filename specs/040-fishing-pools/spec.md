# Feature Specification: Fishing Pools

**Feature Branch**: `040-fishing-pools` (off `develop`)

**Created**: 2026-12-17

**Status**: Draft

**Input**: The ROADMAP item "Fishing pools", taken by the author on 2026-12-17: tell casts into fishing pools apart
from open water, notice pools while fishing, and find pools on the maps. Two spikes in game showed that the game
names no pool by ID; the author then allowed an exception to "by ID" for world objects the game gives no ID for, and
agreed the design in a quiz. Research, both spikes and the decisions:
[fishing-pools-research.md](../../docs/research/fishing-pools-research.md) (sections 8 to 11).

## What is known

- A pool's loot has the bobber as its source, the same as open water (V3), so the loot does not say where it came
  from. The mouseover tooltip of a pool has its localized name and nothing else: no ID, no GUID, one line. The soft
  interact target is only ever the bobber; the bobber has no nameplate; Find Fish does not exist in Forever, and the
  minimap cannot show pools (spike 1 and spike 2, 2026-12-17).
- The pool's name can be read under the mouse before a cast and during the Fishing channel alike (spike 2, check 2).
- The player's world position and facing are in the same frame as the emulators' spawn points: at Steamwheedle Port a
  known point lay 16 yards ahead at the facing's angle within 0.01 rad, the next point 72 yards away (spike 2,
  check 3). Points are fixed; each holds one of 2 to 4 kinds; a zone keeps N of its M points up; a pool has a radius
  of 4 yards and gives 2 to 8 catches before it goes; a cast lands 10 to 20 yards ahead, within about 17 degrees of
  the facing.
- 25 pool objects are known, with localized names for 10 client languages (itIT has none). A name is not unique: one
  name may stand for several object IDs (Oily Blackmouth School is six, one per zone group), and two kinds share one
  name in frFR and ptBR. The author's client holds six pool names, all matching the bundled table (spike 2, check 5).
- A pool's loot is its own table: the signature fish about 85 %, the rest a kelp, a rum and a trunk of the zone's
  tier. Some items come only from pools (Raw Sagefish, Raw Greater Sagefish, the water essences, the trunks, the rums,
  Stranglekelp from fishing, Speckled Tastyfish): about 15 % of a pool's catches, all of them for Sagefish and
  Elemental Water.
- The cell's pool part `p = { c, i }`, the Water filter ("All", "Open water", "Pools") and the check whether any pool
  data exists are built and read, but nothing has written `p` since spec 011. The bundled seed and the records mix pool
  catches into open water; the recasts at a pool inflate the open water's misses (Azshara: 33 catches to 151 misses).

## Decisions of the author (2026-12-17)

- **Scope**: one spec with three parts: pool catches apart (P1), notices while fishing (P2), finding pools on the maps
  and in the lists (P3).
- **The rule**: the constitution's "by ID" principle gets an exception (version 1.10.0): a world object the game gives
  no ID for may be recognised by its localized name; the name is turned into the object's ID through a table at once,
  and the stored data, the exchange and the views hold the ID only.
- **What counts as a cast into a pool**: certain (the loot holds a pool-only item), aimed (the pool was under the
  mouse, **or** the player's position and facing point at a known spawn point, and the loot fits the pool: no grey
  item, nothing outside the pool's table) or sticky (later casts from the same spot after a certain or aimed one).
- **The pool part**: one part for all pools, no part per kind. It gains misses and cut casts: a miss counts for the
  pool in a sticky pool or after a hover, never by the geometry alone.
- **Old data**: it stays as it is; a harvest reset of the pool zones follows later, when enough new data exists.
- **Names**: the bundled table as a start, names each client learns itself, names shared through the exchange and
  gathered into the seed by the harvest, with a blocklist.
- **Spawn points**: bundled from sources under the MIT licence (with their notices), plus the points players learn;
  the GPL source is used only to check the data by a tool, never shipped. The exchange carries names and points.
- **Maps**: a pools layer on the world map and the minimap, on by default, every kind shown (no skill filter); the
  points players confirmed drawn bright, the bundled ones faint.
- **Lists**: pools in "What can be caught here" and in the best places.
- **Notices**: a tip once per session to hover a pool before casting, and a "pool nearby" notice when a pool is under the
  mouse; their own switch on the Notifications page, on by default, silent in a fight.
- **Zul'Gurub and the Extravaganza**: included without special rules; the contest map stays as it is.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Pool catches kept apart from open water (Priority: P1)

A player fishes at a coast with pools. Some casts go into a school, some into open water. The addon tells them apart:
casts into a pool go into the place's pool part, with their catches and their misses, the rest stays open water. The
Water filter of the catalog and "What can be caught here" then shows what a place's pools give and what its open water
gives, each with an honest chance and miss rate. A player who never touches the mouse is counted too, through the
geometry and the pool-only items.

**Why this priority**: it is the data everything else reads. Today pool loot and pool recasts skew every coastal
place's chances and misses, and the Water filter shows nothing.

**Independent Test**: fish one session at a pool spot: hover the school and cast into it, cast into it without a
hover, cast into open water nearby. Then `/okf debug` names each cast's judgment, and the Water filter splits the
place's catches and misses accordingly.

**Acceptance Scenarios**:

1. **Given** fishing mode is on and the loot of a cast holds a pool-only item, **When** the cast settles, **Then**
   its catch is written to the pool part of the place, whatever the mouse or the geometry said.
2. **Given** the player hovered an Oily Blackmouth School and did not move away, **When** the next cast's loot is an
   Oily Blackmouth, **Then** the catch goes to the pool part.
3. **Given** the player hovered no pool but faces a known spawn point 10 to 20 yards ahead, **When** the cast's loot
   is the signature fish of a kind that spawns there, **Then** the catch goes to the pool part.
4. **Given** a hover or the geometry pointed at a pool, **When** the cast's loot holds a grey item or an item outside
   that pool's table, **Then** the catch goes to open water.
5. **Given** a cast was judged a pool cast, **When** the player casts again from the same spot within the sticky
   window, **Then** that cast counts for the pool too, its miss included, until a catch does not fit, the player
   moves away, the window ends or the pool's catches run out.
6. **Given** the player hovered a pool, **When** the next cast is a miss, **Then** the miss is written to the pool
   part; **Given** only the geometry pointed at a pool, **Then** the miss is written to open water.
7. **Given** the place has pool data, **When** the player chooses "Pools" or "Open water" in the Water filter,
   **Then** each list shows its own chances, catches and miss rate.

---

### User Story 2 - Notices while fishing (Priority: P2)

A player new to the feature learns once that hovering a school before casting makes the count exact. While fishing,
a pool under the mouse brings a short notice that a pool is nearby, once per spot in a session, so a player looking
for schools sees one even when it is hard to spot on the water.

**Why this priority**: the hover is the most reliable signal, and players of a one-key addon rarely use the mouse;
the tip and the notice teach the habit.

**Independent Test**: with the switch on, enter fishing mode near a pool for the first time: the tip shows once and
never again; move the mouse over the school: the notice shows once for that spot.

**Acceptance Scenarios**:

1. **Given** the switch is on and the tip was not shown this session, **When** the player is in fishing mode at a
   place with pools, **Then** the tip shows for 10 seconds and in the chat, and not again until the next session.
2. **Given** the switch is on and the player is out of a fight, **When** a pool comes under the mouse at a spot not
   noticed this session, **Then** a notice names the pool's kind once for that spot.
3. **Given** the player is in a fight, **When** a pool comes under the mouse, **Then** nothing is shown.
4. **Given** the switch is off, **Then** neither the tip nor the notice shows, and the detection of pool casts works
   the same.

---

### User Story 3 - Finding pools on the maps and in the lists (Priority: P3)

A player looking for Oily Blackmouth opens the world map of the zone and sees where its schools spawn: points players
confirmed bright, the points only the bundled data knows faint, each with the kinds seen there. The same points show
on the minimap near the player. "What can be caught here" and the best places tell which zones and spots have pools
and what they give, with a pin to the nearest point.

**Why this priority**: it needs the same recognition as P1 and adds value only once the points are there; the data
part must work first.

**Independent Test**: open the world map of Tanaris: points along the coast near Steamwheedle Port, the one fished in
spike 2 bright after the player's pool catch there; turn the layer off in the settings: the points leave the world map
and the minimap.

**Acceptance Scenarios**:

1. **Given** the layer is on (the default), **When** the player opens a zone's world map, **Then** its pool points
   show, confirmed ones bright and bundled ones faint, and hovering a point names its kinds and its state.
2. **Given** the player caught in a pool at a point, **When** the map is drawn again, **Then** that point is
   confirmed (bright) for the player.
3. **Given** the player is near pool points, **When** the minimap shows the area, **Then** the points show there too.
4. **Given** the layer is switched off, **Then** no point shows on the world map or the minimap.
5. **Given** the player is in a zone with pools, **When** "What can be caught here" opens, **Then** it lists the
   zone's pool kinds with what they give and a pin to the nearest point.
6. **Given** the best places list shows a zone or a spot with pools, **Then** it marks them as pool places.

---

### User Story 4 - Pool knowledge shared between players (Priority: P3)

A player of a client language the bundled names lack (Italian), or a pool that no table knows (School of Whimsyfin),
still gets recognised: the client learns a name from a hover followed by a pool-only item, learns points from pool
catches, and receives both from other players through the catch exchange, so the knowledge grows with the players.

**Why this priority**: it widens P1 and P3 to every language and to Forever's own pools, but each player's own client
already learns without it.

**Independent Test**: on a client whose language has no bundled names, hover a Sagefish School and catch Raw Sagefish
from it on two visits: the name is learned and the next hover counts. With sharing on, a name and a point known to at
least 3 other players are used without a visit of one's own.

**Acceptance Scenarios**:

1. **Given** a hovered name is not in any table, **When** a cast after the hover yields a pool-only item of exactly
   one kind, on enough distinct visits, **Then** the name is learned for that kind and the client language.
2. **Given** sharing is on, **When** at least 3 distinct players report the same name for a kind in the same language,
   or the same point, **Then** the client uses it.
3. **Given** a name or a point conflicts with the bundled data or is on the blocklist, **Then** it is not used.
4. **Given** sharing is off, **Then** nothing of the pool knowledge is sent or received; the own learning goes on.

---

### Edge Cases

- A hovered object that is not a pool (an NPC, a crate, the bobber itself): never a pool; only a name the tables or
  the learning map to a pool kind counts.
- A name that stands for several object IDs: resolved by the zone, then by the nearest spawn point; when it is still
  more than one, the cast is a pool cast all the same (one pool part) and the point keeps the kinds.
- Two kinds sharing a name in one language (frFR, ptBR Debris and Wreckage): the cast counts for the pool; the kind
  stays unknown until the loot tells it.
- A spawn point whose pool is not up: the geometry alone cannot tell, so the loot must fit and the point must be
  confirmed (a faint point never judges a cast); a miss on the geometry alone stays open water.
- An instance (Zul'Gurub): no position, so no geometry and no map points, and the catch database keeps no place there,
  so no pool part is written; the hover, its notice and `/okf debug`'s judgments still work.
- The Extravaganza's School of Tastyfish: counted like any pool (Speckled Tastyfish is pool-only); the contest map
  stays as it is and gets no pool points.
- A pool that despawns after its last catch: the sticky pool ends with the kind's largest number of catches, a catch
  that does not fit, a move or the window's end.
- Two pools within range of one cast: the cast counts for the pool part; the point for learning is the nearest one in
  the facing.
- A hover during a fight, while dead or in a vehicle: the hover is ignored; nothing is shown in a fight.
- A client of an addon version without this feature receives a record with the new pool fields: it drops them and
  keeps the rest, as with every older field.
- The old mixed data: pool catches made before this feature stay in open water; the Water filter's open water is
  mixed there until the later harvest reset.
- A cut cast (spec 032) at a pool: counted as a miss of the pool part under the same rules, and as a cut cast of the
  part.
- A camp bonus or the Luremaster talent at a pool: the bonus parts and the talent part keep their own rules; a cast
  can be in both a bonus part and the pool part.

## Requirements *(mandatory)*

### Functional Requirements

**Recognising a pool (all parts)**

- **FR-001**: The addon MUST recognise a pool under the mouse only by its name turned at once into the pool's object
  ID through the bundled, learned and shared names; outside those name tables (a name and the ID it stands for), the
  name MUST NOT be stored or shared: the cells, the points, the judgments and the views hold the ID only.
- **FR-002**: The addon MUST read the object under the mouse while the player is in fishing mode, before a cast and
  during the Fishing channel, out of a fight only, and MUST ignore anything that is not a world object.
- **FR-003**: A hover MUST stay valid for the casts that follow it while the player stays near the place of the hover
  and within a time window; moving away or the window's end MUST end it.
- **FR-004**: The addon MUST judge the geometry of each cast from the player's position and facing at the cast
  against the known spawn points: a point counts when it lies within the cast's reach (10 to 20 yards plus the pool's
  radius) and within the cast's angle.
- **FR-005**: The addon MUST know, by ID, the pool kinds, their object IDs, their zones, their pool-only items, their
  signature items and their largest number of catches, as game data.
- **FR-006**: The constitution MUST be amended (1.10.0) and `CLAUDE.md` updated with the exception of FR-001 before
  the code relies on it.

**The pool part (P1)**

- **FR-010**: A cast whose loot holds a pool-only item MUST count as a pool cast (certain).
- **FR-011**: A cast with a valid hover of a pool, or with a confirmed spawn point in its geometry, MUST count as a pool cast
  (aimed) when its loot fits that pool: no grey item and no item outside the pool's table. Loot that does not fit
  MUST make it an open water cast.
- **FR-012**: After a certain or aimed pool cast, the following casts from the same spot MUST count for the pool
  (sticky) until a catch does not fit, the player moves away, a time window ends or the kind's largest number of
  catches is reached.
- **FR-013**: A miss MUST count for the pool part when it comes in a sticky pool or after a valid hover, and MUST
  count for open water when only the geometry pointed at a pool.
- **FR-014**: The pool part of a cell MUST hold the pool casts' catches, items, misses and cut casts; the parts MUST
  be inclusive in the cell's totals, so no total changes because of them.
- **FR-015**: The Water filter MUST show a miss rate under "Pools" and "Open water" for cells whose pool part holds
  misses. The Water filter MUST show once pool data exists, beside the Camp bonus filter when both kinds of data exist;
  the two do not combine, so a choice other than "all" in one MUST set the other back to "all" (the author's check of
  2026-12-18: spec 020 had them share one place, and Water hid behind any camp data).
- **FR-016**: The pool part MUST travel with the record through the exchange and the import and export, and MUST be
  checked on receipt like the other parts (counts within the cell's, items within the item rules).
- **FR-017**: The harvest MUST check and sum the pool part into the seed by the same rules; old data MUST stay as it
  is.
- **FR-018**: `/okf debug` MUST show the judgment of the last casts (certain, aimed by hover or geometry, sticky, open
  water) and the pool knowledge's state (names, points, the current hover).

**Notices (P2)**

- **FR-020**: The addon MUST show a tip, once per game session, advising to hover a pool before casting, the
  first time in the session the player is in fishing mode with a known pool spot within 60 yards. The tip stays on
  screen as long as a warning (10 seconds, not the 3 of a notice) and is also written to the chat, so it can be read
  (the author's check of 2026-12-18; at first once per account and as short as a notice).
- **FR-021**: The addon MUST show a "pool nearby" notice naming the kind when a pool comes under the mouse, at most
  once per spot in a session.
- **FR-022**: Both notices MUST follow one switch of their own on the Notifications page, on by default, and MUST stay
  silent in a fight. The switch MUST NOT change the detection.

**Finding pools (P3)**

- **FR-030**: The addon MUST bundle spawn points only from sources whose licence allows it, with their notices.
- **FR-031**: The addon MUST learn points from the player's own pool casts (the estimated pool spot, joined to a known
  point when one is near).
- **FR-032**: The addon MUST draw the pool points of the shown zone on the world map and on the minimap: points
  confirmed by players (the player's own, the seed's, or enough other players') bright, the bundled ones faint; a
  point's tooltip names its kinds and its state.
- **FR-033**: The map layer MUST be on by default, show every kind, and have a switch in the settings that takes the
  points off both maps at once.
- **FR-034**: "What can be caught here" MUST list the current zone's pool kinds with what they give and a pin to the
  nearest point.
- **FR-035**: The best places MUST mark subzones and spots that have pool catches with a tag and a tooltip sentence,
  and say in a zone's tooltip that it has pools (no tag on a zone: nearly every fishing zone has pools).

**Learning and sharing (P1 to P3)**

- **FR-040**: The client MUST learn a name for a kind and its language when a hovered unknown name is followed by a
  pool-only item of exactly one kind on enough distinct visits, never from one cast.
- **FR-041**: With sharing on, the record MUST carry the player's own learned names (language, kind, visits) and own
  learned points (kind, place), first-hand only, never relayed, within a size limit.
- **FR-042**: A received name or point MUST be used only when at least 3 distinct players report it; a name or point
  on the blocklist, or a name the bundled table of the same language gives to other kinds, MUST be refused; a point at
  a bundled spot whose kinds differ adds its kinds to that spot.
- **FR-043**: The harvest MUST gather the shared names and points into the seed, with the blocklist.
- **FR-044**: With sharing off, the addon MUST send no pool knowledge and use none of other players' records except
  those the player imported (the rule of the catch exchange's import); its own learning MUST go on.

**Rules that stay**

- **FR-050**: The feature MUST NOT act in the game by itself: reading the mouseover, the position and the loot is
  passive; no cast, click, target or camera move is made for it.
- **FR-051**: Every visible text MUST go through the translations, in the nine languages.

### Key Entities

- **Pool kind**: a fishing pool's game object, by ID: its zones, its pool-only and signature items, its largest
  number of catches. Several IDs may share one name.
- **Pool name**: a localized name, with its client language, that stands for one or more pool kinds; bundled, learned
  by the client, or shared; never stored as data beyond the name table.
- **Spawn point**: a fixed place in a zone where one of a few kinds spawns: its position, its kinds, its source
  (bundled, own, shared, seed) and whether it is confirmed. The plan calls the merged place on the map a **spot** and a
  place the player's own catches marked an **own point**; both are spawn points here.
- **Cast judgment**: what decided a cast: certain, aimed by hover, aimed by geometry, sticky, or open water; kept for
  the last casts, for `/okf debug`.
- **Pool part**: the share of a place's cell from pool casts: catches, items, misses, cut casts; inclusive in the
  cell.
- **Pool knowledge in the record**: the player's own learned names and points, sent with the catch record.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Among the catches judged pool casts by the hover, the geometry or the sticky pool, pool-only items make
  10 % to 20 % (the pool tables' own share is about 15 %); among open water catches at the same places, none.
- **SC-002**: At a confirmed pool spot a player fishes without the mouse, at least half of the pool's catches are
  counted for it by the geometry, the sticky pool and the pool-only items alone (measured by the pool-only items: at
  least half of them come in casts the other signals had already judged pool casts, or in the sticky casts after
  them). At a faint spot without the mouse the casts count as open water until a pool-only item or a hover confirms
  the spot (the author's decision of 2026-12-18: clean data over the count; the geometry judges by confirmed spots
  only, research R5).
- **SC-003**: The open water miss rate of a coastal place with pools, from new data, is no higher than that of a
  similar place without pools.
- **SC-004**: A player opening a zone's world map sees its pool points within 1 second; turning the layer off
  removes them from both maps within 1 second.
- **SC-005**: The "pool nearby" notice shows within half a second of the pool coming under the mouse, and never twice
  for one spot in a session.
- **SC-006**: On a client whose language has no bundled names, a kind's name is learned after at most 3 visits with a
  pool-only item.
- **SC-007**: No game action happens without the player's key press; no error shows in any client language.

## Assumptions

- The windows and distances (how long a hover stays valid, how far the player may move, the sticky window, the
  geometry's angle, the number of visits to learn a name, the record's size limit for pool knowledge) are tuned in the
  plan from the research and the spikes; the prior art uses 30 to 90 s for a hover, 32 s and 6 yards for a sticky
  pool, 13 to 17 yards ahead for a pool.
- The bundled names come from Wowhead Forever's tooltips for 10 languages; each language other than enUS stays an
  assumption until seen in game or learned.
- The spawn points of the MIT sources hold the Forever points of the old zones (the spike's one point matched); the
  Forever zones' pools (School of Whimsyfin, Mount Hyjal) have no point until players learn them.
- The exchange's record grows by the pool knowledge within its existing size rules; older clients drop the new fields.
- A harvest reset of the pool zones is a later step of the author, not part of this spec.
- Out of scope: a "the bobber missed the pool" notice, the pool's state in the indicator, a pool part per kind, a skill
  filter on the map, pool points on the contest map, moving old catches into the pool part.

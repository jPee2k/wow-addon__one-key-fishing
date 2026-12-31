# Feature Specification: What Fished Containers Hold

**Feature Branch**: `042-container-contents` (off `develop`)

**Created**: 2026-12-30

**Status**: Draft

**Input**: "Spec 042: the record and the reference", the first of two specs of the roadmap item "What fished containers
hold" (`docs/ROADMAP.md`). The author's decisions come from the quiz of 2026-12-30 (below). The second, spec 043
(container prices), ships in the same release.

**Research**: [docs/research/container-contents-research.md](../../docs/research/container-contents-research.md)

## What is known

- About 5 % of the items in the bundled catch database are containers: some 29,400 of 573,600 (seed epoch 26). The most
  frequent are Mithril Bound Trunk (12,009), Big-mouth Clam (6,383), Iron Bound Trunk (4,783), Watertight Trunk (1,500)
  and Tightly Sealed Trunk (1,133). The four chests with "Locked" in their name come to about 830.
- The addon's item kinds name 30 containers: chests, crates, trunks, clams and the Bloated fish.
- What a container held is recorded nowhere today, so past openings cannot be recovered.
- The fishing key opens fished containers ("Open clams and fished containers") and already recognises the loot window
  that comes from the container it opened. A container that does not open is skipped for the session.
- Seen in game: the loot of an opened container names the opened item as its source, not the bobber, and the game
  announces one loot window several times.
- Not known, and to be checked in game before the plan (see Assumptions): whether an opening by hand is recognised as
  well, whether the containers of one stack can be told apart, whether containers hold coins, and what the addon sees
  of a locked chest.
- The own catch record is at most 32 KB encoded and takes a new version step only at a settled fishing cast. A client of
  an older version drops a field it does not know when it relays a record.

## Decisions of the author (2026-12-30)

- The page answers first of all "what can this container hold, and with what chance?". The container's price follows on
  the same data, in spec 043.
- The data is shared from the first version: the own openings, the catch exchange and the bundled database.
- Every opening counts, by the fishing key or by hand, in fishing mode or outside it, but only of containers that can be
  fished up, those of the catch catalog. This widens the author's choice of 2026-11-29 (only containers caught in
  fishing mode and opened by the addon).
- The own record takes every such container, also one the addon does not know yet; the exchange takes only the
  containers of the addon's list.
- Coins are recorded as a sum, apart from the items.
- A locked chest counts like any other container once the player gets it open.
- The contents are shown in the catch catalog, on the container's own page; no new tab.
- Chances are shown from 50 openings of a container on; below that "Little data" stands in their place.
- The catalog's search also finds a container by the name of an item inside it.
- A notice only for a rare item (Uncommon quality or better), and only in fishing mode.

Proposed to the author with the summary of 2026-12-30 and taken as accepted when the author asked for this spec: the
rule of 3 players for other players' items, no switch of its own, the catalog's Source filter applies while Skill and
Water do not, loot taken in parts is one opening, and nothing is counted back.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The openings are recorded (Priority: P1)

A player opens the trunks and clams they fished up, with the fishing key or by a click in the bags. Each opening is
counted once for its kind of container, with every item it held, the pieces and the coins.

**Why this priority**: Everything else rests on this record, and every opening before it exists is lost.

**Independent Test**: Open several containers of two kinds in both ways, one of them with full bags so its loot is taken
in two parts: the own record holds the right number of openings, items, pieces and coins for each kind.

**Acceptance Scenarios**:

1. **Given** a fished container in the bags, **When** the fishing key opens it, **Then** its kind gains one opening and
   every item of the loot window is recorded with its pieces.
2. **Given** the same container, **When** the player opens it by hand outside fishing mode, **Then** it is recorded in
   the same way.
3. **Given** a stack of 5 clams, **When** the player opens all five, **Then** 5 openings are recorded.
4. **Given** the bags are full and part of the loot stays, **When** the player frees a slot and opens the container
   again, **Then** it is still one opening and no item is counted twice.
5. **Given** a container that cannot be fished up (a quest reward bag, a chest in the world, a corpse), **When** it is
   opened, **Then** nothing is recorded.
6. **Given** a locked chest that is still locked, **When** the player tries to open it, **Then** nothing is recorded;
   once it is unlocked and opened, the opening counts.
7. **Given** a container that holds coins, **Then** the sum and the opening with coins are recorded apart from its items.

---

### User Story 2 - The player sees what a container holds (Priority: P1)

A player opens the catch catalog and chooses a container. Its page shows, next to the places where it is caught, what it
holds: each item with its chance and pieces, the most likely first, the coins, and the number of openings behind it.

**Why this priority**: This is the question the feature answers; nobody publishes it for WoW Forever.

**Independent Test**: With a record of 60 openings of one container and 10 of another, open both pages: the first shows
chances, the second its items and "Little data"; a container without openings says that none is recorded.

**Acceptance Scenarios**:

1. **Given** 50 openings or more of a container, **When** the player opens its page, **Then** each item shows its chance
   (the share of openings that held it) and its average pieces, the most likely first, with the number of openings.
2. **Given** 1 to 49 openings, **Then** the items are listed with "Little data" in place of the chances, and the number
   of openings is shown.
3. **Given** no opening, **Then** the page says that no opening is recorded yet, and the places are shown as today.
4. **Given** the Source filter is set to the own catch, **Then** only the own openings are counted; the Skill and Water
   filters change the places and not the contents.
5. **Given** a fish or any other item that is no container, **Then** its page is as today.
6. **Given** an item of the contents, **When** the player points at it, **Then** its item tooltip is shown.

---

### User Story 3 - Players share the contents (Priority: P1)

With catch sharing on, a player's openings travel with their catch record, and the author's harvest adds them to the
bundled database. A player who never opened an Iron Bound Trunk sees what others found in theirs.

**Why this priority**: One player rarely opens enough containers of one kind to see its rare loot; with the own data
alone most pages would stay on "Little data".

**Independent Test**: Exchange records between test players: the page of the receiver sums the openings; an item only one
other player reported stays hidden until a third reports it; with sharing off nothing leaves and nothing of others shows.

**Acceptance Scenarios**:

1. **Given** sharing is on and the player opened containers, **When** they settle their next fishing cast, **Then** their
   record carries the openings of the containers on the addon's list.
2. **Given** a container the addon's list does not hold, **Then** its openings stay in the own data and are not sent.
3. **Given** an item in others' openings that is neither in the bundled data nor in the own openings, **Then** it is
   shown once 3 other players reported it in that container.
4. **Given** a received record whose contents break the rules (an unknown container, impossible counts), **Then** the
   broken part is dropped, and the record with its catches is kept.
5. **Given** sharing is off, **Then** no openings are sent, and others' openings are shown only from the bundled database
   and from imported records.
6. **Given** the author's harvest, **When** it runs over records with openings, **Then** the bundled database holds their
   sums, no opening counts twice in a later harvest or on a client that also holds the record, and the harvest reports
   items only one player found.

---

### User Story 4 - The search finds an item's containers (Priority: P2)

A player looks for an item, types its name into the catalog's search and sees the containers that hold it, set apart from
the items that are fished up directly.

**Why this priority**: It turns the reference around, from "what is in this trunk" to "where do I get this"; the pages
are useful without it.

**Independent Test**: Search for an item known only from a trunk: the trunk is listed with that item's name; choosing it
opens the trunk's page.

**Acceptance Scenarios**:

1. **Given** an item known only from containers, **When** the player searches its name, **Then** each container that
   holds it is listed once with a note naming the item.
2. **Given** an item that is fished up and also found in containers, **Then** the item itself comes first and its
   containers after it.
3. **Given** the Kinds filter hides containers, **Then** the search does not list them, and the status says that the
   filter hides matches, as today.
4. **Given** an item of others' openings that is not shown yet (fewer than 3 players), **Then** the search does not
   reveal it.

---

### User Story 5 - A rare find is announced (Priority: P3)

In fishing mode the player opens a container that holds an Uncommon or better item: the addon shows its notice and plays
the rare sound, as for a rare catch.

**Why this priority**: A pleasant extra; the game's own loot window already shows the item.

**Independent Test**: In fishing mode open a container with an Uncommon item and one with common items only: one notice
and one rare sound; the same outside fishing mode: nothing.

**Acceptance Scenarios**:

1. **Given** fishing mode is on, **When** an opened container holds an item of Uncommon quality or better, **Then** one
   notice names the item and the container, and the rare sound plays once.
2. **Given** only items of lower quality, or fishing mode off, **Then** there is no notice and no sound.
3. **Given** the player switched off the catch notifications or the fishing sounds, **Then** the notice or the sound stays
   away, by the same switches as for a rare catch.

### Edge Cases

- **The loot window is announced several times**: one opening.
- **The same kind of container from elsewhere** (a clam from a creature, a trunk bought or mailed): it counts, since the
  item is the same; its contents are assumed not to depend on where it came from.
- **An empty loot window**, or one closed before its contents were read: no opening is recorded, since it would lower
  every chance.
- **The addon cannot tell which item the loot came from** (a protected value in an instance): nothing is recorded.
- **A container inside a container**: the inner one is an item of the outer; opened later, it counts by its own rule.
- **An item the client does not know yet**: it is recorded by its ID and shown as an unknown item until its name comes.
- **A quest item only some players can find**: it counts like any other; its chance is the share over all openings.
- **Openings after the last cast of a session**: they are saved and join the record at the next settled cast.
- **An older client relays the record**: the contents are lost on that way, the catches are not.
- **The record would be over its size limit**: the contents are left out before any catch is.
- **A new container of a game patch**: it shows in the own data at once and is shared once a release lists it.
- **The first release**: the bundled database holds no openings, so most pages start empty; the text says so plainly.

## Requirements *(mandatory)*

### Functional Requirements

**Recording**

- **FR-001**: The addon MUST record each opening of a container that can be fished up, whether the fishing key or the
  player's own click opened it, in or out of fishing mode. A container can be fished up when it is on the addon's list of
  containers or in the account's own catch.
- **FR-002**: An opening MUST be recorded once, however often the game announces its loot and in however many parts the
  loot is taken; each container of a stack MUST count as an opening of its own.
- **FR-003**: An opening MUST hold the container's kind, each item with its pieces, and the coins as a sum. Containers and
  items are kept by ID, never by name.
- **FR-004**: Loot whose source is not certainly a container of FR-001 MUST NOT be recorded.
- **FR-005**: The openings MUST be kept for the account, independent of the statistics' resets, as the catch database is;
  they MUST be recorded with sharing off too.
- **FR-006**: Recording MUST NOT open, loot, close or delay anything: every opening stays the player's own key press or
  click.

**Showing**

- **FR-007**: A container's page in the catch catalog MUST show its contents next to its places: each item with its chance
  and average pieces, the coins (their chance and average) when any were recorded, and the number of openings.
- **FR-008**: From 50 openings on in the chosen source the chances MUST be shown, the most likely item first; below that
  "Little data" MUST stand in their place, and without any opening a line MUST say that none is recorded.
- **FR-009**: The Source filter MUST apply to the contents; the Skill, Water and Camp bonus filters MUST NOT. The Kinds
  filter MUST NOT hide items inside a container.
- **FR-010**: The contents MUST NOT count as catches: no catch count, chance, place, trophy or statistic changes.
- **FR-011**: The catalog's search MUST also match the shown items of the containers and list each such container once,
  after the direct matches, naming the item that matched. The Kinds filter applies to the container.
- **FR-012**: Every new visible text MUST be translated into all of the addon's languages in the same change.

**Sharing**

- **FR-013**: The own catch record MUST carry the openings of the containers on the addon's list, and only while catch
  sharing is on; no switch of its own. The export and import of catch data follow their existing rules.
- **FR-014**: The openings MUST join the record when a fishing cast is settled; an opening alone MUST NOT cause a send.
- **FR-015**: A received record's contents MUST be checked: containers on the addon's list only, item counts not above the
  openings, pieces and coins within bounds the plan sets. What breaks the rules is dropped and never costs the record.
- **FR-016**: Another player's item MUST be shown only when it is in the bundled data or the own openings, or 3 other
  players reported it in that container; one player's weight in the chances MUST be limited as in the catch database.
- **FR-017**: When the encoded record would be over its limit, the contents MUST be left out before any catch.
- **FR-018**: The harvest MUST add the openings to the bundled database, count none twice, leave out blocked and disputed
  contributions, and report items that only one player found in a container.
- **FR-019**: The data MUST be kept by game version, as the catches are, so a patch that changes a container's loot can be
  told apart later.

**Notice and support**

- **FR-020**: In fishing mode an opened container with an item of Uncommon quality or better MUST give one notice, naming
  the item and the container, and the rare sound once, under the switches a rare catch follows.
- **FR-021**: The debug report MUST show the last openings with what was recorded, or why one was not.
- **FR-022**: The manual MUST describe the contents on a container's page, the 50 openings, the search, what is shared and
  that switching sharing off stops it.

### Key Entities

- **Container kind**: an item that can be fished up and opened; known by its item ID, on the addon's list or only in the
  own catch.
- **Contents of a kind**: the number of openings; per item the openings that held it and the pieces; the openings with
  coins and their sum; by game version.
- **Opening**: one container opened once; it is added to its kind's contents and not kept by itself.
- **Contents view**: what a page shows for a container and a source: the openings, the items with chances and average
  pieces, the coins, and whether the data is little.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In a check of 20 openings (both ways of opening, a stack, one with full bags) the record matches what the
  loot windows showed in every case: openings, items, pieces and coins.
- **SC-002**: A player finds what a container holds in at most 3 actions from the open catalog (type or scroll, choose the
  container, read).
- **SC-003**: Every chance shown rests on at least 50 openings, and the page always names their number.
- **SC-004**: An item reported by a single other player never appears on another player's page or in their search, unless
  the bundled data or their own openings hold it.
- **SC-005**: The contents of all 30 listed containers, each with 20 kinds of items, add at most 5 KB to a record; a
  record that fits without them always goes with all its catches.
- **SC-006**: With catch sharing off, nothing about openings leaves the client.
- **SC-007**: The numbers of catches, chances and places are the same before and after the feature on the same data.
- **SC-008**: Opening a container takes the player the same number of presses as before.

## Left to spec 043

The value of a container, the statistics after an opening and the auction scan of the contents are
[spec 043](../043-container-prices/spec.md). Until it is built the scan's items MUST stay as they are.

## Assumptions

- **The in-game check comes before the plan.** Four questions: (1) an opening by hand can be recognised and tied to its
  container's item ID; (2) two containers of one stack can be told apart, so FR-002 holds for stacks; (3) whether
  containers hold coins and how they appear; (4) what is seen of a locked chest. If (1) fails, only openings by the
  fishing key count (the author's choice of 2026-11-29); if (3) finds no coins, the coins leave FR-003, FR-007, FR-015
  and SC-001.
- A container's contents depend neither on the place nor on the player's skill, nor on how the container was obtained.
- The bounds of FR-015, the notes' wording and the page's layout are the plan's; the size of SC-005 is an estimate that
  the plan's research has to measure.
- The openings are a new part of the saved data and of the record: no saved field is renamed or reshaped.
- Specs 042 and 043 are built and reviewed one after the other and released together, after spec 044 (a lighter addon),
  which changes the layout of the bundled database first: the plan of 042 starts from
  `specs/044-performance/contracts/seed-layout.md`.
- Out of scope: prices and values (spec 043), a tab of its own, contents in the bag tooltips, opening containers the
  addon does not open today, unlocking chests, the loot of anything that cannot be fished up.

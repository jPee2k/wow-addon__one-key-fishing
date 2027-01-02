# Feature Specification: The Value of Fished Containers

**Feature Branch**: `043-container-prices` (off `develop`, after spec 042)

**Created**: 2026-12-30

**Status**: Draft

**Input**: "Spec 043: prices", the second of two specs of the roadmap item "What fished containers hold"
(`docs/ROADMAP.md`). The first, spec 042 (`specs/042-container-contents`), records what containers hold. The author's
decisions come from the quiz of 2026-12-30 (below). Both ship in the same release.

**Research**: [docs/research/container-prices-research.md](../../docs/research/container-prices-research.md)

## What is known

- **The value rule**: an item is worth the higher of its vendor price and its auction price; an own auction price
  resting on few lots does not count. The statistics, the catch catalog, "What can be caught here" and the best places
  all use this one rule. A container is valued as an item like any other, so what is inside it counts for nothing today.
- **The receipt** (spec 035): a catch keeps the value it had when it was caught. Only a catch without a fresh auction
  price can change, once, within 7 days. The value is kept for the session, the zone and all time.
- **The contents** (spec 042): per kind of container the openings, the items with their chance and pieces, and the
  coins, from the own openings, other players and the bundled database; chances are shown from 50 openings on.
- **The auction scan** searches only the items of the catch catalog, one request at a time and at least 0.6 s apart, so
  100 more items take at least a minute more. An item the auction house does not answer is remembered and left out.
- About 5 % of the caught items are containers, but at a pool of wreckage or at a water of clams they are a large part of
  the catch, so their value moves the gold per hour of whole zones.

## Decisions of the author (2026-12-30)

- A container is worth the highest of three: its vendor price, its own auction price, and the average value of what it
  holds. This applies at once everywhere the addon values an item, the best places included.
- The average counts from 50 openings of the container on; below that the value is as today.
- The statistics record that value at the catch, and replace it with the real value of what came out once the container
  is opened.
- An unopened container waits 7 days for its opening; after that the recorded value stays.
- Items taken out wait for a fresh auction price as caught fish do.
- The statistics and the Best catches keep the container as one row with its real value; the row's tooltip names what
  came out. The items taken out are no catches.
- The addon's own auction scan also takes the items that the containers' pages show.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A container is worth what it holds (Priority: P1)

A player looks at the catch lists and the best places. An Iron Bound Trunk the vendor buys for a few silver shows the
average value of its contents, so the waters where trunks bite rank where they belong. The container's page says where
the number comes from.

**Why this priority**: The value is wrong today in every list, and the other stories build on this one.

**Independent Test**: With 50 test openings whose average value is above the vendor price, the container shows that
average in the catalog, in "What can be caught here" and in the best places' gold; with 49 it shows the vendor price.

**Acceptance Scenarios**:

1. **Given** a container with 50 openings or more whose contents are worth more on average than its vendor and auction
   price, **Then** every list shows the average, and the gold per hour of the places counts with it.
2. **Given** its own auction price or vendor price is the highest, **Then** that price is shown and counted.
3. **Given** fewer than 50 openings, **Then** the container is valued as before this feature.
4. **Given** a container's page in the catalog, **Then** it shows the average value of the contents with its number of
   openings, and which of the three prices is used.
5. **Given** a price of an item inside changes, or openings come in, **Then** the lists follow as they do for a fish.
6. **Given** a contents item that is not shown to the player (reported by fewer than 3 other players), **Then** it adds
   nothing to the average.

---

### User Story 2 - The statistics count what really came out (Priority: P1)

A player catches a trunk: Value grows by the trunk's average. They open it and find a green item and some cloth: the
average is replaced by the value of exactly these. At the end of the session Value says what the trunks really brought.

**Why this priority**: The author's choice for the statistics, and the part a player notices at every opening.

**Independent Test**: Catch three trunks in two zones, open two of them: Value of the session, of each zone and of all
time holds the real value of two and the average of one, and the item rows add up to Value.

**Acceptance Scenarios**:

1. **Given** a container caught in fishing mode, **When** it is opened within 7 days, **Then** its recorded value is
   replaced by the value of its items and coins at the opening.
2. **Given** several unopened containers of one kind, **When** one is opened, **Then** the one caught first is settled.
3. **Given** the container was caught in another zone or an earlier session, **When** it is opened, **Then** the zone of
   the catch and all time change; the running session changes only when the catch belongs to it.
4. **Given** the container is sold, sent away, or not opened within 7 days, **Then** its recorded value stays.
5. **Given** no unopened caught container of that kind is waiting (it came from a creature, the auction house or another
   character), **When** it is opened, **Then** no statistic changes; the opening still counts for the contents (042).
6. **Given** the contents are worth less than the recorded value, **Then** Value goes down by the difference.
7. **Given** a container that was a Luremaster extra, **When** it is opened, **Then** the Luremaster value changes by the
   same difference as Value.

---

### User Story 3 - The contents get auction prices (Priority: P2)

A player without Auctionator scans the auction house. The scan also searches the items the containers' pages show, so the
average value of a container rests on market prices and not on vendor prices alone.

**Why this priority**: Without it the value of a container is too low for every player without Auctionator; the first two
stories work without it on vendor prices.

**Independent Test**: With contents known for two containers, start a scan: their items are searched after the caught
fish, each once, without bound items and without items that got no answer before.

**Acceptance Scenarios**:

1. **Given** items known only from containers, **When** the player starts a scan, **Then** they are searched after the
   items that are fished up directly, and the scan's progress counts them.
2. **Given** an item that others report but the pages do not show, **Then** it is not searched.
3. **Given** an item the auction house did not answer, or one of the bundled list never to search, **Then** it is left out
   as today.
4. **Given** Auctionator's prices are in use, **Then** they value the contents too, and the addon sends no request.
5. **Given** an item was taken out without a fresh auction price, **When** the first fresh price comes within 7 days of
   the opening, **Then** its part of the recorded value changes once; after 7 days it stays.

---

### User Story 4 - The player sees what came out (Priority: P2)

In the statistics' Best catches the player points at the trunks: the tooltip says how many were opened, what came out and
what it was worth. The tooltip of Value says that containers are waiting to be opened.

**Why this priority**: A value that changes at an opening needs an explanation in the place where it shows.

**Independent Test**: With five trunks caught and three opened, the row's tooltip names 3 of 5 opened, their items and
coins, and the Value tooltip names 2 waiting.

**Acceptance Scenarios**:

1. **Given** a container's row under Session or All time, **When** the player points at it, **Then** the tooltip shows the
   opened number, the items and coins that came out of the containers counted there, the most valuable first, and their
   value; a long list is cut with the number of the rest.
2. **Given** none of them was opened, **Then** the tooltip says so, and the value shown is the one of the catch.
3. **Given** unopened containers are waiting, **Then** the tooltip of Value names their number and the 7 days.
4. **Given** the items taken out, **Then** they are no rows of the list and change no catch count.

### Edge Cases

- **A container inside a container** (a clam in a trunk): inside the average, and as an item taken out, it is worth its
  vendor or auction price only, so no value goes in circles.
- **A container from elsewhere is opened while a caught one waits**: the waiting catch is settled, since the two cannot be
  told apart. Accepted: the kind and so the expected value are the same.
- **A container caught by one character and opened by another**: the first one's catch keeps its recorded value.
- **A container's own fresh auction price comes before its opening**: the recorded value follows it once, as for a fish;
  the opening then replaces it. After the opening the container's own price does not matter any more.
- **The average changes after the catch**: the recorded value does not follow it.
- **Loot left in the container** because the bags are full: the opening is settled once with everything the container
  held, as spec 042 counts it.
- **A locked chest nobody opens**: it is valued like any container and keeps that value after 7 days.
- **An item inside without any price** adds 0; a place whose catch rests on such items keeps its "*" mark as today.
- **An item the game client does not know yet**: its value waits for the item's data, as for a catch.
- **One very dear item in few openings** lifts the average (one worth 100 gold in 50 openings adds 2 gold to each).
  Accepted with the limit of 50 openings; the page names the number of openings.
- **Auction prices are switched off**: the contents count at vendor prices, and nothing is re-priced.
- **Reset session** empties the session's sums; a later opening still settles the zone and all time. **Reset all** also
  empties the waiting containers.
- **Containers caught before the update**: they are not waiting, and opening one changes no statistic; nothing recorded
  before is valued again.
- **Sharing switched off**: the average rests on the own openings, the bundled database and imported records.

## Requirements *(mandatory)*

### Functional Requirements

**The value of a container**

- **FR-001**: A container MUST be valued at the highest of its vendor price, its own auction price as the value rule uses
  it, and the average value of its contents, by one rule wherever the addon values an item.
- **FR-002**: The average value MUST be the sum over the shown items of chance times average pieces times the item's
  value, plus the average coins per opening. It MUST count only from 50 openings on.
- **FR-003**: The average MUST rest on all data the player's client may show (own, bundled and, by the sharing rules of
  spec 042, others'), whatever the Source filter of a list is, so a container has one value everywhere.
- **FR-004**: An item inside that is itself a container MUST be valued at its vendor or auction price only.
- **FR-005**: The catalog's page of a container MUST show the average value, the number of openings behind it, and which
  of the three prices is in use; below 50 openings it MUST show no average value.
- **FR-006**: The lists and the best places MUST follow a change of the contents or of a price as they follow a price
  change today, without a visible stop of the game.

**The receipt**

- **FR-007**: A container caught in fishing mode MUST be recorded at the value of FR-001 at the catch and wait for its
  opening for 7 days, per character, across logouts.
- **FR-008**: An opening counted by spec 042 MUST settle the container of its kind that this character caught first among
  those waiting: its recorded value is replaced by the value of its items at the opening plus its coins. Without a
  waiting one nothing changes.
- **FR-009**: The difference MUST go to the zone of the catch, to all time, to the session when the catch belongs to the
  running one, and to the Luremaster value when the container was an extra of the talent. In every bucket the items'
  recorded values MUST still add up to Value.
- **FR-010**: After 7 days without an opening the recorded value MUST stay for good.
- **FR-011**: An item taken out without a fresh auction price MUST be re-priced once by the first fresh one within 7 days
  of the opening, by the rules a caught fish follows; coins never change.
- **FR-012**: Until its opening a container's recorded value MUST follow the receipt's rules as any catch does; after it,
  only FR-011 may change it.
- **FR-013**: The items taken out MUST NOT count as catches, in any count, list, chance or trophy.
- **FR-014**: No value recorded before the update MUST change through this feature.

**Showing**

- **FR-015**: The tooltip of a container's row in the Best catches MUST show, for the chosen bucket, how many were opened,
  the items and coins that came out with their value, the most valuable first, at most 10 items and then the number of
  the rest.
- **FR-016**: The tooltip of Value MUST name the containers that wait for their opening and the 7 days, apart from the
  pieces that wait for a fresh price; without waiting ones there is no line.
- **FR-017**: Every new visible text MUST be translated into all of the addon's languages in the same change.
- **FR-018**: The debug report MUST show the waiting containers (their number and the oldest) and the last settled
  openings with the value before and after.
- **FR-019**: The manual MUST say how a container is valued, that Value changes at the opening and may go down, and what
  happens to one that is not opened.

**The auction scan**

- **FR-020**: The addon's own scan MUST also search the items shown on the containers' pages, each once and after the
  items that are fished up directly, by all rules the scan has today: one request at a time, its pace, the freshness of
  prices, no bound items, and the items never to be searched or left unanswered.
- **FR-021**: An item the pages do not show MUST NOT be searched, so no other player's record alone can add an item to the
  scan.
- **FR-022**: The feature MUST NOT start a scan by itself and MUST NOT send any other request to the auction house.

### Key Entities

- **Average value of the contents**: what one opening of a kind brings on average; from the contents of spec 042 and the
  value rule, never saved.
- **Waiting container**: a caught, unopened container of a character: its kind, the zone and session of the catch, the
  time, the recorded value and whether it was a Luremaster extra.
- **Settled opening**: the replacement of a waiting container's value by the value of what came out, with the items that
  still wait for a fresh price.
- **What came out**: per bucket and kind the opened number, the items with their pieces, and the coins.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: On the same data a container shows the same value in every list of the addon.
- **SC-002**: After 20 catches and openings in two zones and two sessions, Value of each bucket equals the sum worked out
  by hand, and the rows of each bucket add up to its Value.
- **SC-003**: A container with fewer than 50 openings, and every item that is no container, is valued exactly as before.
- **SC-004**: No recorded value changes more than 7 days after its catch or, for the items taken out, its opening.
- **SC-005**: A scan searches the caught fish first; stopped at any time, it has as many of their prices as before the
  feature. Its length grows only by the shown items it adds.
- **SC-006**: The numbers of catches, chances and places are the same before and after the feature on the same data.
- **SC-007**: Opening a container and opening the statistics window cause no pause the player notices with the contents of
  all 30 listed containers known.

## Assumptions

- Spec 042 is built first and its in-game check has passed; this spec needs its count of openings, its contents and its
  rule of which items are shown. If the containers of one stack cannot be told apart, FR-008 changes with FR-002 of 042.
- The own trunks' auction price, vendor price and quality are read as for any other item.
- The receipt's promise in the manual ("only a catch made without a fresh price can change") is widened by this spec for
  containers; for every other catch it stays.
- The limit of 50 openings is the one of the chances in spec 042 and of the catch lists; no setting for it, and no switch
  to value containers the old way.
- The first release starts without openings in the bundled database, so the average appears with the players' data; the
  receipt's real values work from the first day.
- Waiting containers and what came out are new saved data; no saved field is renamed or reshaped.
- Out of scope: what a container or its contents really sold for, prices per game mode, other price sources (roadmap),
  valuing containers in the bags, advice whether to sell or to open one.

# Feature Specification: The Catch's Value as a Receipt

**Feature Branch**: `035-catch-receipt` (off `develop`)

**Created**: 2026-12-02

**Status**: Draft

**Input**: The ROADMAP item "The catch's value as a receipt" (the author's request, 2026-12-02): the statistics' value
of the catch is computed when it is shown, from today's prices, so it moves with the auction house: two fish caught
when one sold for 2 gold show 4 gold today and 2 gold tomorrow when it sells for 1. The author wants a fixed sum, like
a receipt. The plan with the agreed decisions D1 to D17, what was ruled out and the in-game checks:
[catch-receipt-plan.md](../../docs/research/catch-receipt-plan.md). The list of the best catches (spec 036,
[best-catches-plan.md](../../docs/research/best-catches-plan.md)) is out of scope.

## What is known

- The statistics keep three buckets per character: the session, the current zone and all time. A bucket holds counts
  only (the pieces of each item, the Luremaster talent's extra pieces); no money is stored.
- The value of an item is the higher of its vendor price and its auction price; an own scanned price resting on few
  lots (fewer than 5 pieces or 3 result rows) is not used, the vendor price then stands. The auction price comes from
  Auctionator when that addon is in use, else from the addon's own scan; prices are shared by the account.
- The value shows in the statistics tab: the rows Value, Gold per hour and Luremaster value (session, zone, total)
  and the value on each line of Top catches. The catalog, the best places and "What can be caught here" also show
  prices; they value what could be caught, for planning.
- The own scan keeps the exact time of each price; Auctionator gives the age of a price in whole days.
- An item the client has no data for yet has no vendor price until its data comes (WoW Forever has items the client
  learns only when they are found).

## Decisions of the author, 2026-12-02

1. **Value is the receipt, nothing else**: the sum recorded for the catches; no second row at today's prices, no
   switch.
2. **The recorded price is today's rule at the moment of the catch**: the higher of vendor and auction, the vendor
   price on few lots.
3. **A catch priced with an old price stays open** and takes the first reliable fresh price once, within 7 days; the
   addon follows neither postings nor sales.
4. **The old catches are valued once**, at the prices of the day of the update.
5. **Statistics only**: the other price views stay on market prices.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The money I fished stays what it was (Priority: P1)

A player fishes for an evening while the fish sells for 2 gold; the statistics show 4 gold for two fish. The next day
the fish sells for 1 gold. Today the same two fish then show 2 gold. After this feature each catch records its value
at the moment it is caught, and Value, Gold per hour and Luremaster value read the recorded sum: the two fish stay 4
gold, whatever the auction house does later.

**Why this priority**: it is the feature: the number players read as "what my fishing earned" must not move by
itself.

**Independent Test**: in the tests, catches recorded at one price keep their sum in every bucket after the prices
change (a new scan, another price source, auction prices switched off); new catches after the change add at the new
price. In game: note Value, scan the auction house, Value is the same.

**Acceptance Scenarios**:

1. **Given** an item with a fresh, reliable auction price of 2 gold, **When** two pieces are caught, **Then** Value
   goes up by 4 gold in the session, the zone and the total.
2. **Given** those two pieces recorded, **When** the item's price later becomes 1 gold (or 10 gold), **Then** Value
   still counts 4 gold for them, and a third piece caught now adds 1 gold (or 10 gold).
3. **Given** a bucket with recorded catches, **When** Gold per hour is shown, **Then** it is the recorded sum over the
   bucket's fishing time.
4. **Given** a catch with Luremaster extra pieces, **When** it is recorded, **Then** the extras' value is inside Value
   and also adds to Luremaster value, and neither moves with later prices.
5. **Given** the Top catches list, **When** it is shown, **Then** each line shows the recorded sum of its item (no
   "few lots" mark), and the recorded sums of all items of the bucket add up to its Value.
6. **Given** the catalog, the best places and "What can be caught here", **When** prices change, **Then** they show
   the new prices, as today.

---

### User Story 2 - A catch priced with an old price takes the first fresh one (Priority: P1)

A player scanned the auction house a week ago, fishes today, and at the auction house finds the item selling for ten
times the old price. A receipt written at the catch alone would keep the week-old price for ever. After this feature
such a catch is **open**: it is recorded at the price known at the catch, and the first reliable auction price that
is newer than the catch re-prices it once; from then on it is fixed. A catch that sees no such price within 7 days
is fixed as it was recorded.

**Why this priority**: without it the receipt writes down stale prices, and the sum disagrees with what the player
sees at the auction house on the day of the catch.

**Independent Test**: in the tests, a catch with a price older than a day is re-priced by the first newer reliable
price and by no second one; a price on few lots or a search with nothing on sale leaves it open; after 7 days it is
closed at its recorded value. In game: a catch with a week-old price, then the addon's scan (or Auctionator's
search): Value changes once; a second scan changes nothing.

**Acceptance Scenarios**:

1. **Given** auction prices on and an item whose reliable auction price is not older than 24 hours, **When** it is
   caught, **Then** the catch is closed at once: no later price changes it.
2. **Given** auction prices on and an item that can be sold at auction, whose auction price is older than 24 hours,
   missing or not reliable, **When** it is caught, **Then** the catch is recorded at the value known now and is open.
3. **Given** an open catch, **When** a reliable auction price newer than the catch arrives (the addon's scan, an
   Auctionator update), **Then** the catch is re-priced at the value rule of that moment, its buckets change by the
   difference (up or down), and it is closed.
4. **Given** an open catch, **When** the newer answer is a price on few lots or a search with nothing on sale,
   **Then** the catch stays open and waits on.
5. **Given** an open catch older than 7 days, **When** the addon next checks (a login, a change of prices), **Then**
   it is closed at the value recorded at the catch.
6. **Given** auction prices off, or an item that cannot be sold at auction (bound, a quest item) or of poor quality,
   **When** it is caught, **Then** the catch is closed at once.
7. **Given** an open catch and a fresh price learned on another character of the account, **When** the fisher logs in
   within the 7 days, **Then** the catch is re-priced at that login.
8. **Given** the character has open pieces, **When** the player points at the Value row, **Then** the tooltip says
   how many pieces wait for a fresh auction price; with none open the line is absent. The sum itself carries no mark.
9. **Given** an open catch of an earlier session, **When** it is re-priced, **Then** its zone and the total change,
   and the running session's Value does not.

---

### User Story 3 - My old statistics keep their value (Priority: P1)

A player with months of statistics installs the update. The old buckets hold counts and no recorded money. The
all-time Value must neither drop to zero nor keep moving for ever. Once, per character, the old catches are valued
at the prices of that day and written down as closed.

**Why this priority**: every existing player meets it on the first login after the update; a wrong or moving total
is the first thing they would see.

**Independent Test**: in the tests, buckets with counts and no recorded sums are valued once when the items' data and
the prices are ready, catches made before the snapshot is done are not valued twice, and a later price change moves
nothing. In game: the all-time Value before and after the update agree at that day's prices, and stay after a scan.

**Acceptance Scenarios**:

1. **Given** a character with catches from before the update, **When** the items' data has come and the price source
   is ready (or the wait for them has run out), **Then** every bucket's old pieces are valued at the value rule of
   that moment, recorded as closed, and the snapshot is marked done for the character.
2. **Given** the snapshot not done yet, **When** the statistics tab is shown, **Then** the old pieces are valued at
   today's prices as before the update, and pieces caught since are valued by their recorded sums.
3. **Given** catches made after the update but before the snapshot is done, **When** the snapshot runs, **Then** it
   values only the pieces the receipt does not hold yet.
4. **Given** the snapshot done, **When** prices change, **Then** the old catches' value does not.
5. **Given** a character without earlier catches (a new one, or after "Reset all"), **When** it logs in, **Then**
   nothing is snapshotted and nothing is asked from the game for it.
6. **Given** an old item whose data has not come before the wait ran out, **When** the snapshot runs, **Then** its
   old pieces keep reading at today's prices (as before the update) and are listed in the debug report; **When** its
   data comes (in this session or at a later login), **Then** they are valued once with the vendor price known.

---

### User Story 4 - An item the game does not know yet is valued once it is known (Priority: P2)

A player catches an item the client has no data for at the moment of the catch (a first catch of a hidden item). Its
vendor price is not known yet, so a receipt written at once could record 0 for ever. The catch is kept open, the
addon asks the game for the item's data, and when it comes the catch takes its price and then follows the same
rules as any other catch.

**Why this priority**: rare, but exactly the catches a player cares about most (a new, unusual item) would be the
ones recorded wrong.

**Independent Test**: in the tests, a catch of an item without data is open and saved; when the data comes it takes
the vendor price, and is then closed at once or left open for a fresh auction price by the rule of story 2; it
survives a logout before the data comes.

**Acceptance Scenarios**:

1. **Given** an item without data in the client, **When** it is caught, **Then** the catch is recorded at what is
   known (its auction price, else 0), is open, and the addon asks for the item's data.
2. **Given** that open catch, **When** the data comes, **Then** the catch is re-valued with the vendor price known,
   and is closed at once when story 2 would have closed it at the catch, else stays open for a fresh auction price.
3. **Given** that open catch, **When** the player logs out before the data comes, **Then** the catch is still open
   at the next login and the data is asked for again.
4. **Given** that open catch older than 7 days, **When** its data comes, **Then** it is valued with the vendor
   price known and closed; when the data has not come 30 seconds after the session's first check past the 7 days, it
   is closed at what is known.

---

### Edge Cases

- **Several catches of an item in a day.** Open catches are kept in groups (item, zone, day, and the session they
  belong to), not one by one; a group's time is its last catch, and a price is fresh for the group when it is newer
  than that. A fresh price
  re-prices the whole group; a piece caught after it is closed at once (the price is fresh).
- **Auction prices switched off while catches are open.** Nothing re-prices them while the switch is off; they close
  after their 7 days. Switched on again in time, they can still be re-priced.
- **The price source changes** (Auctionator installed, removed, switched, or failing for the session). A catch is
  judged by the source in use at the catch, an open catch by the source in use at the check.
- **A fresh price below the vendor price.** The value rule gives the vendor price; the catch is closed with it.
- **"Reset session"** empties the session's recorded sums; open catches of that session keep their zone and total.
  **"Reset all"** empties every recorded sum and every open catch.
- **A `/reload`** keeps the session, its recorded sums and the open catches; a login starts a new session, as today.
- **A catch outside fishing mode** is not counted, as today.
- **An item with no price at all** (no vendor price, nothing at auction) is recorded at 0 and adds nothing.
- **A return to an older version of the addon** is not supported: an older version counts its catches without
  recording their value, and the receipt values the catches made before it only once per character, so those pieces
  would be missing from Value after the next update. The same holds for every count an earlier feature added (an
  older version does not know them either), and the saved data's schema number stays as it is, since no field
  changed its shape.
- **The update without a game restart.** The feature adds a file, and the game loads a new file only after a
  restart. A player who updates while the game runs and only reloads the interface has the new statistics code
  without it. Nothing breaks then: the counts are kept, the value rows read at today's prices as before the update,
  the statistics window works, no error is logged, and the debug report's own section asks for a game restart. The
  first login after a restart values every piece, those caught meanwhile too. The changelog says a restart is
  needed.
- **An open catch whose item the client has not loaded** (an item is often not in the client's data early in a
  session): it is not re-priced until the data has come, because the vendor price would read 0 and a fresh auction
  price below the vendor price would be recorded; its 7 days still run.
- **The zone of an open catch** is the zone bucket it was counted in, not the zone the character stands in when the
  price comes.
- **The character does not log in for more than 7 days.** Its open catches close at their recorded value at the next
  login, whatever prices were learned meanwhile.
- **A player who sells through the game's own auction window** without a scan gets no fresh price from it (reading
  that window is a ROADMAP item); the open catch closes on the old price after 7 days.

## Requirements *(mandatory)*

### Functional Requirements

**The receipt**

- **FR-001**: Every catch counted by the statistics MUST record its value at the moment of the catch: the pieces of
  each item times the item's value by the addon's value rule (the higher of vendor and auction price; the vendor
  price when the own auction price rests on few lots).
- **FR-002**: The recorded value MUST be kept per bucket (the session, the zone of the catch, all time) and, inside
  each bucket, per item; the recorded sums of a bucket's items MUST add up to the bucket's recorded value.
- **FR-003**: The rows Value and Gold per hour of the statistics tab MUST read the bucket's recorded value (Gold per
  hour: over the bucket's fishing time), never today's prices, once the snapshot of FR-016 is done.
- **FR-004**: The value of the Luremaster talent's extra pieces MUST be recorded as a sum of its own per bucket, read
  by the Luremaster value row; those pieces stay inside Value, as today.
- **FR-005**: The Top catches list MUST keep its order and show each item's recorded sum of the all-time bucket,
  without the "few lots" mark.
- **FR-006**: A closed catch's recorded value MUST NOT change by any later price, scan, price source or setting.

**The open receipt**

- **FR-007**: A catch MUST be **open** when auction prices are on, the item can be sold at auction and is not of poor
  quality, and no reliable auction price of the item that is at most 24 hours old exists at the catch. A reliable
  auction price is one the value rule would use: Auctionator's price, or an own scanned price not resting on few
  lots. Every other catch of a known item MUST be closed at once.
- **FR-008**: An open catch MUST be re-priced exactly once: by the first reliable auction price newer than the catch
  that the addon sees, at the value rule of that moment; its buckets (the zone of the catch, all time, and the
  session when the catch belongs to the running session) MUST change by the difference, the Luremaster sum by the
  difference of its pieces, and the catch MUST then be closed.
- **FR-009**: A newer answer that is no reliable price (few lots, nothing on sale) MUST leave the catch open.
- **FR-010**: An open catch older than 7 days MUST be closed at its recorded value.
- **FR-011**: The addon MUST check its open catches at the login and at every change of the prices; it MUST NOT send
  any request to the auction house for them.
- **FR-012**: Open catches MUST be saved per character (they survive a logout) and kept in groups of item, zone, day
  and session, each with its pieces, its recorded value, its Luremaster pieces and the time of its last catch.
- **FR-013**: A catch of an item the client has no data for MUST be open and recorded at what is known; the addon
  MUST ask the game for the item's data, and when it comes MUST re-value the catch with the vendor price known and
  then apply FR-007 (closed at once, or open for a fresh auction price) and FR-010. Its 7 days MUST NOT close it
  at once: past them the data MUST still get 30 seconds of the session to come, after which the catch is closed at
  what is known (a catch whose data never comes must not stay open for good). Looking whether an item's data
  is there MUST NOT itself ask the game for it.
- **FR-014**: While the character has open pieces, the tooltip of the Value row (one tooltip for the row's three
  columns) MUST carry a line with their number and that they wait for a fresh auction price for up to 7 days; the
  sum itself MUST carry no mark. The line counts only the pieces a price can still reach: none while auction prices
  are off, not a catch past its 7 days, not a catch of an item the client did not know (it waits for the item's data first).

**The old catches**

- **FR-015**: Until the snapshot is done, the statistics MUST value the pieces the receipt does not hold at today's
  prices (as before the update) and add the recorded sums of the catches made since.
- **FR-016**: Once per character, the pieces of every bucket that the receipt does not hold MUST be valued at the
  value rule of that moment and recorded as closed (per bucket, per item, and the Luremaster extras' sum). The
  snapshot MUST wait until the data of those items has come and the price source is ready, or until a bounded wait
  has run out, and then value the items with their data; it MUST NOT value a piece twice, and MUST NOT write down an
  item without its data: those pieces keep reading at today's prices and are valued when the data comes, at any
  later login too.
- **FR-017**: A character without earlier catches MUST be marked as snapshotted without asking the game for anything.

**Texts and reports**

- **FR-018**: The tooltip of Value MUST say that the catch is valued at the price of the moment it was caught. The
  "Values: ..." line above the table stays. Every new or changed text MUST come with its nine translations.
- **FR-019**: The `/okf debug` report MUST show the snapshot's state (done and when, the items whose old pieces
  wait for their data) and the open catches (the number of groups and of pieces, the oldest); in English, like the rest of
  the report.
- **FR-020**: The changelog and the player manual MUST say what Value means now, that a catch with an old price may
  change once within 7 days, and that the catches made before the update are valued at the prices of the day of the
  update.

**Resets**

- **FR-021**: "Reset session" MUST empty the session's recorded sums; "Reset all" MUST empty every recorded sum and
  every open catch.

**Unchanged**

- **FR-022**: The catalog, the best places and "What can be caught here" MUST keep showing market prices. The catch
  database, the catch exchange, the catch messages and their arguments, the item counts of the statistics and every
  count row of the statistics tab MUST NOT change. Nothing of the receipt is shared with other players.
- **FR-023**: The addon MUST NOT follow the player's auction postings or sales and MUST NOT read the player's own
  auctions.

### Key Entities

- **Recorded value (the receipt)**: the money a bucket's catches were worth when they were caught; per bucket, per
  item inside it, and a sum of its own for the Luremaster extras.
- **Value rule**: the addon's one rule for an item's value: the higher of the vendor and the auction price, the
  vendor price when the own auction price rests on few lots.
- **Reliable auction price**: an auction price the value rule would use, with its age; fresh when at most 24 hours
  old.
- **Open catch (group)**: pieces of one item caught in one zone on one day in one session whose recorded value may
  still change once; with its pieces, recorded value, Luremaster pieces and the time of its last catch. Open for 7 days at most.
- **Snapshot mark**: per character, that the old catches were valued once, and when.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: After any change of prices, the Value of every closed catch is the same to the copper: 0 changes in
  the tests and in the in-game checklist.
- **SC-002**: A catch made with an auction price older than a day shows the fresh price's value after the player's
  next scan (or Auctionator update) within 7 days, and changes at most once.
- **SC-003**: On the first login after the update, the all-time Value differs from the value shown before the update
  by 0 at that day's prices, and stays the same after a later scan.
- **SC-004**: In every bucket, the recorded sums of the items add up to the bucket's Value, to the copper.
- **SC-005**: The saved open catches of a character never exceed one group per item, zone, day and session of the
  last 7 days; a player without auction prices keeps none (apart from items the client does not know yet).
- **SC-006**: The feature sends 0 requests to the auction house, and no number outside the statistics tab's money
  rows and Top catches values changes.

## Assumptions

- "At most 24 hours old" is exact for the own scan, which keeps the time of each price. Auctionator gives the age in
  whole days and files a price under the day its code was loaded, so a price of minutes ago reads age 1 after
  midnight: its price is fresh at age 0 or 1 (today or yesterday). When its interface gives no age at all, its price
  counts as fresh and the catch closes at once. Both are checked in game (the pre-spec plan's in-game checks 2 and 4). For an open catch, "a newer price" with Auctionator is
  told by its age against the age at the catch ([research.md](research.md) R4, V97). For a catch made while Auctionator's prices were not in use, "newer" allows the same day
  of slack as "fresh": a price at most a day older than the catch, in whole days, re-prices it. A changed price is a newer one;
  for a refresh that found the same price the age tells, except in one case with nothing at stake: a price a day old
  at the catch, refreshed to the same price later that day, reads as the old one until the catch's time of day comes
  round.
- The 7 days of a group count from its last catch, so the first catch of a group may wait up to a day longer.
- The bounded wait of the snapshot (30 seconds in the plan), the pace of its data requests, the names and the shape
  of the saved fields, and which module records and re-prices are decided in the plan ([plan.md](plan.md)). New saved fields that read as empty when missing need
  no schema migration.
- Whether a catch ever meets an item without data in the client is not known (the pre-spec plan's in-game check 1); the rule
  of story 4 costs nothing when it never happens.
- The receipt is per character, like the statistics it belongs to; prices are per account, as today.
- The value rule itself does not change, so an expensive item on few lots is still valued at its vendor price until
  a reliable price comes; only the waiting of FR-009 is new.
- No new setting: the receipt is the only value the statistics show.
- Best catches (spec 036) reads the recorded sum per item of FR-002 and comes after this feature. Reading prices
  from the game's own auction window and counting real sales are ROADMAP items, not part of this feature.
- The in-game checks are the nine steps of [quickstart.md](quickstart.md), which take in the seven of the pre-spec
  plan ([catch-receipt-plan.md](../../docs/research/catch-receipt-plan.md), section 7); they go into the feature's
  checklist and `verification.md`.

# Feature Specification: The Luremaster Talent

**Feature Branch**: `028-luremaster`

**Created**: 2026-11-28

**Status**: Draft

**Input**: User description: "The Luremaster Legacy talent: keep its extra fish out of the shared catch data and show
its part on its own." The design was agreed in two quizzes with the author (2026-11-26, and after the in-game spike
on 2026-11-28); research, decisions and the spike's results: [docs/research/luremaster-research.md](../../docs/research/luremaster-research.md),
sections 4 (L1 to L18 and the revision R1 to R13, which wins where they disagree) and 6.

## Clarifications

### Facts from the game and the spike (2026-11-27/28, build 1.60.1.71139)

- Luremaster is an account-wide Legacy talent (tree 1187, node 110293, spell 1225455): "While fishing with a Lure
  active, you have a 25% chance to catch an extra fish" at rank 1, 50 % at rank 2. The server adds the fish; no aura,
  spell, chat line or message shows a proc.
- A proc is a **second roll of the water's own loot**: a different item comes as a later loot slot, the same item
  merges into the first slot (its quantity then exceeds the quantity the slot's loot source reports). 67 procs in
  260 catches with a lure at Moonglade (25.8 %); none without a lure; any lure works (Bright Baubles, Camper's Lure).
- A camp bonus (Fishing Rack, Fishing Hut) adds its own item as a later slot, from its own table (Bloated fish,
  ores, bars, herbs, leather, cloth, a recipe), sometimes a stack, never a merge. The two roll apart: with both, a
  catch can hold three slots, always the base, Luremaster's fish, the camp's item.
- Today's statistics count a Luremaster proc under a camp buff as a camp bonus catch (44 instead of 25 in the
  spike's Hut session with a lure).
- The rank is readable a few seconds after login (not at once), and at once after a `/reload`. The time a lure has
  left is not to be trusted; its enchant ID is.

### Decisions of the author (research section 4)

- The shared chances, pieces and gold per hour hold the base roll only; the talent's part is kept apart and shown
  on demand (L1, L2, R4, R8).
- No new seed epoch, no reset: old data stays; only new catches are split (L4).
- Rank 2 and the Rack are accepted without an in-game check (R12).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The shared numbers stay clean of the talent (Priority: P1)

A player with Luremaster fishes with a lure; another player without the talent opens "What can be caught here" or
the best places for the same water. The chances, the pieces per catch and the gold per hour they see are those of a
catch without the talent, whoever fished there. The talent player's own record carries their extra fish apart, so
the numbers of the two players compare.

**Why this priority**: every day without it adds talent catches to the shared data unmarked; it is the reason for
the feature (L1, L3).

**Independent Test**: feed the catch database a series of catches with a lure and the talent, some with a second
slot of another fish and some with a merged quantity of 2, and the same series without the talent: the stored chances
and pieces per catch of the two are the same; the extras are kept apart with the number of catches that could have
had one.

**Acceptance Scenarios**:

1. **Given** a catch with a lure and the talent whose loot is one fish of quantity 2 while its source reports 1,
   **When** it is recorded, **Then** the shared numbers count one piece of that fish and the extra piece goes to the
   talent's part.
2. **Given** a catch with a lure and the talent whose loot is two different fish of the water, **When** it is
   recorded, **Then** only the first counts in the shared chances and pieces; the second goes to the talent's part
   (as a catch of that item and its pieces).
3. **Given** a catch of an item that comes stacked by nature (its slot and its source report the same quantity),
   **When** it is recorded, **Then** the whole stack counts in the shared numbers.
4. **Given** a catch without a lure, **When** it is recorded, **Then** nothing goes to the talent's part and it is not
   counted as a catch that could have had a proc.
5. **Given** a catch with a lure by a character without the talent, **When** it is recorded, **Then** it is not counted
   as a catch that could have had a proc.

---

### User Story 2 - Camp bonus catches counted right (Priority: P1)

A player fishes under a Fishing Hut with a lure and the talent. The statistics count as camp bonus catches only the
catches that brought the camp's item, not the talent's second fish; the camp's items still show under the camp
bonus filters as today.

**Why this priority**: the author saw the camp bonus count wrong in the statistics; it is a bug of a released
feature (spec 020).

**Independent Test**: feed the statistics catches under a camp buff: with a lure, one with a second fish of the
water, one with a Bloated fish, one with three slots; without a lure, one with a second slot: the bonus count is 3
(the Bloated fish, the three-slot catch, the slot without a lure).

**Acceptance Scenarios**:

1. **Given** a camp buff and no lure, **When** a catch holds a later slot, **Then** it is a camp bonus catch.
2. **Given** a camp buff and a lure, **When** a catch's later slot is a Bloated fish, a reagent or an "other" item,
   **Then** it is the camp's and the catch is a camp bonus catch.
3. **Given** a camp buff and a lure, **When** a catch's later slot is a fish, a trophy, a container or a potion,
   **Then** it is Luremaster's and the catch is not a camp bonus catch for it.
4. **Given** a camp buff and a lure, **When** a catch holds three slots, **Then** the talent has one of them at most
   (by kind), the rest are the camp's.
5. **Given** a camp buff, **When** a catch's only extra is a merge, **Then** it is Luremaster's, never the camp's.
6. **Given** no camp buff and a lure, **When** a catch holds a later slot, **Then** it is Luremaster's.

---

### User Story 3 - See what the talent adds (Priority: P2)

A player curious what Luremaster brings at a water (with it, or before buying a rank) clicks the Luremaster button
among the filter buttons and picks a rank. The lists then show the chances, pieces and gold per hour a player of
that rank with a lure would get, on top of any camp bonus choice. Items that came as an extra carry the talent's
icon; their tooltip gives the chance without and with the talent.

**Why this priority**: the talent's part on its own (L1); it needs story 1's data.

**Independent Test**: at a place whose data holds rank 1 extras, choose "With Luremaster", rank 1: an item's pieces per
catch equal its base pieces plus its rank 1 extra pieces over the rank 1 catches that could have had one; turn it
off: the base numbers return.

**Acceptance Scenarios**:

1. **Given** the switch off (the default), **When** any list is shown, **Then** it shows the base numbers.
2. **Given** the switch on a rank, **When** the list is shown, **Then** each item's chance and pieces add that rank's
   extras per catch that could have had one, and the gold per hour follows.
3. **Given** the switch on and any camp bonus choice ("No camp bonus", a bonus, "Bonus catches only"), **When** the
   list is shown, **Then** the extras are added to that choice's numbers.
4. **Given** the switch's menu, **When** it opens, **Then** it offers Off, Rank 1 and Rank 2, the player's own rank
   marked as theirs, and a rank no counted data holds is not offered (as the camp bonus menu offers a bonus).
5. **Given** an item that came as a talent extra in the shown scope, **When** its row is shown, **Then** it carries the
   talent's icon and its tooltip states the chance without and with the talent.
6. **Given** no counted data holds either rank, **When** a tab is shown, **Then** the switch is not shown.

---

### User Story 4 - The talent in the player's own statistics (Priority: P2)

A player with the talent sees in the statistics window, beside the camp bonus lines, "Luremaster: N procs, +M fish,
+X gold" for the session and in total. The items and gold there stay the real amounts the player brought home.

**Why this priority**: the player's own view of the talent (L17, R9); independent of the shared data.

**Independent Test**: feed the statistics a session with three procs (two later slots and one merge): the line reads 3
procs, +3 fish, and the gold of those three pieces; the session's items hold every piece.

**Acceptance Scenarios**:

1. **Given** a session with procs, **When** the statistics window is open, **Then** the Luremaster rows show the
   session's procs, extra pieces and their value, and the same in total.
2. **Given** a character without procs, **When** the window is open, **Then** the line is not shown.

---

### User Story 5 - A reminder and a debug view (Priority: P3)

A player with the talent starts fishing mode with no lure on the pole and none in the bags: a notice says the
talent works only with a lure. A setting turns it off. `/okf debug` shows the rank, where it was read from, the
lure's enchant ID and the last loot shapes with how each slot was sorted.

**Why this priority**: comfort and support; the data does not depend on it (L17).

**Independent Test**: with the talent known, enter fishing mode with no lure on the pole or in the bags: one notice;
with a lure in the bags: none (the key applies it); with the setting off: none.

**Acceptance Scenarios**:

1. **Given** the talent, no lure on the pole and none in the bags, **When** fishing mode starts, **Then** one notice.
2. **Given** a lure in the bags or on the pole, or no talent, or the setting off, **When** fishing mode starts,
   **Then** no notice.
3. **Given** `/okf debug`, **When** it runs, **Then** it lists the rank and its source (the talent tree, the spell,
   unknown), the lure's enchant ID, and the last loot shapes with each slot's side (base, camp, Luremaster).

---

### Edge Cases

- **The rank or the lure unknown at a cast** (the talent data not readable yet after login, or the lure changed
  between the cast's start and its loot): the base and the camp's extras are recorded as always; the talent's extras
  are recorded nowhere, and the catch counts in no rank's catches that could have had one (R7). Recorded nowhere,
  they are not the account's own catch either (a trophy among them is not marked caught and gets no first-catch
  notice): the limit spec 023 accepts for a catch the database does not record; the item counts when caught again.
- **The lure or the camp state unknown at a cast**: its later slots are sorted as under a lure and a camp (FR-007): a
  camp item stays in the shared numbers, a fish of the water leaves them.
- **Rank 0 read from the talent tree**: the talent cannot give anything, so nothing is sorted to it: the first slot
  stays whole in the base and a later slot is the camp's, as without a lure (changed in the code review: the tree's
  answer was reliable in the spike, and a sort by the loot alone dropped a camp's fish or potion from the shared
  numbers).
- **A zone where the talent does nothing** (Riverglades, map 2548, in the spike): its catches count as ones that could
  have had a proc, with no extras; the talent view there shows +0, which is true.
- **A Luremaster weapon or junk item of the water** as a later slot under a camp with a lure: sorted as the camp's (a
  known, rare error: 1 such item in about 470 catches at Moonglade).
- **A merge on an item stacked by nature** (a stack of 3 plus a merged 2): the extra is the slot's quantity less the
  source's (2).
- **A quest item** as a later slot: it stays out of the camp bonus count as today (spec 020); whether it can be a
  talent extra is for the plan.
- **A pool** (a school of fish): the same rules; accepted without a check (R12).
- **The talent bought, reset or raised mid-session**: the rank is read again when the talents change; a cast uses the
  rank known at its start.
- **Records of older clients** (before this version) from players with the talent hold their extras in the shared
  numbers and cannot be told apart; accepted, the changelog asks players to update (R10). An older client relaying a
  record drops the talent's part and keeps the clean base.
- **Old data** (catches before this version): stays as it is, no reset (L4).
- **Catches without a place** (an instance, no position): not in the catch database, as today; the own statistics
  still count them.
- **A fight during a cast**: the lure and rank are read before the fight, like the camp buffs; what cannot be read
  makes the state unknown.

## Requirements *(mandatory)*

### Functional Requirements

**The talent and the lure**

- **FR-001**: The addon MUST know the player's Luremaster rank (0, 1, 2) from the account's Legacy talent tree, out
  of combat; when the tree cannot be read but the talent's spell is known, the rank is "known, rank unknown"; before
  either can be read, the rank is unknown.
- **FR-002**: The rank MUST be read again when the talent data becomes readable after login and whenever the talents
  change.
- **FR-003**: "A lure is on" MUST mean the fishing pole's temporary enchant is one of the lure enchants by ID (263,
  264, 265, 266, 8773), never any enchant and never the time left.
- **FR-004**: A cast's talent state (the rank and whether a lure is on) MUST be taken at its start and is unknown when
  it cannot be read then or the lure changed by the cast's loot.

**Splitting a catch**

- **FR-005**: The base of a catch MUST be its first slot that is not a fished quest item, at the quantity its loot
  source reports.
- **FR-006**: A merge MUST be the first slot's quantity above its source's quantity; it MUST be the talent's (without
  a lure or with rank 0 read, the stack stays whole in the base).
- **FR-007**: Every later slot MUST be sorted: without a lure or with rank 0 read, the camp's; with a lure and no camp
  buff, the talent's; with both, the camp's when it is a Bloated fish, a reagent or an "other" item by its kind, the
  talent's when it is a fish, trophy, container or potion, and the talent has one extra at most (a merge or a slot):
  once it has one, every further slot is the camp's (as built after the code review; first written "a third slot is
  always the camp's", which swapped a camp item second and the talent's fish third). A lure or a camp state that is unknown
  MUST be sorted as a lure and a camp (the sort by kind), so the camp's items stay in the shared numbers and the
  water's fish leave them.
- **FR-008**: The sort MUST use item IDs and the kinds of spec 014 and 023, never names (Principle II).

**The camp bonus count**

- **FR-009**: A catch MUST be a camp bonus catch only when one of its slots is the camp's by FR-007 (or a known camp
  bonus item, as today); a merge or a talent slot never makes it one.

**The shared data**

- **FR-010**: The shared chances and pieces of a place MUST hold the base and the camp's extras only; the camp's
  extras keep their camp bonus parts as in spec 020.
- **FR-011**: A place MUST keep the talent's part apart, per rank: the number of catches that could have had a proc (a
  known rank of 1 or more and a lure on) and, per item, the extra catches and pieces.
- **FR-012**: A catch whose talent state is unknown MUST add nothing to the talent's part (FR-011) and still record its
  base and camp extras.
- **FR-013**: The talent's part MUST travel with the place's data in the catch exchange, the import and export (spec
  027) and the harvest, and MUST be checked like the rest of a record; a client that does not know it drops it and
  keeps the base.
- **FR-014**: Old data MUST stay as it is: no new seed epoch, no reset, no conversion.

**The views**

- **FR-015**: Every list (what can be caught here, the catalog, the best places) MUST show the base by default; an
  item that only ever came as a talent extra is not listed while the switch is off.
- **FR-016**: A "With Luremaster" switch MUST sit in the filter buttons of each tab (built: "Luremaster: Off /
  Rank N" like the other filters, after Source; in a row of its own in the best places, whose rows are full), with the choices Off, Rank 1 and
  Rank 2; the player's own rank is marked as theirs; a rank no counted data holds is not offered, and the switch is
  hidden when neither has data; it starts Off.
- **FR-017**: With a rank chosen, each item's chance and pieces MUST add that rank's extras per catch that could have
  had one, over the same scope, for any camp bonus choice, and the gold per hour MUST follow. A proc is a second roll
  of the water's loot, so the extras MUST follow the item's base: measured against the item's base in the places that
  hold the talent's data and scaled to its base in the shown scope, both before the water and camp filters (found in game on 2026-11-29: one rich spot's data
  raised a whole zone's Darkclaw Lobster from 8 % to 23 %); the auction scan's items
  (spec 018) MUST include the items known only as talent extras, so their price is known when the switch is on.
- **FR-018**: An item that came as a talent extra in the shown scope MUST carry the talent's icon in its row, and its
  tooltip MUST state its chance without and with the talent (built: for a later slot of the talent; a merge alone
  raises only the pieces and shows neither).

**The player's own view**

- **FR-019**: The player's own statistics MUST keep the real amounts (base and all extras) and MUST add Luremaster
  rows with the extra pieces and their value, for the session and in total, shown when there are procs (as built
  after the in-game check of 2026-11-29: the procs row was dropped, it read the same as the extra pieces).
- **FR-020**: Entering fishing mode with the talent known, no lure on the pole and none in the bags MUST show one
  notice (built: at the first cast after entering, when the pole is surely equipped); a setting (on by default) MUST turn it off.
- **FR-021**: `/okf debug` MUST show the rank and its source, the lure's enchant ID, and the last loot shapes with each
  slot's side.

**Texts and docs**

- **FR-022**: Every new visible text (the switch and its choices, the tooltip line, the statistics line, the notice,
  the setting) MUST be in the addon's language, with all nine translations.
- **FR-023**: The change MUST be recorded in the changelog under "Unreleased" (with the request to update, R10) and in
  the player manual.

### Key Entities

- **Talent state of a cast**: the rank (0, 1, 2, unknown) and whether a lure is on, at the cast's start.
- **Sorted catch**: the base (first slot at its source quantity), the merge, and each later slot's side (camp or
  talent).
- **Talent part of a place**: per rank, the catches that could have had a proc and, per item, the extra catches and
  pieces; beside the place's base numbers and camp bonus parts, not inside them.
- **"With Luremaster" choice**: Off, Rank 1 or Rank 2; a view setting.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: On the spike's recorded catches, the base pieces per catch of every lure session without a camp equal
  those of the catches without a lure or a camp at the same place (Moonglade: 1.000 with Bright Baubles, against 1.283
  stored today); a lure session under a camp keeps the camp's extras only (Moonglade with the Hut and a lure: 1.161,
  against 1.404 stored today).
- **SC-002**: On the same catches, the base plus the talent's part per catch gives back the real amounts within 0.01
  pieces per catch in every session.
- **SC-003**: On the same catches, the camp bonus count equals the catches with a camp item: 17 of 17 in the Hut
  session without a lure (as the statistics window showed), 25 instead of 44 with a lure, 0 instead of 8 at Tanaris.
- **SC-004**: No later slot of the spike's catches under a lure and the Hut (49) is sorted to the wrong side.
- **SC-005**: Stacks by nature keep their full quantity in the base (Stonescale Eel 2 to 3 pieces per catch).
- **SC-006**: Every new visible text exists in all nine languages.

## Assumptions

- The facts of the research document hold for every zone where the talent acts; the spike covered Moonglade,
  Tanaris and Riverglades in enUS.
- Accepted without an in-game check, each with its row in `verification.md` (no `VERIFY` marker): the Rack's extras take
  the Hut's form and FR-007 sorts them; rank 2 gives the same procs more often (the base is counted from the loot
  either way); a merge shows the same way in a pool.
- The item kinds of spec 014 and 023 cover the camp's items; an item the client does not know yet gets the kind "other"
  and is sorted as the camp's under a lure and a camp.

- The talent and the camp roll apart (6 catches with both against 6.0 expected in the spike), so the talent's part per
  catch can be added to any camp choice.
- The camp bonus count fixed here applies to new catches; the counts stored before stay (L4).
- Out of scope: the Wide-Brimmed Fishing Hat as a lure source (L18, roadmap); the day and night fish (roadmap).

# Feature Specification: Honest Misses

**Feature Branch**: `032-honest-misses` (off `develop`)

**Created**: 2026-11-30

**Status**: Draft; the in-game spike done on 2026-11-30 (below)

**Input**: The ROADMAP item "Honest misses": today every Fishing cast whose channel ends without loot counts as a
miss, so a cast the player cut short before a bite (a recast to land the bobber in a pool, a step, a shapeshift, an
action in a fight) counts like a fish the game took away. That inflates "Nothing caught" in the statistics window and
the "Nothing caught: X%" line of the "Catch here" tab. Evidence: the pool cells of Azshara's Bay of Storms hold 151
misses to 33 catches ([fishing-investigation.md](../../docs/fishing-investigation.md), "Water essences and misses by
zone"), mostly recasts until the bobber lands in the pool.

## What is known (spike of 2026-11-30)

The author's checks in game, a `/run` event logger on the player's `UNIT_SPELLCAST_*`, `UI_INFO_MESSAGE`,
`UI_ERROR_MESSAGE` and `LOOT_READY`, the time read against the channel's end (`endTimeMs` of `UnitChannelInfo`),
Artisan Fishing in fishing mode. Full record: [forever-api.md](../../docs/forever-api.md), "How a Fishing cast ends".

| # | What was done | Stop against the channel's end | Line of the game | Loot | Today | After this spec |
|---|---|---|---|---|---|---|
| 1 | Hook a fish | 11.5 s early | none | yes (`LOOT_READY` twice) | catch | catch |
| 2 | Press before the bite | 24.9 s early | "No fish are hooked." 135 ms **before** the stop | no | miss | miss |
| 3 | Press 5 s after the bite | 11.9 s early | "No fish are hooked." 350 ms before the stop | no | miss | miss |
| 4 | No press | **+1.7 s** (twice: +1712, +1718 ms) | none | no | miss | miss |
| 5 | A step | 24.1 s early | none | no | miss | **cut short** |
| 6 | A recast by `/cast` | 25.7 s early; the new channel starts in the same frame | none | no | miss | **cut short** |
| 7 | A mob's hit, then a shapeshift | the hit does not end the channel; the shapeshift does, 16.8 s early | none | no | miss | **cut short** |

`interruptedBy` of `UNIT_SPELLCAST_CHANNEL_STOP` was nil in every case, `castGUID` too, and
`UNIT_SPELLCAST_INTERRUPTED` / `UNIT_SPELLCAST_STOP` never came: the game gives no "interrupted" sign. "Your fish got
away!" (`ERR_FISH_ESCAPED`) never came either. A recast that misses the water (`UNIT_SPELLCAST_FAILED`, "Your cast
didn't land in fishable water") leaves the running channel alone and opens none.

**The rule that follows**: the game ends a cast in three ways, each with its own sign (loot, a fish line before the
stop, a stop at the channel's end or later); an early stop with neither loot nor a line is the player's.

## Decisions of the author, 2026-11-30

1. **A cast cut short is neither a catch nor a miss** for the player: the views and the statistics show only the
   misses the game made.
2. **One new count, inside the misses.** The catch database keeps its miss count as "casts without loot" and gains
   one count of the casts cut short, included in it (as the camp bonus parts are included in the totals). A cut cast
   is still recorded with its place and its time. So the record's version steps, its casting time, the checks of
   other players' records, the harvest's checks and the players' weights stay exactly as they are; the honest misses
   are the misses minus the cut casts.
3. **Old data dilutes, no second set of counters.** Data from before the fix (the bundled seed, the records, clients
   not updated) has no cut count; its cut casts stay in its misses and weigh less as new casts come in.
4. **Item chances and the best places do not change**: chances are per catch, the pace is catches over casting time;
   neither uses misses.

## Clarifications

### Session 2026-11-30

- Q: How does the statistics window show the cut casts, and what does "Casts" count? → A: "Casts" counts every cast as today; "Nothing caught" counts only the misses; a new row "Cut short" with its tooltip shows the cut casts (Casts = Catches + Nothing caught + Cut short).
- Q: Should `/okf debug` show how the addon judged the last casts? → A: Yes, the last 5 casts: the judgment, the stop in ms against the channel's end, and whether a fish line came.
- Q: Which release carries spec 032? → A: Together with spec 031 in the patch 1.8.1 (a fix of how misses are counted).
- Q: Is the "Cut short" row always shown, or hidden while there are none? → A: Always shown, like Casts, Catches and Nothing caught.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A recast is not a miss in my statistics (Priority: P1)

A player fishes a pool: the bobber lands beside it, so they recast at once, several times, until it lands inside.
Today each of those recasts adds one to "Nothing caught" and shows the "Nothing caught" notice. After this feature the
statistics window counts as "Nothing caught" only the casts the game ended without loot (a press with no fish, a
channel that ran out), and a recast shows no "Nothing caught" notice.

**Why this priority**: the player's own numbers are what they see every session; the inflated count is the visible
bug.

**Independent Test**: in the tests, a cast stopped early with no loot and no fish line adds nothing to "Nothing
caught" and fires no notice; a cast answered by "No fish are hooked." and a cast that ran out each add one. In game,
spike cases 1 to 7 give the "After this spec" column.

**Acceptance Scenarios**:

1. **Given** fishing mode on, **When** the player casts, then recasts before a bite, **Then** the first cast adds
   nothing to "Nothing caught", no "Nothing caught" notice is shown, and the second cast is counted on its own.
2. **Given** a cast with the line out, **When** the player presses the key before the bite and the game says "No fish
   are hooked.", **Then** "Nothing caught" goes up by one and the notice is shown, as today.
3. **Given** a cast with the line out, **When** the player does nothing until the channel ends by itself, **Then**
   "Nothing caught" goes up by one and the notice is shown, as today.
4. **Given** a cast with the line out, **When** the player steps, jumps, shapeshifts or casts another spell before any press,
   **Then** the cast adds nothing to "Nothing caught" and shows no notice.
5. **Given** a cast with the line out, **When** a mob hits the player, **Then** nothing changes for the cast (the hit
   does not end the channel); how the channel ends later decides it.
6. **Given** a cast that brings loot, **When** it settles, **Then** it is a catch, exactly as today.

---

### User Story 2 - An honest miss rate for a place (Priority: P1)

A player opens "Catch here" at a pool spot. Today the "Nothing caught: X%" line there counts every recast of every
player who fished the pool, so it reads far above the real rate. After this feature the line counts, for the data
written by updated clients, only the casts the game ended without loot, out of the casts the game ended (catches plus
honest misses).

**Why this priority**: the rate is what other players read to choose where to fish; it is shared data, so it must be
right from the first updated cast.

**Independent Test**: in the tests, a cell with 10 catches, 20 misses of which 15 were cut short gives a miss rate of
5 out of 15; the same cell from an old client (no cut count) gives 20 out of 30, as today.

**Acceptance Scenarios**:

1. **Given** a place with catches, misses and cut casts recorded, **When** "Catch here" shows its miss rate, **Then**
   the rate is the honest misses over the catches plus the honest misses.
2. **Given** a place whose data has no cut count (the seed, an old client), **When** the rate is shown, **Then** it is
   the same as today.
3. **Given** a camp bonus filter chosen, **When** the rate is shown, **Then** it uses the cut casts of that bonus part.
4. **Given** the little-data threshold of the miss rate (spec 021), **When** it is checked, **Then** it counts the
   casts the game ended (catches plus honest misses), not the cut ones.

---

### User Story 3 - Shared data stays valid for every client (Priority: P1)

The catch database is exchanged with other players and harvested into the bundled seed. A record from an updated
client carries the cut count; a client before this feature must keep accepting it, and an updated client must accept
an old record.

**Why this priority**: a change that makes other clients refuse a record cuts honest players off the exchange.

**Independent Test**: in the tests, an updated record passes the checks of the current code and of the code before
this feature (the cut count dropped, the totals kept); a record with a cut count above its misses is refused; the
harvest keeps the cut count through cleaning and weighting and never lets it exceed the misses.

**Acceptance Scenarios**:

1. **Given** a record with cut counts, **When** a client before this feature receives it, **Then** it accepts the
   record, drops the cut counts and relays the totals unchanged.
2. **Given** a record without cut counts, **When** an updated client receives it, **Then** it accepts it and reads its
   cut counts as 0.
3. **Given** a record whose cut count is above its misses (in a cell or a camp bonus part), or not a whole number,
   **When** it is received or harvested, **Then** it is refused, as any other bad count is.
4. **Given** the harvest weights a cell, **When** it scales the misses, **Then** it scales the cut count with them and
   keeps it at most the scaled misses.
5. **Given** an import string (spec 027) made by an updated client, **When** it is imported, **Then** its cut counts
   come with it.

---

### Edge Cases

- **A line of the game for an earlier cast.** The fish line comes before the stop of its own cast; a quick recast
  after "No fish are hooked." keeps the line with the cast it answered, and the new cast is judged on its own.
- **The channel's end unknown.** When the channel's end could not be read at the cast's start (a secret value in an
  instance, a missing answer), an early stop without loot or line is counted as a miss, as today: the addon never
  calls a cast cut short without knowing the channel's end.
- **A cast picked up after a `/reload`** or after the mode was switched on during a channel: its end is read at the
  pickup and the same rule applies.
- **A stop a moment before the end.** A stop within a small margin before the channel's end counts as a channel that
  ran out (the game's timing varies; the spike saw +1.7 s after it). The margin is 1 second.
- **Loot that arrives twice** (`LOOT_READY` came twice in the spike) is one catch, as today.
- **A press in the last moment.** A press that ends the channel with "No fish are hooked." is a miss whatever its time.
- **Fishing outside fishing mode** is not counted, as today.
- **The statistics before the update.** The per-character statistics already hold their cut casts in "Nothing
  caught"; they are not changed. From the update on, cut casts are counted apart.
- **A relay by an old client.** A newer version of a record relayed by a client before this feature reaches others
  without its cut counts (the totals stay right), until the owner's next version arrives (a copy of the same version is not newer): the same limit as the camp bonus
  and Luremaster parts.
- **A cast settled by a later one.** A cast settled together with a later one (no message of its own) is counted as
  today; only the named cast is judged.

## Requirements *(mandatory)*

### Functional Requirements

**Judging a cast**

- **FR-001**: The addon MUST judge every Fishing cast that ends without loot as either a miss or a cast cut short,
  by the rule of the spike: a fish line of the game for the cast ("No fish are hooked." or "Your fish got away!",
  compared with the client's own strings) or a stop no earlier than 1 second before the channel's end makes it a
  miss; any other stop makes it a cast cut short.
- **FR-002**: The channel's end MUST be read per cast, at its start (or at its pickup after a `/reload`), so a recast
  whose new channel starts in the same moment cannot change the judgment of the old one.
- **FR-003**: When the channel's end is unknown for a cast, the cast MUST be judged a miss (today's rule).
- **FR-004**: A cast that brings loot MUST stay a catch, and the judging MUST NOT change when a cast settles, its
  number, its camp bonus or its Luremaster state.

**The player's statistics**

- **FR-005**: The statistics window's "Nothing caught" MUST count only the misses (FR-001), in every column (session,
  zone, total), from the update on.
- **FR-006**: The casts cut short MUST be counted apart in the statistics, per column, and shown in a new row "Cut
  short" right after "Nothing caught", with a tooltip saying these are casts the player ended before the game did
  (a recast, a step, another spell). "Casts" MUST keep counting every cast, so Casts = Catches + Nothing caught +
  Cut short for the finished casts made after the update (a cast still running is already in "Casts", and the rare
  cast settled together with a later one, as in 1.8.0, is in none of the three). The new row is always shown (also at 0), like "Casts",
  "Catches" and "Nothing caught"; it takes its room from the Top catches list, as the other rows of the table do.
- **FR-007**: The tooltip of "Nothing caught" MUST say that it counts the casts the game ended without loot and
  leaves out the casts cut short; every new or changed text MUST come with its nine translations.
- **FR-008**: A cast cut short MUST NOT show the "Nothing caught" notice; a miss still shows it.

**The catch database**

- **FR-009**: A cast cut short MUST still be recorded at its place with its casting time, its position and its
  subzone, counted in the cell's misses and in the cell's new cut count; in the camp bonus part of its cast too.
- **FR-010**: Every view that shows a miss rate MUST use the misses minus the cut casts, out of the catches plus those
  misses, for each player's part and the seed alike; a cell without a cut count reads 0.
- **FR-011**: Everything else that reads the misses (the players' weights by casts, the casting time floor, the
  record's version steps, the spot positions, the subzone counts) MUST keep reading them unchanged.
- **FR-012**: The checks of a received record and the harvest MUST refuse a cut count that is not a whole number or
  is above the misses of its cell or of its camp bonus part.
- **FR-013**: The exchange, the import and export strings and the harvest MUST keep the cut count with its cell and
  camp bonus parts; the harvest MUST scale it with the misses and keep it at most the scaled misses.
- **FR-014**: A record with cut counts MUST pass the checks of a client before this feature (which drops the counts
  and keeps the totals).

**Bug reports**

- **FR-016**: The `/okf debug` report MUST list the last 5 judged casts, each with its result (catch, miss or cut
  short), its stop in milliseconds against the channel's end (or "end unknown"), and whether a fish line of the game
  came for it; in English, not localized, like the rest of the report.

**Unchanged**

- **FR-015**: Item chances, pieces per catch, the best places' catches and gold per hour, the hook and bell sounds
  and the catch notices MUST NOT change.

### Key Entities

- **Cast judgment**: what a cast without loot was: a miss (the game ended it) or cut short (the player did). Known
  for each cast once it settles; asked by the statistics, the catch database and the notice for the cast they settle.
- **Cut count of a cell**: the casts cut short among the cell's misses; at most the misses; absent means 0. Also in
  each camp bonus part of the cell.
- **Cut casts in the statistics**: the casts cut short per statistics column, beside catches and misses.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In a session of casts with recasts, steps and shapeshifts before a bite, "Nothing caught" goes up only
  for the casts answered by "No fish are hooked." or left to run out: 0 false misses in the in-game checklist.
- **SC-002**: The seven spike cases each give the "After this spec" result of the table above.
- **SC-003**: A place fished only by updated clients shows a miss rate equal to its honest misses over catches plus
  honest misses, to the rounding shown.
- **SC-004**: 100 % of records made by updated clients are accepted by clients of 1.8.0 and by the harvest; 0 of
  them break a record check or a harvest check that passes today.
- **SC-005**: No number other than "Nothing caught", the cut casts and the miss rate changes for any data set.

## Assumptions

- The rule rests on the spike of 2026-11-30 (one character, Artisan Fishing, open water). Fishing in an instance is
  rare; there the channel's end may be secret, and FR-003 keeps today's rule.
- The 1-second margin before the channel's end is enough: the spike's early stops were 11 to 26 seconds early, and the
  stops of a channel that ran out came 1.7 seconds late.
- "Your fish got away!" is still read, although the spike never saw it: a client may send it.
- The field's name, how the judgment reaches the statistics and the catch database (a question to the cast module,
  as the camp bonus mask is asked today, or a message), and the statistics' saved field are decided in the plan; a
  new count with a default needs no schema migration.
- The per-character statistics and the shared data from before the update are not rewritten (decision 3).
- No new setting: the honest count is the only count shown.
- Released together with spec 031 in 1.8.1 (the author's choice): its changelog lines go under `[Unreleased]` beside
  031's, and the 1.8.1 seed is harvested after this feature is merged.

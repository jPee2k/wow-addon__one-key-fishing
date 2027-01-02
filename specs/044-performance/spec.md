# Feature Specification: A Lighter Addon (Performance)

**Feature Branch**: `044-performance` (off `develop`)

**Created**: 2026-12-30

**Status**: Draft

**Input**: "performance optimisation": the addon should use little memory and processor time and never cause a stutter,
with every feature kept. The findings and the in-game measurements come from the research of 2026-12-30; the author's
two decisions of the same day are below.

**Research**: [docs/research/performance-research.md](../../docs/research/performance-research.md) (the findings are
named there A1 to A8, L1 to L7, F1 to F8, X1 to X5; this spec refers to them by those names)

## What is known

**The result** (2027-01-02, the author's client, 542 to 551 stored records; 1.12.0 measured again the same day;
`docs/checklists/performance.md`):

| | 1.12.0 | This version | Target |
|---|---|---|---|
| SC-001, records checked again at a login | 180 (2026-12-30) | 0 | 0: met |
| SC-002, a `/reload` and two quiet minutes, moments over 1 / 10 ms | 663 / 8 (2026-12-30) | 25 / 4 | 150 / 4: met |
| SC-003, fishing, moments over 5 / 10 ms | 16 / 9 (2026-12-30) | 12 / 2 in 21 casts; 4 / 0 in 9 casts after T106, in a city | 8 / 3: met after T106, in half the time |
| SC-004, the worst moment | 45.65 ms (2026-12-30) | 31.33 ms, outside fishing | 25: missed, accepted |
| SC-005, the memory once collected | 25,775 KB | 22,945 KB, 2.8 MB less with the larger store | 20.0 MB, set for 446 records: accepted |
| SC-006, standing in Stranglethorn, both map layers on | 0.075 ms a frame | 0.010 ms, no moment over 1 ms | within 0.01 ms: met |

The author accepted the two open numbers on 2027-01-02: the long moments come at the login and from rare commands such
as `/okf debug`, not from fishing.


Measured in the author's client on 2026-12-30 (version 1.12.0; 446 stored records of other players, sharing on):

- **Memory**: 35.6 MB right after a `/reload`, 22.6 MB once the game has collected what the loading left behind. So
  about 13 MB of every login is thrown away at once, and 22.6 MB stay for the session.
- **After a login**: a `/reload` and two quiet minutes bring 663 moments (frames) in which the addon works for more than
  1 ms, 28 of more than 5 ms and 8 of more than 10 ms.
- **The largest single cost**: after every login the addon checks again that 180 stored records continue what the
  bundled database knows of them: 8,016 steps of a hash chain, about 2.5 s of work spread over some 11 s. The result is
  the same every time; nothing remembers it.
- **At rest**: no slow moment in a minute of standing still without fishing mode. Not measured: a zone with fishing pool
  spots (their minimap icons are placed 20 times a second, also for a player who stands still) and a crowd (the addon
  hears every unit's casts and drops them).
- **Fishing**: ten minutes bring 169 moments over 1 ms, 16 over 5 ms and 9 over 10 ms: about one over 10 ms a minute,
  the rhythm of the own record's proof, which is worked out again in the moment of a catch.
- **The worst moment of the session**: 45.65 ms, nearly three frames at 60 frames a second. Which moment it was is not
  known.
- The game shows every player each addon's share of processor time and its memory in the addon list, and can warn about
  a slow addon by name.

## Decisions of the author (2026-12-30)

- **Memory: moderately.** A simpler layout of the bundled database, a lighter index of the other players' records, and
  settings pages and statistics tabs built when first shown. The bundled database is not packed into compressed text in
  this spec.
- **The small costs of a player who is not fishing are fixed now**, without waiting for a measurement; the measurement
  in a pool zone and in a city becomes a check before and after.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The game is free at once after a login (Priority: P1)

A player logs in or reloads the interface. The addon does not repeat work it finished in an earlier session: the stored
records already checked against the bundled database are not checked again. What must still run in the background shares
one small part of each frame, so the player notices nothing.

**Why this priority**: It is the largest measured cost, every player with stored records pays it at every login, and it
grows with the store and with each release.

**Independent Test**: With the author's saved data, log in twice. The first login after the update may check everything
once; the second checks nothing, and a `/reload` with two quiet minutes brings a small part of today's 663 slow moments.

**Acceptance Scenarios**:

1. **Given** stored records that passed the check in an earlier session and did not change, **When** the player logs in
   with the same bundled database, **Then** none of them is checked again.
2. **Given** a new release whose bundled database knows more of some stored records, **When** the player logs in,
   **Then** only those records are checked, once.
3. **Given** the version of a stored record (its number or its proof) or its remembered result was changed outside the
   game, **When** the player logs in, **Then** that record is checked again and deleted when it fails, as today.
4. **Given** several background jobs are due in the same frame (a check, a merge, the catalog, the best places, the pool
   knowledge), **Then** together they take no more of the frame than one of them takes today.
5. **Given** a new chain for the own record must be prepared (the first run, a roll, a release that took the record in),
   **Then** the preparation is spread so that no frame is held longer than by any other background job (a roll that
   comes before the preparation ended completes it at once, as today: rare, and the kept record needs its proof).
6. **Given** the player logs out or reloads while a check runs, **Then** the records already checked stay checked.

---

### User Story 2 - Fishing without a hitch (Priority: P1)

A player fishes for an hour. Catches, key presses, the once-a-minute update of the own record and the first tooltip
after a catch never hold a frame long enough to be seen.

**Why this priority**: Fishing is what the addon is for; a hitch at the moment of a catch is the one a player would
feel.

**Independent Test**: Ten minutes of fishing with sharing on bring at most a third of today's moments over 10 ms, and
the catch numbers, the statistics and the record sent to other players are the same as before the change on the same
casts.

**Acceptance Scenarios**:

1. **Given** the own record's version moves on (about once a minute of fishing), **Then** the moment of the catch is not
   made longer by it.
2. **Given** the fishing key is pressed, **Then** it does exactly what it does today for the bags as they are at that
   press (a lure, a hat, a container to open, a cast), with less work per press.
3. **Given** a catch in a fishing pool, **Then** only the pool spots of that map are worked out again, and the maps and
   lists that are not shown are not redrawn.
4. **Given** a catch, **When** the player then points at an item, **Then** the tooltip shows at once; its catch lines
   may be those from before the catch for a moment.
5. **Given** the line is out, **Then** the cast bar moves as smoothly as today.

---

### User Story 3 - A player who is not fishing pays next to nothing (Priority: P2)

A player has the addon installed and spends the evening in a raid, a city or a battleground. The addon does no work for
events that are not about the player, places no minimap icon that did not move, and starts no timers for an indicator
that is hidden.

**Why this priority**: Most of the time most players are not fishing, and the addon list shows them what each addon
costs. The single costs are small, the changes are small and safe.

**Independent Test**: Standing still in a zone with pool spots costs no more than standing still in a zone without them;
in a city the addon reacts to no other unit's casts.

**Acceptance Scenarios**:

1. **Given** the pool map is on and the player stands still, **Then** no minimap icon is moved; **When** the player
   moves or turns, **Then** the icons follow as smoothly as today.
2. **Given** other players and creatures cast, change gear or go away from the keyboard, **Then** the addon does nothing
   for them.
3. **Given** fishing mode is off, **When** bags, loot or gear change, **Then** the indicator starts no timer and does no
   work beyond staying hidden.
4. **Given** a fight ends, **Then** the Extravaganza helper works out the contest's state once, and with the helper off
   it prepares no notice.
5. **Given** the game sends item data in a burst (a login, the auction house), **Then** the addon looks only at the
   items it waits for, and a window that is not shown does nothing.

---

### User Story 4 - Less memory (Priority: P2)

A player opens the game's addon list and sees a smaller number beside OneKeyFishing, and a login throws less away.

**Why this priority**: Memory is the cost every player pays all session, fishing or not; the moderate changes are worth
their risk, the deep one is left out by the author's decision.

**Independent Test**: On the author's saved data the memory after a login is at most 20.0 MB (2.6 MB below today's
22.6 MB), and every list of the addon shows the same numbers as before.

**Acceptance Scenarios**:

1. **Given** the bundled database in its simpler layout, **Then** every chance, count and place the addon shows from it
   is the same as before.
2. **Given** stored records of other players, **Then** the index over them keeps four values per place instead of eight
   and is not built in one go at the login.
3. **Given** a settings page or a tab of the statistics window the player has not opened, **Then** its content is not
   built; **When** it is first shown, **Then** it appears complete, as today.
4. **Given** fishing mode is entered with the compact view, **Then** of the statistics window only its frame, its tab
   bar, the row of buttons its size depends on and what the compact view shows are built, no tab's content.

---

### User Story 5 - The numbers can be read (Priority: P3)

The author, or a player who reports a problem, types `/okf debug` and reads what the addon's background work cost in
this session, without typing measurement commands.

**Why this priority**: It makes this spec's results checkable and later regressions visible; nothing else depends on it.

**Independent Test**: After a login and some fishing the report names the background jobs with their work and their
longest step, and the stored records checked at this login.

**Acceptance Scenarios**:

1. **Given** a session with background work, **Then** the report shows for each job how much it worked and its longest
   single step.
2. **Given** a login, **Then** the report shows how many stored records and chain steps were checked at it and how long
   one step took.
3. **Given** a session in which one game event kept the addon busy longer than any other, **Then** the report names
   that event and its time.
4. **Given** the report is sent to the author, **Then** it holds numbers and the names of jobs and game events only: no
   names of players or items beyond what the report already shows.

### Edge Cases

- The first login after the update: every stored record is checked once more; from the second login on, none.
- The store at its limit (20,000 places of other players): the login work stays spread and the index stays light.
- Sharing off: no session and no merge runs, and the own record is encoded only for an export the player asks for; the
  stored records are still checked once and keep their marks, so switching sharing back on checks nothing again;
  imported records still count.
- A slower computer, where one chain step takes longer: the background work is limited by time, not by a count of steps.
- A fight starts while background work runs: the work goes on within its part of the frame or waits; nothing it does
  touches a protected action.
- The bags change between two presses of the fishing key (a container was opened, an item moved): the next press acts on
  the bags as they are, never on a remembered slot that now holds another item.
- A container must not be opened over an open loot window: unchanged.
- The minimap rotates, is zoomed, or its size changes: the icons are placed again at once. The same when the spots or
  areas themselves change, or the map layer is switched off and on, while the player stands still.
- A pool catch that only confirms a spot the player already caught at twice: nothing a player sees changes, and nothing
  is redrawn for it.
- An update installed while the game runs (a new file is loaded only after a restart): the addon keeps working after a
  `/reload` as it does today.
- A player with an empty store, or a new character: nothing is checked, nothing is remembered, and the memory is the
  bundled database's.
- An error log that is full: a cast costs no more than with an empty one.

## Requirements *(mandatory)*

### Functional Requirements

**Nothing a player relies on changes**

- **FR-001**: Every feature MUST behave as in 1.12.0: the same actions on the same key presses, the same numbers in
  every list, the same notices and sounds at the same moments. The only differences allowed are when work is done and
  the new lines of the state report.
- **FR-002**: The record format of the exchange, the proofs of the own record and the checks of received records MUST
  stay the same, so a client with this change exchanges with a 1.12.0 client in both directions.
- **FR-003**: Saved data of 1.12.0 MUST load without loss. New saved data MUST be additions; without them (or with
  damaged ones) the addon MUST fall back to doing the work again.
- **FR-004**: No game action may move off a real key press, and the fishing key MUST decide what to do from the state of
  the bags at the press. Nothing remembered between presses may be used without confirming it still holds.
- **FR-005**: The addon MUST NOT force the game's memory collection.

**After a login**

- **FR-006**: A stored record of another player that passed the check against the bundled database MUST NOT be checked
  again at later logins while the record and what the bundled database knows of it are unchanged (L4).
- **FR-007**: The remembered result MUST be bound to the exact version of the stored record and of the bundled
  database's knowledge of it; a change of either, or a result that does not match, MUST lead to a new check with today's
  outcome (a record that fails is deleted).
- **FR-008**: A check cut short by a logout or a `/reload` MUST keep the results of the records it finished.
- **FR-009**: All background work of the addon (the checks and merges of the exchange, the import and the export, the
  index of other players' records, the catalog with the refresh a tooltip asks for, the best places, the pool knowledge,
  the preparation of the own chain, the search of a subzone) MUST share one limit of time per frame, so that jobs due
  together do not add up (X5).
- **FR-010**: The preparation of a new chain for the own record, with the proof of the record's current version at its
  end, MUST be spread under that limit (L3); only a roll that comes before it ended completes it at once, as today.
- **FR-011**: The index of other players' records MUST NOT be built in one go at the login; a list or tooltip that needs
  it early MUST still show complete numbers (L2).
- **FR-012**: Work for features that are switched off MUST NOT run at the login: the calendar for the Extravaganza
  helper when it is off (L7; asked for when the helper is switched on or its window is opened), the catch lines' index
  when item tooltips do not show them and no window asked for it (L5).

**While fishing**

- **FR-013**: The update of the own record's version MUST NOT compute a chain step in the moment of a catch once the
  links of its stretch are prepared (today: 32 steps on average and 63 at worst, about 0.33 ms each); a stretch MUST be
  prepared from the version before its first one, so entering it costs no walk either (F1).
- **FR-014**: One press of the fishing key MUST fetch a bag slot's full data only for a fished container (today: an
  object per occupied slot, six to eight walks a cast), and all that the game's events and the key's and the lure's
  changes ask of the indicator in one frame MUST end in one update; a switch of fishing mode or of a setting still shows
  at once (F2).
- **FR-015**: A pool catch MUST renew only the spots of its own map, MUST NOT redraw maps that are not shown, and MUST
  renew and redraw nothing when it only confirms a known spot the player already caught at twice, though the own record
  still counts the catch (F3); a map that lost an own point to the limit of own points is renewed with it.
- **FR-016**: After a catch, the lists and tooltips MUST renew only what belongs to the changed map (A3, F4); a tooltip
  MUST NOT wait for that work.
- **FR-017**: A catch MUST NOT rebuild the problem report when nothing it is built from changed (F4).
- **FR-018**: What repeats every frame or every second in fishing mode (the cast bar, the indicator, the compact view,
  the pool name under the mouse) MUST do no work whose result did not change (F5, F6, F7).

**Without fishing**

- **FR-019**: The addon MUST hear events about units only for the player's own character wherever it uses only those
  (A2).
- **FR-020**: The pool spots and the Extravaganza's areas on the minimap MUST be placed only when the player's position,
  the facing of a rotating minimap, the zoom, the minimap's size or the spots and areas to show changed (a catch,
  another map, the layer switched off and on), and MUST follow a moving player as smoothly as today (A1); where the game
  gives no position they are placed as today.
- **FR-021**: Outside fishing mode the indicator MUST start no timers and react to no bag, loot or gear change beyond
  staying hidden (A6).
- **FR-022**: A fight's end MUST cost the Extravaganza helper one working-out of the contest's state (a second one only
  when the calendar's correction for a contest new to the session was just read) and no new timer when one that is early
  enough already waits; with the helper off it MUST prepare no notice (A4).
- **FR-023**: Item, quest and spell data sent by the game MUST be dropped at once unless the addon waits for that item
  or a window that needs it is shown (A5).

**Memory**

- **FR-024**: The bundled database MUST be written in a layout that needs at least 14,000 fewer objects in memory (of
  the 16,011 two-number entries of the 1.12.0 database only 1,793 are different), by the tool that builds it; every
  number read from it MUST be the same as from the old layout (L1; the plan's research R5 says how).
- **FR-025**: The index of other players' records MUST NOT repeat per place what is the same for a whole record (L2).
- **FR-026**: The content of a settings page and of a statistics tab MUST be built when it is first shown; entering
  fishing mode with the compact view MUST build no tab's content, only the window's frame, its tab bar, the row of
  buttons its size depends on and the compact view (L6).
- **FR-027**: Lists the addon rebuilds often (a map's catch list, the catalog's items, the best places) MUST NOT make
  again what did not change, nor keep a second copy of numbers another list already holds.
- **FR-028**: What is kept only for the session (cached lists per filter, cached spots) MUST have a bound, so a long
  session does not grow without limit.

**The exchange**

- **FR-029**: An own record MUST be prepared for sending when a player first asks for it, not after every change (X1),
  except once at a session's first summary and while its last size was three quarters of the size limit or more, where
  it is prepared at once as today; a stored record of another player, which never changes, MUST be prepared for sending
  once (X3).
- **FR-030**: The merge of a received record MUST stay under the shared limit of FR-009 for all its parts, not only for
  its chain check (X2).

**The state report**

- **FR-031**: `/okf debug` MUST show, per background job, the work done in this session and its longest single step (a
  "chunk" in the report's words); the longest single game event the addon handled, by its name; the stored records and
  chain steps checked at this login; and the time one chain step takes.
- **FR-032**: These lines MUST hold numbers and the names of jobs and of game events only, and follow the report's rules
  (English, not localized).

### Key Entities

- **Checked mark**: the remembered result that a stored record of another player continues the bundled database's proof;
  it names the record's version and the bundled proof it was checked against, and is worthless for any other pair.
- **Frame limit**: the one small part of a frame all background jobs share.
- **Background job**: a piece of work the addon spreads over frames (a check, a merge, an import or export, an index, a
  ranking, the pool knowledge, the chain's preparation); it has a name in the state report.
- **Bundled database layout**: how the tool writes the bundled catch data; only this file and its readers change, the
  records players exchange do not.

## Success Criteria *(mandatory)*

### Measurable Outcomes

Measured with the commands of the research (section 7) in the author's client on the author's saved data, against the
numbers of 2026-12-30.

- **SC-001**: From the second login after the update on, no stored record is checked again while nothing changed (today:
  180 records and 8,016 chain steps at every login).
- **SC-002**: A `/reload` and two quiet minutes bring at most 150 moments in which the addon works more than 1 ms (today
  663) and at most 4 of more than 10 ms (today 8).
- **SC-003**: Ten minutes of fishing with sharing on bring at most 3 moments of more than 10 ms (today 9) and at most 8
  of more than 5 ms (today 16).
- **SC-004**: In a session of a login, two quiet minutes and ten minutes of fishing, the addon's worst moment is at most
  25 ms (today 45.65 ms).
- **SC-005**: The memory after a login, once the game has collected, is at most 20.0 MB (today 22.6 MB); right after a
  `/reload` it is at most 33 MB (today 35.6 MB).
- **SC-006**: Standing still for a minute in Stranglethorn Vale with the pool map on costs no more than standing still
  in a zone without pool spots (within 0.01 ms a frame), and in both no moment over 1 ms comes.
- **SC-007**: On the same saved data, every number of the catch lists, the catalog, the best places, the statistics and
  the contest map is the same before and after the change.
- **SC-008**: A client with the change and a 1.12.0 client exchange records in both directions, and the own record's
  proofs are the same character for character.
- **SC-009**: The fishing key does what it did before in every case of the fishing mode checklist (lure, hat, container,
  cast, a container left with loot, bags changed between presses).
- **SC-010**: The author reads the numbers of SC-001, the longest steps and the longest event from `/okf debug` without
  a typed command.

## Assumptions

- The targets are for the author's data (446 stored records, 3,234 places); a player with an empty store starts lower
  and gains mostly from the bundled database's layout and the small costs.
- The game's counters of slow moments run since the login and are not reset by a `/reload`, so each measurement is the
  difference of two readings.
- The origin of the 45.65 ms moment is not known. The state report of FR-031 names the longest step of a background
  job and the longest event; a moment in neither (a timer, a frame script, the game loading the saved data) is not named
  by it, and SC-004 is then judged by the game's own number alone, or without that moment when it lies outside the
  addon's reach.
- One chain step takes about 0.33 ms in the author's client. Making the hash itself faster is allowed where it is safe
  but not required: the requirements are met by not repeating work and by spreading it.
- A checked mark saved on the player's computer gives no new way to cheat: whoever can change it can change the stored
  record too, and every player who receives a record checks it for themselves.
- The measurement in a pool zone and in a city is taken before the change as well, as the baseline of SC-006.
- This spec is built before specs 042 and 043 (what fished containers hold): its baseline and targets are those of
  1.12.0, and 042 adds data to the bundled database, whose new layout its plan then starts from.
- New files of the addon need a game restart; the addon keeps working after a `/reload` when an update added one.
- Changes a player can notice are none beyond the report's lines, so the manual changes only where it describes
  `/okf debug`; the changelog gets one line.
- Out of scope, by the author's decision or for their risk: the bundled database as compressed text unpacked on demand
  (L1 step c); events registered only while fishing mode is on; the public channel's polls (A8); the camp bonus read
  outside fishing mode (A7); a memory of prices (F8); the unbounded zone buckets of the statistics, which are saved data
  of players and need their own decision. They stay in the research document.

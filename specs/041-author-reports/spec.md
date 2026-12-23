# Feature Specification: Reports for the Author

**Feature Branch**: `041-author-reports` (off `develop`)

**Created**: 2026-12-23

**Status**: Draft

**Input**: The roadmap item "Reports for the author" (`docs/ROADMAP.md`, both parts: problem reports through the catch
exchange, and a harvest report after a game patch), taken first of the open items on 2026-12-23. The author's
decisions come from the quiz of 2026-12-23 (below).

## What is known

- Players rarely write bug reports by hand, and the addon sends nothing outside the game (constitution Principle I).
  The only way data reaches the author is the catch exchange: every player's own catch record travels between players,
  and `npm run harvest` reads the records the author's own client received (and the saved files friends hand over)
  before a release.
- **Auction items that jam the house**: an auction request the server never answers jams the client's auction house
  until the character logs out and in. The scan remembers each item it got no answer for (the scan guard, per account,
  emptied when the addon runs as another version) and leaves it out from then on. The bundled list of items never to
  search (`GameData/AuctionUnanswered.lua`) is empty today: the author adds an item only on evidence, and there is none
  beyond the author's own client.
- **The error log**: the addon records every error of its own handlers and every action the game blocked for it (up to
  30 entries, the same context and message counted into one entry, only entries of the running addon version). Today
  a player sees it in `/okf debug` and has to copy it into a bug report by hand. An entry's message may hold values (a
  text, a name), and its stack may hold lines of other addons.
- **The own catch record** is split by game version (each cell under the game build it was caught in). A new field rides
  on the record's version step (`seq`), which moves only at a settled cast; spec 040 added the pool knowledge `k` that
  way. A client of an older version drops a field it does not know when it relays a record. A record is at most 32 KB
  encoded; the own record goes without `k` when only `k` takes it over.
- **After a game patch** the catch of a zone may change; the author resets a map (`npm run harvest -- --reset
  <mapID>`, counting only data of the newest game version there) by judgement today. The stored contributions already
  hold each cell per game version, so a change between versions can be measured.

## Decisions of the author (2026-12-23)

- One spec for three parts: the auction items that jam the house, the error log, and the harvest report after a game
  patch.
- The report is a new field of the own catch record (like `k` of spec 040), not a message of its own.
- No setting of its own: the report goes with the record while catch sharing is on, and not at all while it is off.
- The player sees what the record carries: one line in `/okf debug` and a paragraph in the manual.
- An error entry is reported cleaned: its version, context and count; its message with every quoted string that is not
  an identifier masked, cut to 160 bytes; at most 4 stack lines, only lines of the addon's own folder, as
  `Folder/File.lua:123`. Blocked actions are reported too.
- At most the 10 newest entries, at most 2 KB for the error part.
- The harvest prints every reported auction item with the number of distinct players who reported it and marks one
  reported by 3 players or more as a candidate; the author decides, the harvest writes nothing into
  `GameData/AuctionUnanswered.lua`.
- The harvest prints the reports of the two newest addon versions in its input; the older versions are one line with
  their counts.
- The reports are not kept in `seed/contributions.json` (a file of the public repository): the harvest reads them from
  the saved files of the run and prints them.
- The patch report runs in every harvest when the contributions hold more than one game version; its thresholds are set
  by the plan's research on the stored contributions.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The author learns which auction items jam the house (Priority: P1)

A player's scan meets an item the auction house never answers; the addon remembers it as today. With catch sharing on,
the player's record carries that item's ID from their next fishing cast on, and the record travels. Before the next
release the author runs the harvest and sees the item with the number of players who reported it; one reported by 3
players or more is marked, and the author adds it to the bundled list, so no player of the next release jams on it.

**Why this priority**: A jam costs a player a logout; it is the problem players cannot report in a useful way, and
today the author learns of such an item only by meeting it.

**Independent Test**: Give three test records reported items (one item in all three, one in a single record) and run
the harvest over them: the first item is printed with 3 players and marked, the second with 1 and not marked; the
bundled list is unchanged.

**Acceptance Scenarios**:

1. **Given** the scan guard holds items and sharing is on, **When** the player settles a fishing cast, **Then** the own
   record carries the guard's item IDs (at most 16, none of the bundled list) with the addon version.
2. **Given** the guard is empty (no unanswered item, or a new addon version emptied it), **When** a cast is settled,
   **Then** the record carries no auction items.
3. **Given** the author's saved files hold records with reported items, **When** the harvest runs, **Then** it prints
   each item once with the number of distinct contribution IDs that reported it, the largest first, and marks those of
   3 or more.
4. **Given** a reporting record is blocked or disputed in the harvest, **Then** its report is not counted.

---

### User Story 2 - The author sees the errors players hit (Priority: P1)

A handler of the addon fails, or the game blocks one of its actions, on a player's client. The entry goes into the error
log as today; with sharing on, the player's record carries a cleaned copy of the newest entries from the next cast on.
The author's harvest groups the reported entries of the newest addon versions by version and place, with how many
players hit each and how often, so a bug shows with its reach before anyone writes about it.

**Why this priority**: It turns the error log, which only the player sees, into evidence for the author; the cost is
small since the log exists already.

**Independent Test**: Give several test records error entries (the same error from two records, another from one) and
run the harvest: the first is printed once with 2 players and the summed count, under its version; entries of a third,
older version show only in the line of older versions.

**Acceptance Scenarios**:

1. **Given** the error log holds entries and sharing is on, **When** a cast is settled, **Then** the record carries the
   10 newest entries at most, cleaned (FR-007), at most 2 KB for them all; older entries are left out first.
2. **Given** an entry's message holds a quoted text that is not an identifier (a name, a chat line), **Then** the
   reported message shows `?` in its place; an identifier in quotes (a field or function name) stays.
3. **Given** an entry's stack holds lines of other addons or of the game, **Then** only the lines of the addon's own
   folder are reported, at most 4, as folder, file and line.
4. **Given** an entry whose failing code is another addon's (code of another addon that failed in a handler it gave
   the addon), **Then** the entry is not reported; **Given** a blocked action the game named this addon for, **Then**
   it is reported even when its stack shows only the event's delivery.
5. **Given** the author's saved files hold records with error entries, **When** the harvest runs, **Then** it prints the
   entries of the two newest addon versions grouped by version, then by context, message and top stack line, with the
   distinct players and the summed count, and one line for the older versions with their numbers of entries and
   players.

---

### User Story 3 - The player knows what their record carries (Priority: P2)

A player reads in the manual that, with catch sharing on, their record also carries the addon's error entries and the
auction items the house did not answer, cleaned of anything personal. `/okf debug` shows one line with what the record
carries now. With sharing off nothing is sent at all.

**Why this priority**: The report is sent without a switch of its own, so the player must be able to see what it holds.

**Independent Test**: With error entries and a guard item, settle a cast and run `/okf debug`: the line names the
numbers of entries and items in the record; switch sharing off: nothing is sent, and the line says so.

**Acceptance Scenarios**:

1. **Given** sharing is on and the record carries a report, **When** the player runs `/okf debug`, **Then** one line
   gives the number of error entries and auction items in the own record.
2. **Given** sharing is off, **Then** the record goes to nobody (as today), and the debug line says the report is not
   sent.
3. **Given** the manual, **Then** it says what the report holds, what it never holds (names, chat, other addons' code,
   positions beyond the catch data) and that switching sharing off stops it.

---

### User Story 4 - The harvest shows the maps a game patch changed (Priority: P3)

After a game patch the author runs the harvest. Next to its other reports it lists the maps where the newest game
version's catch differs notably from the earlier versions', or holds items the earlier versions never had, each with
the suggestion `--reset <mapID>`. A map already reset to the newest version is not listed.

**Why this priority**: It replaces a manual judgement the author makes rarely; it needs no change in the game.

**Independent Test**: Give the stored contributions a map with a strong change of item shares between two game
versions, a map with a new item in the newer version, and a map without change: the first two are listed with the
suggestion, the third is not; after `--reset` of the first, the next run does not list it.

**Acceptance Scenarios**:

1. **Given** the contributions hold one game version only, **Then** the patch report prints nothing.
2. **Given** a map whose item shares in the newest version differ from the earlier versions' by at least the plan's
   threshold, with enough catches on both sides, **Then** the map is listed with the size of the change, the catches on
   both sides and the suggestion.
3. **Given** a map where the newest version holds an item none of the earlier versions had there, with enough catches,
   **Then** the map is listed with that item.
4. **Given** a map reset to the newest version, **Then** it is not listed.

### Edge Cases

- **An older client relays the record**: it drops the report and relays the rest; a copy that reached the author only
  through such clients has no report. Accepted: the reports grow with the share of current clients.
- **The report changes only at a settled cast**: an item that jams the house just before a logout reaches the record
  at the player's next settled cast, as `k` does.
- **A peer holds an older copy of the same version step**: the report of that step stays as it was there until the
  next step (the limit of every field of the record).
- **The record would be over 32 KB**: the report is dropped first, then the pool knowledge `k`, so the catches always
  go.
- **A broken or oversized report in a received record**: it never refuses the record; the receiver keeps what fits the
  rules (FR-011) and drops the rest, so a later version's wider report never costs a record.
- **The export string of spec 027** carries the own record as sent, so it carries the report too; an imported record
  reaches the author's harvest like a relayed one.
- **Sharing switched off**: nothing is sent, as today; an export made then carries the own record without its report
  (the export works with sharing off, spec 027); the record in the saved files keeps its report until the next cast
  rewrites it.
- **A forged report**: a record can claim any item; the threshold of 3 distinct contributions and the author's decision
  keep one forged record from adding an item to the bundled list, as the rule of 3 players does for the catalog.
- **The same player on several accounts files or epochs**: a contribution ID counts once per item or error, whatever
  number of epochs or saved files carry it.
- **An addon version of the input the harvest cannot order** (not `x.y.z`): it counts among the older versions.
- **The patch report on a map with few catches in the newest version**: under the thresholds it is not listed.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The own catch record MUST carry a report field holding the addon version, the auction items of the scan
  guard and the cleaned error entries, with a format version so a later client can widen it.
- **FR-002**: The report MUST be written into the live own record when a fishing cast is settled and its content changed
  since the last write to that record; nothing else moves the record's version step for it.
- **FR-003**: The report MUST go only where the record goes, and only while catch sharing is on: with sharing off
  nothing of it is sent, and the export string of spec 027 (which works with sharing off) carries the own record
  without it.
- **FR-004**: The auction part MUST hold the item IDs of the scan guard of the running version, at most 16, without the
  items of the bundled list of items never to search.
- **FR-005**: The error part MUST hold at most the 10 newest entries of the error log and at most 2 KB in all; when it
  is over, the oldest entries go first.
- **FR-006**: An error entry MUST be reported only when it is the addon's own: the first stack line in any addon's
  folder is in the addon's own folder (exactly that folder, not one whose name begins with it), or the game named this
  addon for a blocked action (research R3).
- **FR-007**: A reported error entry MUST carry only its context, its count, its message cleaned and its stack lines
  cleaned: in the message, every quoted string that is not an identifier and every file path outside the addon's own
  folder replaced by `?`, the result cut to 160 bytes; at most 4 stack lines, only of the addon's own folder, each as
  folder, file and line. Blocked actions MUST be reported by the same rule.
- **FR-008**: The report MUST hold no character, realm or player name, no chat text, no position beyond what the catch
  cells hold, no time of day and no other addon's code or path.
- **FR-009**: When the encoded own record would be over the record limit, the report MUST be dropped before the pool
  knowledge, and the catches MUST still go.
- **FR-010**: `/okf debug` MUST show one line with the numbers of error entries and auction items the own record
  carries, and whether the report is sent (sharing on) or not.
- **FR-011**: A received record's report MUST never refuse the record: its parts that break this version's rules
  (shape, counts, sizes, IDs) are dropped, and what fits is kept and relayed.
- **FR-012**: The harvest MUST read the reports of the records in its input (the saved files of the run), not of the
  stored contributions, and MUST NOT write them into any file of the repository.
- **FR-013**: The harvest MUST print the reported auction items of the two newest addon versions in its input, each
  once with the number of distinct contribution IDs that reported it, the largest first, and mark those of 3 or more as
  candidates for the bundled list; it MUST NOT change that list.
- **FR-014**: The harvest MUST print the reported error entries of the two newest addon versions, grouped by version and
  then by context, message and top stack line, with the number of distinct contribution IDs and the summed count, and
  one line for all older versions with their numbers of entries and contributions.
- **FR-015**: The harvest MUST leave out the reports of blocked and disputed contributions.
- **FR-016**: The harvest MUST print a patch report when the stored contributions hold more than one game version: per
  map not reset to the newest version, the item shares of the newest version against those of the earlier versions
  together; a map is listed when the difference passes the plan's threshold with enough catches on both sides, or when
  the newest version holds an item the earlier versions never had there with enough catches; each listed map with its
  change, its catches on both sides, its new items and the suggestion `--reset <mapID>`.
- **FR-017**: The manual MUST describe the report: what it holds, what it never holds, and that switching catch sharing
  off stops it.

### Key Entities

- **Report**: a part of the own catch record: a format version, the addon version, the auction item IDs, the cleaned
  error entries.
- **Cleaned error entry**: the context, the count, the cleaned message and up to 4 cleaned stack lines of one error
  log entry.
- **Patch finding**: a map of the harvest's patch report: its share change between the newest game version and the
  earlier ones, the catches on both sides and the new items.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: An auction item reported by 3 players or more shows as a candidate in the author's next harvest after
  their records reached the author's client, without any player writing a report.
- **SC-002**: An addon error that several players hit shows in the harvest once, with the number of players and the
  count, within the two newest addon versions.
- **SC-003**: No reported field holds a player name, a chat text, another addon's path or code: checked over every test
  record built from error entries that contain them.
- **SC-004**: The report adds at most 2.5 KB to a record, and a record that fits the limit without the report still
  goes with its catches in every case.
- **SC-005**: With catch sharing off, nothing of the report leaves the client.
- **SC-006**: After a game patch, the harvest lists every map whose catch changed past the threshold, and a map with no
  change is not listed (checked on test contributions).
- **SC-007**: No new setting and no new translated text: the player's only new surfaces are the debug line and the
  manual's paragraph.

## Assumptions

- The report rides on the record like `k` of spec 040: a new field, no new message, no change of the exchange's limits,
  timings or protocol version; no saved field is renamed or reshaped, so no migration.
- The error log keeps its own rules (30 entries, the running version only); the report reads it and changes nothing
  in it. The scan guard likewise.
- A contribution ID stands for one player, as in the catalog's rule of 3 players.
- Cleaning by masking quoted strings and paths is enough to keep personal data out; the plan's research lists the
  message forms the addon's errors and blocked actions take and checks the rule against them.
- The patch report's thresholds come from the plan's research on the stored contributions (the outlier report's
  numbers are a starting point).
- Out of scope: a switch of its own, any send outside the game, reports from other addons, automatic changes of the
  bundled list, the day and night fish item of the roadmap.
- The in-game checks (the report in the own record after a cast, the debug line, sharing off) are handed to the author
  with a checklist; the rest is tested outside the game.

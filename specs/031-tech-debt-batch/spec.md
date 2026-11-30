# Feature Specification: Tech Debt Batch for 1.8.1

**Feature Branch**: `031-tech-debt-batch`

**Created**: 2026-11-29

**Status**: Draft

**Input**: User description (agreed with the author in Ukrainian, 2026-11-29): "Take from the roadmap and the tech
debt what closes quickly and without regressions into one spec." The agreed scope: eleven low items of
`docs/tech-debt.md` that need no check in the game, each closed with a test, for patch 1.8.1.

## Context

`docs/tech-debt.md` lists the low items left by the reviews of specs 019, 026, 028 and 029. Eleven of them can be
fixed and proven without the game: six a player can see (the statistics window and the "Auction prices" settings
page), one seen only on a client without the game's window template (the statistics window's fallback background) and
four only the author sees (the error log, the tests, the harvest tool, small repetitions). The other open
items stay: they need the game first (the Escape key on the addon's menu, the next-rank line's height, the Luremaster
rank without the talent tree, the channel's number as a secret value), are kept on purpose (the chat edit box after
a number swap, General behind a free lower number, a channel not seen as new), are guarded by a test already (a
hostile zone without levels), or would touch a hot path for no gain (the repeated Auctionator price lookups).

A quick press after a container was caught casts instead of opening the container; it was checked in game on
2026-11-29 and kept on purpose (the container opens at the next stop of the channel, with the same number of
presses; `docs/architecture/fishing-mode.md`). It is not part of this spec.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The statistics window uses its room (Priority: P1)

A player opens the statistics window. Rows that have nothing to show (the camp bonus rows without a cast under a
camp bonus, the Luremaster rows without a talent proc) are hidden today but keep their place, so "Top catches" lists
only 6 items for every player. After the fix the shown rows close up, and the room they free goes back to "Top
catches", which lists up to 8 items again. The empty strip under the bottom buttons that a translation could leave
when the "Scan auction prices" button is hidden (prices from Auctionator) is gone, and the window drawn without the
game's frame template has a background like the copy window's.

**Why this priority**: every player sees the statistics window; two lost lines of the most read list are the most
visible item of the batch.

**Independent Test**: the automated tests build the window with and without the hidden rows and check the rows'
places, the number of "Top catches" lines, the bottom row with the scan button shown and hidden, and the fallback
window's background.

**Acceptance Scenarios**:

1. **Given** a character with no camp bonus cast and no Luremaster proc, **When** the statistics window is shown,
   **Then** no row of the table leaves a gap, and "Top catches" shows up to 8 items.
2. **Given** a character with camp bonus casts and Luremaster procs, **When** the window is shown, **Then** all
   rows are shown in their usual order, "Top catches" shows as many items as fit (at least 6), and nothing overlaps
   the "Zones" list or the buttons.
3. **Given** the window is open, **When** the first camp bonus cast or the first Luremaster proc is counted (or the
   statistics are reset), **Then** the rows and "Top catches" are laid out again at the next refresh.
4. **Given** a translation in which the "Scan auction prices" button wraps to a row of its own, **When** the button
   is hidden because the prices come from Auctionator, **Then** the bottom buttons take one row and no empty strip
   stays under them; **When** it is shown again, **Then** it gets its row back.
5. **Given** the game's frame template is missing, **When** the statistics window is created, **Then** it has the
   same background and border as the copy window's fallback.

---

### User Story 2 - The "Auction prices" page tells the truth while it is open (Priority: P2)

A player keeps the "Auction prices" settings page open while fishing, or opens it right after a login. Its counts of
the catches by price source follow new catches and a statistics reset at once, and do not stay too high while the
game is still loading item data after the login. The switch reads "Use auction prices for catch value", since it also
switches Auctionator's prices off, and an Auctionator too old for the addon is named as such instead of "not
installed".

**Why this priority**: a page that shows stale numbers or a wrong reason makes the player doubt the prices; it is
seen less often than the statistics window.

**Independent Test**: the automated tests show the page, count a catch, reset the statistics, deliver an item's data,
and replace Auctionator's API with one that lacks its update notice, checking the counts and the texts each time.

**Acceptance Scenarios**:

1. **Given** the page is shown, **When** a catch is counted or the statistics are reset, **Then** the counts change
   within a second, without hiding and showing the page.
2. **Given** the page is shown right after a login and a caught item's data has not loaded yet, **When** the game
   delivers that item's data, **Then** the counts are drawn again and that item is counted by its real price source.
3. **Given** any language, **When** the page is shown, **Then** the switch reads "Use auction prices for catch value"
   (in that language) and keeps the saved setting it had.
4. **Given** Auctionator is loaded but its API lacks the update notice (or has no `API.v1` at all), **When** the page
   is shown, **Then** the note reads "This version of Auctionator is not supported." (in the addon's language), not
   "Auctionator is not installed."; **Given** Auctionator is not loaded, **Then** the note still reads "Auctionator is
   not installed."

---

### User Story 3 - The author's tools and tests hold up (Priority: P3)

The author reads `/okf debug`, runs the tests and the harvest. A blocked action recorded while the addon's files load
keeps the newest stack once the saved log is attached, like one recorded later. A failing assertion in a faction test
no longer leaves the game data changed for the rest of its file. The harvest's outlier report also reads the
Luremaster part of a cell. The last scan's date and the rule "no scan while Auctionator is in use" are each written
once.

**Why this priority**: none of it changes what a player sees; it keeps the debug report, the tests and the bundled
data honest.

**Independent Test**: the automated tests record a blocked action before the saved log is attached and check the
stack; make a faction test fail on purpose and check that the next test starts clean; run the harvest's outlier report
on a cell with an odd item only in its Luremaster part; and check that every place that formats the scan date or
decides about the scan button asks the one helper.

**Acceptance Scenarios**:

1. **Given** the saved log holds a blocked action of the current version, **When** the same blocked action is
   recorded again before the saved variables load and the log is attached, **Then** the entry keeps the newer stack
   and state line and adds the count; **Given** the same for a Lua error (not a blocked action), **Then** the entry
   keeps its first stack, as today.
2. **Given** a faction test whose assertion fails, **When** the next test of the same file runs, **Then** the zone
   factions, the zone levels, the test maps and the player's faction are as before the failing test.
3. **Given** a contribution whose Luremaster part holds an item no other player reports there, or far more extra
   pieces per catch than the others', **When** the harvest runs, **Then** its outlier report prints a line for it, as
   for the same case in the catch part.
4. **Given** the statistics window and the settings page, **When** both show the last scan's date, **Then** they show
   it in the same format; **Given** Auctionator's prices are in use, **Then** the scan entry, the scan button and the
   minimap menu agree that no scan is offered, by one rule.

---

### Edge Cases

- A long translation: the table's labels and the "Top catches" lines are one line each (cut, with the full text in
  the tooltip), so every row is 18 px in every language and the layout cannot run out of room; only the bottom button
  row depends on the language (FR-004).
- The window is created before the statistics are known (the first open after a login): the layout follows the first
  refresh.
- An item whose data never arrives: the counts stay as they are today for that item; the page does not redraw in a
  loop.
- `GET_ITEM_INFO_RECEIVED` for an item that is not a catch: the page does not redraw.
- The page is hidden: it does not redraw on catches or item data; it catches up when shown, as today.
- Auctionator is loaded (its global table exists) but has no `API.v1`, or an `API.v1` without the price lookup or the
  update notice: the note says the version is not supported; with no Auctionator table it says "not installed".
  Nothing changes in how prices are chosen (`Prices.HasAuctionator` keeps its answer).
- A blocked action recorded before the saved variables load whose saved entry is of an older addon version: the old
  entry is dropped as today, and the new one is kept with its own stack.

## Requirements *(mandatory)*

### Functional Requirements

**Statistics window**

- **FR-001**: The statistics table MUST lay out only its shown rows, with no gap where a hidden row would be; the
  camp bonus rows and the Luremaster rows keep their rules for when they show (spec 020, spec 028).
- **FR-002**: The room the hidden rows free MUST go to "Top catches", which shows up to 8 items (6 at least), and the
  "Zones" list and the buttons MUST stay clear of it; the shown rows never change the window's size (only the bottom
  button row may, FR-004).
- **FR-003**: The layout MUST follow a change of the shown rows while the window is open (the first bonus cast or
  proc, a statistics reset) at the next full refresh.
- **FR-004**: The bottom button row MUST be laid out again whenever the "Scan auction prices" button is shown or
  hidden, so a hidden button leaves no row of its own and a shown one gets it back.
- **FR-005**: The statistics window's fallback without the game's frame template MUST have the same background and
  border as the copy window's fallback, through one shared helper.

**"Auction prices" page**

- **FR-006**: While the page is shown, its counts MUST follow a change of the statistics (a catch, a reset) within one
  second, without being hidden and shown again.
- **FR-007**: While the page is shown, it MUST be drawn again when the game delivers the data of an item among the
  character's catches; data of other items MUST NOT redraw it.
- **FR-008**: The switch for auction prices MUST read "Use auction prices for catch value" in English and in its nine
  translations; its saved setting MUST stay the same key with the same value.
- **FR-009**: When Auctionator is loaded (its global table exists) but its API is not the one the addon supports (no
  `API.v1`, or one without the price lookup or the update notice), the page MUST read "This
  version of Auctionator is not supported." (with its nine translations); "Auctionator is not installed." stays for
  an Auctionator that is not loaded. How prices are chosen MUST NOT change.

**Code and tests**

- **FR-010**: When the saved error log is attached, a blocked-action entry recorded before (contexts
  `ADDON_ACTION_FORBIDDEN`, `ADDON_ACTION_BLOCKED`, `INTERFACE_ACTION_BLOCKED`) MUST take the newer stack and state
  line into the saved entry of the same version; every other entry keeps the first stack, as today.
- **FR-011**: The faction tests of the best places (both files) MUST put the game data and the player's faction back
  after each test, also when an assertion of that test fails, through one helper of the test support.
- **FR-012**: The harvest's outlier report MUST read the Luremaster part of each contribution: its items count as
  items the player reported at the place, and its extra pieces per catch go into the pieces check.
- **FR-013**: The last scan's date MUST be formatted by one helper wherever it is shown, and "no scan while
  Auctionator's prices are in use" MUST be decided by one rule that the scan entry, the scan button and the minimap
  menu all ask.

**Documentation**

- **FR-014**: The fixed items MUST leave `docs/tech-debt.md`; `CHANGELOG.md` under `[Unreleased]` MUST name the
  changes a player sees (FR-001 to FR-004, FR-006 to FR-009; the fallback background of FR-005 is not seen in WoW
  Forever, whose client has the window template), and the player manual `OneKeyFishing/README.md` MUST use the new
  switch label.

### Key Entities

- **Statistics row**: a line of the statistics table; some rows show only when the total has a camp bonus cast or a
  Luremaster proc. Its place now follows the shown rows.
- **Auction prices page counts**: the character's catches by the source of their price (Auctionator, own scan, vendor,
  none, missing), drawn on the "Auction prices" settings page.
- **Error log entry**: one line of `/okf debug`'s error log (context, message, stack, count, version); a blocked action
  is an entry of one of three contexts.
- **Luremaster part of a cell**: the extra pieces the talent brought at a place, per rank, kept apart from the catches
  (spec 028).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A player without camp bonus casts and Luremaster procs sees 8 items under "Top catches" (was 6) in the
  English client, and no gap in the statistics table.
- **SC-002**: With a scan button too wide for the bottom row (as a long translation makes it), the statistics window
  shows no empty strip under the buttons and no overlap, with the scan button shown and hidden; the author looks at the
  window in game in the languages at hand before the release.
- **SC-003**: The "Auction prices" page's counts match the statistics within one second of a catch or a reset while it
  is open, and match them after a login once the item data has arrived.
- **SC-004**: Every new or changed text exists in all ten languages (the check of the translations passes).
- **SC-005**: Each of the eleven items has a test that fails without its fix and passes with it; the whole test suite
  and the project check pass.
- **SC-006**: `docs/tech-debt.md` no longer lists the eleven fixed items, and lists every item this spec leaves out.

## Assumptions

- No item needs the game for its fix or its proof: the layout, the redraws, the texts, the error log, the tests and
  the harvest are all covered by the automated tests; the author looks at the statistics window and the page once in
  game before the release, as with every release (no `VERIFY` marker). Revised by the review of 2026-11-29: two
  behaviours it added rest on game facts, V84 (the window's place after a drag) and V85 (a settings page in a closed
  panel), in [verification.md](verification.md) and the checklist `docs/checklists/tech-debt-batch.md`.
- The window's size stays 580 x 736 (plus the wrap row of a long translation): the freed room goes into "Top catches",
  not into a smaller window.
- `GET_ITEM_INFO_RECEIVED` is the event the statistics window already uses for a caught item's data; the page uses the
  same.
- "Auctionator is loaded" means its global table `Auctionator` exists, read at runtime as `Prices.HasAuctionator`
  reads its API today; the addon keeps no data of Auctionator.
- The new label replaces the old English key; the old key and its translations leave the locale files.
- The release is patch 1.8.1 from `develop`, after this branch is merged.

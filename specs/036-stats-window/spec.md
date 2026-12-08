# Feature Specification: Best Catches and the Compact Statistics Window

**Feature Branch**: `036-stats-window` (off `develop`)

**Created**: 2026-12-07

**Status**: Draft

**Input**: Two ROADMAP items taken into one spec, both the author's requests of 2026-12-02: "Best catches instead of
Top catches" and "The statistics window" (a compact view and lists that take the window's room). The statistics tab's
list shows the items caught most often, which nobody cares about; the author wants the best things pulled out of the
water. And a small window to keep open while fishing, with the session's essentials. The plan with the agreed
decisions B1 to B11 (2026-12-02) and W1 to W13 (quiz of 2026-12-07), what was ruled out and the in-game checks:
[best-catches-plan.md](../../docs/research/best-catches-plan.md). A window the player can resize and the other tabs
are out of scope.

## What is known

- The statistics tab shows a table (session, current zone, all time), under it "Top catches (all time)": the
  all-time items sorted by count, each line with the icon, the name, the count and the value, 5 to 8 lines depending
  on how many rows of the table are hidden (the camp bonus and Luremaster rows); under that the top 5 zones, then the
  bottom buttons. With every optional row hidden an empty band stays above the buttons.
- Since spec 035 every bucket (session, zone, all time) keeps the value each item had when it was caught, per item;
  the session bucket starts empty at each login (not at a `/reload`) and with "Reset session".
- The catalog knows each item's chance at its best place from every player's records and says "Little data" when that
  place has too few catches; its index is built in steps some seconds after the login.
- The window opens centered, has four tabs (the last open one is remembered), is closed by Escape like the game's
  windows, never opens by itself, and forgets a dragged place at a `/reload` or a login. The indicator shows the
  session's fishing time.
- Fishing mode is entered and left on a key press (also left by a fight, a death, a logout) and is resumed after a
  `/reload`.

## Decisions of the author (2026-12-02 and 2026-12-07)

- Best catches (B1 to B11): the list is "Best catches" in the same place; three orders, chosen by the player:
  Quality (the default), Price per piece, Rarity; two buckets: All time (the default) and Session; no junk; both
  choices remembered for the account; the right column follows the order; under Rarity, items without a reliable
  chance go last.
- The compact window (W1 to W13): a fold button next to the close button on every tab; folded, the window shows the
  session in one row of numbers (Time fishing, Catches, Value, Gold per hour) and a row of the session's items as
  icons with the count on them, in the Best catches order, scrolling sideways; about 420 px wide; one place for both
  views, saved; the folded state saved; Escape closes the full window only; fishing mode opens it folded and closes
  it when it opened it, behind a switch that is on by default.
- The Best catches list takes every line the free height holds; Zones keeps its 5 lines above the buttons.

## Clarifications

### Session 2026-12-07

- Q: The window is folded and the player opens a named tab (the minimap menu's Statistics, Catalog or Best places,
  `/okf best`, `/okf catalog <item>`, the settings' "Open statistics", an item of "What can be caught here" to the
  catalog): what happens? → A: The window unfolds on that tab; for fishing mode this counts as the player's unfold
  (the window stays when fishing mode ends). `/okf stats` and a click on the minimap button keep opening the window
  in the state it was left in.
- Q: The window was left unfolded and closed; fishing mode opened it folded and then closed it. In what state does
  the player's next `/okf stats` or minimap click open it? → A: Unfolded, as the player left it: fishing mode's fold
  is not saved; only the player's own fold or unfold (the arrow, a named tab) changes the remembered state.
- Q: What is at the top of the compact view, above the numbers? → A: A title bar in the full window's style with the
  title "Session"; the fold button and the close button sit in it, the window is dragged by it.
- Q: Under Rarity, how are the items without a reliable chance ordered among themselves? → A: Like the reliable
  ones, the lower (unreliable) chance first; the items not in the catalog after them; ties by name, then ID.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The list shows the best things I caught (Priority: P1)

A player opens the statistics and wants to see the best things they pulled out of the water: the highest quality
first, or the most expensive per piece, or the rarest for everybody. Grey junk never takes a line.

**Why this priority**: it is the request that started the feature; the list today answers a question nobody asks.

**Independent Test**: on a character with a long catch history, open the statistics tab and switch the three orders
and the two buckets; the top lines follow each rule, and no junk shows.

**Acceptance Scenarios**:

1. **Given** a history with a rare (blue) item caught once and a common fish caught 600 times, **When** the list is
   in the Quality order, **Then** the rare item stands above the common fish, and among items of one quality the one
   worth more per piece stands higher.
2. **Given** an item worth 5 gold a piece caught once and a fish worth 2 copper caught 1000 times, **When** the list is
   in the Price order, **Then** the 5 gold item stands first and its line shows 5 gold (the price per piece), not the
   fish's larger sum.
3. **Given** an item with a catalog chance of 0.1 % and one of 40 %, **When** the list is in the Rarity order, **Then**
   the 0.1 % item stands first and its line shows its chance as the catalog writes it; an item whose chance rests on
   little data stands after every item with a reliable chance.
4. **Given** the catalog's index is still being built after a login, **When** the list is in the Rarity order,
   **Then** one grey line says so instead of the rows, and the list appears by itself once the index is ready.
5. **Given** junk among the catches, **When** the list shows in any order and bucket, **Then** no junk item is in it;
   quest items and containers are.
6. **Given** the player chose Price and Session, **When** they `/reload`, log in again or switch to another character
   of the account, **Then** the list is still in Price and Session.

---

### User Story 2 - The list uses the window's room (Priority: P1)

The list takes every line the window has free between the table and the zones, so no band stays empty and more of the
best catches are seen.

**Why this priority**: the list's height changes with this feature anyway; doing it with the list avoids building it
twice.

**Independent Test**: on characters with and without the camp bonus and Luremaster rows, open the statistics tab and
count the lines: the list ends one line gap above Zones, Zones keeps 5 lines above the bottom buttons.

**Acceptance Scenarios**:

1. **Given** every optional row of the table is shown, **When** the tab opens, **Then** the list shows as many lines as
   fit between the table and Zones, at least as many as today (5).
2. **Given** all four optional rows are hidden, **When** the tab opens, **Then** the room they free goes to the list,
   and no empty band stays above the bottom buttons.
3. **Given** the Scan button wraps to a row of its own (a long translation), **When** the tab opens, **Then** the list
   still ends above Zones and nothing overlaps.
4. **Given** fewer items than lines, **When** the tab opens, **Then** the remaining lines stay empty and Zones stays in
   its place.

---

### User Story 3 - A small window with my session while I fish (Priority: P1)

A player folds the statistics window with one click into a small horizontal window: the session's fishing time,
catches, value and gold per hour in one row, and under it the icons of what was caught this session, with the count on
each. They keep it open while fishing.

**Why this priority**: it is the author's own request for a window to keep open while fishing; it is the second half
of the spec.

**Independent Test**: open the statistics, press the fold button, fish a few casts: the numbers and the icons follow
each catch; press the button again: the full window comes back on the tab that was open.

**Acceptance Scenarios**:

1. **Given** the full window is open on any tab, **When** the player presses the fold button next to the close button,
   **Then** the window becomes the compact view in place (its top left corner does not move): a title bar "Session"
   with the fold and close buttons, the four numbers of the session and the row of item icons; no tabs and no bottom
   buttons.
2. **Given** the compact view, **When** the player presses the button again, **Then** the full window comes back with
   the tab that was open before.
3. **Given** the compact view, **When** a catch comes in, **Then** the numbers and the icons follow it (a new item gets
   its icon in its place of the order, a known one a higher count).
4. **Given** more items than the row shows (10 or 11), **When** the player turns the mouse wheel over the row or
   clicks an arrow at its end, **Then** the row moves by one icon; an arrow shows only while there is more on its side.
5. **Given** the compact view, **When** the player points at an icon, **Then** the item's tooltip shows with the
   session's count and recorded value; Shift-click puts the item's link into the chat line.
6. **Given** nothing caught yet this session (or only junk), **When** the compact view shows, **Then** one grey line
   says so where the icons would be.
7. **Given** the player dragged the window and folded it, **When** they `/reload`, log in again or play another
   character of the account, **Then** the window opens folded (when opened) at the dragged place.
8. **Given** the compact view is open, **When** the player presses Escape, **Then** it stays open; the full window
   closes with Escape as today.

---

### User Story 4 - The compact window comes and goes with fishing mode (Priority: P2)

A player who enters fishing mode sees the compact window open by itself, and it goes away when they stop fishing,
unless they opened or unfolded it themselves.

**Why this priority**: it makes the compact window part of fishing without a click; the window is useful without it.

**Independent Test**: with the window closed, enter fishing mode: the compact view opens; leave it: the window
closes. Open the window by hand first, or unfold it while fishing: leaving fishing mode leaves it open. Turn the switch
off: nothing opens.

**Acceptance Scenarios**:

1. **Given** the switch is on and the window is closed, **When** fishing mode starts, **Then** the window opens folded
   (whatever state it was left in), and the state the player left is still the one remembered.
2. **Given** the window was already open (full or folded) when fishing mode started, **When** fishing mode ends,
   **Then** the window stays as it is.
3. **Given** fishing mode opened the window, **When** fishing mode ends (a key press, a fight, a death, a logout),
   **Then** the window closes, unless the player unfolded it since.
4. **Given** the player closed the compact window while fishing, **When** fishing mode ends, **Then** nothing changes;
   it opens again at the next start of fishing mode.
5. **Given** fishing mode is resumed after a `/reload`, **When** the interface comes back, **Then** this counts as a
   start of fishing mode.
6. **Given** the switch is off, **When** fishing mode starts or ends, **Then** the window is never opened or closed by
   it.

---

### Edge Cases

- An item whose quality the client does not know yet: shown, last in the Quality order (in the full list and the
  icon row), in its place once the quality is known; if it then turns out to be junk, it leaves the list and the row.
- An item caught only as a Luremaster extra counts like any other piece (the counts and values the table uses).
- A catch still open in the receipt (spec 035): its price per piece is what is recorded now and may change once, when
  the catch takes its fresh price; the list follows.
- Ties: the same quality and price, or the same chance: by name, then by item ID.
- The Session bucket right after a login, or after "Reset session": the full list shows one grey line instead of the
  rows; the icon row likewise.
- Under Rarity while the catalog's index is building, the icon row shows the items in the Quality order (the full list
  shows its grey line).
- An item not in the catalog's index (no place known): under Rarity it goes last, after the little-data items.
- An item the catalog tags with a camp bonus (spec 020): under Rarity its chance is the one the catalog's line shows,
  the chance among the catches made with the bonus.
- Unfolding near the bottom of the screen: the full window stays on the screen (moved up as needed); a saved place off
  the screen after a resolution change is brought back onto it.
- A long translation of the four labels: the compact window widens so that none is cut.
- The window opened with `/okf stats` or a click on the minimap button opens in the state it was left in (folded or
  full); a way that names a tab unfolds it on that tab (FR-020a).
- Fishing mode ended by a fight (it ends when the fight is over) closes a window fishing mode opened at that moment;
  the fold button, the arrows and the close button work in a fight.
- The player folds and unfolds again while fishing: once unfolded, the window is the player's and stays when fishing
  mode ends.
- More than one start of fishing mode without an end in between (a resume after a `/reload`) never opens two windows.

## Requirements *(mandatory)*

### Functional Requirements

**Best catches**

- **FR-001**: The statistics tab MUST show "Best catches" where "Top catches (all time)" is today, with the order and
  the bucket the player chose; its title says which bucket it shows.
- **FR-002**: The player MUST be able to choose the order among Quality (the default), Price and Rarity, and the bucket
  between All time (the default) and Session, each from a control next to the list's title, in the addon's own menus.
- **FR-003**: Quality order: the higher item quality first; inside one quality the higher price per piece first; an
  item whose quality is not known yet last.
- **FR-004**: Price order: the higher price per piece first. The price per piece is the item's recorded value in the
  bucket divided by its count in the bucket (spec 035).
- **FR-005**: Rarity order: the lower chance first, the chance being the catalog's for the item's best place from every
  player's records (the catalog's default filter); an item with little data goes after every item with a reliable
  chance, among themselves the lower (unreliable) chance first too; an item not in the catalog goes last of all.
- **FR-006**: While the catalog's index is not ready, the Rarity order MUST show one grey line saying so instead of the
  rows, and show the list without a click once the index is ready.
- **FR-007**: Ties MUST be broken by the item's name, then by its ID, so the order is stable.
- **FR-008**: No item of poor (grey) quality may appear in the list or in the icon row; quest items and containers do.
- **FR-009**: A line MUST show the icon, the name, the count in the bucket and, under Quality and Price, the price per
  piece, under Rarity the chance as the catalog writes it ("Little data" included). The line's tooltip MUST show the
  item's tooltip plus the count, the recorded value and the price per piece.
- **FR-010**: The order and the bucket MUST be remembered for the account, each changed only through its setter, which
  announces the change, so every open view follows it.
- **FR-011**: The list MUST take every line the free height between the table and Zones holds (the hidden optional
  rows give theirs), never fewer than 5; Zones keeps 5 lines above the bottom buttons; nothing overlaps, also with the
  Scan button on a row of its own.
- **FR-012**: With an empty bucket the list MUST show one grey line saying nothing was caught yet: for Session after a
  login or "Reset session" that nothing was caught this session, for All time on a character that never caught
  anything that nothing was caught at all.

**The compact window**

- **FR-013**: A fold button with an arrow MUST sit next to the close button on every tab; it folds the window into the
  compact view and unfolds it again to the tab that was open. Its tooltip says what it does.
- **FR-014**: The compact view MUST show, for the session only: a title bar in the full window's style with the title
  "Session", holding the fold and close buttons; a row of four labels over their numbers (Time fishing,
  Catches, Value, Gold per hour, the same numbers as the table's session column), and a row of the session's items as
  icons with the count written on each, in the Best catches order the player chose (FR-003 to FR-005, FR-008); no tabs,
  no bottom buttons.
- **FR-015**: The compact view MUST be about 420 px wide (10 or 11 icons) and widen so that no label of the current
  language is cut.
- **FR-016**: With more items than the row shows, the row MUST scroll sideways by one icon per mouse wheel step over
  it and by an arrow at each end; an arrow shows only while there is more on its side.
- **FR-017**: An icon MUST show the item's tooltip with the session's count and recorded value; Shift-click MUST put
  the item's link into the chat line. With nothing to show the row MUST show one grey line instead.
- **FR-018**: Folding and unfolding MUST keep the window's top left corner where it is; the window MUST stay on the
  screen.
- **FR-019**: The window MUST remember, for the account, whether it is folded and where it was dragged; both survive a
  `/reload`, a login and another character. One place serves both views. Only the player's own fold or unfold (the
  fold button, a named tab, FR-020a) changes the remembered state; fishing mode's fold (FR-022) does not.
- **FR-020**: Escape MUST close the full window and MUST NOT close the compact view; the compact view closes with its
  close button, `/okf stats` or the minimap button.
- **FR-020a**: Every way that opens a named tab (the minimap menu's Statistics, Catalog and Best places, `/okf best`,
  `/okf catalog`, the settings' "Open statistics", an item of "What can be caught here" opened in the catalog) MUST
  unfold a folded window on that tab; it counts as the player's unfold (FR-023). `/okf stats` and a click on the
  minimap button open the window in the state it was left in.
- **FR-021**: The compact view MUST follow every change of the session (a catch, a miss, the time each second, a
  price change, "Reset session") as the table does.

**Fishing mode**

- **FR-022**: When fishing mode starts (also when it is resumed after a `/reload`) and the window is closed, the
  window MUST open folded, if the switch is on, without changing the remembered state (FR-019): a window the player
  left unfolded opens unfolded at their next open.
- **FR-023**: When fishing mode ends for any reason, the window MUST close only if fishing mode opened it and the player
  has not unfolded it since; a window the player opened, or unfolded, stays.
- **FR-024**: A switch "Open the compact statistics with fishing mode" MUST be on the main settings page next to the
  session timer, on by default; off, fishing mode never opens or closes the window.

**All of it**

- **FR-025**: Every new visible text (the list's title, the order and bucket choices, the grey lines, the fold
  button's tooltip, the switch) MUST go through the addon's translations with all nine languages in the same change.
- **FR-026**: The window, the menus and the buttons MUST work in a fight as the window does today (no action the game
  blocks), and the addon MUST keep using its own menus, never the game's.
- **FR-027**: The manual and the changelog MUST describe Best catches, the compact window and the switch.

### Key Entities

- **Best catches choice**: the order (Quality, Price, Rarity) and the bucket (All time, Session), one value each for
  the account.
- **Window state**: folded or not as the player left it, and the window's place, for the account; whether fishing
  mode opened the current window folded (for this session only).
- **Best catches line**: an item of the chosen bucket with its count, recorded value, price per piece, quality and,
  under Rarity, the catalog's chance.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: On a character with at least 50 different items caught, the first line in the Quality order is an item
  of the highest quality caught, in the Price order the item with the highest price per piece, in the Rarity order the
  item with the lowest reliable chance; no junk in any of the six combinations.
- **SC-002**: In every combination of shown and hidden optional rows, the list ends above Zones with no empty band of
  a line or more between it and Zones, and nothing overlaps.
- **SC-003**: The window folds and unfolds with one click each, in place, on all four tabs; the compact view is at
  most three quarters of the full window's width (in English) and a quarter of its height.
- **SC-004**: After a catch, the compact view shows the new numbers and icon within one second.
- **SC-005**: The order, the bucket, the folded state and the place are the same after a `/reload`, a new login and a
  switch to another character.
- **SC-006**: Over a fishing session started from a closed window, the compact view opens with fishing mode and closes
  with it, with no click; a window the player opened or unfolded is never closed by it.
- **SC-007**: In German, French and Ukrainian the list's title, the menus, the grey lines and the compact labels show
  uncut.

## Assumptions

- The price per piece uses the recorded values of spec 035; the catalog, the best places and "What can be caught here"
  keep their own prices.
- The chance under Rarity is the catalog's best-place chance with its default filter (every range, source, water and
  camp bonus), not the player's own share; the catalog's "little data" threshold applies unchanged.
- The compact view shows the session only; the zone and all-time buckets are for the full window.
- The scroll position of the icon row stays where the player left it while items are added (kept within the row's
  range); it starts at the first icon when the compact view opens.
- "Fishing mode opened the window" is kept for the session only; after a `/reload` while fishing, the resume of
  fishing mode counts as a start (FR-022), so a window fishing mode opened comes back folded.
- The window's size is fixed (580 x 736 unfolded, as today); a window the player resizes and a look at the other tabs
  and the settings pages stay in the ROADMAP.
- The game's own windows and the indicator are not changed; the indicator keeps its session timer.

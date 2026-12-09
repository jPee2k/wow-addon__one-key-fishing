# Feature Specification: The Scan Button on the Auction House

**Feature Branch**: `038-auction-scan-button` (off `develop`)

**Created**: 2026-12-09

**Status**: Draft

**Input**: A player request for patch 1.9.1: the "Scan fish prices" button the addon puts above the auction house
window can overlap other addons' elements. The author's decisions of 2026-12-09 are in section 13 ("038: the scan
button on the auction house") of `docs/research/extravaganza-research.md`, the facts in its section 12 ("The auction
house button"); that research is on the branch `025-fishing-extravaganza` (commit `e741a40`) until spec 025 is merged,
so the decisions are repeated below.

## What is known

- When the auction house opens, the addon shows a "Scan fish prices" button just above the auction house window's top
  right corner; a click scans the prices of the fish. It shows the scan's progress ("Scanning 12/80") and "Auction house
  not answering" when the game stops answering.
- The button is hidden while the prices come from Auctionator (spec 019): there is nothing to scan then.
- The same scan can be started from the statistics window's own scan button, the minimap menu and `/okf scan`; those
  stay as they are.
- The auction house window cannot be moved by the player and nothing of the game sits above its top edge, but other
  addons (auction tools, interface packs, skins) may put their own buttons there or move and resize the window. One
  other Forever addon moved its own scan button after it covered Auctionator's tabs.
- The "Auction prices" settings page holds the auction price switches today.

## Decisions of the author (2026-12-09)

- A checkbox "Show the scan button on the auction house" on the "Auction prices" page, on by default, applied at once,
  also while the auction house is open. With the button hidden, a line on the page says the scan stays in the
  statistics window, the minimap menu and `/okf scan`. Only the auction house button follows it.
- The button moves by **Shift + drag**; a plain click still scans. Its place is kept relative to the auction house
  window, for the account; a "Reset position" button on the same page puts it back; the button's tooltip names the
  Shift drag.
- While the prices come from Auctionator the button is hidden anyway, so the checkbox and "Reset position" are disabled;
  the checkbox keeps its value and takes effect again once Auctionator's prices are off.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Hide the button that covers another addon (Priority: P1)

A player whose auction tool puts its own controls above the auction house window finds the addon's scan button over
them. They untick one box and the button is gone; they still scan from the statistics window or the minimap menu.

**Why this priority**: It answers the request directly: the overlap goes away with one click and nothing is lost.

**Independent Test**: Open the auction house, untick "Show the scan button on the auction house" in the settings: the
button disappears at once; close and reopen the auction house: it stays hidden; the statistics window's scan button
still scans.

**Acceptance Scenarios**:

1. **Given** a new install or an update, **When** the player opens the auction house, **Then** the scan button shows
   at its usual place (the checkbox is on by default).
2. **Given** the auction house is open, **When** the player unticks the checkbox, **Then** the button hides at once;
   **When** they tick it again, **Then** it shows again at once, with its current text (progress or ready).
3. **Given** the checkbox is off, **When** the player opens the auction house on any character of the account, after a
   `/reload` or a new login, **Then** no button shows.
4. **Given** the checkbox is off and the prices are not from Auctionator, **Then** the page shows a line saying the scan is in the statistics window, the
   minimap menu and `/okf scan`; **Given** it is on, **Then** the line is not shown.
5. **Given** the checkbox is off, **When** the player starts a scan from the statistics window, the minimap menu or
   `/okf scan`, **Then** the scan runs as before, and the statistics window's scan button is unchanged.

---

### User Story 2 - Move the button to a free spot (Priority: P2)

A player who wants the button but not at its default place holds Shift and drags it elsewhere on the auction house
window; it stays there next time.

**Why this priority**: It keeps the button for players who use it while clearing the overlap; hiding already solves the
request.

**Independent Test**: With the auction house open, Shift-drag the button to the window's left side; close and reopen
the auction house, `/reload`, log in another character: the button is at the new place; click it without Shift: it
scans; press "Reset position": it is back above the top right corner.

**Acceptance Scenarios**:

1. **Given** the button shows, **When** the player holds Shift, presses the mouse on it and drags, **Then** the button
   follows the mouse and stays where it is released; no scan starts.
2. **Given** the button shows, **When** the player clicks it without Shift, **Then** it scans as before and does not
   move; a drag without Shift does not move it.
3. **Given** a place was chosen, **When** the auction house opens again, after a `/reload`, on another character of the
   account, **Then** the button shows at that place, measured from the auction house window, so it moves with the
   window if another addon moves the window.
4. **Given** a place was chosen, **When** the player presses "Reset position" on the "Auction prices" page, **Then**
   the button goes back above the top right corner at once (also while the auction house is open) and the default is
   kept from then on.
5. **Given** the player hovers the button, **Then** its tooltip says it can be moved with Shift + drag (besides what it
   says today: why a scan is not possible now, when it is not).
6. **Given** a drag would take the button off the screen, **Then** it stays on the screen.

---

### User Story 3 - Auctionator's prices (Priority: P3)

A player who takes prices from Auctionator never sees the button; the page makes clear why the two controls do nothing
now and keeps their choice.

**Why this priority**: It keeps the page honest for Auctionator users; the button's hiding already exists.

**Independent Test**: Turn "Take prices from Auctionator" on: the checkbox and "Reset position" grey out and keep their
state; turn it off: they become active, and the button follows the checkbox again.

**Acceptance Scenarios**:

1. **Given** the prices come from Auctionator, **Then** the checkbox and "Reset position" are disabled, the checkbox
   shows its saved value, and the button is hidden whatever its value.
2. **Given** the player turns Auctionator's prices off (or Auctionator fails and the addon stops using it), **Then** the
   two controls become active at once and the button shows or hides by the checkbox.

### Edge Cases

- **Shift released mid-drag**: the drag that started with Shift finishes where the mouse is released; the press that
  started it never scans.
- **The auction house closed, or the button hidden, in the middle of a drag**: the drag ends where the button is, and
  that place is kept (as the notices' drag does).
- **A scan running when the button is hidden**: the scan goes on; the other scan buttons show its progress; shown again,
  the button shows the current progress.
- **Another addon moves or resizes the auction house window**: the button keeps its place relative to the window's top
  right corner.
- **A place saved on a larger screen or UI scale**: the button is kept on the screen; "Reset position" always restores
  the default.
- **A saved place that is not a valid place** (an older or damaged value): read as the default.
- **A fight**: the button and its moving are the addon's own frame; nothing protected is touched.
- **The auction house never opened yet in the session**: the checkbox and "Reset position" still work; they take effect
  when it opens.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The "Auction prices" settings page MUST have a checkbox "Show the scan button on the auction house", on by
  default, kept for the account.
- **FR-002**: The checkbox MUST show or hide the auction house's scan button at once, also while the auction house is
  open, and on every later opening on any character of the account.
- **FR-003**: With the checkbox off and the prices not from Auctionator (with them there is no scan), the page MUST
  show a line saying the scan is in the statistics window, the minimap
  menu and `/okf scan`.
- **FR-004**: The checkbox MUST NOT change the statistics window's scan button, the minimap menu's scan entry or
  `/okf scan`.
- **FR-005**: The player MUST be able to move the button by holding Shift and dragging it; a click without Shift MUST
  scan as before and MUST NOT move it; a Shift drag MUST NOT start a scan, and a Shift click that
  moved nothing does nothing (no scan from a too short Shift drag).
- **FR-006**: The button's place MUST be kept for the account, relative to the auction house window, across openings,
  `/reload` and logins, and MUST stay on the screen.
- **FR-007**: The page MUST have a "Reset position" button that puts the scan button back at its default place at once;
  it is active only while a place is saved.
- **FR-008**: The button's tooltip MUST tell that it can be moved with Shift + drag while the button is usable, and
  keep telling why a scan is not possible when it is not.
- **FR-009**: While the prices come from Auctionator, the checkbox and "Reset position" MUST be disabled and keep their
  values; once Auctionator's prices are off they MUST become active and take effect at once.
- **FR-010**: Every new text MUST go through the addon's translations, in all languages of the addon.

### Key Entities

- **Button visibility setting**: one choice for the account, on by default.
- **Button place**: where the button sits, measured from the auction house window, for the account; none means the
  default place above the top right corner.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A player whose button covers another addon's controls clears the overlap in one click on the settings page
  (hide) or one Shift drag (move), without closing the auction house.
- **SC-002**: The chosen visibility and place hold for 100 % of later auction house openings on every character of the
  account until the player changes them.
- **SC-003**: A plain click on the button scans exactly as in 1.9.0: no click is lost to the new drag.
- **SC-004**: With the button hidden, the player can still start a scan in two clicks or one command (the statistics
  window, the minimap menu, `/okf scan`).
- **SC-005**: A player using Auctionator sees the two controls disabled, and their choices are intact when Auctionator's
  prices are turned off.

## Assumptions

- The auction house window keeps its name and stays the parent the button is placed on; a window another addon replaces
  entirely is out of scope.
- Shift + drag does not clash with the game's own use of Shift on that button (the button has no Shift-click action).
- The default place stays above the top right corner, as in 1.9.0.
- Moving or hiding the statistics window's scan button, a scan button inside the auction house's own search row, and
  any change to the scan itself are out of scope.
- The in-game checks (the button hides and shows with the auction house open, the Shift drag, the place after a
  `/reload`, the tooltip, Auctionator) are handed to the author with a checklist.

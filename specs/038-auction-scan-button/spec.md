# Feature Specification: The "Fish" Tab on the Auction House

**Feature Branch**: `038-auction-scan-button` (off `develop`)

**Created**: 2026-12-09 (redesigned the same day: a tab instead of a movable button)

**Status**: Draft

**Input**: A player request for patch 1.9.1: the "Scan fish prices" button the addon puts above the auction house
window can overlap other addons' elements. The first design (a checkbox to hide the button, a Shift drag to move it) was
built and checked in game on 2026-12-09; the drag proved unreliable in the game (after a plain press released outside
the button, Shift drags stopped working until the auction house closed), and the author chose a tab in the auction
house's own tab row instead (quiz of 2026-12-09, decisions below). The first design is recorded in `tasks.md`, "As
built", as the rejected variant.

## What is known

- When the auction house opens, the addon shows a "Scan fish prices" button just above the auction house window's top
  right corner; a click scans the prices of the fish. It shows the scan's progress ("Scanning 12/80") and "Auction house
  not answering" when the game stops answering. It is hidden while the prices come from Auctionator (spec 019).
- The same scan can be started from the statistics window's own scan button, the minimap menu and `/okf scan`; those
  stay as they are.
- The auction house window has a row of tabs under its bottom edge (Buy, Sell, Auctions). Auctionator adds its own tabs
  (Shopping, Selling, Cancelling, Auctionator) after them, in the same look, through the library LibAHTab (MIT
  license, its own repository on GitHub); a tab shows its own panel inside the window and sets the window's title.
- Adding a tab through the game's standard tab functions taints the player's bags on the next opening of the auction
  house (the library's documentation); LibAHTab avoids that. Auctionator itself is "All Rights Reserved": nothing is
  taken from its copy of the library.
- The game opens the auction house on its "Buy" tab every time.
- The "Auction prices" settings page holds the auction price switches and shows where the prices come from, the last
  scan time and how many items of the catch have which price.

## Decisions of the author (2026-12-09)

- The button above the window goes, with its drag, its saved place, "Reset position" and its Shift hint.
- A tab **"Fish"** (translated) at the end of the auction house's tab row, after Auctionator's tabs, in the same look as
  the other tabs. Clicking it shows the addon's panel inside the auction house window, with the window's title
  "OneKeyFishing".
- The panel, laid out from the left like the settings pages: the "Scan fish prices" button; a status line (the scan's
  progress, or why a scan cannot start); the last scan time and the summary of the catch's prices, as on the "Auction
  prices" page.
- A checkbox "Show the Fish tab on the auction house" on the "Auction prices" page, on by default; with it off, a line
  on the page says the scan stays in the statistics window, the minimap menu and `/okf scan`.
- While the prices come from Auctionator the tab is hidden and the checkbox is disabled (it keeps its value).
- The auction house still opens on "Buy"; the Fish tab opens only by a click.
- The tab is made with LibAHTab, taken from its own repository with its license, kept in `OneKeyFishing/Libs/` with
  LibStub; the addon loads after Auctionator (an optional dependency) so its tab lands last.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Scan from the Fish tab (Priority: P1)

A player at the auction house clicks the "Fish" tab at the end of the tab row, sees when the fish prices were last
scanned and how many of their catch have a price, and clicks "Scan fish prices"; the panel shows the scan's progress.
Nothing of the addon sits over the auction house window or over another addon's controls any more.

**Why this priority**: It answers the request (no overlap) and keeps the scan one click away at the auction house.

**Independent Test**: Open the auction house: it shows "Buy"; the last tab is "Fish". Click it: the window's title is
"OneKeyFishing", the panel shows the button, the status, the last scan time and the summary. Click the button: the
status shows "Scanning n/m", then the new scan time. Click "Buy": the auction house's own view is back.

**Acceptance Scenarios**:

1. **Given** the prices are not from Auctionator and the tab is on, **When** the player opens the auction house,
   **Then** it shows "Buy" as always, the tab row ends with "Fish", and no button sits above the window.
2. **Given** Auctionator's tabs are there, **Then** "Fish" comes after them.
3. **Given** the auction house is open, **When** the player clicks "Fish", **Then** the auction house's own views are
   hidden, the Fish panel shows, the tab looks selected and the window's title is "OneKeyFishing".
4. **Given** the Fish panel shows, **When** the player clicks "Scan fish prices", **Then** the scan starts and the
   status line follows its progress; at its end the last scan time and the summary are updated.
5. **Given** a scan cannot start (one runs already, the auction house is not answering), **Then** the button is
   disabled and the status line says why.
6. **Given** the Fish panel shows, **When** the player clicks another tab (the game's or Auctionator's), **Then** that
   view shows and the Fish panel hides; **When** they close and reopen the auction house, **Then** it opens on "Buy".
7. **Given** a scan runs, **When** the player starts it from the statistics window, the minimap menu or `/okf scan`
   instead, **Then** the Fish panel shows the same progress.

---

### User Story 2 - Switch the tab off (Priority: P2)

A player who does not want the tab unticks one box; the tab is gone from the auction house, and the scan stays in the
statistics window, the minimap menu and `/okf scan`.

**Why this priority**: It keeps the tab row short for players who do not scan at the auction house.

**Independent Test**: Untick "Show the Fish tab on the auction house": the grey line appears; open the auction house:
no "Fish" tab; the statistics window's button and the minimap menu still scan. Tick it again: the tab is back at the
next opening.

**Acceptance Scenarios**:

1. **Given** a new install or an update, **Then** the checkbox is on.
2. **Given** the checkbox is off, **When** the player opens the auction house on any character of the account, after a
   `/reload` or a new login, **Then** no "Fish" tab shows; **When** they tick it again, **Then** the tab shows at the
   next opening (opening the settings closes the auction house).
3. **Given** the checkbox is off and the prices are not from Auctionator, **Then** the page shows a line saying the
   scan is in the statistics window, the minimap menu and `/okf scan`; **Given** it is on, **Then** the line is not
   shown.
4. **Given** the checkbox is off, **When** the player starts a scan from the statistics window, the minimap menu or
   `/okf scan`, **Then** the scan runs as before.

---

### User Story 3 - Auctionator's prices (Priority: P3)

A player who takes prices from Auctionator never sees the Fish tab (there is nothing to scan); the page shows why the
checkbox does nothing now and keeps their choice.

**Why this priority**: It keeps the tab row and the page honest for Auctionator users.

**Independent Test**: Turn "Take prices from Auctionator" on: the checkbox greys out and keeps its state; open the
auction house: no "Fish" tab. Turn it off: the checkbox is active, and the tab follows it at the next opening.

**Acceptance Scenarios**:

1. **Given** the prices come from Auctionator, **Then** the checkbox is disabled and shows its saved value, and the
   auction house shows no "Fish" tab whatever its value.
2. **Given** the player turns Auctionator's prices off (or Auctionator fails and the addon stops using it), **Then** the
   checkbox becomes active at once and the tab follows it at the next opening of the auction house.

### Edge Cases

- **Auctionator's prices turned on, or the setting switched off, with the Fish panel shown**: the tab and its panel stay
  until the player picks another tab or closes the window, then the tab hides (the addon never changes the window's
  view: the game's call for it selects a game tab, which taints the bags, R3; amended in the review of 2026-12-09).
- **A scan running when the player leaves the Fish panel**: the scan goes on; the panel shows the current progress when
  it is shown again.
- **Auctionator not installed or turned off**: "Fish" comes right after "Auctions".
- **Another addon that also uses LibAHTab**: its tabs and "Fish" share the row in the order they were made; "Fish" is
  made after Auctionator's.
- **The auction house opened in a fight**: the tab and its panel are the addon's own frames; nothing protected is
  touched, and the scan follows its own rules as today.
- **Another addon's LibAHTab tab made after "Fish" was hidden**: it is placed after the hidden tab, with a gap in the
  row; accepted, since addons make their tabs at the first opening, before the player can switch "Fish" off.
- **The tab cannot be made** (the auction house window of an unexpected shape, a library error): no tab, an entry in the
  error log of `/okf debug`; the scan stays in the statistics window, the minimap menu and `/okf scan`.
- **A saved value of the first design** (`settings.auctionButton`, `auctionButtonPos`, never released): left unread.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The auction house MUST show a tab "Fish" at the end of its tab row, after Auctionator's tabs when they are
  there, in the look of the other tabs, while the checkbox is on and the prices are not from Auctionator.
- **FR-002**: Clicking the tab MUST hide the auction house's own views, show the addon's panel inside the window, mark
  the tab selected and set the window's title to "OneKeyFishing"; clicking another tab MUST give that tab's view back
  and hide the panel.
- **FR-003**: The panel MUST have the "Scan fish prices" button (a click starts the scan), a status line (the scan's
  progress, or why a scan cannot start), the last scan time and the summary of the catch's prices as the "Auction
  prices" page shows them; all of it MUST follow the scan's state while shown.
- **FR-004**: The auction house MUST keep opening on "Buy"; the addon MUST NOT select its tab by itself.
- **FR-005**: The button above the auction house window MUST be gone, with its drag, its saved place and its "Reset
  position" control.
- **FR-006**: The "Auction prices" page MUST have a checkbox "Show the Fish tab on the auction house", on by default,
  kept for the account; it takes effect at the next opening of the auction house.
- **FR-007**: With the checkbox off and the prices not from Auctionator, the page MUST show a line saying the scan is in
  the statistics window, the minimap menu and `/okf scan`.
- **FR-008**: The checkbox MUST NOT change the statistics window's scan button, the minimap menu's scan entry or
  `/okf scan`.
- **FR-009**: While the prices come from Auctionator, the tab MUST be hidden and the checkbox disabled, keeping its
  value; once Auctionator's prices are off the checkbox MUST become active at once.
- **FR-010**: The tab MUST be added without the game's standard tab functions on the auction house window (they taint
  the player's bags); the third-party code used for it MUST come from its own repository with its license.
- **FR-011**: Every new text MUST go through the addon's translations, in all languages of the addon; the window's
  title "OneKeyFishing" is the addon's name and is not translated.

### Key Entities

- **Tab setting**: one choice for the account, on by default.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Nothing of the addon covers the auction house window or another addon's controls: the addon's only
  presence at the auction house is one tab at the end of the tab row.
- **SC-002**: A scan at the auction house takes two clicks (the tab, the button), and the panel tells the last scan time
  without a scan.
- **SC-003**: The tab choice holds for 100 % of later auction house openings on every character of the account until the
  player changes it.
- **SC-004**: With the tab off, the player can still start a scan in two clicks or one command (the statistics window,
  the minimap menu, `/okf scan`).
- **SC-005**: Using the Fish tab leaves no blocked action behind: after the tab was used and the auction house was
  reopened, the bags and a fight work without "Interface action failed because of an AddOn".

## Assumptions

- LibAHTab works in WoW Forever as it does for Auctionator (the author's client runs Auctionator's tabs today).
- When Auctionator is installed, the addon loading after it (an optional dependency) and making its tab a frame later is
  enough for "Fish" to come after Auctionator's tabs.
- The auction house window keeps its name and its tab row; a window another addon replaces entirely is out of scope.
- A list of fish with their prices on the panel, remembering the last tab, and any change to the scan itself are out of
  scope.
- The in-game checks (the tab's place and look, the panel, the scan from it, the checkbox, Auctionator, no taint after
  reopening) are handed to the author with a checklist.

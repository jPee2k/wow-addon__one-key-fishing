# Feature Specification: A Settings Page for the Notifications

**Feature Branch**: `034-notification-settings` (off `develop`)

**Created**: 2026-12-01

**Status**: Draft; research, decisions and the in-game spike done on 2026-12-01 (below)

**Input**: The former ROADMAP item "A settings page for the notifications": one page for every notice shown on the
screen, the switches spread over the main page moved there, the toasts given a place of their own, and one style for
every notice. Research, the options and the author's decisions D1 to D26:
[notifications-settings-research.md](../../docs/research/notifications-settings-research.md); every notice of the
addon today: [notifications.md](../../docs/notifications.md).

## What is known (spike of 2026-12-01)

| # | What was checked | Result |
|---|---|---|
| S1 | Addon code (a `/run` line) closes the open Settings panel with `SettingsPanel:Close(true)` | The panel closed; no game menu, no discard popup, no "Interface action failed", no error; a key binding changed afterwards was saved normally |
| S2 | The game's sound kit 8959 (`SOUNDKIT.RAID_WARNING`) played by addon code | Heard; silent with the game's "Sound Effects" unchecked |

From the client export (research section 3): the skill cap's raid warning calls `RaidNotice_AddMessage`, which in
Forever exists only with the CVar `loadDeprecationFallbacks` on (it is on in the author's client: checklist of
2026-12-02); the game's
setting dropdown is a game menu (never used by the addon, spec 029); an addon frame cannot join the game's Edit Mode.

## Decisions of the author, 2026-12-01

(Numbers as in the research, section 5.)

- **D1, D2**: one page "Notifications" with groups (the toasts' place, catches, warnings, sounds); the channels stay
  fixed (no channel choice per notice).
- **D8, D25**: the four switches of the notices move from the main page with their saved values; no copies stay; the
  indicator's settings stay on the main page.
- **D9**: the "Sound effects" page stays; the new page shows the sounds' state and a button to it.
- **D22**: the page comes before "Sound effects".
- **D21**: "Nothing caught" gets a switch of its own, off by default (the checklist of 2026-12-02: the game shows "No
  fish are hooked." itself); the new trophy gets a switch of its own, on by default. The map pin's answers keep no switch.
- **D13, D15**: one style, three colours: red a warning, yellow the default, green a gain (the table in FR-009).
- **D18**: the skill cap's raid warning goes (replaces D3); **D26**: the rank's chat lines stay.
- **D14, D16, D17, D19, D20, D23**: a red notice plays the game's sound 8959 when a new switch on the "Sound effects"
  page is on (off by default); silent in a fight; in fishing mode or not.
- **D4, D7, D10**: the toasts have a place of their own, saved for the account; by default the upper centre of the
  screen.
- **D5, D6, D11, D24**: a placement mode with a sample, started by a "Move" button on the page or by `/okf toasts`; it
  is the only time the toasts can be dragged; a fight ends it.
- **D12**: released as **1.8.3**.

## Clarifications

### Session 2026-12-01

- Q: Does the red "The game did not accept the map pin." toast play the warning sound? → A: No: it is red, but the
  warning sound is only for the warnings about events (the skill cap, the camp bonus, Luremaster); the refused pin
  answers the player's own click.
- Q: What happens after "Done" when the placement mode was started by the page's "Move" button? → A: The Settings
  panel opens again on the "Notifications" page (out of a fight); after `/okf toasts`, and after Escape or a fight,
  nothing opens.
- Q: With the trophy switch off, what does a new trophy show? → A: It is shown in the catch line like any other item
  (when the catch line is on); no trophy notice.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - One page for what the addon shows on my screen (Priority: P1)

A player wants to turn off a notice. Today the four switches of the notices sit among 17 feature switches on the main
page, the miss line goes only together with the catch line, and the new trophy notice cannot be turned off. After this
feature a "Notifications" page holds every switch of the notices on the screen, in groups, with what the player chose
before kept as it was.

**Why this priority**: it is the page the feature is named after, and every other story puts its controls there.

**Independent Test**: in the tests, the page lists the switches in their groups, each one reads and writes its saved
key, and the main page no longer lists them; in game, open Options -> AddOns -> OneKeyFishing -> Notifications.

**Acceptance Scenarios**:

1. **Given** the Settings panel, **When** the player opens the addon's pages, **Then** "Notifications" is listed between
   "Shared database" and "Sound effects".
2. **Given** the "Notifications" page, **When** it opens, **Then** it shows: the toasts' place (the "Move" button);
   the catches ("Show catch notifications", the miss, the new trophy); the warnings ("Remind me about the next Fishing
   rank", "Warn when a camp bonus is ending", "Warn when Luremaster has no lure"); the sounds (their state and a button
   that opens "Sound effects").
3. **Given** a player who had turned one of the four moved switches off in 1.8.2, **When** they open the new page,
   **Then** that switch is still off and the notice stays hidden.
4. **Given** a new player or one updating from 1.8.2, **When** a cast catches nothing, **Then** no "Nothing caught"
   shows until the player turns its switch on (the game's own "No fish are hooked." stays).
5. **Given** the main page, **When** it opens, **Then** the four moved switches are gone from it and the indicator's
   switches and its reset button are still there.
6. **Given** the miss switch off and the catch switch on, **When** a cast catches nothing, **Then** no "Nothing caught"
   shows, while a catch still shows its line; and the other way round.
7. **Given** the trophy switch off, **When** a trophy new to the account is caught, **Then** no trophy notice shows and
   the trophy is shown in the catch line like any item (when the catch line is on).
8. **Given** the sounds' group, **When** the player presses its button, **Then** the "Sound effects" page opens; the
   group's state line follows the fishing sounds' switch and the warning sound's switch.

---

### User Story 2 - My toasts stay where I put them (Priority: P1)

A player wants the toasts somewhere else than above the fishing indicator. Today the toasts hang from the indicator and
move with it. After this feature the toasts have a place of their own, at the top of the screen by default; the player
presses "Move" (or types `/okf toasts`), drags a sample to the place they want, and the toasts show there from then on, also
after a `/reload` or a new login, on every character of the account.

**Why this priority**: the place of the toasts is the second half of the ROADMAP item, and a toast that covers the
bobber or the indicator is what players notice first.

**Independent Test**: in the tests, the placement mode shows the sample, a drop saves the place, "Reset" clears it, a
fight ends the mode, and the toasts are anchored to the saved place, not to the indicator; in game, move the sample,
`/reload`, catch a fish.

**Acceptance Scenarios**:

1. **Given** a player who never moved the toasts, **When** a toast shows, **Then** it shows at the top of the
   screen, whatever the indicator's place.
2. **Given** the "Notifications" page, **When** the player presses "Move", **Then** the Settings panel closes (without
   opening the game menu) and a sample shows at the toasts' place with sample lines in the three colours and the
   buttons "Done" and "Reset".
3. **Given** the sample, **When** the player drags it and drops it, **Then** the toasts' place is the dropped place,
   and stays so after "Done", a `/reload`, a new login and on another character of the account.
4. **Given** the sample, **When** the player presses "Reset", **Then** the sample goes back to the default place and
   the toasts show there.
5. **Given** the sample, **When** the player presses "Done" or Escape, **Then** the sample hides and the placement mode
   ends with the last place kept; after "Done", a mode started by the page's "Move" button opens the Settings panel
   again on the "Notifications" page.
6. **Given** the placement mode, **When** a fight starts, **Then** the sample hides, the mode ends with the last
   dropped place kept, and the fight's toasts show there.
7. **Given** no placement mode, **When** the player clicks where a toast shows, **Then** the click goes to the world
   (the toasts never take the mouse) and nothing can be dragged.
8. **Given** the player types `/okf toasts` out of a fight, **Then** the placement mode starts as with "Move", but
   an open Settings panel stays open and the sample shows over it (review round 3); in a fight it is refused with a
   chat line and nothing shows.
9. **Given** the indicator moved or reset, **When** a toast shows, **Then** the toast's place does not change.

---

### User Story 3 - Notices look alike and warnings can be heard (Priority: P2)

A player sees notices in six colours with no rule, and misses a camp bonus that ends while they look away. After this
feature every notice on the screen is a toast in one of three colours: red for a warning, yellow by default, green for
a gain. A red notice can play the game's warning sound, when the player turns it on.

**Why this priority**: it makes the notices readable at a glance; the sound is a new option, off by default, so nobody
hears anything new without asking for it.

**Independent Test**: in the tests, each notice is shown in its colour, a red one asks for the warning sound only with
its switch on and out of a fight, and the skill cap shows no raid warning; in game, the checklist's notices one by one
with the switch on and off.

**Acceptance Scenarios**:

1. **Given** any notice of the table in FR-009, **When** it shows, **Then** its text has the colour of that table
   (item links keep their own quality colours).
2. **Given** the skill cap is reached, **When** its notice comes, **Then** it shows as a red toast and its chat line
   (with the trainer's map link), once per rank as today; no raid warning shows.
3. **Given** the warning sound's switch on and no fight, **When** a red notice of an event shows (the skill cap, a camp
   bonus, Luremaster; in fishing mode or not), **Then** the game's warning sound plays once; the refused map pin plays
   none.
4. **Given** the warning sound's switch off (the default), **When** a red notice shows, **Then** no sound plays.
5. **Given** the switch on and a fight under way, **When** a red notice shows, **Then** the toast shows and no sound
   plays.
6. **Given** the switch on, **When** a yellow or a green notice shows, **Then** no warning sound plays.
7. **Given** the "Sound effects" page, **When** it opens, **Then** it shows the warning sound's switch with a line that
   says what it does; the switch does not depend on "Play fishing sounds" or its volume.
8. **Given** two red notices at the same moment (the Fishing Rack and the Fishing Hut bonus ending together), **When**
   they show, **Then** the warning sound plays once, not twice.

---

### Edge Cases

- **A notice whose switch is off**: no toast and no sound; its chat line, where it has one (the rank), follows the same
  switch as today.
- **The map pin's answers** (yellow, red when refused): always shown, as an answer to the player's click; the refused
  one is red but plays no warning sound (Clarifications).
- **A toast during the placement mode**: it shows at the sample's place, over or next to the sample.
- **The placement mode while fishing mode starts or ends**: nothing changes; the mode ends only by "Done", "Reset" then
  "Done", Escape or a fight.
- **A screen resolution or UI scale change**: the toasts' place stays on the screen (it is kept inside the screen's
  edges); "Reset" brings back the default place.
- **A saved place from a bad or older value** (not a table of four values): the default place is used.
- **The Settings panel opened during the placement mode**: the sample stays until "Done"; the page shows as usual.
- **`/okf toasts` while the placement mode is on**: nothing new starts; the sample stays.
- **A player with "Show catch notifications" off and a trophy** (trophy switch on): the trophy notice shows (it has its
  own switch), the catch line does not.
- **The camp bonus and Luremaster warnings**: they show only in fishing mode, as today; the rank notices outside it
  too, and their sound with them (D23).
- **Several notices at once**: up to four lines as today; a new one pushes the others up.
- **The game's sound effects turned off** in its own audio settings: the warning sound is silent (S2); nothing else
  changes.

## Requirements *(mandatory)*

### Functional Requirements

**The page (User Story 1)**

- **FR-001**: The addon MUST have a settings page "Notifications", listed after "Shared database" and before "Sound
  effects", with four groups in this order, under the headers "Position" (the toasts' place), "Catches", "Warnings"
  and "Sound effects" (the sounds).
- **FR-002**: The switches "Show catch notifications", "Remind me about the next Fishing rank", "Warn when a camp bonus
  is ending" and "Warn when Luremaster has no lure" MUST move from the main page to the new page with their saved
  values and saved keys unchanged; the main page MUST no longer show them; the indicator's switches and "Reset
  indicator position" MUST stay on the main page.
- **FR-003**: "Show catch notifications" MUST switch only the catch notice. A new switch MUST switch the "Nothing
  caught" notice, off by default for every player (the game shows "No fish are hooked." itself; the checklist of
  2026-12-02).
- **FR-004**: A new switch MUST switch the new trophy notice, on by default. With it off, a new trophy is shown in the
  catch line like any other item (when the catch line is on).
- **FR-005**: The map pin's two answers MUST stay without a switch.
- **FR-006**: The sounds group MUST show whether the fishing sounds and the warning sound are on, kept up to date while
  the page is shown, and a button that opens the "Sound effects" page.
- **FR-007**: The page MUST follow the existing rules of the addon's settings pages: plain widgets, the addon's own
  menus only, every text in the interface language.

**One style (User Story 3)**

- **FR-008**: Every notice the addon shows on the screen MUST be a toast; the skill cap's raid warning MUST be removed.
  The rank's chat lines (with the trainer's map link) MUST stay as they are.
- **FR-009**: Each notice MUST have one of three colours:

  | Colour | Notices |
  |---|---|
  | yellow (the default) | the catch, "Nothing caught", the map pin set |
  | green (a gain) | a new trophy, a rank that can be learned |
  | red (a warning) | the skill cap, a camp bonus ending in 5 minutes, a camp bonus ended, Luremaster without a lure, the map pin refused |

- **FR-010**: The colours MUST be applied outside the translated texts (no colour codes in a string); item links MUST
  keep their quality colours.

**The warning sound (User Story 3)**

- **FR-011**: A new switch on the "Sound effects" page, "Play a sound with warnings", off by default, MUST make every
  red notice of an event (the skill cap, a camp bonus ending in 5 minutes or ended, Luremaster without a lure) play the
  game's warning sound (sound kit 8959) once when the notice shows. The refused map pin, red too, MUST play no sound.
- **FR-012**: The warning sound MUST NOT play in a fight; MUST play in fishing mode and outside it; MUST NOT depend on
  "Play fishing sounds" or its volume (it follows the game's own sound effects volume); MUST play at most once within
  one second (notices that show at the same moment share one sound).
- **FR-013**: A notice that is switched off MUST play no sound.

**The toasts' place (User Story 2)**

- **FR-014**: The toasts MUST show at a place of their own, independent of the indicator; by default (no saved place)
  the top of the screen, in the game's raid warning band, under its error line (review round 2 moved D7's "upper
  centre" off the error line; the checklist of 2026-12-02 moved it from just above the centre, where it sat on the
  character's name, to the author's own place).
- **FR-015**: The toasts' place MUST be saved for the account (every character), survive a `/reload` and a new login,
  and stay inside the screen.
- **FR-016**: A "Move" button on the page and the command `/okf toasts` MUST start the placement mode: a sample
  shows at the toasts' place, over everything, with a few sample lines in the three colours and the buttons "Done"
  and "Reset". The page's button closes the Settings panel without opening the game menu, unless game settings are
  changed but not applied (the game would ask to discard them from addon code; the panel then stays open); the
  command leaves an open panel alone (review round 3).
- **FR-017**: In the placement mode the sample MUST be draggable; a drop MUST save the place at once. "Reset" MUST put
  the place back to the default (forget the saved place). "Done" and Escape MUST end the mode and keep the place.
  After "Done", a mode started by the page's "Move" button MUST open the Settings panel again on the "Notifications"
  page (out of a fight); a mode started by `/okf toasts`, or ended by Escape or a fight, opens nothing.
- **FR-018**: Outside the placement mode the toasts MUST NOT take the mouse and MUST NOT be draggable; there is no lock
  switch.
- **FR-019**: A fight MUST end the placement mode, keeping the last dropped place; `/okf toasts` in a fight MUST be
  refused with a chat line, and the "Move" button cannot be reached in a fight (the Settings panel does not open in
  one).
- **FR-020**: The placement mode MUST change no game setting and take no game action (Blizzard's add-on policy).

**Rules and documents**

- **FR-021**: `/okf debug` MUST show the toasts' place (or that it is the default) and the values of the new switches.
- **FR-022**: Every new text MUST be in all ten interface languages in the same change; `/okf toasts` MUST be listed in
  the player manual.
- **FR-023**: The player manual and `CHANGELOG.md` (`[Unreleased]`, for 1.8.3) MUST describe the page, the moved
  switches, the colours, the warning sound, the toasts' place (and that it moves from above the indicator to the upper
  centre for every player) and the removed raid warning; `docs/notifications.md`, `docs/architecture/ui.md`,
  `docs/architecture/core.md` and `CLAUDE.md` MUST follow.

### Key Entities

- **The toasts' place** (new, saved for the account): a point of the screen in the same form as the indicator's place;
  none means the default place.
- **The notice switches** (saved for the account): four exist and keep their keys (catch, rank, camp bonus, Luremaster);
  two are new (the miss, the new trophy).
- **The warning sound's switch** (new, saved for the account, off by default).
- **A notice's kind** (not saved): warning, default or gain; it gives the colour; a warning about an event also plays
  the warning sound (not the refused map pin).
- **The placement mode** (not saved): on or off, with the sample shown while it is on.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Every switch of the notices on the screen is on one page: 6 switches in 2 groups, and the main page keeps
  13 switches.
- **SC-002**: Every notice on the screen uses one of 3 colours (6 today), checked notice by notice in the checklist.
- **SC-003**: A player can move the toasts to a new place in under 30 seconds from the page (press "Move", drag,
  "Done"), and the place is the same after a `/reload` and a relog in every checklist run.
- **SC-004**: Every value a player chose in 1.8.2 for the four moved switches is the same after the update: 0 lost
  choices.
- **SC-005**: No action blocked by the game ("Interface action failed", or a blocked action in `/okf debug`) and no
  game menu opened in any step of the checklist.
- **SC-006**: With the warning sound's switch off (the default), the addon plays no sound it did not play in 1.8.2.

## Assumptions

- The default place "upper centre" is the top of the screen, 220 px under its top edge, in the game's raid warning
  band and under its error line (checked in game: V93); the plan fixes the numbers. Every player's toasts move there at the update, also those who
  never moved the indicator (D7, accepted by the author).
- The three colours are the game's usual yellow, green and red font colours; the plan fixes the values.
- The sample shows sample lines in the three colours, so the player sees the colours while placing; their texts reuse
  existing translations where they fit.
- "Reset" exists only in the sample; the page has the "Move" button only.
- The miss switch starts off for every player (decided in the checklist of 2026-12-02, replacing its first value from
  "Show catch notifications"); a line that runs out without a press shows nothing from the game, so the switch stays
  for players who want that line.
- Out of scope: a channel choice per notice (D1), the game's Edit Mode, the chat lines and popups, the indicator's
  settings, the addon's fishing sounds (their page is unchanged but for the new switch).
- Release: patch 1.8.3, after the in-game checklist (`docs/checklists/`), on its own branch off `develop`.

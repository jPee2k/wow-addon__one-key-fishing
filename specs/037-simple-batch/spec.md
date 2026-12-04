# Feature Specification: The Simple Batch for 1.8.4

**Feature Branch**: `037-simple-batch`

**Created**: 2026-12-03

**Status**: Draft

**Input**: User description (agreed with the author in Ukrainian, quizzes of 2026-12-03): the "Simple to build" group
of `docs/ROADMAP.md` (shift-click links, the Wide-Brimmed Fishing Hat as a lure, hostile towns in "Safe for me") plus
the fishing gear page's weak spots found while studying the hat, in one spec for release 1.8.4 together with spec
035.

## Context

Four independent parts, each with its own user story:

- **The fishing gear page.** The addon finds a fishing item's bonus by reading its tooltip for the word of the
  Fishing spell's name without its first letter, and takes the first number of that line. The constant bonus line
  ("Equip: Increased Fishing +5.") is found in every client language, but a "Use:" line is read too: the
  Wide-Brimmed Fishing Hat's use ("increasing Fishing by 25") gives a bonus of 25 in English, French, Spanish,
  Portuguese and Chinese, 10 in Korean (the first number of its line) and nothing in German. In Korean and Chinese the
  searched word is a single glyph ("시", "鱼", "魚"), so any line with that glyph and a number counts. The game data
  gives every fishing bonus as one item stat (the poles, the hats, the boots), which the client names with a fixed
  token whatever its language. The page also cannot reach the bags: the game's Settings window is a center panel and
  keeps the bags closed while it is open, so the page's advice is to close it and Alt+Click an item. Its list shows
  at most 14 items, two items for one slot are listed as if both were worn, and an Alt+Click anywhere the game routes
  an item click (a chat link, another character's item in a bag addon) adds the item even when the player does not
  have it.
- **The Wide-Brimmed Fishing Hat** (item 259846, a head item; its use spell 1265220 puts enchant 263 "Fishing Lure
  +25" on the equipped pole for 10 minutes, 5 seconds to cast, 10 minutes cooldown) is a lure the player wears. It
  puts on the same enchant as a Shiny Bauble: it replaces a lure, it never adds to one. The fishing key applies only
  lures from the bags today. "Secret" Bait (268880, +25, no skill, casts the Shiny Bauble's spell) is a lure the key
  does not know either. The author has no hat to test with.
- **Hostile towns.** "Safe for me" hides the other faction's zones (spec 026), but not its towns inside contested
  zones: Southshore and Tarren Mill, Menethil Harbor, Theramore and Brackenwall Village, Astranaar and Splintertree
  Post, Shadowprey Village, Grom'gol Base Camp and others, where the bundled catch data holds thousands of catches.
  The game's area data marks no town's side; its flight point data does (each flight master is Alliance, Horde or
  both), Forever's new towns included (Rog'mar: Horde, Farholde Keep: Alliance).
- **Shift-click links.** The addon's item rows show a tooltip and open the catalog, but a shift-click does not put the
  item's link into the chat box or the auction house search, as a bag item does.

What the author decided not to do: an own switch for the hat, a lure order by bonus (the hat goes first), a choice
of which lures the key may use (the expensive ones still go first), recounting a zone's gold without its hostile
towns, marks in the catalog, clickable notifications, opening the bags from the Settings window, and Windstead
(Riverglades, a town with no flight master whose side is not known).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The fishing gear page finds and adds the right items (Priority: P1)

A player opens the "Fishing gear" settings page. Under the gear list a "Your items" list shows what they carry or
wear that is fishing gear: poles, items with a fishing bonus and lure hats, each with its bonus and slot, and an "Add"
button; "Add all" adds every item of the list but the poles. The bonus is the same in every client language, and no
item without a fishing bonus is offered. The gear list scrolls when it is long; an item that cannot be worn because
an earlier item of the list takes its slot is shown greyed with the item that takes it. When fishing mode starts
without an item of the list, the message names the missing items. An Alt+Click adds an item only when the player has
it.

**Why this priority**: it fixes wrong results in four client languages and a page whose main way of adding an item
cannot work while it is open; the hat (User Story 2) is added through it.

**Independent Test**: the automated tests read the bonus of recorded items (a pole, a hat with a constant bonus,
boots, the Wide-Brimmed Fishing Hat, an item without a bonus whose tooltip holds the searched glyph) with the stat
present and absent, in every supported client language; build the page with bags and worn items and check the "Your
items" rows, "Add", "Add all", the scrolled list, the greyed row, the entry message and an Alt+Click on an item the
player does not have.

**Acceptance Scenarios**:

1. **Given** a Lucky Fishing Hat (+5) in the bags, **When** the "Fishing gear" page is shown, **Then** "Your items"
   lists it with "+5" and its slot, in any client language.
2. **Given** the Wide-Brimmed Fishing Hat in the bags or worn, **When** the page is shown, **Then** "Your items"
   lists it as a lure hat (no constant bonus), in any client language.
3. **Given** an item without a fishing bonus whose tooltip has the Fishing word or its glyph and a number in any line
   (a "Use:" line included), **When** the page is shown, **Then** that item is not in "Your items".
4. **Given** three fishing items and two poles in the bags, one item already in the gear list, **When** "Add all" is
   clicked, **Then** the two other items join the gear list, the poles do not, and the status line says two items
   were added.
5. **Given** a pole in "Your items", **When** its "Add" is clicked, **Then** it becomes the chosen pole, as an Alt+Click
   on it does today.
6. **Given** the page is open, **When** an item enters or leaves the bags, **Then** "Your items" follows within a
   second.
7. **Given** 20 items in the gear list, **When** the page is shown, **Then** every item can be scrolled to and
   removed.
8. **Given** the gear list holds the Lucky Fishing Hat and then the Wide-Brimmed Fishing Hat, **When** the page is
   shown, **Then** the second is greyed and says its slot is taken by the first; **When** the first is removed,
   **Then** the second is shown normally.
9. **Given** an item of the gear list is neither in the bags nor worn, **When** fishing mode starts, **Then** the chat
   message names that item instead of only counting it.
10. **Given** an item link in chat of an item the player does not have, **When** it is Alt+Clicked, **Then** it is not
    added and the chat line says it is not in the bags; **When** the item is in the gear list already, **Then** the
    Alt+Click removes it as today.
11. **Given** poles in the bags, **When** the automatic pole is chosen, **Then** the pole with the highest fishing bonus
    wins in every client language, as it does in English today.

---

### User Story 2 - The worn fishing hat puts its lure on the pole (Priority: P2)

A player wears the Wide-Brimmed Fishing Hat (by hand or through the gear list) with "Apply lures automatically" on.
When the pole has no lure and the hat is ready, the next press of the fishing key uses the hat, which puts its lure
on the pole; while the hat cools down, the key applies lures from the bags as before. "Secret" Bait is applied like a
Shiny Bauble.

**Why this priority**: a free lure that keeps itself up (its cooldown equals the lure's duration); it needs a hat
few players have yet.

**Independent Test**: the automated tests resolve the key's action with the hat worn and ready, worn and cooling
down, in the bags only, with the lure switch off, and with lures in the bags, and check that the hat is used through
the head slot and never equipped; the in-game checklist uses an item of another slot with a "Use:" effect to prove
the slot path.

**Acceptance Scenarios**:

1. **Given** the hat is worn and ready, the pole has no lure and Nightcrawlers are in the bags, **When** the fishing
   key is pressed, **Then** the hat's use is cast and its lure goes on the pole; the Nightcrawlers stay.
2. **Given** the hat is worn and cooling down, the pole has no lure, **When** the key is pressed, **Then** the best
   lure from the bags is applied, as today.
3. **Given** the hat is in the bags, not worn, **When** the key is pressed, **Then** the hat is neither used nor
   equipped by the key.
4. **Given** "Apply lures automatically" is off, **When** the key is pressed with the hat worn and ready, **Then** the
   key casts the line.
5. **Given** the pole already has a lure, **When** the key is pressed, **Then** the key casts the line; no lure is
   replaced.
6. **Given** a hat use that leaves the pole without a lure, **When** the key is pressed again after the lure's wait,
   **Then** the hat is skipped until fishing mode is turned on again, with the message a failed lure gives today.
7. **Given** "Secret" Bait and no other lure in the bags, **When** the key is pressed with a bare pole, **Then** the
   bait is applied; with Shiny Baubles too, the Shiny Bauble goes first.
8. **Given** `/okf debug`, **When** the hat is worn, **Then** the report shows its state (ready, cooling down or
   skipped).

---

### User Story 3 - "Safe for me" keeps the player out of hostile towns (Priority: P2)

A player of one faction opens a contested zone in the best places with "Safe for me" on. The spots and subzone groups
inside the other faction's towns are not listed. With "Safe for me" off they are listed with their name in red, and
their tooltip says whose town it is.

**Why this priority**: on a PvP realm a spot in an enemy town is a walk into its guards; the zone list already
behaves this way for whole zones.

**Independent Test**: the automated tests list a zone's spots and groups for an Alliance and a Horde character with
"Safe for me" on and off, with spots in towns of both sides, a neutral town and no subzone.

**Acceptance Scenarios**:

1. **Given** an Alliance character with "Safe for me" on, **When** Hillsbrad Foothills is opened in the best places,
   **Then** no spot or group of Tarren Mill is listed, and Southshore's are.
2. **Given** the same character with "Safe for me" off, **When** the zone is opened, **Then** Tarren Mill's spots and
   group are listed with their names in red, and their tooltip says it is a town of the Horde.
3. **Given** a spot in Booty Bay (a neutral town), **When** the zone is opened by either side, **Then** it is listed
   as today.
4. **Given** a zone whose every spot is in a town of the other side, **When** it is opened with "Safe for me" on,
   **Then** one line says so instead of an empty list.
5. **Given** the best places' top zones, **When** "Safe for me" is switched, **Then** the zones' order and gold per
   hour stay the same; only the spots and groups inside a zone change.
6. **Given** a character whose faction is not known, **When** a zone is opened, **Then** no town is hidden or red.

---

### User Story 4 - Shift-click puts an item's link into the chat or the auction search (Priority: P3)

A player shift-clicks an item in one of the addon's item lists ("What can be caught here", the catalog, the
statistics' top catches, the "Fishing gear" page's lists) while the chat box is open, or while the auction house's
search is shown. The item's link goes there, as from a bag. With neither open, nothing happens.

**Why this priority**: a convenience players expect from every item list; it changes nothing else.

**Independent Test**: the automated tests click each list's item row with and without the chat-link modifier, with
the game's link handler accepting and refusing the link, and check that the row's own action runs only on a plain
click.

**Acceptance Scenarios**:

1. **Given** the chat box is open, **When** an item row of any of the lists is shift-clicked, **Then** the item's link
   is added to the chat box.
2. **Given** the auction house's search is shown and the chat box is closed, **When** an item row is shift-clicked,
   **Then** the item's name goes into the search box.
3. **Given** neither is open, **When** an item row is shift-clicked, **Then** nothing happens: the catalog does not
   open and the row is not chosen.
4. **Given** any of the lists, **When** an item row is clicked without a modifier, **Then** it does what it does
   today.
5. **Given** a row of an unknown item, a header row or an empty row, **When** it is shift-clicked, **Then** nothing
   happens.
6. **Given** an item row, **When** it is Alt+Clicked or Ctrl+Clicked, **Then** the item is not added to the fishing
   gear and no game window opens.
7. **Given** a fight after shift-clicks into the chat and the auction search, **When** the player uses a raid marker
   and casts, **Then** nothing is blocked (no "Interface action failed").
8. **Given** the catalog's search box has the focus, **When** an item in the bags or an item link in the chat is
   shift-clicked, **Then** the item's name goes into the search box (FR-032).

---

### Edge Cases

- An item whose data the client has not loaded: its row has no link and a shift-click does nothing; "Your items"
  lists it once its data arrives, with its bonus read then.
- A stat table missing for an item (or the stat's token not returned): the bonus comes from the tooltip line built
  from the client's own text for a fishing bonus; a "Use:" line never counts.
- Two lure hats, or a lure hat and another head item, in the gear list: the first of the list is worn, the second is
  greyed; the key uses a lure hat only when it is the head item actually worn.
- The hat is swapped off by the gear restore while its lure is still on the pole: the lure stays until it ends.
- The pole is swapped in by fishing mode and the game has not answered yet: the key sees no pole and applies nothing,
  as today.
- A ring or trinket: two slots, so a third one is greyed.
- A spot whose subzone is not known: never hidden or red.
- A subzone group of a hostile town that holds the zone's map pin: the pin follows the shown spots only.
- An Alt+Click on another character's item in a bag addon: not added, like a chat link.
- The Settings window open while a bag addon (Baganator, Bagnon) shows its bags: Alt+Click there still adds an item
  the player has.

## Requirements *(mandatory)*

### Functional Requirements

**Fishing gear page and bonus (User Story 1)**

- **FR-001**: An item's fishing bonus MUST come from the game's item stat for fishing, read by its fixed token (the
  same in every client language). When the stat is not given, the bonus MUST come from the tooltip line that matches
  the client's own localized text for a constant fishing bonus. A "Use:" line MUST never count as a bonus, and the
  addon's own search word (the Fishing spell's name without its first letter) MUST no longer be used.
- **FR-002**: The lure hats MUST be known by item ID in the addon's game data (the Wide-Brimmed Fishing Hat today),
  with the lure they give; they count as fishing gear without a constant bonus.
- **FR-003**: The "Fishing gear" page MUST show a "Your items" list: the poles, the items with a fishing bonus and
  the lure hats that are in the bags or worn, except those already in the gear list and the chosen pole. Each row
  MUST show the item, its bonus ("+N", or that it is a lure hat) and its slot, and an "Add" button.
- **FR-004**: "Add" on an item MUST add it to the gear list; on a pole it MUST make it the chosen pole.
- **FR-005**: An "Add all" button MUST add every item of "Your items" except the poles and report how many were
  added; it replaces "Find fishing items".
- **FR-006**: "Your items" MUST follow the bags and the worn items while the page is shown.
- **FR-007**: The gear list MUST show every item (scrolling when it does not fit), each removable from the page.
- **FR-008**: An item of the gear list that will not be worn because earlier items of the list take every slot it fits
  MUST be shown greyed with the name of the item that takes its slot.
- **FR-009**: When fishing mode starts and items of the gear list are neither in the bags nor worn, the message MUST
  name those items.
- **FR-010**: An Alt+Click MUST add an item to the gear list only when it is in the bags or worn; otherwise it MUST
  say the item is not in the bags. An Alt+Click on an item already in the gear list MUST remove it, wherever it is
  clicked. The item tooltip's hint that Alt+Click adds an item MUST show only for an item the player has (a pole, a
  lure hat or an item with a fishing bonus), so the hint never promises what the click refuses.
- **FR-011**: The automatic pole choice MUST use the bonus of FR-001.
- **FR-012**: The page's advice MUST point to "Your items" first and still explain Alt+Click and typing a name.

**The worn fishing hat and "Secret" Bait (User Story 2)**

- **FR-013**: With "Apply lures automatically" on and no lure on the pole, the fishing key MUST use a worn lure hat
  that is ready, before any lure from the bags.
- **FR-014**: The key MUST use the hat through the slot it is worn in, and MUST never equip a hat from the bags.
- **FR-015**: A hat cooling down MUST be passed over, the bags' lures applied as today, and the indicator told when
  the hat is ready again, as for a lure on cooldown.
- **FR-015a**: The hat's readiness MUST be read from its slot, which also shows the 30-second cooldown of putting it
  on (the item ID does not: seen 2026-12-04). While that cooldown runs (the gear swap of fishing mode starts one), the
  key MUST NOT spend a bag lure: it casts, and the indicator offers the hat when it is ready (the author's decision of
  2026-12-04, in-game check).
- **FR-016**: A hat use that leaves no lure on the pole MUST be treated as a failed lure: skipped until fishing mode
  is turned on again, with the same message.
- **FR-017**: With "Apply lures automatically" off, the key MUST NOT use the hat.
- **FR-018**: "Secret" Bait MUST be a lure of +25 that needs no Fishing skill, applied after Shiny Bauble.
- **FR-019**: `/okf debug` MUST show a worn lure hat's state: ready, cooling down (seconds left) or skipped.
- **FR-020**: The Luremaster notice MUST stay as it is (a worn lure hat counts as a lure at hand).

**Hostile towns (User Story 3)**

- **FR-021**: The addon's game data MUST list the towns of each faction inside contested zones by area ID with their
  side: every town with a flight master of one faction only (by the game's flight point data), Forever's new zones
  included, and the subzones of the same side that form the town (such as a town's keep or tavern). The game's area
  data gives a town's subzones no town parent, so these subzones are the ones inside a listed town that hold catches
  in the bundled data, named by hand. Neutral towns, towns inside a faction's own zone, battlegrounds and towns with
  no known side are not listed.
- **FR-022**: With "Safe for me" on, a spot whose subzone is a town of the other faction, and the group of that
  subzone, MUST NOT be listed among a zone's subzones and spots in the best places.
- **FR-023**: With "Safe for me" off, those spots and groups MUST be listed with their name in red and a tooltip line
  saying whose town it is ("A town of the Alliance" / "A town of the Horde").
- **FR-024**: A zone whose every spot is hidden by FR-022 MUST show one line saying its spots are in towns of the
  other faction.
- **FR-025**: The zones' ranking, gold per hour, order and the catalog MUST NOT change because of the towns.
- **FR-026**: For a character whose faction is not known, no town MUST be hidden or red.

**Shift-click links (User Story 4)**

- **FR-027**: In "What can be caught here", the catalog's list, the statistics' top catches and both lists of the
  "Fishing gear" page, a click with the game's chat-link modifier (Shift+Left Click by default) on a known item MUST
  hand the item's link to the game, which puts it where it puts a bag item's link (the open chat box, the auction
  house search, a macro being edited).
- **FR-028**: Such a click MUST NOT run the row's own action, whether or not the game took the link.
- **FR-029**: Other modified clicks MUST NOT be handed to the game (no dressing room, no profession window, no Alt+
  Click on the addon's rows adding gear); they act as a plain click does today.
- **FR-030**: The addon's notifications MUST stay click-through.
- **FR-032**: With the catalog's search box focused, a click with the chat-link modifier on an item elsewhere (a bag
  item, a chat link) MUST put the item's name into the search, as the game does for its auction house's search (the
  author's request of 2026-12-04, in-game check); the game's own handling of the click stays as it is.

**All parts**

- **FR-031**: Every new visible text MUST have its nine translations; the player's manual and the changelog MUST
  describe the changes.

### Key Entities

- **Lure hat**: a head item whose use puts a lure on the pole; its item ID and the lure it gives (bonus, enchant)
  are game data.
- **Town side**: an area ID of a subzone inside a contested zone and the faction it belongs to ("Alliance" or
  "Horde"); game data, with its source.
- **Gear candidate**: an item the player carries or wears that is a pole, has a fishing bonus or is a lure hat, with
  its bonus and slot; computed when the page is shown, never saved.
- **Gear list** (exists): the character's chosen pole and extra items; unchanged in form.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In each of the ten client languages (enUS, deDE, esES, esMX, frFR, koKR, ptBR, ruRU, zhCN, zhTW: the
  client locales of `docs/languages.md` plus Russian, which has a client but no translation), the recorded fishing
  items get the same bonus, and no recorded item without a fishing bonus is offered (automated tests over all ten
  languages; a language whose client text cannot be obtained blocks the test, it is not left out).
- **SC-002**: A player adds a fishing item from the "Fishing gear" page without closing it, in at most two clicks
  after the page opens.
- **SC-003**: With the hat worn, the pole carries a lure through a 30-minute session with one key press per 10
  minutes spent on it, and no lure is taken from the bags while the hat is ready. The automated tests prove the key's
  side (the hat first while ready, the bag lures while it cools down); the session itself is accepted without an
  in-game check while the author has no hat (V102 in `verification.md`) and is checked in game once a hat is found.
- **SC-004**: With "Safe for me" on, none of the listed towns' spots is shown to the other faction; with it off, all
  of them are shown and marked (automated tests and the checklist on one character of each side).
- **SC-005**: Shift-clicking an item in each of the five lists puts its link into the open chat box on the first
  click, and a fight right after has no blocked action (the in-game checklist).
- **SC-006**: No existing test fails, and `npm run check` passes.

## Assumptions

- The game's item stats give the fishing bonus under the token `ITEM_MOD_FISHING_SHORT` (the game data stores the
  bonus as stat 117 on every pole and fishing item, and the client has that token); to confirm with one command in
  game, the tooltip pattern being the fallback until then.
- A worn item is used through its slot number on the addon's secure button, and the lure spell then targets the pole
  through the slot already used for lures. The author has no hat: the slot path is checked with an item of another
  slot that has a "Use:" effect; the hat itself is accepted without a check ("Accepted" in `verification.md`; if wrong,
  the key's hat attempt leaves no lure and is skipped like a failed lure).
- The Settings window keeps the game's bags closed (a center panel without other panels allowed, read in the client
  export); bag addons route an Alt+Click on a bag item to the game's item click handler (Blizzard's bags, Baganator,
  Bagnon, AdiBags, read in their source), to be seen with the author's Baganator in the checklist.
- Handing a link to the game from addon code (the chat box, the auction search) leaves nothing tainted; checked in the
  checklist with a fight after it, as in spec 029.
- The town list is built from the game's flight point and area tables of build 1.60.1.71139; its source is named in
  its file. The towns' extra subzones (FR-021) come from the bundled data's catches: Menethil Keep and Deepwater
  Tavern (Menethil Harbor), Foothold Citadel (Theramore); a subzone that gets catches later is added by hand.
- The release is 1.8.4 with spec 035; the changelog and the manual are updated in the same change.

# Feature Specification: A Switch for Alt+Click on Fishing Gear

**Feature Branch**: `039-gear-alt-click` (off `develop`)

**Created**: 2026-12-14

**Status**: Draft

**Input**: User description: "Add checkbox that toggle keybinding "Alt+CLick" for fishing gear". A player's report for
patch 1.10.1: ItemRack Forever shows its item menu on Alt, and an Alt+click meant for ItemRack also adds the item to
OneKeyFishing's fishing gear or removes it; the player could not find the key in the game's key bindings. Decisions from
the author's quiz of 2026-12-14, below.

## What is known

- An Alt+Click on an item, in the bags, on the character panel, in a bag addon's window or on an item link in chat, adds
  the item to the fishing gear or removes it (the chosen pole goes back to automatic); a line in chat says what
  happened. Only an item the player has can be added (spec 037).
- Today both mouse buttons do it: Alt with the right button too.
- The texts that tell about it: the item tooltip's line ("OneKeyFishing: fishing gear (Alt+Click to remove)", or
  "OneKeyFishing: Alt+Click to add to fishing gear" for a fishing item the player has), the minimap button's tooltip
  ("Alt+Click items in your bags to add fishing gear."), the "Fishing gear" settings page's hint under "Add an item"
  ("Add an item from Your items above, or Alt+Click it in your bags when this window is closed." and "Alt+Click it again
  to remove it. You can also type an item's name.") and its message for an unknown name ("Item not found. Check the
  name, or Alt+Click the item in your bags."), and the player manual.
- The "Fishing gear" page adds and removes items without Alt+Click: "Your items" with its "Add" and "Add all" buttons,
  "Remove" on each row of the list, and an item's name typed in "Add an item".
- The game only passes an item click to an addon this way when Alt, Ctrl or Shift is held; a click with another key held
  is a plain click (it picks the item up), and the game's key bindings cannot hold Alt, Ctrl or Shift alone. So the key
  itself cannot be changed in the game's key bindings (checked in the game client's own interface code, 2026-12-14).
- The addon's two keys, "Fishing action (cast / hook)" and "Toggle fishing mode", are listed in Options -> Keybindings
  under the shared group "AddOns"; the main settings page says "Change them in Options -> Keybindings -> AddOns ->
  OneKeyFishing.".

## Decisions of the author (2026-12-14)

- No choice of another key: one checkbox switches Alt+Click on fishing gear on or off.
- The checkbox is on the "Fishing gear" page, in "Add an item", next to the hint about Alt+Click; on by default, kept for
  the account.
- Alt+Click works with the left mouse button only, whatever the checkbox.
- With the checkbox off, no text of the addon mentions Alt+Click: the item tooltip says only that an item is fishing gear
  (no "add" hint for others), the minimap tooltip drops its line, and the "Fishing gear" page's hint and message speak
  of its own ways to add and remove.
- The addon's keys get their own group "OneKeyFishing" in Options -> Keybindings instead of the shared "AddOns"; the main
  page's hint names the new place.
- Patch 1.10.1.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Turn Alt+Click off (Priority: P1)

A player who uses Alt for another addon (ItemRack, a bag addon) unticks one box on the "Fishing gear" page; from then on
an Alt+click on an item does only what the other addon and the game do, and the fishing gear stays as it was. They add
and remove gear on the "Fishing gear" page.

**Why this priority**: It answers the report: the other addon's Alt+click no longer changes the fishing gear.

**Independent Test**: Untick the box; Alt+click a fishing pole and an item of the fishing gear in the bags and on the
character panel: no chat line, the list on the page is unchanged. Add the pole with "Add" on the page: it is listed.

**Acceptance Scenarios**:

1. **Given** a new install or an update, **Then** the checkbox is on and Alt+Click works as before (left button).
2. **Given** the checkbox is off, **When** the player Alt+clicks an item in the bags, on the character panel, in a bag
   addon's window or on an item link in chat, **Then** the fishing gear does not change and no line about it is
   printed.
3. **Given** the checkbox is off, **When** the player uses "Add", "Add all", "Remove" or types an item's name on the
   "Fishing gear" page, **Then** the gear changes as before.
4. **Given** the checkbox is off, **When** the player logs in on another character of the account or after a `/reload`,
   **Then** it is still off.
5. **Given** the checkbox is ticked again, **When** the player Alt+clicks an item with the left button, **Then** it is
   added or removed as before, at once.

---

### User Story 2 - Texts that match the switch (Priority: P2)

With Alt+Click off, no tooltip or hint of the addon tells the player to Alt+click; with it on, they read as today.

**Why this priority**: A hint for a click that does nothing would send the player back to the bug report.

**Independent Test**: With the box off, hover an item of the fishing gear, a fishing pole the player has, and the
minimap button; read the "Fishing gear" page's hint and the message for an unknown name: none mentions Alt+Click. Tick
the box: the texts are as today.

**Acceptance Scenarios**:

1. **Given** the checkbox is off, **When** the player hovers an item of the fishing gear, **Then** its tooltip says it
   is fishing gear, without "(Alt+Click to remove)".
2. **Given** the checkbox is off, **When** the player hovers a fishing item they have that is not in the fishing gear,
   **Then** the tooltip has no line about adding it.
3. **Given** the checkbox is off, **When** the player hovers the minimap button, **Then** the tooltip has no line about
   Alt+Click.
4. **Given** the checkbox is off, **Then** the "Fishing gear" page's hint and its message for an unknown name speak only
   of "Your items", "Remove" and typing a name; **When** the player ticks the box, **Then** the hint changes back at once.
5. **Given** the checkbox is on, **Then** every one of these texts is as before this change.

---

### User Story 3 - Only the left button (Priority: P3)

A right click with Alt on an item in the bags or on the character panel does what the game or another addon does with
it and never changes the fishing gear. Other item buttons keep today's behaviour (see FR-003).

**Why this priority**: A right click on an item uses or equips it; changing the gear on Alt with it as well is a second
source of surprises like the reported one.

**Independent Test**: With the box on, Alt+right-click an item of the fishing gear: it stays in the list and no line is
printed; Alt+left-click it: it is removed.

**Acceptance Scenarios**:

1. **Given** the checkbox is on, **When** the player Alt+clicks an item with the right (or any other than the left)
   button, **Then** the fishing gear does not change and no line is printed.
2. **Given** the checkbox is on, **When** the player Alt+clicks with the left button, **Then** the item is added or
   removed as before.

---

### User Story 4 - The addon's own group in the key bindings (Priority: P3)

A player looking for the addon's keys finds a group "OneKeyFishing" in Options -> Keybindings with its two keys, instead
of looking inside the shared "AddOns" group.

**Why this priority**: The reporting player looked for the key there; a group of its own makes the addon's keys easy to
find.

**Independent Test**: Open Options -> Keybindings: a group "OneKeyFishing" holds "Fishing action (cast / hook)" and
"Toggle fishing mode", with the keys the player had bound before the update; "AddOns" no longer lists them. The main
settings page names the new place.

**Acceptance Scenarios**:

1. **Given** the player had bound both keys before the update, **When** they open Options -> Keybindings after it,
   **Then** the group "OneKeyFishing" shows both keys with the same bindings, and both keys still work.
2. **Given** the player binds a key in the new group, **Then** it works as before (the fishing key while the mode is on,
   the toggle key at any time).
3. **Given** the main settings page, **Then** its hint says to change the keys in Options -> Keybindings ->
   OneKeyFishing.

### Edge Cases

- **Alt with Shift or Ctrl held too**: nothing changes, as today (only Alt alone counts).
- **The checkbox switched while the Settings window is open**: the game keeps the bags closed while it is open; the
  next Alt+click after it closes follows the new value.
- **A chosen pole when the checkbox is off**: it stays chosen; "Use the best pole automatically" on the page still
  clears it.
- **A fight**: the checkbox and the click change only the saved list, as today; the swap of the gear is not touched.
- **A key bound to the addon's action in a character's own key set**: the new group changes only where the key is
  listed; bindings belong to the action, not to the group, so both the account's and a character's set keep them.
- **The interface language changed**: the checkbox's label and the texts follow the addon's language like every other
  text.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The "Fishing gear" page MUST have a checkbox "Alt+Click items to add or remove fishing gear" in its "Add an
  item" part, on by default, kept for the account.
- **FR-002**: With the checkbox off, an Alt+click on an item anywhere (bags, character panel, a bag addon's window, an
  item link in chat) MUST NOT change the fishing gear or the chosen pole and MUST NOT print a line.
- **FR-003**: With the checkbox on, an Alt+click with the left mouse button MUST add or remove the item exactly as
  before. On an item slot that passes its item location (the bags, the bank, the character panel, a bag addon that
  uses the game's slot code) any other button MUST do nothing. Every other item button (an item link in chat, the
  loot window, a merchant, the mail, a bag addon that passes the link alone) keeps today's behaviour for every
  button: the code review of 2026-12-14 found that only a slot's call is sure to come from a running `OnClick`, where
  the button can be read; elsewhere it could be an earlier click's, and a lost Alt+left-click would be a regression.
- **FR-004**: A change of the checkbox MUST take effect at once, without a `/reload`.
- **FR-005**: With the checkbox off, the item tooltip MUST say only that an item is fishing gear (no Alt+Click part) and
  MUST NOT show the "add" hint; the minimap button's tooltip MUST NOT show its Alt+Click line.
- **FR-006**: With the checkbox off, the "Fishing gear" page's hint and its message for an item name it cannot find MUST
  NOT mention Alt+Click; with it on they MUST read as before.
- **FR-007**: The ways to change the gear on the "Fishing gear" page ("Add", "Add all", "Remove", a typed name, "Use the
  best pole automatically") MUST work whatever the checkbox.
- **FR-008**: The addon's two keys MUST be listed in their own group "OneKeyFishing" in Options -> Keybindings, keeping
  every key players bound before; the main settings page's hint MUST name that place.
- **FR-009**: Every new text MUST go through the addon's translations, in all its languages; "OneKeyFishing" is the
  addon's name and is not translated.
- **FR-010**: The player manual and the changelog MUST describe the checkbox, the left button only and the new key
  group.

### Key Entities

- **Alt+Click setting**: one on/off choice for the account, on by default.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: With the checkbox off, 0 Alt+clicks on items change the fishing gear, in any of the four places an item can
  be clicked.
- **SC-002**: A player turns Alt+Click off in one click on the "Fishing gear" page, and it holds on every character of
  the account until they change it.
- **SC-003**: With the checkbox off, none of the addon's texts (tooltips, hints, messages) mention Alt+Click; with it on,
  all of them read as before.
- **SC-004**: After the update, 100 % of the keys players had bound to the addon's two actions still work and are shown
  in the group "OneKeyFishing".

## Assumptions

- The other addon's own Alt behaviour (ItemRack's menu) is not touched: the addon only stops reacting to Alt+click.
- A choice of another key, a key of the game's key bindings for the click and a slash command for the switch are out
  of scope.
- The game lists an addon's keys under a group named by the bindings' category, which the addon's key file sets; a
  change of the key file needs a game
  restart, not a `/reload` (as for every new file or key change).
- The in-game checks (the checkbox and each place of the click, the right button, the texts with the box off and on,
  the key group with the keys bound before) are handed to the author with a checklist.
